import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

import '../models.dart';
import 'api.dart';
import 'image_compressor.dart';
import 'supabase_auth.dart';
import 'vault.dart';

const supabaseReleasePath = '/storage/v1/object/public/sims-releases/';

class SupabaseApiClient extends ApiClient {
  factory SupabaseApiClient({
    required String baseUrl,
    required String publishableKey,
    required TokenVault vault,
    http.Client? client,
  }) => SupabaseApiClient._(baseUrl, publishableKey, vault, client ?? http.Client());

  SupabaseApiClient._(String baseUrl, this.publishableKey, TokenVault vault, this._http)
    : super(baseUrl: baseUrl, client: _http) {
    _auth = SupabaseAuth(send: _send, vault: vault, profile: _profile);
  }

  final String publishableKey;
  final http.Client _http;
  late final SupabaseAuth _auth;

  @override
  bool get configured {
    final origin = Uri.tryParse(baseUrl);
    return super.configured &&
        origin!.userInfo.isEmpty && !origin.hasQuery && !origin.hasFragment &&
        (origin.path.isEmpty || origin.path == '/') && publishableKey.startsWith('sb_publishable_');
  }

  @override
  Future<bool> restoreCredentials(TokenVault vault) async {
    await _auth.restore();
    return _auth.accessToken != null;
  }

  @override
  Future<void> acceptCredentials(String token, bool remember, TokenVault vault) => _auth.remember(remember);

  @override
  Future<void> clearCredentials(TokenVault vault) => _auth.clear();

  @override
  bool get hasCredentials => _auth.accessToken != null;

  @override
  Map<String, String> get authHeaders => {
    'apikey': publishableKey,
    'Accept': 'application/octet-stream',
    if (_auth.accessToken case final String access) 'Authorization': 'Bearer $access',
  };

  Future<dynamic> _send(String path, {String method = 'GET', Json? data, String? bearer}) async {
    if (!configured) throw const ApiException('Konfigurasi Supabase Android belum lengkap.');
    final target = Uri.parse(baseUrl).resolve(path);
    final request = http.Request(method, target)
      ..followRedirects = false
      ..headers.addAll({
        'apikey': publishableKey,
        'Accept': 'application/json',
        if (bearer != null) 'Authorization': 'Bearer $bearer',
        if (data != null) 'Content-Type': 'application/json',
      });
    if (data != null) request.body = jsonEncode(data);
    try {
      final response = await _http.send(request).then(http.Response.fromStream).timeout(const Duration(seconds: 25));
      dynamic body;
      if (response.bodyBytes.isNotEmpty) {
        try {
          body = jsonDecode(utf8.decode(response.bodyBytes));
        } on FormatException {
          throw ApiException('Respons Supabase tidak dapat dibaca.', response.statusCode);
        }
      }
      final status = response.statusCode;
      if (path == '${supabaseReleasePath}android.json' &&
          (status == 404 || (status == 400 && body is Map && body['statusCode'].toString() == '404'))) {
        return <String, dynamic>{'available': false};
      }
      if (status < 200 || status >= 300) {
        final code = body is Map ? body['code'] ?? body['error_code'] : null;
        final message = switch (code) {
          'PGRST202' => 'Skema Android belum dipasang di Supabase.',
          'invalid_credentials' => 'Email atau kata sandi tidak sesuai.',
          'email_not_confirmed' => 'Email belum dikonfirmasi.',
          '23505' => 'Data tersebut sudah digunakan.',
          '23503' => 'Data masih terkait dengan catatan lain.',
          'P0001' || 'PT400' || 'PT403' || 'PT404' || 'PT409' => (body as Map)['message'] as String?,
          _ => null,
        };
        throw ApiException(message ?? switch (status) {
          401 => 'Sesi telah berakhir. Silakan masuk kembali.',
          403 => 'Akses tidak diizinkan.',
          429 => 'Terlalu banyak percobaan. Coba lagi nanti.',
          >= 500 => 'Supabase sedang bermasalah. Coba kembali nanti.',
          _ => 'Permintaan tidak dapat diproses.',
        }, status);
      }
      return body;
    } on TimeoutException {
      throw const ApiException('Koneksi terlalu lama. Periksa status transaksi sebelum mencoba kembali.');
    } on http.ClientException {
      throw const ApiException('Tidak dapat menghubungi Supabase. Periksa koneksi internet.');
    }
  }

