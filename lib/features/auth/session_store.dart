import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../core/api/models.dart';

abstract class SessionStore {
  Future<Session?> read();
  Future<void> write(Session session);
  Future<void> clear();
}

/// Tokens live in the platform keystore (Keychain / EncryptedSharedPreferences),
/// never in shared preferences: a rooted phone or a backup must not hand them
/// over.
class SecureSessionStore implements SessionStore {
  SecureSessionStore({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();

  static const _key = 'saha.mobile.session';
  final FlutterSecureStorage _storage;

  @override
  Future<Session?> read() async {
    final raw = await _storage.read(key: _key);
    if (raw == null || raw.isEmpty) return null;
    try {
      return Session.fromStored(
        (jsonDecode(raw) as Map).cast<String, dynamic>(),
      );
    } on Exception {
      await _storage.delete(key: _key);
      return null;
    }
  }

  @override
  Future<void> write(Session session) =>
      _storage.write(key: _key, value: jsonEncode(session.toJson()));

  @override
  Future<void> clear() => _storage.delete(key: _key);
}

/// The last login the worker used, kept apart from the session so it survives
/// sign-out: the login screen arrives filled in (server, e-mail, database and,
/// only if he ticked "Şifremi hatırla", the password) instead of empty.
class LoginProfile {
  const LoginProfile({
    required this.server,
    required this.login,
    this.database = '',
    this.rememberPassword = false,
    this.password,
  });

  /// Normalized base url the sign-in succeeded against.
  final String server;
  final String login;
  final String database;
  final bool rememberPassword;

  /// Only set while [rememberPassword] is true.
  final String? password;
}

abstract class LoginProfileStore {
  Future<LoginProfile?> read();
  Future<void> write(LoginProfile profile);
}

/// Same keystore as the session: a remembered password must not land in plain
/// shared preferences. `signOut` never touches this entry.
class SecureLoginProfileStore implements LoginProfileStore {
  SecureLoginProfileStore({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();

  static const _key = 'saha.mobile.login_profile';
  final FlutterSecureStorage _storage;

  @override
  Future<LoginProfile?> read() async {
    final raw = await _storage.read(key: _key);
    if (raw == null || raw.isEmpty) return null;
    try {
      final json = (jsonDecode(raw) as Map).cast<String, dynamic>();
      return LoginProfile(
        server: json['server'] as String? ?? '',
        login: json['login'] as String? ?? '',
        database: json['database'] as String? ?? '',
        rememberPassword: json['remember_password'] as bool? ?? false,
        password: json['password'] as String?,
      );
    } on Exception {
      await _storage.delete(key: _key);
      return null;
    }
  }

  @override
  Future<void> write(LoginProfile profile) => _storage.write(
    key: _key,
    value: jsonEncode({
      'server': profile.server,
      'login': profile.login,
      'database': profile.database,
      'remember_password': profile.rememberPassword,
      // The password is stored only while the worker opted in; writing the
      // profile again with the tick off drops it.
      if (profile.rememberPassword && profile.password != null)
        'password': profile.password,
    }),
  );
}
