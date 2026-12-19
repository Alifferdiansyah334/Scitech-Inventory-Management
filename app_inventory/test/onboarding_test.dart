import 'package:app_inventory/core/api.dart';
import 'package:app_inventory/core/app_state.dart';
import 'package:app_inventory/core/appearance.dart';
import 'package:app_inventory/core/vault.dart';
import 'package:app_inventory/production/app.dart';
import 'package:app_inventory/ui/tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

class _EmptyVault implements TokenVault {
  @override
  Future<String?> read() async => null;
  @override
  Future<void> write(String value) async {}
  @override
  Future<void> clear() async {}
}

AppState _unauthenticatedState() {
  final api = ApiClient(
    baseUrl: 'http://localhost:3000',
    client: MockClient((_) async => http.Response('[]', 200)),
  );
  return AppState(api: api, vault: _EmptyVault());
}

void main() {
  testWidgets('Android first launch shows 5-page interactive onboarding and transitions to login', (tester) async {
    tester.view.physicalSize = const Size(360, 680);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final state = _unauthenticatedState();
    final appearance = AppearanceController.memory(onboardingSeen: false);

    await tester.pumpWidget(ConnectedScitechApp(state: state, appearance: appearance));
    await tester.pumpAndSettle();

    // Page 1: Luminous pulsing orbit
    expect(find.text('1 / 5'), findsOneWidget);
    expect(find.text('Selamat datang'), findsOneWidget);
    expect(find.text('Lewati'), findsOneWidget);

    // Next -> Page 2: Frosted physics crate
    await tester.tap(find.text('Lanjut'));
    await tester.pumpAndSettle();
    expect(find.text('2 / 5'), findsOneWidget);
    expect(find.text('Katalog pintar'), findsOneWidget);
    expect(find.text('Kocok rak'), findsOneWidget);
    await tester.tap(find.text('Kocok rak'));
    await tester.pumpAndSettle();

    // Back button works on page 2 -> page 1, then forward again
    await tester.tap(find.byTooltip('Sebelumnya'));
    await tester.pumpAndSettle();
    expect(find.text('1 / 5'), findsOneWidget);
    await tester.tap(find.text('Lanjut'));
    await tester.pumpAndSettle();

    // Next -> Page 3: Interactive borrow simulator + WA toggle
    await tester.tap(find.text('Lanjut'));
    await tester.pumpAndSettle();
    expect(find.text('3 / 5'), findsOneWidget);
    expect(find.text('Pengajuan cepat'), findsOneWidget);
    await tester.tap(find.text('7 hari'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Coba ajukan 1 unit · 7 hari'));
    await tester.pumpAndSettle();
    expect(find.text('Pengajuan 1 unit (7 hr) terkirim!'), findsOneWidget);

    // Next -> Page 4: Interactive 4-step lifecycle tracker
    await tester.tap(find.text('Lanjut'));
    await tester.pumpAndSettle();
    expect(find.text('4 / 5'), findsOneWidget);
    expect(find.text('Alur terpantau'), findsOneWidget);
    await tester.tap(find.text('Selesai'));
    await tester.pumpAndSettle();
    expect(find.text('Kembali & terverifikasi'), findsOneWidget);

    // Next -> Page 5: Live mini-dashboard & palette/theme selector
    await tester.tap(find.text('Lanjut'));
    await tester.pumpAndSettle();
    expect(find.text('5 / 5'), findsOneWidget);
    expect(find.text('Siap digunakan'), findsOneWidget);
    expect(find.text('Mulai sekarang'), findsOneWidget);

    // Live theme switch updates real AppearanceController immediately
    await tester.tap(find.bySemanticsLabel('Palet Zamrud'));
    await tester.pumpAndSettle();
    expect(appearance.scheme, SchemeKey.emerald);

    await tester.tap(find.text('Gelap'));
    await tester.pumpAndSettle();
    expect(appearance.mode, ThemeMode.dark);

    // Complete onboarding -> enters sign-in screen and persists flag
    await tester.tap(find.text('Mulai sekarang'));
    await tester.pumpAndSettle();
    expect(appearance.onboardingSeen, isTrue);
    expect(find.text('Masuk'), findsWidgets);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    state.api.close();
    state.dispose();
  });

  testWidgets('Android onboarding can be skipped directly to sign-in', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final state = _unauthenticatedState();
    final appearance = AppearanceController.memory(onboardingSeen: false);

    await tester.pumpWidget(ConnectedScitechApp(state: state, appearance: appearance));
    await tester.pumpAndSettle();

    expect(find.text('1 / 5'), findsOneWidget);
    await tester.tap(find.text('Lewati'));
    await tester.pumpAndSettle();

    expect(appearance.onboardingSeen, isTrue);
    expect(find.text('Masuk'), findsWidgets);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    state.api.close();
    state.dispose();
  });
}
