import 'dart:convert';
import 'dart:typed_data';

import 'package:firebase_ai/firebase_ai.dart';

import '../models/alcohol_type.dart';
import '../models/scoring.dart';

/// What the AI could read off a bottle photo. Every field is optional:
/// the form only fills in what was found and leaves the rest alone.
class LabelGuess {
  const LabelGuess({
    this.brand,
    this.type,
    this.subStyle,
    this.ageStatement,
    this.abv,
    this.volumeMl,
    this.retailPrice,
    this.secondaryPrice,
    this.production = const {},
  });

  final String? brand;
  final AlcoholType? type;
  final String? subStyle;
  final String? ageStatement;
  final double? abv;
  final int? volumeMl;

  /// AI estimates in USD, not live market data: the form marks them so.
  final double? retailPrice;
  final double? secondaryPrice;

  /// Values for [productionTerms] fields of [type], e.g. Region.
  final Map<String, String> production;

  bool get isEmpty =>
      brand == null &&
      type == null &&
      ageStatement == null &&
      abv == null &&
      volumeMl == null;

  /// Parses the model's JSON answer, dropping anything that doesn't fit
  /// the app's own lists (unknown types, sub-styles, pick-list values).
  factory LabelGuess.fromJson(Map<String, dynamic> j) {
    String? str(String k) {
      final v = j[k];
      if (v is! String) return null;
      final t = v.trim();
      return t.isEmpty || t.toLowerCase() == 'unknown' ? null : t;
    }

    double? numOf(String k) {
      final v = j[k];
      if (v is num) return v.toDouble();
      if (v is String) return double.tryParse(v.replaceAll('%', '').trim());
      return null;
    }

    final typeName = str('type');
    final type = typeName == null
        ? null
        : AlcoholType.values
              .where(
                (t) =>
                    t.name.toLowerCase() == typeName.toLowerCase() ||
                    t.label.toLowerCase() == typeName.toLowerCase(),
              )
              .firstOrNull;

    final sub = str('subStyle');
    final styles = type == null ? null : subStyles[type];
    // Exact match first, then a style named inside a longer phrase
    // ("Kentucky Straight Bourbon Whiskey" -> Bourbon).
    final subLower = sub?.toLowerCase() ?? '';
    final subStyle = subLower.isEmpty || styles == null
        ? null
        : styles.where((s) => s.toLowerCase() == subLower).firstOrNull ??
              styles
                  .where((s) => s != 'Other')
                  .where((s) => subLower.contains(s.toLowerCase()))
                  .firstOrNull;

    var abv = numOf('abv');
    if (abv == null) {
      final proof = numOf('proof');
      if (proof != null) abv = proof / 2;
    }
    if (abv != null && (abv <= 0 || abv > 100)) abv = null;

    final vol = numOf('volumeMl')?.round();
    double? price(String k) {
      final v = numOf(k);
      return v != null && v > 0 && v < 100000 ? v : null;
    }

    final production = <String, String>{};
    final terms = type == null ? null : productionTerms[type];
    final rawProd = j['production'];
    if (terms != null && rawProd is Map) {
      for (final e in rawProd.entries) {
        final key = terms.keys
            .where((k) => k.toLowerCase() == '${e.key}'.toLowerCase())
            .firstOrNull;
        final value = '${e.value}'.trim();
        if (key == null || value.isEmpty || value.toLowerCase() == 'unknown') {
          continue;
        }
        final options = terms[key]!;
        if (options.isEmpty) {
          production[key] = value;
        } else {
          final match = options
              .where((o) => o.toLowerCase() == value.toLowerCase())
              .firstOrNull;
          if (match != null) production[key] = match;
        }
      }
    }

    return LabelGuess(
      brand: str('brand'),
      type: type,
      subStyle: (subStyle?.isEmpty ?? true) ? null : subStyle,
      ageStatement: str('ageStatement'),
      abv: abv,
      volumeMl: vol != null && vol > 0 && vol <= 5000 ? vol : null,
      retailPrice: price('retailPriceUsd'),
      secondaryPrice: price('secondaryPriceUsd'),
      production: production,
    );
  }
}

/// Reads a bottle's label from a photo.
abstract class LabelReader {
  /// Returns null when nothing useful could be read.
  Future<LabelGuess?> read(Uint8List jpeg);

  /// Sorts typed drink names (e.g. from a spreadsheet) into type,
  /// sub-style, brand and age. One answer per name, in order; null where
  /// the name wasn't recognized.
  Future<List<LabelGuess?>> classify(List<String> names);
}

/// Demo and tests: never reads anything.
class NoLabelReader implements LabelReader {
  const NoLabelReader();
  @override
  Future<LabelGuess?> read(Uint8List jpeg) async => null;
  @override
  Future<List<LabelGuess?>> classify(List<String> names) async => [
    for (final _ in names) null,
  ];
}

/// Gemini through Firebase AI Logic. Tries the Agent Platform (Vertex AI)
/// backend first, which bills on the Firebase Blaze plan, then the Gemini
/// Developer API backend, which needs prepaid credits in AI Studio.
class GeminiLabelReader implements LabelReader {
  GeminiLabelReader();

