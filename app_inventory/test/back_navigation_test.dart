import 'dart:convert';
import 'package:app_inventory/core/api.dart';
import 'package:app_inventory/core/app_state.dart';
import 'package:app_inventory/production/app.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'connected_app_test.dart' show MemoryVault;

void main() {
  testWidgets('System Back walks back through visited tabs and never leaves from the home tab at once', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);

    final api = ApiClient(
      baseUrl: 'http://localhost:3000',
      client: MockClient((request) async {
        final path = request.url.path.replaceFirst(RegExp(r'/+$'), '');
        final Object data = switch (path) {
          _ when path.endsWith('/auth/session') => {
            'profile': {
              'user_id': 'b',
              'full_name': 'Dimas Uji',
              'email': 'dimas@example.com',
              'role': 'client',
              'is_active': true,
            },
          },
          _ when path.endsWith('/mobile/workspace') => {'activity': [], 'admin_contacts': []},
          _ => [],
        };
        return http.Response(jsonEncode(data), 200);
      }),
    );
    final state = AppState(api: api, vault: MemoryVault()..token = 'user-token');
    await tester.pumpWidget(ConnectedScitechApp(state: state));
    await tester.pumpAndSettle();

    Future<void> back() async {
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
    }

    await tester.tap(find.text('Katalog').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Akun').last);
    await tester.pumpAndSettle();
    expect(find.text('Data & privasi'), findsOneWidget);

    await back();
    expect(find.text('Semua barang'), findsOneWidget, reason: 'Back from Akun returns to Katalog');
    await back();
    expect(find.text('Data & privasi'), findsNothing);
    expect(find.text('Semua barang'), findsNothing, reason: 'then to Beranda');

    await back();
    expect(find.text('Tekan kembali sekali lagi untuk keluar.'), findsOneWidget);
    expect(state.profile, isNotNull, reason: 'the first Back on Beranda only warns');

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    state.dispose();
    api.close();
  });
}
