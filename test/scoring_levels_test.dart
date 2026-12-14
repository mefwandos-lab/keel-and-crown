import 'package:flutter_test/flutter_test.dart';
import 'package:keel_crown/models/alcohol_type.dart';
import 'package:keel_crown/models/scoring.dart';
import 'package:keel_crown/models/scoring_levels.dart';

void main() {
  test('the description follows the score', () {
    expect(levelFor(Criterion.nose, 1), ScoreLevel.poor);
    expect(levelFor(Criterion.nose, 4), ScoreLevel.poor);
    expect(levelFor(Criterion.nose, 8), ScoreLevel.fair);
    expect(levelFor(Criterion.nose, 11), ScoreLevel.good);
    expect(levelFor(Criterion.nose, 15), ScoreLevel.excellent);
    final low = levelNote(AlcoholType.whiskey, 'Bourbon', Criterion.nose, 1);
    final high = levelNote(AlcoholType.whiskey, 'Bourbon', Criterion.nose, 15);
    expect(low, contains('Ethanol'));
    expect(high, contains('layered'));
    expect(low, isNot(high));
  });

  test('every spirit has notes for every liquid criterion', () {
    for (final t in AlcoholType.values.where(
      (t) => t.role == Role.baseSpirit,
    )) {
      for (final c in [
        Criterion.nose,
        Criterion.palate,
        Criterion.mouthfeel,
        Criterion.finish,
        Criterion.balance,
        Criterion.complexity,
      ]) {
        for (final v in [0, c.max]) {
          expect(levelNote(t, '', c, v), isNotNull, reason: '$t $c $v');
        }
      }
    }
    expect(levelNote(AlcoholType.whiskey, '', Criterion.price, 7), isNull);
  });

  test('blanco reads differently from aged tequila', () {
    final blanco = levelNote(
      AlcoholType.tequila,
      'Blanco',
      Criterion.balance,
      15,
    )!;
    expect(blanco, contains('No oak'));
    expect(
      levelNote(AlcoholType.tequila, 'Añejo', Criterion.balance, 15),
      isNot(blanco),
    );
  });

  test('tasting words fit the spirit', () {
    final whiskey = tastingWords(AlcoholType.whiskey, 'Scotch', 'Nose');
    expect(whiskey, contains('Peat'));
    expect(whiskey, isNot(contains('Juniper')));
    expect(tastingWords(AlcoholType.gin, '', 'Nose'), contains('Juniper'));
    final blanco = tastingWords(AlcoholType.tequila, 'Blanco', 'Palate');
    expect(blanco, isNot(contains('Smoke')));
    expect(blanco, isNot(contains('Oak')));
    expect(blanco, contains('Cooked agave'));
    expect(
      tastingWords(AlcoholType.tequila, 'Blanco', 'Finish'),
      isNot(contains('Oak')),
    );
    expect(
      tastingWords(AlcoholType.whiskey, 'Bourbon', 'Finish'),
      isNot(contains('Smoke')),
    );
    expect(tastingWords(AlcoholType.mezcal, '', 'Nose'), contains('Smoke'));
  });
}
