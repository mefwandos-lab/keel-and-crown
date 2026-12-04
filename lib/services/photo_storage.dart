import 'dart:convert';
import 'dart:typed_data';

import 'package:firebase_storage/firebase_storage.dart';

class StoredPhoto {
  const StoredPhoto({required this.url, required this.path});
  final String url;
  final String path;
}

/// Bottle photos live at users/{uid}/bottles/{bottleId}/{file}.jpg and are
/// kept after entry so the user can check the label against the record.
abstract class PhotoStorage {
  Future<StoredPhoto> upload(String uid, String bottleId, Uint8List bytes);
  Future<void> delete(String path);
  Future<void> deleteAllForUser(String uid);
}

class FirebasePhotoStorage implements PhotoStorage {
  FirebasePhotoStorage([FirebaseStorage? storage])
    : _storage = storage ?? FirebaseStorage.instance;
  final FirebaseStorage _storage;

  @override
  Future<StoredPhoto> upload(
    String uid,
    String bottleId,
    Uint8List bytes,
  ) async {
    final path =
        'users/$uid/bottles/$bottleId/${DateTime.now().millisecondsSinceEpoch}.jpg';
    final ref = _storage.ref(path);
    await ref.putData(bytes, SettableMetadata(contentType: 'image/jpeg'));
    return StoredPhoto(url: await ref.getDownloadURL(), path: path);
  }

  @override
  Future<void> delete(String path) async {
    try {
      await _storage.ref(path).delete();
    } on FirebaseException catch (e) {
      if (e.code != 'object-not-found') rethrow;
    }
  }

  @override
  Future<void> deleteAllForUser(String uid) async {
    Future<void> wipe(Reference dir) async {
      final list = await dir.listAll();
      for (final item in list.items) {
        await item.delete();
      }
      for (final sub in list.prefixes) {
        await wipe(sub);
      }
    }

    await wipe(_storage.ref('users/$uid'));
  }
}

/// Keeps photos in memory as data URIs (demo mode and tests).
class InMemoryPhotoStorage implements PhotoStorage {
  final Map<String, String> _files = {};

  @override
  Future<StoredPhoto> upload(
    String uid,
    String bottleId,
    Uint8List bytes,
  ) async {
    final path = 'users/$uid/bottles/$bottleId/${_files.length}.jpg';
    final url = 'data:image/jpeg;base64,${base64Encode(bytes)}';
    _files[path] = url;
    return StoredPhoto(url: url, path: path);
  }

  @override
  Future<void> delete(String path) async => _files.remove(path);

  @override
  Future<void> deleteAllForUser(String uid) async =>
      _files.removeWhere((k, _) => k.startsWith('users/$uid/'));
}
