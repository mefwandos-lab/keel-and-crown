import 'package:flutter_test/flutter_test.dart';
import 'package:keel_crown/app.dart';
import 'package:keel_crown/services/age_gate.dart';
import 'package:keel_crown/services/app_services.dart';
import 'package:keel_crown/services/auth_service.dart';
import 'package:keel_crown/services/bottle_repository.dart';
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

  testWidgets('sign up, add a bottle, score it, delete account',
      (t) async {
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
    await t.scrollUntilVisible(find.byKey(const Key('saveBottle')), 400,
        scrollable: find.byType(Scrollable).first);
    await t.tap(find.byKey(const Key('saveBottle')));
    await t.pumpAndSettle();
    expect(find.text('TOTAL BOTTLES'), findsOneWidget);

    // Adding the same bottle again offers to bump quantity.
    await t.tap(find.byKey(const Key('addBottle')));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const Key('brand')), 'four roses');
    await t.scrollUntilVisible(find.byKey(const Key('saveBottle')), 400,
        scrollable: find.byType(Scrollable).first);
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
    await t.tap(find.byKey(const Key('saveScore')));
    await t.pumpAndSettle();
    final scored = await services.bottles
        .watch(services.auth.currentUser!.uid)
        .first;
    expect(scored.single.score, isNotNull);
    expect(scored.single.score!.systemId, 'placeholder-v1');

    // Delete account wipes everything.
    await t.pageBack();
    await t.pumpAndSettle();
    final uid = services.auth.currentUser!.uid;
    await t.tap(find.text('PROFILE'));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('deleteAccount')));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const Key('deletePassword')), 'correct-horse');
    await t.tap(find.byKey(const Key('confirmDelete')));
    await t.pumpAndSettle();
    expect(find.text('Sign in'), findsOneWidget);
    expect(await services.bottles.watch(uid).first, isEmpty);
  });
}