  Future<Json> _profile(String bearer) async => await _send(
    '/rest/v1/rpc/sims_android_read', method: 'POST', data: {'operation': 'profile'}, bearer: bearer,
  ) as Json;

  @override
  Future<dynamic> request(String path, {String method = 'GET', Json? data, bool authenticated = true}) async {
    final route = Uri.parse(path);
    final segments = route.pathSegments;
    if (segments.length == 4 && segments.take(3).join('/') == 'api/mobile/auth') {
      final action = segments.last;
      if (action == 'session') return {'profile': await _profile(await _auth.validAccessToken())};
      if (action == 'profile' && method == 'POST') return _write('update_profile', data ?? {});
      if (method == 'POST') return _auth.request(action, data ?? {});
    }
    if (route.path == 'api/mobile/releases') {
      final release = await _send('${supabaseReleasePath}android.json') as Json;
      return release['available'] == false ? release : {...release, 'available': true};
    }
    final read = switch ((method, route.path)) {
      ('GET', 'api/items') => 'items',
      ('GET', 'api/categories') => 'categories',
      ('GET', 'api/loans/me') => 'my_loans',
      ('GET', 'api/admin/loans') => 'admin_loans',
      ('GET', 'api/admin/users') => 'users',
      ('GET', 'api/admin/procurements') => 'procurements',
      ('GET', 'api/mobile/workspace') => 'workspace',
      _ => null,
    };
    if (read != null) {
      return _send('/rest/v1/rpc/sims_android_read', method: 'POST', data: {'operation': read},
        bearer: await _auth.validAccessToken());
    }
    final (write, id) = switch ((method, segments)) {
      ('POST', ['api', 'items']) => ('create_item', null),
      ('PATCH', ['api', 'items', final id]) => ('update_item', id),
      ('DELETE', ['api', 'items', final id]) => ('delete_item', id),
      ('PUT', ['api', 'categories']) => ('upsert_category', null),
      ('POST', ['api', 'loans']) => ('create_loan', null),
      ('PATCH', ['api', 'loans', final id]) => ('loan_action', id),
      ('POST', ['api', 'admin', 'procurements']) => ('create_procurement', null),
      ('PATCH', ['api', 'admin', 'procurements']) => ('update_procurement', null),
      ('PATCH', ['api', 'admin', 'users', final id]) => ('update_user', id),
      _ => (null, null),
    };
    if (write == null) throw const ApiException('Operasi Android tidak tersedia.', 404);
    return _write(write, {...?data, if (id != null) 'id': id});
  }

  Future<dynamic> _write(String operation, Json payload) async =>
      _send('/rest/v1/rpc/sims_android_write', method: 'POST', data: {'operation': operation, 'payload': payload},
        bearer: await _auth.validAccessToken());

  @override
  Future<String> upload(XFile file, {required String bucket}) async {
    final bytes = await ImageCompressor.compressBytes(await file.readAsBytes());
    if (bytes.length > 2 * 1024 * 1024) throw const ApiException('Ukuran foto maksimal 2 MB.');
    return await _send('/rest/v1/rpc/sims_android_upload', method: 'POST',
      data: {'bucket': bucket, 'content': base64Encode(bytes)}, bearer: await _auth.validAccessToken()) as String;
  }

  @override
  String imageUrl(String value) {
    final target = Uri.tryParse(value);
    if (target == null || target.hasAuthority || target.hasScheme) return '';
    final segments = target.pathSegments.where((part) => part.isNotEmpty).toList();
    if (segments.length != 3 || segments[0] != 'api' || segments[1] != 'images') return '';
    return Uri.parse(baseUrl).resolve('/rest/v1/rpc/sims_android_image')
      .replace(queryParameters: {'image_id': segments[2]}).toString();
  }
}
