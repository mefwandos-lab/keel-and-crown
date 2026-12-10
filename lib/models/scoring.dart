/// Keel & Crown bottle scoring (Duane's system, December 2026).
///
/// Nine whole-number criteria sum to 100. Each judge scores a bottle
/// separately; the bottle's score is the average of every judge's latest
/// entry. Point structure, tiers and anchors are fixed by Duane. The
/// tiebreak order is PROVISIONAL and lives only in [tiebreakOrder].
library;

import 'alcohol_type.dart';

class Anchor {
  const Anchor(this.value, this.label, this.low, this.high, this.meaning);

  /// The anchor point, and the band of whole scores that belong to it.
  final int value;
  final String label;
  final int low;
  final int high;
  final String meaning;

  bool contains(int score) => score >= low && score <= high;
}

enum Criterion {
  look('Look', 5, 'Liquid and package', [
    Anchor(
      0,
      'Off-putting',
      0,
      0,
      'Misleading or damaged packaging, or a liquid that looks wrong.',
    ),
    Anchor(
      1,
      'Cheap',
      1,
      1,
      'Flimsy or cluttered. Confusing label, or dull or cloudy liquid.',
    ),
    Anchor(
      3,
      'Generic',
      2,
      3,
      'Fine but forgettable. Looks like a hundred other bottles.',
    ),
    Anchor(
      4,
      'Attractive',
      4,
      4,
      'Well made and appealing. Nothing you would change.',
    ),
    Anchor(
      5,
      'Distinctive',
      5,
      5,
      'Premium, honest to the brand, stands out on the shelf.',
    ),
  ]),
  nose('Nose', 15, 'Liquid', [
    Anchor(0, 'Faulty', 0, 1, 'The smell alone makes you set the glass down.'),
    Anchor(
      4,
      'Weak',
      2,
      5,
      'Mostly alcohol, or a clear flaw: glue, sulfur, artificial sweetness.',
    ),
    Anchor(
      8,
      'Muted',
      6,
      9,
      'Faint or generic. A soft pleasant note under the alcohol.',
    ),
    Anchor(
      11,
      'Good',
      10,
      12,
      'Clean, recognizable aromas, true to style. Nothing off.',
    ),
    Anchor(
      15,
      'Benchmark',
      13,
      15,
      'Intense and clear, layers shift in the glass. Rare.',
    ),
  ]),
  palate('Palate', 20, 'Flavor only. Texture goes in Mouthfeel', [
    Anchor(0, 'Faulty', 0, 2, 'Unpleasant. You do not want a second sip.'),
    Anchor(
      5,
      'Weak',
      3,
      7,
      'Little flavor beyond alcohol, or a clear flaw (bitter, artificial).',
    ),
    Anchor(
      10,
      'Acceptable',
      8,
      12,
      'Flavors present but thin or generic. One distraction pulls it down.',
    ),
    Anchor(
      15,
      'Good',
      13,
      17,
      'Clean, recognizable flavors, true to style, nothing off-putting.',
    ),
    Anchor(
      20,
      'Benchmark',
      18,
      20,
      'Intense, clear, distinct. Nose promise delivered, and more. Rare.',
    ),
  ]),
  mouthfeel('Mouthfeel', 5, 'Texture, weight, heat', [
    Anchor(
      0,
      'Painful or flat',
      0,
      0,
      'Burns the whole sip, or has no body at all.',
    ),
    Anchor(
      1,
      'Unpleasant',
      1,
      1,
      'Watery, harsh, or burning enough to distract.',
    ),
    Anchor(
      3,
      'Acceptable',
      2,
      3,
      'Neither a plus nor a minus. A bit thin or hot for what it is.',
    ),
    Anchor(4, 'Pleasant', 4, 4, 'Good weight and smooth, fits the style.'),
    Anchor(
      5,
      'A highlight',
      5,
      5,
      'Texture makes the drink better. Heat under control.',
    ),
  ]),
  finish('Finish', 15, 'Length and quality', [
    Anchor(
      0,
      'Unpleasant',
      0,
      1,
      'Something lingers that you want to get rid of.',
    ),
    Anchor(
      4,
      'Weak',
      2,
      5,
      'Gone almost at once, or a harsh, bitter, or sour aftertaste.',
    ),
    Anchor(
      8,
      'Short',
      6,
      9,
      'Fades in about 10 seconds, or to nothing but warmth.',
    ),
    Anchor(
      11,
      'Good',
      10,
      12,
      'Lingers pleasantly, fades clean, and matches the palate.',
    ),
    Anchor(
      15,
      'Long and evolving',
      13,
      15,
      'Carries a minute or more, keeps changing. You want the next sip.',
    ),
  ]),
  balance('Balance and Integration', 15, 'Proportion of parts, not intensity', [
    Anchor(0, 'Clashing', 0, 1, 'The parts fight each other. Hard to drink.'),
    Anchor(
      4,
      'Disjointed',
      2,
      5,
      'Parts sit side by side, like a flavoring added to a base.',
    ),
    Anchor(
      8,
      'Uneven',
      6,
      9,
      'One element dominates (oak, sweetness, heat, peat).',
    ),
    Anchor(
      11,
      'Well put together',
      10,
      12,
      'Parts work together. One element may be a little forward.',
    ),
    Anchor(
      15,
      'Seamless',
      13,
      15,
      'Every part supports the others. One finished idea.',
    ),
  ]),
  complexity('Complexity and Development', 15, 'Layers and change over time', [
    Anchor(
      0,
      'Nothing there',
      0,
      1,
      'Nothing to find beyond alcohol, or only a flaw.',
    ),
    Anchor(
      4,
      'One note',
      2,
      5,
      'A single flavor, or flavors that are flat and generic.',
    ),
    Anchor(
      8,
      'Simple',
      6,
      9,
      'Two or three pleasant flavors that never change.',
    ),
    Anchor(
      11,
      'Some layers',
      10,
      12,
      'Several distinct flavors, some change nose to finish.',
    ),
    Anchor(
      15,
      'Layered and evolving',
      13,
      15,
      'Many flavors in sequence, still changing. A second pour reveals more.',
    ),
  ]),
  price('Price', 7, 'Part of Value (10)', [
    Anchor(0, 'A rip-off', 0, 0, 'Hard to justify at that price.'),
    Anchor(2, 'Overpriced', 1, 2, 'Costs clearly more than it is worth.'),
    Anchor(
      4,
      'Pricey',
      3,
      4,
      'Good enough, but the same or better costs less.',
    ),
    Anchor(5, 'Fair', 5, 5, 'Quality matches the price. A sensible buy.'),
    Anchor(
      7,
      'A steal',
      6,
      7,
      'Drinks well above its price class. You would buy it again.',
    ),
  ]),
  availability('Availability', 3, 'Part of Value (10)', [
    Anchor(0, 'Unobtainable', 0, 0, 'A one off, or no retail source.'),
    Anchor(
      1,
      'Hard to find',
      1,
      1,
      'Allocated, special order, or a limited release.',
    ),
    Anchor(
      2,
      'Findable',
      2,
      2,
      'Some stores or some seasons. Try a couple of places.',
    ),
    Anchor(3, 'Easy', 3, 3, 'Most good liquor stores carry it, year round.'),
  ]);

