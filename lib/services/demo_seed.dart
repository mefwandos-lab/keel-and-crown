import '../models/alcohol_type.dart';
import '../models/bottle.dart';
import '../models/scoring.dart';
import 'community_scores.dart';

ScoreEntry _entry(
  int id,
  String judge,
  List<int> s, {
  bool byOwner = false,
  int daysAgo = 10,
}) => ScoreEntry(
  id: id,
  judge: judge,
  byOwner: byOwner,
  date: DateTime.now().subtract(Duration(days: daysAgo)),
  scores: {
    for (var i = 0; i < Criterion.values.length; i++) Criterion.values[i]: s[i],
  },
);

/// Sample bottles for demo mode, so a preview shows a real-looking cellar.
/// The scores are the worked examples from the scoring reference.
List<Bottle> demoBottles() {
  final now = DateTime.now();
  return [
    Bottle(
      id: 'demo-1',
      brand: 'Aberlour',
      ageStatement: '18 Year Double Cask',
      type: AlcoholType.whiskey,
      subStyle: 'Scotch',
      production: const {'Region': 'Speyside', 'Peated': 'No'},
      volumeMl: 700,
      abv: 43,
      retailPrice: 129.99,
      fillStatus: FillStatus.opened,
      fillPercent: 60,
      nose: 'Sherry, dried fruit, toffee, baking spice.',
      tastingTags: const ['Dried fruit', 'Toffee', 'Baking spice'],
      inventoryNumber: 1,
      scores: [
        _entry(1, 'Duane', [4, 14, 18, 4, 14, 13, 14, 4, 3], byOwner: true),
        _entry(2, 'Tristan', [5, 13, 18, 4, 13, 14, 14, 4, 3]),
      ],
      createdAt: now.subtract(const Duration(days: 1)),
    ),
    Bottle(
      id: 'demo-2',
      brand: 'Glenfiddich',
      ageStatement: '12 Year',
      type: AlcoholType.whiskey,
      subStyle: 'Scotch',
      volumeMl: 750,
      abv: 40,
      retailPrice: 49.99,
      quantity: 2,
      inventoryNumber: 2,
      scores: [
        _entry(1, 'Duane', [4, 12, 16, 4, 12, 12, 12, 6, 3], byOwner: true),
      ],
      createdAt: now.subtract(const Duration(days: 3)),
    ),
    Bottle(
      id: 'demo-3',
      brand: 'Woodford Reserve',
      ageStatement: 'Double Oaked',
      type: AlcoholType.whiskey,
      subStyle: 'Bourbon',
      volumeMl: 750,
      abv: 45.2,
      retailPrice: 59.99,
      fillStatus: FillStatus.opened,
      fillPercent: 50,
      nose: 'Rich caramel, toasted oak, vanilla bean.',
      palate: 'Dark chocolate, dried fruit, baking spice, brown sugar.',
      finish: 'Long, warm, smooth.',
      tastingTags: const ['Caramel', 'Toasted oak', 'Vanilla'],
      inventoryNumber: 3,
      createdAt: now.subtract(const Duration(days: 2)),
    ),
    Bottle(
      id: 'demo-4',
      brand: 'Fortaleza',
      ageStatement: 'Blanco',
      type: AlcoholType.tequila,
      subStyle: 'Blanco',
      volumeMl: 750,
      abv: 40,
      retailPrice: 49.99,
      production: const {'Additive-free': 'Yes'},
      inventoryNumber: 1,
      createdAt: now.subtract(const Duration(days: 5)),
    ),
  ];
}

/// Pretend other members have scored some of the demo bottles, so the
/// Community Score shows something in a preview.
Future<void> seedDemoCommunity(CommunityScores community) async {
  final bottles = {for (final b in demoBottles()) b.id: b};
  final others = {
    'member-a': {
      'demo-1': [4, 13, 17, 4, 13, 13, 13, 4, 3],
      'demo-2': [3, 11, 15, 3, 11, 11, 11, 6, 3],
      'demo-3': [4, 12, 16, 4, 12, 11, 12, 5, 3],
    },
    'member-b': {
      'demo-1': [5, 14, 18, 5, 14, 14, 14, 3, 2],
      'demo-3': [4, 11, 14, 4, 11, 10, 11, 5, 3],
    },
  };
  for (final m in others.entries) {
    for (final e in m.value.entries) {
      final b = bottles[e.key]!;
      await community.publish(
        m.key,
        b.copyWith(scores: [_entry(1, m.key, e.value, byOwner: true)]),
      );
    }
  }
}
