import 'dart:convert';

import '../models.dart';
import 'api.dart';
import 'vault.dart';

class SupabaseAuth {
  SupabaseAuth({
    required Future<dynamic> Function(String path, {String method, Json? data, String? bearer}) send,
    required TokenVault vault,
    required Future<Json> Function(String accessToken) profile,
  }) : _send = send,
       _vault = vault,
       _profile = profile;

  static const _root = '/auth/v1';
  static const _signedOut = ApiException('Silakan masuk kembali.', 401);
  static const _stale = ApiException('Permintaan sesi sudah tidak berlaku.', 409);
  static const _invalidSession = ApiException('Respons sesi tidak valid.', 502);
  static const _invalidRecovery = ApiException('Verifikasi ulang kode pemulihan untuk melanjutkan.', 400);

  final Future<dynamic> Function(String path, {String method, Json? data, String? bearer}) _send;
  final TokenVault _vault;
  final Future<Json> Function(String accessToken) _profile;

  _Session? _session;
  bool _remembered = false;
  ({Future<_Session> response, Future<String> access})? _refreshing;
  Future<void> _vaultTail = Future.value();
  int _revision = 0;
  int _loginAttempt = 0;

  // A recovery grant must not authorize ordinary requests or survive a restart.
  ({String email, String code, String access, int expiresAt})? _recovery;
  int _recoveryRevision = 0;
  bool _resetting = false;

  String? get accessToken => _session?.access;

  Future<void> restore() async {
    final revision = _revision;
    await _vaultTail;
    if (revision != _revision || _session != null) return;
    final stored = await _vault.read();
    if (revision != _revision || _session != null || stored == null) return;
    try {
      _session = _Session.parse(jsonDecode(stored));
    } on FormatException {
      // Tokens issued by the former mobile API are not Supabase sessions.
      await clear();
      return;
    }
    _remembered = true;
    await validAccessToken();
  }

  Future<void> remember(bool remember) {
    _remembered = remember;
    return _persist();
  }

  Future<void> clear() {
    _revision++;
    _session = null;
    _remembered = false;
    _refreshing = null;
    _clearRecovery();
    return _persist();
  }

  Future<void> _persist() {
    // Serialize storage writes so a slow rotation cannot outlive a sign-out.
    final write = _vaultTail.then((_) async {
      final session = _remembered ? _session : null;
      if (session == null) {
        await _vault.clear();
      } else {
        await _vault.write(jsonEncode(session.toJson()));
      }
    });
    _vaultTail = write.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return write;
  }

  Future<String> validAccessToken() async {
    final pending = _refreshing;
    if (pending != null) return pending.access;
    final session = _session;
    if (session == null) throw _signedOut;
    if (session.expiresAt > _now + 30) return session.access;
    final revision = _revision;
    final response = _rotate(session);
    final access = _refresh(response, revision).whenComplete(() {
      if (revision == _revision) _refreshing = null;
    });
    _refreshing = (response: response, access: access);
    return access;
  }

  Future<_Session> _rotate(_Session session) async => _readSession(await _send(
    '$_root/token?grant_type=refresh_token',
    method: 'POST',
    data: {'refresh_token': session.refresh},
  ));

  Future<String> _refresh(Future<_Session> response, int revision) async {
    final _Session rotated;
    try {
      rotated = await response;
    } on ApiException catch (error) {
      if (revision != _revision) throw _stale;
      if (_invalidRefresh(error.status)) {
        final clearing = clear();
        final cleared = _revision;
        await clearing;
        throw cleared == _revision ? _signedOut : _stale;
      }
      rethrow;
    }
    if (revision != _revision) throw _stale;
    _session = rotated;
    if (_remembered) await _persist();
    if (revision != _revision) throw _stale;
    return rotated.access;
  }

  Future<dynamic> request(String action, Json data) async {
    switch (action) {
      case 'login':
        return _login('$_root/token?grant_type=password', {
          'email': _email(data),
          'password': _value(data, 'password'),
        });
      case 'register':
        await _send('$_root/signup', method: 'POST', data: {
          'email': _email(data),
          'password': _value(data, 'password'),
          'data': {'full_name': data['full_name'], 'phone': data['phone']},
        });
        return {'success': true, 'verification_required': true};
      case 'send-otp':
        final email = _email(data);
        switch (data['purpose']) {
          case 'register':
            await _send('$_root/resend', method: 'POST', data: {'email': email, 'type': 'signup'});
          case 'forgot_password':
            _clearRecovery();
            await _send('$_root/recover', method: 'POST', data: {'email': email});
          default:
            throw const ApiException('Tujuan kode tidak sesuai.', 400);
        }
        return {'success': true};
      case 'login-otp':
        _expectPurpose(data, 'register');
        return _login('$_root/verify', {'email': _email(data), 'token': _code(data), 'type': 'signup'});
      case 'verify-otp':
        _expectPurpose(data, 'forgot_password');
        await _verifyRecovery(_email(data), _code(data));
        return {'success': true};
      case 'reset-password':
        await _resetPassword(data);
        return {'success': true};
      case 'password':
        final revision = _revision;
        final bearer = await validAccessToken();
        if (revision != _revision) throw _stale;
        await _send('$_root/user', method: 'PUT', bearer: bearer, data: {
          'current_password': _value(data, 'currentPassword'),
          'password': _value(data, 'newPassword'),
        });
        if (revision != _revision) throw _stale;
        await clear();
        return {'success': true, 'sign_in_required': true};
      case 'logout':
        await _logout();
        return {'success': true};
      default:
        throw const ApiException('Tidak ditemukan.', 404);
    }
  }

