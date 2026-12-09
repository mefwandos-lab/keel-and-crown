import 'label_reader.dart';
import 'age_gate.dart';
import 'auth_service.dart';
import 'bottle_repository.dart';
import 'community_scores.dart';
import '../models/bottle.dart';
import 'photo_storage.dart';

class AppServices {
  const AppServices({
    required this.auth,
    required this.bottles,
    required this.photos,
    required this.ageGate,
    required this.community,
    this.labels = const NoLabelReader(),
    this.isDemo = false,
  });

  final AuthService auth;
  final BottleRepository bottles;
  final PhotoStorage photos;
  final AgeGateStore ageGate;
  final CommunityScores community;

  /// Reads bottle info off a label photo.
  final LabelReader labels;

  /// Demo mode keeps everything in memory, for previews before Firebase
  /// is set up.
  final bool isDemo;

  /// Saves a bottle and keeps its community rating in step.
  Future<void> saveBottle(String uid, Bottle bottle, {Bottle? before}) async {
    await bottles.save(uid, bottle);
    final shares = (await bottles.profile(uid))['shareScores'] != false;
    if (shares) {
      await community.publish(uid, bottle, previousKey: before?.productKey);
    } else if (before != null && before.productKey != bottle.productKey) {
      await community.remove(uid, before.productKey);
    }
  }

  Future<void> deleteBottle(String uid, Bottle bottle) async {
    if (bottle.photoPath != null) await photos.delete(bottle.photoPath!);
    await bottles.delete(uid, bottle.id);
    // Another entry for the same product may still carry a score.
    final rest = await bottles.watch(uid).first;
    final twin = rest
        .where((b) => b.productKey == bottle.productKey && b.myScore != null)
        .firstOrNull;
    if (twin != null) {
      await community.publish(uid, twin);
    } else {
      await community.remove(uid, bottle.productKey);
    }
  }

  /// Turns community sharing on or off, publishing or withdrawing every
  /// rating.
  Future<void> setShareScores(String uid, bool share) async {
    await bottles.updateProfile(uid, {'shareScores': share});
    for (final b in await bottles.watch(uid).first) {
      share
          ? await community.publish(uid, b)
          : await community.remove(uid, b.productKey);
    }
  }

  /// Account deletion (App Store guideline 5.1.1(v)): photos, bottles and
  /// profile first, then the sign-in itself.
  Future<void> deleteAccount(String password) async {
    final user = auth.currentUser;
    if (user == null) return;
    await auth.reauthenticate(password);
    final all = await bottles.watch(user.uid).first;
    for (final b in all) {
      await community.remove(user.uid, b.productKey);
    }
    await photos.deleteAllForUser(user.uid);
    await bottles.deleteAllUserData(user.uid);
    await auth.deleteUser();
  }
}
