import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:uuid/uuid.dart';

import '../models/bottle.dart';

/// Bottles live at users/{uid}/bottles/{bottleId}; only the owner can read
/// or write them (see firestore.rules).
abstract class BottleRepository {
  String newId();
  Stream<List<Bottle>> watch(String uid);
  Future<void> save(String uid, Bottle bottle);
  Future<void> delete(String uid, String bottleId);

  /// Removes every bottle and the profile document (account deletion).
  Future<void> deleteAllUserData(String uid);

  /// Profile fields such as age confirmation and data-sharing opt-in.
  Future<Map<String, dynamic>> profile(String uid);
  Future<void> updateProfile(String uid, Map<String, dynamic> fields);
}

class FirestoreBottleRepository implements BottleRepository {
  FirestoreBottleRepository([FirebaseFirestore? db])
    : _db = db ?? FirebaseFirestore.instance;
  final FirebaseFirestore _db;

  DocumentReference<Map<String, dynamic>> _user(String uid) =>
      _db.collection('users').doc(uid);
  CollectionReference<Map<String, dynamic>> _bottles(String uid) =>
      _user(uid).collection('bottles');

  @override
  String newId() => _db.collection('_').doc().id;

  @override
  Stream<List<Bottle>> watch(String uid) => _bottles(uid)
      .snapshots()
      .map((s) => s.docs.map((d) => Bottle.fromMap(d.id, d.data())).toList());

  @override
  Future<void> save(String uid, Bottle bottle) =>
      _bottles(uid).doc(bottle.id).set(bottle.toMap());

  @override
  Future<void> delete(String uid, String bottleId) =>
      _bottles(uid).doc(bottleId).delete();

  @override
  Future<void> deleteAllUserData(String uid) async {
    final docs = await _bottles(uid).get();
    // Firestore batches hold at most 500 writes.
    for (var i = 0; i < docs.docs.length; i += 400) {
      final batch = _db.batch();
      for (final d in docs.docs.skip(i).take(400)) {
        batch.delete(d.reference);
      }
      await batch.commit();
    }
    await _user(uid).delete();
  }

  @override
  Future<Map<String, dynamic>> profile(String uid) async =>
      (await _user(uid).get()).data() ?? {};

  @override
  Future<void> updateProfile(String uid, Map<String, dynamic> fields) =>
      _user(uid).set(fields, SetOptions(merge: true));
}

/// In-memory store for demo mode and tests.
class InMemoryBottleRepository implements BottleRepository {
  InMemoryBottleRepository({this.seed = const []});

  /// Bottles every new user starts with (demo mode).
  final List<Bottle> seed;

  final Map<String, Map<String, Bottle>> _data = {};
  final Map<String, Map<String, dynamic>> _profiles = {};
  final _changes = StreamController<String>.broadcast();

  List<Bottle> _list(String uid) =>
      (_data[uid] ??= {for (final b in seed) b.id: b}).values.toList();

  @override
  String newId() => const Uuid().v4();

  @override
  Stream<List<Bottle>> watch(String uid) async* {
    yield _list(uid);
    yield* _changes.stream.where((u) => u == uid).map(_list);
  }

  @override
  Future<void> save(String uid, Bottle bottle) async {
    (_data[uid] ??= {})[bottle.id] = bottle;
    _changes.add(uid);
  }

  @override
  Future<void> delete(String uid, String bottleId) async {
    _data[uid]?.remove(bottleId);
    _changes.add(uid);
  }

  @override
  Future<void> deleteAllUserData(String uid) async {
    _data.remove(uid);
    _profiles.remove(uid);
    _changes.add(uid);
  }

  @override
  Future<Map<String, dynamic>> profile(String uid) async =>
      Map.of(_profiles[uid] ?? {});

  @override
  Future<void> updateProfile(String uid, Map<String, dynamic> fields) async =>
      (_profiles[uid] ??= {}).addAll(fields);
}
