/// Liquor scoring.
///
/// The scoring system is data, not code: swap [activeScoringSystem] for
/// Duane's own categories, scales and weights without touching any screen.
/// Each saved score records the system id it was made with, so changing the
/// system later never silently reinterprets old scores.
library;

class ScoreCriterion {
  const ScoreCriterion({
    required this.id,
    required this.label,
    this.hint = '',
    this.min = 1,
    this.max = 10,
    this.step = 1,
    this.weight = 1,
  });

  final String id;
  final String label;
  final String hint;
  final double min;
  final double max;
  final double step;

  /// Relative weight in the final score. Weights do not need to sum to 1.
  final double weight;

  int get divisions => ((max - min) / step).round();
}

class ScoringSystem {
  const ScoringSystem({
    required this.id,
    required this.name,
    required this.criteria,
    this.maxTotal = 100,
    this.decimals = 0,
  });

  /// Stored on every score. Bump it whenever criteria, scales or weights
  /// change.
  final String id;
  final String name;
  final List<ScoreCriterion> criteria;

  /// The final score is shown out of this number.
  final double maxTotal;
  final int decimals;

  /// Weighted average of each criterion's position within its own range,
  /// scaled to [maxTotal]. Missing criteria are left out of the average.
  double total(Map<String, double> values) {
    double weighted = 0;
    double weights = 0;
    for (final c in criteria) {
      final v = values[c.id];
      if (v == null) continue;
      final clamped = v.clamp(c.min, c.max);
      weighted += c.weight * (clamped - c.min) / (c.max - c.min);
      weights += c.weight;
    }
    if (weights == 0) return 0;
    return weighted / weights * maxTotal;
  }

  String format(double total) =>
      '${total.toStringAsFixed(decimals)} / ${maxTotal.toStringAsFixed(0)}';
}

/// PLACEHOLDER until Duane supplies his scoring system.
const ScoringSystem placeholderScoringSystem = ScoringSystem(
  id: 'placeholder-v1',
  name: 'Placeholder score',
  criteria: [
    ScoreCriterion(id: 'nose', label: 'Nose', hint: 'Aroma in the glass'),
    ScoreCriterion(id: 'palate', label: 'Palate', hint: 'Flavor and texture'),
    ScoreCriterion(id: 'finish', label: 'Finish', hint: 'Length and feel'),
    ScoreCriterion(
      id: 'balance',
      label: 'Balance',
      hint: 'How well it all fits together',
    ),
    ScoreCriterion(id: 'value', label: 'Value', hint: 'Worth the price?'),
  ],
);

/// The system the app scores with today.
const ScoringSystem activeScoringSystem = placeholderScoringSystem;

/// Known systems, so scores made with an older system still display.
const Map<String, ScoringSystem> scoringSystems = {
  'placeholder-v1': placeholderScoringSystem,
};

class BottleScore {
  const BottleScore({
    required this.systemId,
    required this.values,
    required this.total,
    required this.scoredAt,
  });

  factory BottleScore.create(
    ScoringSystem system,
    Map<String, double> values, {
    DateTime? at,
  }) => BottleScore(
    systemId: system.id,
    values: Map.unmodifiable(values),
    total: system.total(values),
    scoredAt: at ?? DateTime.now(),
  );

  final String systemId;
  final Map<String, double> values;
  final double total;
  final DateTime scoredAt;

  ScoringSystem? get system => scoringSystems[systemId];

  String get display => system?.format(total) ?? total.toStringAsFixed(0);

  Map<String, dynamic> toMap() => {
    'systemId': systemId,
    'values': values,
    'total': total,
    'scoredAt': scoredAt.toIso8601String(),
  };

  static BottleScore? fromMap(Object? raw) {
    if (raw is! Map) return null;
    final values = <String, double>{};
    final rawValues = raw['values'];
    if (rawValues is Map) {
      rawValues.forEach((k, v) {
        if (v is num) values['$k'] = v.toDouble();
      });
    }
    return BottleScore(
      systemId: '${raw['systemId'] ?? ''}',
      values: values,
      total: (raw['total'] as num?)?.toDouble() ?? 0,
      scoredAt: DateTime.tryParse('${raw['scoredAt']}') ?? DateTime.now(),
    );
  }
}
