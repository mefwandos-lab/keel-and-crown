import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'firebase_options.dart';
import 'services/age_gate.dart';
import 'services/app_services.dart';
import 'services/label_reader.dart';
import 'services/auth_service.dart';
import 'services/bottle_repository.dart';
import 'services/community_scores.dart';
import 'services/demo_seed.dart';
import 'services/photo_storage.dart';

/// `flutter run --dart-define=KC_DEMO=true` runs fully in memory, no
/// Firebase needed.
const bool kDemoMode = bool.fromEnvironment('KC_DEMO');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  final ageGate = AgeGateStore(prefs);

  final AppServices services;
  if (kDemoMode) {
    services = AppServices(
      auth: FakeAuthService(),
      bottles: InMemoryBottleRepository(seed: demoBottles()),
      photos: InMemoryPhotoStorage(),
      ageGate: ageGate,
      community: await _demoCommunity(),
      isDemo: true,
    );
  } else {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    services = AppServices(
      auth: FirebaseAuthService(),
      bottles: FirestoreBottleRepository(),
      photos: FirebasePhotoStorage(),
      ageGate: ageGate,
      community: FirestoreCommunityScores(),
      labels: GeminiLabelReader(),
    );
  }
  runApp(KeelCrownApp(services: services));
}

Future<CommunityScores> _demoCommunity() async {
  final c = InMemoryCommunityScores();
  await seedDemoCommunity(c);
  return c;
}
