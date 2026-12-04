import 'alcohol_type.dart';
import 'scoring.dart';

enum FillStatus {
  unopened('Unopened'),
  opened('Opened'),
  empty('Empty');

  const FillStatus(this.label);
  final String label;

  static FillStatus fromName(String? name) => FillStatus.values.firstWhere(
    (s) => s.name == name,
    orElse: () => FillStatus.unopened,
  );
}

/// One catalog entry (App Project Plan 5.1). Identical bottles increment
/// [quantity] instead of creating a second entry, unless the user chooses
/// to track them separately (section 6.2).
class Bottle {
  const Bottle({
    required this.id,
    required this.brand,
    required this.type,
    this.ageStatement = '',
    this.volumeMl,
    this.abv,
    this.retailPrice,
    this.secondaryPrice,
    this.quantity = 1,
    this.fillStatus = FillStatus.unopened,
    this.fillPercent,
    this.dateAcquired,
    this.dateOpened,
    this.photoUrl,
    this.photoPath,
    this.notes = '',
    this.nose = '',
    this.palate = '',
    this.finish = '',
    this.tastingTags = const [],
    this.sweetness,
    this.body,
    this.flavorTags = const [],
    this.production = const {},
    this.additiveFree,
    this.inventoryNumber = 0,
    this.score,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String brand;
  final String ageStatement;
  final AlcoholType type;
  final int? volumeMl;

  /// % alcohol by volume. Proof is always derived (US: proof = ABV x 2).
  final double? abv;
  final double? retailPrice;
  final double? secondaryPrice;
  final int quantity;
  final FillStatus fillStatus;

  /// Rough % remaining, only meaningful when opened.
  final int? fillPercent;
  final DateTime? dateAcquired;
  final DateTime? dateOpened;

  /// Download URL of the stored photo, and its storage path for deletion.
  final String? photoUrl;
  final String? photoPath;

  /// Personal free-text notes.
  final String notes;

  // Base Spirit tasting notes (section 5.4).
  final String nose;
  final String palate;
  final String finish;
  final List<String> tastingTags;

  // Modifier profile (section 5.3). Indexes into sweetnessScale / bodyScale.
  final int? sweetness;
  final int? body;
  final List<String> flavorTags;

  /// Production and style terms (mash bill, gin style, tequila category...).
  final Map<String, String> production;

  /// Tequila and Mezcal only.
  final bool? additiveFree;

  /// Auto-assigned per entry, scoped within alcohol type (used by DDD later).
  final int inventoryNumber;

  /// The owner's personal score.
  final BottleScore? score;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  Role get role => type.role;
  double? get proof => abv == null ? null : abv! * 2;

  String get displayName =>
      ageStatement.trim().isEmpty ? brand : '$brand ${ageStatement.trim()}';

  /// Same brand, age statement and volume (section 6.2).
  bool isSameProductAs(Bottle other) =>
      _norm(brand) == _norm(other.brand) &&
      _norm(ageStatement) == _norm(other.ageStatement) &&
      volumeMl == other.volumeMl;

  static String _norm(String s) =>
      s.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

  Bottle copyWith({
    String? id,
    String? brand,
    String? ageStatement,
    AlcoholType? type,
    int? Function()? volumeMl,
    double? Function()? abv,
    double? Function()? retailPrice,
    double? Function()? secondaryPrice,
    int? quantity,
    FillStatus? fillStatus,
    int? Function()? fillPercent,
    DateTime? Function()? dateAcquired,
    DateTime? Function()? dateOpened,
    String? Function()? photoUrl,
    String? Function()? photoPath,
    String? notes,
    String? nose,
    String? palate,
    String? finish,
    List<String>? tastingTags,
    int? Function()? sweetness,
    int? Function()? body,
    List<String>? flavorTags,
    Map<String, String>? production,
    bool? Function()? additiveFree,
    int? inventoryNumber,
    BottleScore? Function()? score,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) => Bottle(
    id: id ?? this.id,
    brand: brand ?? this.brand,
    ageStatement: ageStatement ?? this.ageStatement,
    type: type ?? this.type,
    volumeMl: volumeMl != null ? volumeMl() : this.volumeMl,
    abv: abv != null ? abv() : this.abv,
    retailPrice: retailPrice != null ? retailPrice() : this.retailPrice,
    secondaryPrice: secondaryPrice != null
        ? secondaryPrice()
        : this.secondaryPrice,
    quantity: quantity ?? this.quantity,
    fillStatus: fillStatus ?? this.fillStatus,
    fillPercent: fillPercent != null ? fillPercent() : this.fillPercent,
    dateAcquired: dateAcquired != null ? dateAcquired() : this.dateAcquired,
    dateOpened: dateOpened != null ? dateOpened() : this.dateOpened,
    photoUrl: photoUrl != null ? photoUrl() : this.photoUrl,
    photoPath: photoPath != null ? photoPath() : this.photoPath,
    notes: notes ?? this.notes,
    nose: nose ?? this.nose,
    palate: palate ?? this.palate,
    finish: finish ?? this.finish,
    tastingTags: tastingTags ?? this.tastingTags,
    sweetness: sweetness != null ? sweetness() : this.sweetness,
    body: body != null ? body() : this.body,
    flavorTags: flavorTags ?? this.flavorTags,
    production: production ?? this.production,
    additiveFree: additiveFree != null ? additiveFree() : this.additiveFree,
    inventoryNumber: inventoryNumber ?? this.inventoryNumber,
    score: score != null ? score() : this.score,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );

  Map<String, dynamic> toMap() => {
    'brand': brand,
    'ageStatement': ageStatement,
    'type': type.name,
    'role': role.name,
    'volumeMl': volumeMl,
    'abv': abv,
    'proof': proof,
    'retailPrice': retailPrice,
    'secondaryPrice': secondaryPrice,
    'quantity': quantity,
    'fillStatus': fillStatus.name,
    'fillPercent': fillPercent,
    'dateAcquired': dateAcquired?.toIso8601String(),
    'dateOpened': dateOpened?.toIso8601String(),
    'photoUrl': photoUrl,
    'photoPath': photoPath,
    'notes': notes,
    'nose': nose,
    'palate': palate,
    'finish': finish,
    'tastingTags': tastingTags,
    'sweetness': sweetness,
    'body': body,
    'flavorTags': flavorTags,
    'production': production,
    'additiveFree': additiveFree,
    'inventoryNumber': inventoryNumber,
    'score': score?.toMap(),
    'createdAt': createdAt?.toIso8601String(),
    'updatedAt': updatedAt?.toIso8601String(),
  };

  factory Bottle.fromMap(String id, Map<String, dynamic> m) {
    DateTime? date(Object? v) => v == null ? null : DateTime.tryParse('$v');
    double? dbl(Object? v) => v is num ? v.toDouble() : null;
    int? integer(Object? v) => v is num ? v.toInt() : null;
    List<String> strings(Object? v) =>
        v is List ? v.map((e) => '$e').toList() : const [];
    return Bottle(
      id: id,
      brand: '${m['brand'] ?? ''}',
      ageStatement: '${m['ageStatement'] ?? ''}',
      type: AlcoholType.fromName(m['type'] as String?),
      volumeMl: integer(m['volumeMl']),
      abv: dbl(m['abv']),
      retailPrice: dbl(m['retailPrice']),
      secondaryPrice: dbl(m['secondaryPrice']),
      quantity: integer(m['quantity']) ?? 1,
      fillStatus: FillStatus.fromName(m['fillStatus'] as String?),
      fillPercent: integer(m['fillPercent']),
      dateAcquired: date(m['dateAcquired']),
      dateOpened: date(m['dateOpened']),
      photoUrl: m['photoUrl'] as String?,
      photoPath: m['photoPath'] as String?,
      notes: '${m['notes'] ?? ''}',
      nose: '${m['nose'] ?? ''}',
      palate: '${m['palate'] ?? ''}',
      finish: '${m['finish'] ?? ''}',
      tastingTags: strings(m['tastingTags']),
      sweetness: integer(m['sweetness']),
      body: integer(m['body']),
      flavorTags: strings(m['flavorTags']),
      production: m['production'] is Map
          ? (m['production'] as Map).map((k, v) => MapEntry('$k', '$v'))
          : const {},
      additiveFree: m['additiveFree'] as bool?,
      inventoryNumber: integer(m['inventoryNumber']) ?? 0,
      score: BottleScore.fromMap(m['score']),
      createdAt: date(m['createdAt']),
      updatedAt: date(m['updatedAt']),
    );
  }
}

/// Next inventory number for [type]: one past the highest in use.
int nextInventoryNumber(Iterable<Bottle> existing, AlcoholType type) {
  var highest = 0;
  for (final b in existing) {
    if (b.type == type && b.inventoryNumber > highest) {
      highest = b.inventoryNumber;
    }
  }
  return highest + 1;
}

/// An existing entry for the same product, if any (section 6.2).
Bottle? findDuplicate(Iterable<Bottle> existing, Bottle candidate) {
  for (final b in existing) {
    if (b.id != candidate.id && b.isSameProductAs(candidate)) return b;
  }
  return null;
}
