import 'package:flutter_test/flutter_test.dart';
import 'package:keel_crown/models/alcohol_type.dart';
import 'package:keel_crown/models/bottle.dart';
import 'package:keel_crown/models/scoring.dart';
import 'package:keel_crown/screens/inventory_screen.dart';
import 'package:keel_crown/services/age_gate.dart';

Bottle b(String id, String brand,
        {AlcoholType type = AlcoholType.whiskey,
        String age = '',
        int? vol = 750,
        int inv = 0,
        double? score}) =>
    Bottle(
      id: id,
      brand: brand,
      type: type,
      ageStatement: age,
      volumeMl: vol,
      inventoryNumber: inv,
      score: score == null
          ? null
          : BottleScore(
              systemId: 'x', values: const {}, total: score, scoredAt: DateTime(2026)),
    );

void main() {
  group('roles', () {
    test('role is derived from type', () {
      expect(AlcoholType.gin.role, Role.baseSpirit);
      expect(AlcoholType.sweetVermouth.role, Role.modifierWine);
      expect(AlcoholType.bitters.role, Role.bitters);
      expect(Role.baseSpirit.usesTastingNotes, isTrue);
      expect(Role.liqueur.usesTastingNotes, isFalse);
    });
    test('only tequila and mezcal have the additive-free flag', () {
      expect(AlcoholType.values.where((t) => t.hasAdditiveFreeFlag),
          [AlcoholType.tequila, AlcoholType.mezcal]);
    });
  });

  group('bottle', () {
    test('proof is ABV x 2', () {
      expect(b('1', 'X').copyWith(abv: () => 45.2).proof, closeTo(90.4, 1e-9));
      expect(b('1', 'X').proof, isNull);
    });

    test('round-trips through a map', () {
      final original = b('1', 'Woodford', age: 'Double Oaked').copyWith(
        abv: () => 45.2,
        tastingTags: ['Caramel', 'wet stone'],
        production: {'Mash bill': '72/18/10'},
        fillStatus: FillStatus.opened,
        fillPercent: () => 60,
        dateAcquired: () => DateTime(2025, 3, 1),
        score: () => BottleScore.create(
            placeholderScoringSystem, {'nose': 8, 'palate': 9},
            at: DateTime(2026, 1, 1)),
      );
      final copy = Bottle.fromMap('1', original.toMap());
      expect(copy.toMap(), original.toMap());
    });

    test('duplicate match ignores case and spacing, not volume', () {
      final existing = [b('1', 'Four Roses', age: 'Single Barrel')];
      expect(findDuplicate(existing, b('2', ' four  roses ', age: 'single barrel')),
          isNotNull);
      expect(findDuplicate(existing, b('2', 'Four Roses', age: 'Single Barrel', vol: 375)),
          isNull);
      expect(findDuplicate(existing, b('1', 'Four Roses', age: 'Single Barrel')),
          isNull, reason: 'a bottle is not its own duplicate');
    });

    test('inventory numbers are scoped within type', () {
      final all = [
        b('1', 'A', inv: 1),
        b('2', 'B', inv: 4),
        b('3', 'C', type: AlcoholType.gin, inv: 1),
      ];
      expect(nextInventoryNumber(all, AlcoholType.whiskey), 5);
      expect(nextInventoryNumber(all, AlcoholType.gin), 2);
      expect(nextInventoryNumber(all, AlcoholType.rum), 1);
    });
  });

  group('scoring', () {
    const sys = ScoringSystem(id: 't', name: 't', criteria: [
      ScoreCriterion(id: 'a', label: 'A', min: 1, max: 10, weight: 1),
      ScoreCriterion(id: 'b', label: 'B', min: 0, max: 5, weight: 3),
    ]);

    test('all max is maxTotal, all min is 0', () {
      expect(sys.total({'a': 10, 'b': 5}), 100);
      expect(sys.total({'a': 1, 'b': 0}), 0);
    });

    test('weights apply', () {
      // a at max (1.0, weight 1), b at min (0.0, weight 3) => 25
      expect(sys.total({'a': 10, 'b': 0}), 25);
    });

    test('missing criteria are skipped and values clamp', () {
      expect(sys.total({'a': 10}), 100);
      expect(sys.total({'a': 99}), 100);
      expect(sys.total({}), 0);
    });

    test('a score remembers its system', () {
      final s = BottleScore.create(placeholderScoringSystem,
          {for (final c in placeholderScoringSystem.criteria) c.id: 10});
      expect(s.systemId, placeholderScoringSystem.id);
      expect(s.total, 100);
      expect(s.display, '100 / 100');
      expect(BottleScore.fromMap(s.toMap())!.total, 100);
    });
  });

  group('age gate', () {
    final today = DateTime(2026, 12, 4);
    test('21st birthday today passes, tomorrow does not', () {
      expect(isOfAge(DateTime(2005, 12, 4), today), isTrue);
      expect(isOfAge(DateTime(2005, 12, 5), today), isFalse);
      expect(ageOn(DateTime(1980, 1, 1), today), 46);
    });
  });

  group('filter and sort', () {
    final all = [
      b('1', 'Zeta', score: 50),
      b('2', 'Alpha'),
      b('3', 'Campari', type: AlcoholType.liqueur, score: 80),
    ];
    test('search, role filter, sort', () {
      expect(filterBottles(all, query: 'alp').map((e) => e.id), ['2']);
      expect(filterBottles(all, role: Role.liqueur).map((e) => e.id), ['3']);
      expect(filterBottles(all, sort: BottleSort.name).map((e) => e.id),
          ['2', '3', '1']);
      expect(filterBottles(all, sort: BottleSort.score).map((e) => e.id),
          ['3', '1', '2']);
    });
  });
}