  const Criterion(this.label, this.max, this.note, this.anchors);
  final String label;
  final int max;
  final String note;
  final List<Anchor> anchors;

  /// Nose through Complexity make up the Liquid Score (max 85).
  bool get isLiquid =>
      index >= Criterion.nose.index && index <= Criterion.complexity.index;
  bool get isValue => this == price || this == availability;

  Anchor anchorFor(int score) =>
      anchors.firstWhere((a) => a.contains(score), orElse: () => anchors.last);

  /// Where a fresh entry starts: the "Good"-level anchor, per the rubric's
  /// note that a clean, typical bottle lands there.
  int get startValue => switch (this) {
    look => 3,
    nose => 11,
    palate => 15,
    mouthfeel => 3,
    finish => 11,
    balance => 11,
    complexity => 11,
    price => 5,
    availability => 2,
  };
}

enum Tier {
  crown('Crown', 90),
  duke('Duke', 80),
  baron('Baron', 70),
  knight('Knight', 60),
  squire('Squire', 50),
  banished('Banished', 0);

  const Tier(this.label, this.minTotal);
  final String label;
  final int minTotal;

  /// From the (averaged) total.
  static Tier of(double total) =>
      Tier.values.firstWhere((t) => total >= t.minTotal);
}

/// PROVISIONAL tiebreak order (Duane's call; Tristan and Jessica have not
/// weighed in). Ties on average Total break on Liquid Score, then these.
const List<Criterion> tiebreakOrder = [
  Criterion.palate,
  Criterion.balance,
  Criterion.finish,
  Criterion.complexity,
  Criterion.mouthfeel,
  Criterion.nose,
];

