import 'package:flutter_test/flutter_test.dart';
import 'package:keel_crown/app.dart';
import 'package:keel_crown/services/age_gate.dart';
import 'package:keel_crown/services/app_services.dart';
import 'package:keel_crown/services/auth_service.dart';
import 'package:keel_crown/services/bottle_repository.dart';
import 'package:keel_crown/services/community_scores.dart';
import 'package:keel_crown/services/photo_storage.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<AppServices> makeServices() async {
  SharedPreferences.setMockInitialValues({});
  return AppServices(
    auth: FakeAuthService(),
    bottles: InMemoryBottleRepository(),
    photos: InMemoryPhotoStorage(),
    ageGate: AgeGateStore(await SharedPreferences.getInstance()),
    community: InMemoryCommunityScores(),
    isDemo: true,
  );
}

Future<void> passAgeGate(WidgetTester t, {int year = 1985}) async {
  final fields = find.byType(TextField);
  await t.enterText(fields.at(0), '06');
  await t.enterText(fields.at(1), '15');
  await t.enterText(fields.at(2), '$year');
  await t.tap(find.text('Continue'));
  await t.pumpAndSettle();
}

void main() {
  testWidgets('under-age users are blocked, and it sticks', (t) async {
    final services = await makeServices();
    await t.pumpWidget(KeelCrownApp(services: services));
    await passAgeGate(t, year: DateTime.now().year - 18);
    expect(find.textContaining('must be 21 or older'), findsOneWidget);
    expect(services.ageGate.state, AgeGateState.blocked);
  });

  testWidgets('sign up, add a bottle, score it, delete account', (t) async {
    t.view.physicalSize = const Size(1200, 2400);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);

    final services = await makeServices();
    await t.pumpWidget(KeelCrownApp(services: services));
    await passAgeGate(t);

    // Sign up.
    await t.tap(find.text('New here? Create an account'));
    await t.pump();
    await t.enterText(find.byKey(const Key('email')), 'duane@example.com');
    await t.enterText(find.byKey(const Key('password')), 'correct-horse');
    await t.tap(find.byKey(const Key('submit')));
    await t.pumpAndSettle();
    expect(find.text('Your cellar is empty'), findsOneWidget);

    // Add a bottle manually.
    await t.tap(find.byKey(const Key('addBottle')));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const Key('brand')), 'Four Roses');
    await t.scrollUntilVisible(
      find.byKey(const Key('saveBottle')),
      400,
      scrollable: find.byType(Scrollable).first,
    );
    await t.tap(find.byKey(const Key('saveBottle')));
    await t.pumpAndSettle();
    expect(find.text('TOTAL BOTTLES'), findsOneWidget);

    // Adding the same bottle again offers to bump quantity.
    await t.tap(find.byKey(const Key('addBottle')));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const Key('brand')), 'four roses');
    await t.scrollUntilVisible(
      find.byKey(const Key('saveBottle')),
      400,
      scrollable: find.byType(Scrollable).first,
    );
    await t.tap(find.byKey(const Key('saveBottle')));
    await t.pumpAndSettle();
    expect(find.text('Duplicate bottle found'), findsOneWidget);
    await t.tap(find.text('Add 1 to existing'));
    await t.pumpAndSettle();
    final bottles = await services.bottles
        .watch(services.auth.currentUser!.uid)
        .first;
    expect(bottles, hasLength(1));
    expect(bottles.single.quantity, 2);

    // Open it from Bottles and score it.
    await t.tap(find.text('BOTTLES'));
    await t.pumpAndSettle();
    await t.tap(find.text('FOUR ROSES'));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('scoreIt')));
    await t.pumpAndSettle();
    await t.scrollUntilVisible(
      find.byKey(const Key('saveScore')),
      400,
      scrollable: find.byType(Scrollable).first,
    );
    await t.drag(find.byType(Scrollable).first, const Offset(0, -300));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('saveScore')));
    await t.pumpAndSettle();
    final scored = await services.bottles
        .watch(services.auth.currentUser!.uid)
        .first;
    final mine = scored.single.myScore!;
    // Fresh entries start at the rubric's "Good" anchors.
    expect(mine.total, 72);
    expect(scored.single.scores.single.judge, 'Duane');
    expect(find.byKey(const Key('communityScore')), findsOneWidget);
    await t.pumpAndSettle();
    final community = await services.community.fetch(scored.single.productKey);
    expect(community!.count, 1);
    expect(community.average, 72);

    // A guest judge on the same phone creates a group score.
    await t.tap(find.byKey(const Key('scoreIt')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('addGuest')));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const Key('judge')), 'Tristan');
    await t.scrollUntilVisible(
      find.byKey(const Key('saveScore')),
      400,
      scrollable: find.byType(Scrollable).first,
    );
    await t.drag(find.byType(Scrollable).first, const Offset(0, -300));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('saveScore')));
    await t.pumpAndSettle();
    // Identical to Duane's: the app flags it.
    expect(find.text('Identical to another judge'), findsOneWidget);
    await t.tap(find.text('Save anyway'));
    await t.pumpAndSettle();
    final grouped =
        (await services.bottles.watch(services.auth.currentUser!.uid).first)
            .single;
    expect(grouped.groupScore!.judges, 2);
    // The community still counts this account once.
    expect((await services.community.fetch(grouped.productKey))!.count, 1);

    // Delete account wipes everything.
    await t.pageBack();
    await t.pumpAndSettle();
    final uid = services.auth.currentUser!.uid;
    final key = grouped.productKey;
    await t.tap(find.text('PROFILE'));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('deleteAccount')));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const Key('deletePassword')), 'correct-horse');
    await t.tap(find.byKey(const Key('confirmDelete')));
    await t.pumpAndSettle();
    expect(find.text('Sign in'), findsOneWidget);
    expect(await services.bottles.watch(uid).first, isEmpty);
    expect(await services.community.fetch(key), isNull);
  });

  testWidgets('score a pour from home, and paste a cruise list', (t) async {
    t.view.physicalSize = const Size(1200, 2400);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);

    final services = await makeServices();
    await t.pumpWidget(KeelCrownApp(services: services));
    await passAgeGate(t);
    await t.tap(find.text('New here? Create an account'));
    await t.pump();
    await t.enterText(find.byKey(const Key('email')), 'duane@example.com');
    await t.enterText(find.byKey(const Key('password')), 'correct-horse');
    await t.tap(find.byKey(const Key('submit')));
    await t.pumpAndSettle();
    final uid = services.auth.currentUser!.uid;

    // Score a pour: name, where, then straight to scoring.
    await t.tap(find.text('Score a pour instead'));
    await t.pumpAndSettle();
    expect(find.text('SCORE A POUR'), findsOneWidget);
    await t.enterText(find.byKey(const Key('brand')), 'Weller 12');
    await t.scrollUntilVisible(
      find.byKey(const Key('whereTasted')),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await t.enterText(find.byKey(const Key('whereTasted')), "Mike's house");
    await t.scrollUntilVisible(
      find.byKey(const Key('saveBottle')),
      400,
      scrollable: find.byType(Scrollable).first,
    );
    await t.drag(find.byType(Scrollable).first, const Offset(0, -300));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('saveBottle')));
    await t.pumpAndSettle();
    expect(find.text('SCORE IT'), findsOneWidget);
    await t.scrollUntilVisible(
      find.byKey(const Key('saveScore')),
      400,
      scrollable: find.byType(Scrollable).first,
    );
    await t.drag(find.byType(Scrollable).first, const Offset(0, -300));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('saveScore')));
    await t.pumpAndSettle();

    var all = await services.bottles.watch(uid).first;
    expect(all.single.isPour, isTrue);
    expect(all.single.whereTasted, "Mike's house");
    expect(all.single.myScore!.total, 72);

    // Home: pours don't count as cellar bottles.
    expect(find.text('TOTAL BOTTLES'), findsOneWidget);
    expect(find.text('Recent Pours (1)'), findsOneWidget);

    // Paste a list of scores.
    await t.tap(find.byKey(const Key('importScores')));
    await t.pumpAndSettle();
    await t.enterText(
      find.byKey(const Key('importText')),
      'Lagavulin 16, 4, 14, 18, 4, 14, 13, 14, 4, 3\n'
      'Weller 12, Tristan, 4, 14, 18, 4, 14, 13, 14, 4, 3\n',
    );
    await t.tap(find.byKey(const Key('importRead')));
    await t.pumpAndSettle();
    expect(find.text('SAVE 2 SCORES'), findsOneWidget);
    await t.enterText(find.byKey(const Key('importWhere')), 'Cruise');
    await t.tap(find.byKey(const Key('importSave')));
    await t.pumpAndSettle();

    all = await services.bottles.watch(uid).first;
    expect(all, hasLength(2));
    expect(all.every((b) => b.isPour), isTrue);
    final weller = all.firstWhere((b) => b.brand == 'Weller 12');
    expect(weller.scores, hasLength(2));
    expect(
      all.firstWhere((b) => b.brand == 'Lagavulin 16').whereTasted,
      'Cruise',
    );

    // Bottles tab: pours under their own filter.
    await t.tap(find.text('BOTTLES'));
    await t.pumpAndSettle();
    expect(find.text('Pours (2)'), findsOneWidget);
  });
}