  Future<Json> _login(String path, Json data) async {
    final attempt = ++_loginAttempt;
    final revision = _revision;
    _clearRecovery();
    final session = _readSession(await _send(path, method: 'POST', data: data));
    if (revision != _revision || attempt != _loginAttempt) throw _stale;
    final profile = await _profile(session.access);
    if (revision != _revision || attempt != _loginAttempt) throw _stale;

    // AppState applies the new login's remember choice after authentication.
    final installed = ++_revision;
    final wasRemembered = _remembered;
    _session = session;
    _remembered = false;
    _refreshing = null;
    _clearRecovery();
    if (wasRemembered) await _persist();
    if (installed != _revision) throw _stale;
    return {'token': session.access, 'profile': profile};
  }

  void _clearRecovery() {
    _recoveryRevision++;
    _recovery = null;
  }

  Future<void> _verifyRecovery(String email, String code) async {
    _clearRecovery();
    final revision = _recoveryRevision;
    final session = _readSession(await _send(
      '$_root/verify',
      method: 'POST',
      data: {'email': email, 'token': code, 'type': 'recovery'},
    ));
    if (revision != _recoveryRevision) throw _stale;
    _recovery = (email: email, code: code, access: session.access, expiresAt: session.expiresAt);
  }

  Future<void> _resetPassword(Json data) async {
    final email = _email(data);
    final code = _code(data);
    final password = _value(data, 'newPassword');
    if (password != data['confirmPassword']) {
      throw const ApiException('Konfirmasi kata sandi tidak sama.', 400);
    }
    final recovery = _recovery;
    if (recovery == null || recovery.email != email || recovery.code != code || _resetting) {
      throw _invalidRecovery;
    }
    if (recovery.expiresAt <= _now) {
      _clearRecovery();
      throw _invalidRecovery;
    }
    final revision = _recoveryRevision;
    _resetting = true;
    try {
      await _send('$_root/user', method: 'PUT', bearer: recovery.access, data: {'password': password});
      if (revision != _recoveryRevision) throw _stale;
      _clearRecovery();
    } on ApiException catch (error) {
      if (revision == _recoveryRevision && (error.status == 401 || error.status == 403)) {
        _clearRecovery();
        throw _invalidRecovery;
      }
      rethrow;
    } finally {
      _resetting = false;
    }
  }

  Future<void> _logout() async {
    final session = _session;
    final pendingRotation = _refreshing?.response;
    await clear();
    if (session == null) return;
    // An expired access token cannot revoke its session. Reuse a rotation
    // already sent, but do not let its result become the active session again.
    var bearer = session.access;
    if (session.expiresAt <= _now) {
      try {
        bearer = (await (pendingRotation ?? _rotate(session))).access;
      } on ApiException catch (error) {
        if (_invalidRefresh(error.status)) return;
        rethrow;
      }
    }
    try {
      await _send('$_root/logout?scope=local', method: 'POST', bearer: bearer);
    } on ApiException catch (error) {
      if (error.status != 401 && error.status != 403 && error.status != 404) rethrow;
    }
  }

  static bool _invalidRefresh(int status) => const {400, 401, 403, 404, 422}.contains(status);

  static _Session _readSession(dynamic value) {
    try {
      return _Session.parse(value);
    } on FormatException {
      throw _invalidSession;
    }
  }

  static void _expectPurpose(Json data, String purpose) {
    if (data['purpose'] != null && data['purpose'] != purpose) {
      throw const ApiException('Tujuan kode tidak sesuai.', 400);
    }
  }

  static String _value(Json data, String key) {
    final value = data[key];
    if (value is! String || value.isEmpty) {
      throw const ApiException('Lengkapi semua isian.', 400);
    }
    return value;
  }

  static String _email(Json data) => _value(data, 'email').trim().toLowerCase();
  static String _code(Json data) => _value(data, 'otp').trim();
}

int get _now => DateTime.now().millisecondsSinceEpoch ~/ 1000;

class _Session {
  const _Session(this.access, this.refresh, this.expiresAt);

  factory _Session.parse(dynamic value) {
    if (value is Json) {
      final access = value['access_token'];
      final refresh = value['refresh_token'];
      final expiresAt = value['expires_at'];
      final expiresIn = value['expires_in'];
      final expiry = expiresAt is int ? expiresAt : (expiresIn is int ? _now + expiresIn : null);
      if (access is String && access.isNotEmpty && refresh is String && refresh.isNotEmpty && expiry != null) {
        return _Session(access, refresh, expiry);
      }
    }
    throw const FormatException('Invalid Supabase session');
  }

  final String access;
  final String refresh;
  final int expiresAt;

  Json toJson() => {'access_token': access, 'refresh_token': refresh, 'expires_at': expiresAt};
}
