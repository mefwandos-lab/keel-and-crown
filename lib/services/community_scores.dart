import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/bottle.dart';

class CommunityScore {
  const CommunityScore({required this.average, required this.count});
  final double average;
  final int count;
}

/// Community Score: one voice per account. Each user's own latest score
/// for a product is published to products/{productKey}/ratings/{uid}
/// (no name or email), and the community score is the average of those.
abstract class CommunityScores {
  /// Publishes [bottle]'s My Score, or removes this user's rating when the
  /// bottle has none. [previousKey] removes a rating left under an old
  /// product identity after a rename.
  Future<void> publish(String uid, Bottle bottle, {String? previousKey});
  Future<void> remove(String uid, String productKey);
  Future<CommunityScore?> fetch(String productKey);
}

Map<String, dynamic>? ratingFor(Bottle b) {
  final mine = b.myScore;
  if (mine == null) return null;
  return {
    'total': mine.total,
    'liquid': mine.liquid,
    'type': b.type.name,
    'subStyle': b.subStyle,
    'brand': b.brand,
    'ageStatement': b.ageStatement,
    'updatedAt': DateTime.now().toIso8601String(),
  };
}

class FirestoreCommunityScores implements CommunityScores {
  FirestoreCommunityScores([FirebaseFirestore? db])
    : _db = db ?? FirebaseFirestore.instance;
  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> _ratings(String key) =>
      _db.collection('products').doc(key).collection('ratings');

  @override
  Future<void> publish(String uid, Bottle bottle, {String? previousKey}) async {
    if (previousKey != null && previousKey != bottle.productKey) {
      await remove(uid, previousKey);
    }
    final rating = ratingFor(bottle);
    if (rating == null) return remove(uid, bottle.productKey);
    await _ratings(bottle.productKey).doc(uid).set(rating);
  }

  @override
  Future<void> remove(String uid, String productKey) =>
      _ratings(productKey).doc(uid).delete();

  @override
  Future<CommunityScore?> fetch(String productKey) async {
    // Server-side aggregation: one read, however many ratings exist.
    final snap = await _ratings(productKey)
        .aggregate(count(), average('total'))
        .get();
    final n = snap.count ?? 0;
    final avg = snap.getAverage('total');
    if (n == 0 || avg == null) return null;
    return CommunityScore(average: avg, count: n);
  }
}

/// Shared across demo accounts on one device, and used in tests.
class InMemoryCommunityScores implements CommunityScores {
  final Map<String, Map<String, double>> _ratings = {};

  @override
  Future<void> publish(String uid, Bottle bottle, {String? previousKey}) async {
    if (previousKey != null && previousKey != bottle.productKey) {
      await remove(uid, previousKey);
    }
    final rating = ratingFor(bottle);
    if (rating == null) return remove(uid, bottle.productKey);
    (_ratings[bottle.productKey] ??= {})[uid] = rating['total'] as double;
  }

  @override
  Future<void> remove(String uid, String productKey) async =>
      _ratings[productKey]?.remove(uid);

  @override
  Future<CommunityScore?> fetch(String productKey) async {
    final r = _ratings[productKey];
    if (r == null || r.isEmpty) return null;
    return CommunityScore(
      average: r.values.reduce((a, b) => a + b) / r.length,
      count: r.length,
    );
  }
}
