import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart' as fb;

class AppUser {
  const AppUser({required this.uid, required this.email});
  final String uid;
  final String email;
}

/// A failure the UI can show as-is.
class AuthFailure implements Exception {
  const AuthFailure(this.message);
  final String message;
  @override
  String toString() => message;
}

abstract class AuthService {
  Stream<AppUser?> get userChanges;
  AppUser? get currentUser;
  Future<void> signIn(String email, String password);
  Future<void> signUp(String email, String password);
  Future<void> sendPasswordReset(String email);
  Future<void> signOut();

  /// Confirms the password, then deletes the sign-in itself. Callers delete
  /// the user's data first.
  Future<void> reauthenticate(String password);
  Future<void> deleteUser();
}

class FirebaseAuthService implements AuthService {
  FirebaseAuthService([fb.FirebaseAuth? auth])
    : _auth = auth ?? fb.FirebaseAuth.instance;
  final fb.FirebaseAuth _auth;

  AppUser? _map(fb.User? u) =>
      u == null ? null : AppUser(uid: u.uid, email: u.email ?? '');

  @override
  Stream<AppUser?> get userChanges => _auth.authStateChanges().map(_map);

  @override
  AppUser? get currentUser => _map(_auth.currentUser);

  Future<T> _guard<T>(Future<T> Function() run) async {
    try {
      return await run();
    } on fb.FirebaseAuthException catch (e) {
      throw AuthFailure(_message(e.code, e.message));
    }
  }

  static String _message(String code, String? fallback) => switch (code) {
    'invalid-email' => 'That email address doesn\'t look right.',
    'user-disabled' => 'This account has been disabled.',
    'user-not-found' ||
    'wrong-password' ||
    'invalid-credential' => 'Email or password is incorrect.',
    'email-already-in-use' => 'An account already exists for that email.',
    'weak-password' => 'Choose a password of at least 8 characters.',
    'too-many-requests' => 'Too many attempts. Try again in a few minutes.',
    'network-request-failed' => 'No connection. Check your network.',
    'requires-recent-login' => 'Please confirm your password again.',
    _ => fallback ?? 'Something went wrong ($code).',
  };

  @override
  Future<void> signIn(String email, String password) => _guard(
    () => _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    ),
  );

  @override
  Future<void> signUp(String email, String password) => _guard(() async {
    final cred = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    await cred.user?.sendEmailVerification();
  });

  @override
  Future<void> sendPasswordReset(String email) =>
      _guard(() => _auth.sendPasswordResetEmail(email: email.trim()));

  @override
  Future<void> signOut() => _auth.signOut();

  @override
  Future<void> reauthenticate(String password) => _guard(() async {
    final user = _auth.currentUser;
    if (user == null || user.email == null) {
      throw const AuthFailure('You are signed out.');
    }
    await user.reauthenticateWithCredential(
      fb.EmailAuthProvider.credential(email: user.email!, password: password),
    );
  });

  @override
  Future<void> deleteUser() => _guard(() async {
    await _auth.currentUser?.delete();
  });
}

/// In-memory auth for demo mode and tests.
class FakeAuthService implements AuthService {
  final _controller = StreamController<AppUser?>.broadcast();
  final Map<String, String> _passwords = {};
  AppUser? _user;

  @override
  Stream<AppUser?> get userChanges async* {
    yield _user;
    yield* _controller.stream;
  }

  @override
  AppUser? get currentUser => _user;

  void _set(AppUser? u) {
    _user = u;
    _controller.add(u);
  }

  @override
  Future<void> signIn(String email, String password) async {
    final e = email.trim().toLowerCase();
    if (_passwords[e] != password) {
      throw const AuthFailure('Email or password is incorrect.');
    }
    _set(AppUser(uid: 'demo-$e', email: e));
  }

  @override
  Future<void> signUp(String email, String password) async {
    final e = email.trim().toLowerCase();
    if (!e.contains('@')) {
      throw const AuthFailure('That email address doesn\'t look right.');
    }
    if (password.length < 8) {
      throw const AuthFailure('Choose a password of at least 8 characters.');
    }
    if (_passwords.containsKey(e)) {
      throw const AuthFailure('An account already exists for that email.');
    }
    _passwords[e] = password;
    _set(AppUser(uid: 'demo-$e', email: e));
  }

  @override
  Future<void> sendPasswordReset(String email) async {}

  @override
  Future<void> signOut() async => _set(null);

  @override
  Future<void> reauthenticate(String password) async {
    if (_user == null || _passwords[_user!.email] != password) {
      throw const AuthFailure('Email or password is incorrect.');
    }
  }

  @override
  Future<void> deleteUser() async {
    if (_user != null) _passwords.remove(_user!.email);
    _set(null);
  }
}
