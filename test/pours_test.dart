import 'package:flutter_test/flutter_test.dart';
import 'package:keel_crown/models/alcohol_type.dart';
import 'package:keel_crown/models/bottle.dart';
import 'package:keel_crown/models/scoring.dart';
import 'package:keel_crown/screens/import_scores_screen.dart';

void main() {
  test('spreadsheet rows: tabs, no judge, header skipped', () {
    final rows = parseImport(
      'Name\tLook\tNose\tPalate\n'
      'Lagavulin 16\t4\t14\t18\t4\t14\t13\t14\t4\t3\t\t\n'
      'blind\tDiplomatico, Reserva\tTristan\t4\t14\t18\t4\t14\t13\t14\t4\t3\n'
      'junk line 1 2\n',
    );
    expect(rows.length, 3);
    expect(rows[0].ok, isTrue);
    expect(rows[0].brand, 'Lagavulin 16');
    expect(rows[0].parsed!.judge, '');
    expect(rows[1].parsed!.blind, isTrue);
    expect(rows[1].brand, 'Diplomatico, Reserva');
    expect(rows[1].parsed!.judge, 'Tristan');
    expect(rows[2].ok, isFalse);
  });

  test('import makes pours, merges judges, adds to existing bottles', () {
    final owned = Bottle(
      id: 'b1',
      brand: 'Blanton\'s',
      type: AlcoholType.whiskey,
    );
    final rows = parseImport(
      'Lagavulin, 4, 14, 18, 4, 14, 13, 14, 4, 3\n'
      'Lagavulin, Tristan, 3, 13, 17, 4, 14, 13, 14, 4, 3\n'
      'Blanton\'s, Duane, 4, 14, 18, 4, 14, 13, 14, 4, 3\n',
    );
    var n = 0;
    final out = applyImport(
      rows: rows,
      existing: [owned],
      myName: 'Duane',
      where: 'Cruise',
      date: DateTime(2026, 11, 20),
      newId: () => 'new${n++}',
    );
    expect(out.length, 2);
    final lag = out.firstWhere((b) => b.brand == 'Lagavulin');
    expect(lag.isPour, isTrue);
    expect(lag.whereTasted, 'Cruise');
    expect(lag.scores.length, 2);
    expect(lag.myScore, isNotNull);
    expect(lag.groupScore!.judges, 2);
    final bl = out.firstWhere((b) => b.id == 'b1');
    expect(bl.owned, isTrue);
    expect(bl.scores.single.byOwner, isTrue);
  });

  test('pours stay out of inventory numbers and survive a round trip', () {
    final pour = Bottle(
      id: 'p',
      brand: 'X',
      type: AlcoholType.gin,
      owned: false,
      whereTasted: 'Bar',
      inventoryNumber: 9,
    );
    expect(nextInventoryNumber([pour], AlcoholType.gin), 1);
    final back = Bottle.fromMap('p', pour.toMap());
    expect(back.isPour, isTrue);
    expect(back.whereTasted, 'Bar');
    expect(Bottle.fromMap('q', {'brand': 'Y'}).owned, isTrue);
  });

  test('score line still needs nine numbers', () {
    expect(parseScoreLine('Lagavulin, 4, 14'), isNull);
    expect(
      parseScoreLine('Lagavulin 16, 4, 14, 18, 4, 14, 13, 14, 4, 3')!.judge,
      '',
    );
    expect(Criterion.values.length, 9);
  });
}