  /// Tried in order. Both confirmed served on Agent Platform (global)
  /// for this project on 2026-12-10. Update when Google retires them.
  static const models = ['gemini-3.5-flash', 'gemini-3.1-flash-lite'];

  static String get _fieldsHelp {
    final types = AlcoholType.values.map((t) => '${t.name} (${t.label})');
    final styles = subStyles.entries
        .map((e) => '${e.key.name}: ${e.value.join(', ')}')
        .join('; ');
    return '''
- brand: the product name as a collector would write it, brand plus expression,
  e.g. "Woodford Reserve Double Oaked". No age or size in this field.
- type: one of ${types.join(', ')}. Japanese, Irish, Scotch, bourbon and rye
  are all whiskey.
- subStyle: only for these types, one of: $styles.
- ageStatement: e.g. "12 Year". Omit if there is none.''';
  }

  static String get _prompt {
    final terms = productionTerms.entries
        .map(
          (e) =>
              '${e.key.name}: ${e.value.entries.map((f) => f.value.isEmpty ? f.key : '${f.key} [${f.value.join('/')}]').join(', ')}',
        )
        .join('; ');
    return '''
You are reading the label of a liquor bottle in a photo for a bottle-collection app.
Return JSON only. Use only what you can read on the label or are confident about
for this exact product. Leave a field out if you are not sure.

Fields:
$_fieldsHelp
- abv: number, % alcohol by volume. If only proof is shown, give proof instead.
- proof: number, only if abv is not shown.
- volumeMl: number in ml (75cl = 750, 1L = 1000).
- retailPriceUsd: number, typical US shelf price (MSRP) for this bottle size.
  Only if you know this product; omit if unsure.
- secondaryPriceUsd: number, typical current US secondary-market value for
  this bottle size. Give it for allocated, limited or hard-to-find bottles
  that trade above retail (e.g. Blanton's, Weller, E.H. Taylor, Stagg, BTAC,
  Pappy). Omit if it normally sits on shelves at retail, or if unsure.
- production: object of extra fields for the type, keys and allowed values:
  $terms.

If the photo is not a bottle, return {}.''';
  }

  @override
  Future<List<LabelGuess?>> classify(List<String> names) async {
    if (names.isEmpty) return const [];
    final list = [
      for (var i = 0; i < names.length; i++) '${i + 1}. ${names[i]}',
    ].join('\n');
    final decoded = await _generate([
      TextPart('''
These are liquor names someone typed while tasting. For each one, give what
you are confident about. Return JSON only: {"items": [ ... ]} with exactly one
object per name, in the same order. Use {} for a name you don't recognize.

Fields:
$_fieldsHelp

Names:
$list'''),
    ]);
    final items = decoded is Map ? decoded['items'] : null;
    return [
      for (var i = 0; i < names.length; i++)
        if (items is List && i < items.length && items[i] is Map)
          LabelGuess.fromJson(Map<String, dynamic>.from(items[i] as Map))
        else
          null,
    ];
  }

  @override
  Future<LabelGuess?> read(Uint8List jpeg) async {
    final decoded = await _generate([
      TextPart(_prompt),
      InlineDataPart('image/jpeg', jpeg),
    ]);
    if (decoded is! Map<String, dynamic>) return null;
    final guess = LabelGuess.fromJson(decoded);
    return guess.isEmpty ? null : guess;
  }

  /// Sends one request, trying each backend and model in turn. Returns the
  /// decoded JSON, or null when the answer wasn't JSON.
  Future<Object?> _generate(List<Part> parts) async {
    Object? lastError;
    final attempts = [
      for (final name in models) (FirebaseAI.agentPlatform, name),
      for (final name in models) (FirebaseAI.googleAI, name),
    ];
    for (final (backend, name) in attempts) {
      try {
        final model = backend().generativeModel(
          model: name,
          generationConfig: GenerationConfig(
            responseMimeType: 'application/json',
            temperature: 0,
          ),
        );
        final res = await model
            .generateContent([Content.multi(parts)])
            .timeout(const Duration(seconds: 60));
        final text = res.text;
        if (text == null || text.trim().isEmpty) return null;
        return jsonDecode(_stripFence(text));
      } catch (e) {
        // Try the next model or backend (API not enabled, no credits,
        // unknown model name...). Bad JSON is not worth retrying.
        if (e is FormatException) return null;
        lastError = e;
      }
    }
    throw LabelReadError(lastError);
  }

  static String _stripFence(String s) {
    final t = s.trim();
    if (!t.startsWith('```')) return t;
    return t
        .replaceFirst(RegExp(r'^```[a-zA-Z]*\s*'), '')
        .replaceFirst(RegExp(r'```\s*$'), '');
  }
}

class LabelReadError implements Exception {
  LabelReadError(this.cause);
  final Object? cause;
  @override
  String toString() => 'Could not read the label ($cause)';
}
