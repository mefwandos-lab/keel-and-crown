import 'package:flutter_test/flutter_test.dart';
import 'package:keel_crown/models/alcohol_type.dart';
import 'package:keel_crown/services/label_reader.dart';

void main() {
  test('parses a full whiskey label', () {
    final g = LabelGuess.fromJson({
      'brand': 'Lagavulin',
      'type': 'whiskey',
      'subStyle': 'scotch',
      'ageStatement': '16 Year',
      'abv': 43,
      'volumeMl': 750,
      'production': {'region': 'Islay', 'Peated': 'yes', 'Bogus': 'x'},
    });
    expect(g.brand, 'Lagavulin');
    expect(g.type, AlcoholType.whiskey);
    expect(g.subStyle, 'Scotch');
    expect(g.ageStatement, '16 Year');
    expect(g.abv, 43);
    expect(g.volumeMl, 750);
    expect(g.production, {'Region': 'Islay', 'Peated': 'Yes'});
  });

  test('uses proof when abv is missing and drops junk', () {
    final g = LabelGuess.fromJson({
      'brand': ' unknown ',
      'type': 'moonshine',
      'subStyle': 'Bourbon',
      'proof': '100',
      'volumeMl': -1,
    });
    expect(g.brand, isNull);
    expect(g.type, isNull);
    expect(g.subStyle, isNull);
    expect(g.abv, 50);
    expect(g.volumeMl, isNull);
    expect(g.isEmpty, isFalse);
  });

  test('matches type label and sub-style inside a longer phrase', () {
    final g = LabelGuess.fromJson({
      'type': 'Whiskey',
      'subStyle': 'Kentucky Straight Bourbon Whiskey',
    });
    expect(g.type, AlcoholType.whiskey);
    expect(g.subStyle, 'Bourbon');
  });

  test('reads price estimates and drops nonsense', () {
    final g = LabelGuess.fromJson({
      'retailPriceUsd': 69.99,
      'secondaryPriceUsd': '250',
    });
    expect(g.retailPrice, 69.99);
    expect(g.secondaryPrice, 250);
    final bad = LabelGuess.fromJson({'retailPriceUsd': -5});
    expect(bad.retailPrice, isNull);
  });

  test('empty answer is empty', () {
    expect(LabelGuess.fromJson({}).isEmpty, isTrue);
  });
}
