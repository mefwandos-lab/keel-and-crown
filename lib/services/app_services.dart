import 'age_gate.dart';
import 'auth_service.dart';
import 'bottle_repository.dart';
import 'photo_storage.dart';

class AppServices {
  const AppServices({
    required this.auth,
    required this.bottles,
    required this.photos,
    required this.ageGate,
    this.isDemo = false,
  });

  final AuthService auth;
  final BottleRepository bottles;
  final PhotoStorage photos;
  final AgeGateStore ageGate;

  /// Demo mode keeps everything in memory, for previews before Firebase
  /// is set up.
  final bool isDemo;

  /// Account deletion (App Store guideline 5.1.1(v)): photos, bottles and
  /// profile first, then the sign-in itself.
  Future<void> deleteAccount(String password) async {
    final user = auth.currentUser;
    if (user == null) return;
    await auth.reauthenticate(password);
    await photos.deleteAllForUser(user.uid);
    await bottles.deleteAllUserData(user.uid);
    await auth.deleteUser();
  }
}
