import 'package:flutter/foundation.dart';
import 'api.dart';
import 'app_state.dart';
import 'supabase_api.dart';
import 'vault.dart';

class AppConfig {
  AppConfig._();
  static final AppConfig instance = AppConfig._();

  final bool _directSupabase = !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
  late final ApiClient api = _directSupabase
      ? SupabaseApiClient(
          baseUrl: const String.fromEnvironment('SUPABASE_URL'),
          publishableKey: const String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY'),
          vault: vault,
        )
      : ApiClient(baseUrl: resolveApiUrl());
  late final TokenVault vault = _directSupabase
      ? const SecureTokenVault(key: 'sims_supabase_session_v1')
      : const SecureTokenVault();
  late final AppState appState = AppState(api: api, vault: vault);

  /// Status apakah backend sedang aktif dan terhubung
  bool isConnected = false;

  Future<void> initialize() async {
    try {
      await appState.restore();
      isConnected = appState.profile != null;
    } catch (e) {
      debugPrint('Pemulihan sesi belum berhasil.');
    }
  }
}

String resolveApiUrl() {
  const configured = String.fromEnvironment('API_URL');
  if (configured.isNotEmpty) return configured;
  if (kIsWeb) {
    final uri = Uri.base;
    if (!const ['localhost', '127.0.0.1'].contains(uri.host) || const [3000, 3001].contains(uri.port)) {
      return uri.origin;
    }
  }
  return kReleaseMode ? '' : 'http://localhost:3000';
}
