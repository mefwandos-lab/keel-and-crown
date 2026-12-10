import 'package:flutter_test/flutter_test.dart';
import 'package:keel_crown/models/alcohol_type.dart';
import 'package:keel_crown/models/bottle.dart';
import 'package:keel_crown/models/scoring.dart';
import 'package:keel_crown/screens/inventory_screen.dart';
import 'package:keel_crown/services/age_gate.dart';
import 'package:keel_crown/services/community_scores.dart';

Bottle b(
  String id,
  String brand, {
  AlcoholType type = AlcoholType.whiskey,
  String age = '',
  int? vol = 750,
  int inv = 0,
  double? score,
}) => Bottle(
  id: id,
  brand: brand,
  type: type,
  ageStatement: age,
  volumeMl: vol,
  inventoryNumber: inv,
  scores: score == null
      ? const []
      : [entry(1, 'Me', allAt(score.round()), byOwner: true)],
);

/// Nine scores that sum to [total] without exceeding any maximum.
List<int> allAt(int total) {
  final out = <int>[];
  var left = total;
  for (final c in Criterion.values) {
    final v = left.clamp(0, c.max);
    out.add(v);
    left -= v;
  }
  return out;
}

ScoreEntry entry(
  int id,
  String judge,
  List<int> s, {
  bool byOwner = false,
  bool blind = false,
}) => ScoreEntry(
  id: id,
  judge: judge,
  byOwner: byOwner,
  blind: blind,
  date: DateTime(2026, 11, 18),
  scores: {
    for (var i = 0; i < Criterion.values.length; i++) Criterion.values[i]: s[i],
  },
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
    test('tequila and mezcal carry the additive-free flag', () {
      expect(
        productionTerms[AlcoholType.tequila]!.keys,
        contains('Additive-free'),
      );
      expect(
        productionTerms[AlcoholType.mezcal]!.keys,
        contains('Additive-free'),
      );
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
        subStyle: 'Bourbon',
        pricePaid: () => 54.5,
        whereBought: 'Total Wine',
        scores: [
          entry(1, 'Duane', [4, 14, 18, 4, 14, 13, 14, 4, 3], byOwner: true),
          entry(2, 'Tristan', [5, 13, 18, 4, 13, 14, 14, 4, 3], blind: true),
        ],
      );
      final copy = Bottle.fromMap('1', original.toMap());
      expect(copy.toMap(), original.toMap());
    });

    test('duplicate match ignores case and spacing, not volume', () {
      final existing = [b('1', 'Four Roses', age: 'Single Barrel')];
      expect(
        findDuplicate(existing, b('2', ' four  roses ', age: 'single barrel')),
        isNotNull,
      );
      expect(
        findDuplicate(
          existing,
          b('2', 'Four Roses', age: 'Single Barrel', vol: 375),
        ),
        isNull,
      );
      expect(
        findDuplicate(existing, b('1', 'Four Roses', age: 'Single Barrel')),
        isNull,
        reason: 'a bottle is not its own duplicate',
      );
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
    final duane = entry(1, 'Duane', [4, 14, 18, 4, 14, 13, 14, 4, 3]);
    final tristan = entry(2, 'Tristan', [5, 13, 18, 4, 13, 14, 14, 4, 3]);

    test('worked example: Aberlour 18 is 88, Liquid 77, Duke', () {
      expect(duane.total, 88);
      expect(duane.liquid, 77);
      expect(duane.value, 7);
      expect(duane.tier, Tier.duke);
      final s = ScoreSummary.of([duane, tristan])!;
      expect(s.total, 88);
      expect(s.judges, 2);
      expect(s.tier, Tier.duke);
    });

    test('maximums sum to 100, liquid to 85', () {
      expect(Criterion.values.fold<int>(0, (s, c) => s + c.max), 100);
      expect(
        Criterion.values
            .where((c) => c.isLiquid)
            .fold<int>(0, (s, c) => s + c.max),
        85,
      );
    });

    test('tier boundaries', () {
      expect(Tier.of(90), Tier.crown);
      expect(Tier.of(89.9), Tier.duke);
      expect(Tier.of(80), Tier.duke);
      expect(Tier.of(70), Tier.baron);
      expect(Tier.of(60), Tier.knight);
      expect(Tier.of(50), Tier.squire);
      expect(Tier.of(49.5), Tier.banished);
    });

    test('every whole score has exactly one anchor', () {
      for (final c in Criterion.values) {
        for (var v = 0; v <= c.max; v++) {
          expect(
            c.anchors.where((a) => a.contains(v)),
            hasLength(1),
            reason: '${c.name} $v',
          );
        }
      }
      expect(Criterion.nose.anchorFor(12).label, 'Good');
      expect(Criterion.palate.anchorFor(18).label, 'Benchmark');
      expect(Criterion.price.anchorFor(4).label, 'Pricey');
    });

    test('validation rejects out-of-range and missing scores', () {
      expect(ScoreEntry.validate(duane.scores), isEmpty);
      expect(ScoreEntry.validate({...duane.scores, Criterion.look: 6}), [
        'Look must be 0 to 5.',
      ]);
      expect(ScoreEntry.validate({Criterion.look: 3}), hasLength(8));
    });

    test('only each judge\'s latest entry counts', () {
      final newer = entry(3, 'duane', [3, 10, 15, 3, 10, 10, 10, 5, 2]);
      final cur = currentEntries([duane, tristan, newer]);
      expect(cur.map((e) => e.id), containsAll([2, 3]));
      expect(cur, hasLength(2));
      expect(isCurrent(duane, [duane, tristan, newer]), isFalse);
    });

    test('my score vs group score', () {
      final bottle = Bottle(
        id: 'x',
        brand: 'A',
        type: AlcoholType.whiskey,
        scores: [
          entry(1, 'Duane', allAt(80), byOwner: true),
          entry(2, 'Tristan', allAt(90)),
        ],
      );
      expect(bottle.myScore!.total, 80);
      expect(bottle.groupScore!.total, 85);
      expect(bottle.headlineScore!.total, 85);
      final solo = bottle.copyWith(scores: [bottle.scores.first]);
      expect(solo.groupScore, isNull);
      expect(solo.headlineScore!.total, 80);
      // A guest named like the owner is still a separate judge.
      final clash = bottle.copyWith(
        scores: [bottle.scores.first, entry(3, 'Duane', allAt(70))],
      );
      expect(clash.groupScore!.judges, 2);
    });

    test('ranking: ties break on Liquid, then shared rank and Crown Jewel', () {
      // Deanston and Macallan both 72.5; Deanston ranks higher on Liquid.
      ScoreSummary s(List<int> a, List<int> b) =>
          ScoreSummary.of([entry(1, 'A', a), entry(2, 'B', b)])!;
      final items = {
        'macallan': s(
          [4, 10, 12, 4, 11, 11, 11, 7, 3],
          [4, 10, 12, 4, 11, 11, 11, 6, 3],
        ),
        'deanston': s(
          [2, 12, 13, 4, 12, 11, 11, 5, 3],
          [2, 12, 13, 4, 12, 11, 11, 4, 3],
        ),
        'top1': s(allAt(90), allAt(90)),
        'top2': s(allAt(90), allAt(90)),
      };
      expect(items['macallan']!.total, 72.5);
      expect(items['deanston']!.total, 72.5);
      final r = rank(items.keys, (k) => items[k]);
      expect(r.map((x) => x.item), ['top1', 'top2', 'deanston', 'macallan']);
      expect(r.map((x) => x.rank), [1, 1, 3, 4]);
      expect(r.where((x) => x.crownJewel).map((x) => x.item), ['top1', 'top2']);
    });

    test('parses the one-line entry format', () {
      final p = parseScoreLine(
        'New Score, not blind, Aberlour 18 Year '
        'Double Cask, Duane, 4, 14, 18, 4, 14, 13, 14, 4, 3',
      )!;
      expect(p.blind, isFalse);
      expect(p.bottleName, 'Aberlour 18 Year Double Cask');
      expect(p.judge, 'Duane');
      expect(p.scores[Criterion.palate], 18);
      final q = parseScoreLine(
        'blind, Smith, Jones & Co, Tristan, 1,2,3,4,5,6,7,1,2',
      )!;
      expect(q.blind, isTrue);
      expect(q.bottleName, 'Smith, Jones & Co');
      expect(parseScoreLine('New Score, Aberlour, Duane, 4, 14'), isNull);
    });

    test('identical entries are detectable', () {
      expect(
        duane.sameScoresAs(
          entry(9, 'Tristan', [4, 14, 18, 4, 14, 13, 14, 4, 3]),
        ),
        isTrue,
      );
      expect(duane.sameScoresAs(tristan), isFalse);
    });

    test('entries round-trip and derived values are recomputed', () {
      final map = duane.toMap()..['total'] = 12;
      final back = ScoreEntry.fromMap(map)!;
      expect(back.total, 88);
      expect(back.toMap()['scores'], duane.toMap()['scores']);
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
      expect(filterBottles(all, sort: BottleSort.name).map((e) => e.id), [
        '2',
        '3',
        '1',
      ]);
      expect(filterBottles(all, sort: BottleSort.score).map((e) => e.id), [
        '3',
        '1',
        '2',
      ]);
    });
  });

  group('community', () {
    test('product key ignores case, spacing and volume', () {
      final a = b('1', 'Four Roses', age: 'Single Barrel');
      final c = b('2', ' four  ROSES', age: 'single barrel', vol: 375);
      expect(a.productKey, c.productKey);
      expect(a.productKey, isNot(b('3', 'Four Roses').productKey));
      expect(a.productKey, matches(RegExp(r'^[a-z0-9_-]+$')));
    });

    test('one voice per account, averaged', () async {
      final cs = InMemoryCommunityScores();
      final mine = b('1', 'Aberlour', age: '18', score: 88);
      final theirs = b('9', 'aberlour', age: '18', score: 78);
      await cs.publish('u1', mine);
      await cs.publish('u1', mine);
      await cs.publish('u2', theirs);
      final c = (await cs.fetch(mine.productKey))!;
      expect(c.count, 2);
      expect(c.average, 83);
      // Removing my score withdraws my rating.
      await cs.publish('u1', mine.copyWith(scores: const []));
      expect((await cs.fetch(mine.productKey))!.count, 1);
      // Renaming moves the rating.
      final renamed = theirs.copyWith(brand: 'Aberlour A\'bunadh');
      await cs.publish('u2', renamed, previousKey: theirs.productKey);
      expect(await cs.fetch(theirs.productKey), isNull);
      expect((await cs.fetch(renamed.productKey))!.count, 1);
    });
  });
}