/// One judge's scores for one bottle at one tasting.
class ScoreEntry {
  const ScoreEntry({
    required this.id,
    required this.judge,
    required this.scores,
    required this.date,
    this.blind = false,
    this.notes = '',
    this.worthDiscussing = '',
    this.byOwner = false,
  });

  /// True when the account holder is the judge (their "My Score"). Other
  /// judges scoring on the same phone form the group.
  final bool byOwner;

  /// Increasing; the highest id per judge is that judge's current entry.
  final int id;
  final String judge;

  /// Whole numbers, one per [Criterion].
  final Map<Criterion, int> scores;
  final DateTime date;

  /// Data flag only; never changes a calculation.
  final bool blind;
  final String notes;

  /// Where the judges split.
  final String worthDiscussing;

  int score(Criterion c) => scores[c] ?? 0;
  int get liquid =>
      Criterion.values.where((c) => c.isLiquid).fold(0, (s, c) => s + score(c));
  int get value => score(Criterion.price) + score(Criterion.availability);
  int get total => Criterion.values.fold(0, (s, c) => s + score(c));
  Tier get tier => Tier.of(total.toDouble());

  /// Same nine numbers (the duplicate-entry slip check).
  bool sameScoresAs(ScoreEntry o) =>
      Criterion.values.every((c) => score(c) == o.score(c));

  /// Problems that block saving: missing or out-of-range scores.
  static List<String> validate(Map<Criterion, int?> scores) => [
    for (final c in Criterion.values)
      if (scores[c] == null)
        '${c.label} is missing.'
      else if (scores[c]! < 0 || scores[c]! > c.max)
        '${c.label} must be 0 to ${c.max}.',
  ];

  Map<String, dynamic> toMap() => {
    'id': id,
    'judge': judge,
    'scores': {for (final c in Criterion.values) c.name: score(c)},
    'date': date.toIso8601String(),
    'blind': blind,
    'notes': notes,
    'worthDiscussing': worthDiscussing,
    'byOwner': byOwner,
    // Derived, stored for reporting; always recomputed on read.
    'liquid': liquid,
    'total': total,
    'tier': tier.name,
  };

  static ScoreEntry? fromMap(Object? raw) {
    if (raw is! Map) return null;
    final s = raw['scores'];
    final scores = <Criterion, int>{};
    if (s is Map) {
      for (final c in Criterion.values) {
        final v = s[c.name];
        if (v is num) scores[c] = v.round().clamp(0, c.max);
      }
    }
    return ScoreEntry(
      id: (raw['id'] as num?)?.toInt() ?? 0,
      judge: '${raw['judge'] ?? ''}',
      scores: scores,
      date: DateTime.tryParse('${raw['date']}') ?? DateTime(2000),
      blind: raw['blind'] == true,
      notes: '${raw['notes'] ?? ''}',
      worthDiscussing: '${raw['worthDiscussing'] ?? ''}',
      byOwner: raw['byOwner'] == true,
    );
  }
}

/// Each judge's newest entry.
List<ScoreEntry> currentEntries(Iterable<ScoreEntry> all) {
  final latest = <String, ScoreEntry>{};
  for (final e in all) {
    final key = e.byOwner ? '\u0000owner' : e.judge.trim().toLowerCase();
    final prev = latest[key];
    if (prev == null || e.id > prev.id) latest[key] = e;
  }
  return latest.values.toList()..sort(
    (a, b) => a.byOwner != b.byOwner
        ? (a.byOwner ? -1 : 1)
        : a.judge.compareTo(b.judge),
  );
}

bool isCurrent(ScoreEntry e, Iterable<ScoreEntry> all) =>
    currentEntries(all).any((c) => c.id == e.id);

/// A bottle's averaged score across judges' current entries.
class ScoreSummary {
  ScoreSummary._(this.current);

  /// Null when the bottle has no entries.
  static ScoreSummary? of(Iterable<ScoreEntry> entries) {
    final cur = currentEntries(entries);
    return cur.isEmpty ? null : ScoreSummary._(cur);
  }

  final List<ScoreEntry> current;

  double _avg(num Function(ScoreEntry) f) =>
      current.fold<double>(0, (s, e) => s + f(e)) / current.length;

  double get total => _avg((e) => e.total);
  double get liquid => _avg((e) => e.liquid);
  double get value => _avg((e) => e.value);
  double average(Criterion c) => _avg((e) => e.score(c));
  Tier get tier => Tier.of(total);
  int get judges => current.length;

  /// "88" or "82.5".
  String get totalLabel => formatScore(total);
}

String formatScore(double v) =>
    v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(1);

/// Higher first: Total, then Liquid, then [tiebreakOrder]. 0 means tied.
int compareSummaries(ScoreSummary a, ScoreSummary b) {
  final keys = <double Function(ScoreSummary)>[
    (s) => s.total,
    (s) => s.liquid,
    for (final c in tiebreakOrder) (s) => s.average(c),
  ];
  for (final k in keys) {
    final d = k(b).compareTo(k(a));
    if (d != 0) return d;
  }
  return 0;
}

class Ranked<T> {
  const Ranked(this.item, this.summary, this.rank);
  final T item;
  final ScoreSummary summary;

  /// 1-based; tied items share a rank.
  final int rank;
  bool get crownJewel => rank == 1;
}

/// Ranks scored items (unscored are left out). Ties share a rank, and
/// share the Crown Jewel if they share number one.
List<Ranked<T>> rank<T>(
  Iterable<T> items,
  ScoreSummary? Function(T) summaryOf,
) {
  final scored = [
    for (final i in items)
      if (summaryOf(i) case final s?) (i, s),
  ]..sort((a, b) => compareSummaries(a.$2, b.$2));
  final out = <Ranked<T>>[];
  for (var i = 0; i < scored.length; i++) {
    final tied = i > 0 && compareSummaries(scored[i - 1].$2, scored[i].$2) == 0;
    out.add(Ranked(scored[i].$1, scored[i].$2, tied ? out[i - 1].rank : i + 1));
  }
  return out;
}

/// Parses Duane's one-line entry format:
/// `New Score, blind/not blind, drink name, judge, Look, Nose, Palate,
/// Mouthfeel, Finish, Balance, Complexity, Price, Availability`.
/// The drink name may itself contain commas. Also accepts a row copied
/// from a spreadsheet (cells separated by tabs), and leaving out the
/// "New Score", blind and judge columns: no judge means the account
/// holder ([ParsedScoreLine.judge] is empty), no blind column means not
/// blind.
class ParsedScoreLine {
  const ParsedScoreLine(this.blind, this.bottleName, this.judge, this.scores);
  final bool blind;
  final String bottleName;

  /// Empty when the line named no judge.
  final String judge;
  final Map<Criterion, int> scores;
}

ParsedScoreLine? parseScoreLine(String line) {
  final sep = line.contains('\t') ? '\t' : ',';
  final parts = line.split(sep).map((p) => p.trim()).toList();
  // Spreadsheet rows often end in empty cells.
  while (parts.isNotEmpty && parts.last.isEmpty) {
    parts.removeLast();
  }
  if (parts.isNotEmpty && parts.first.toLowerCase() == 'new score') {
    parts.removeAt(0);
  }
  if (parts.length < 1 + Criterion.values.length) return null;
  final nums = parts.sublist(parts.length - Criterion.values.length);
  final scores = <Criterion, int>{};
  for (var i = 0; i < nums.length; i++) {
    final v = int.tryParse(nums[i]) ?? double.tryParse(nums[i])?.round();
    if (v == null) return null;
    scores[Criterion.values[i]] = v;
  }
  var middle = parts.sublist(0, parts.length - Criterion.values.length);
  var blind = false;
  final first = middle.isEmpty ? '' : middle.first.toLowerCase();
  if (first == 'blind' || first == 'not blind') {
    blind = first == 'blind';
    middle = middle.sublist(1);
  }
  middle = middle.where((m) => m.isNotEmpty).toList();
  if (middle.isEmpty) return null;
  // Name only, or name then judge.
  if (middle.length == 1) {
    return ParsedScoreLine(blind, middle.first, '', scores);
  }
  return ParsedScoreLine(
    blind,
    middle.sublist(0, middle.length - 1).join(', '),
    middle.last,
    scores,
  );
}

/// Scoring categories so far, and their sub-styles. Tequila and Mezcal
/// are separate categories.
const Map<AlcoholType, List<String>> subStyles = {
  AlcoholType.whiskey: [
    'Bourbon',
    'Rye',
    'Scotch',
    'Irish',
    'Japanese',
    'Canadian',
    'Other',
  ],
  AlcoholType.tequila: [
    'Blanco',
    'Reposado',
    'Añejo',
    'Extra Añejo',
    'Cristalino',
  ],
  AlcoholType.gin: ['London Dry', 'Contemporary', 'Old Tom', 'Navy Strength'],
  AlcoholType.rum: [
    'Jamaican',
    'Demerara',
    'Barbados',
    'Spanish',
    'Agricole',
    'Overproof',
  ],
};
