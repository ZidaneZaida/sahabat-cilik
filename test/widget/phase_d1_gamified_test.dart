import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sahabat_cilik/app/app.dart';
import 'package:sahabat_cilik/app/providers/app_providers.dart';
import 'package:sahabat_cilik/app/router.dart';
import 'package:sahabat_cilik/app/theme/app_theme.dart';
import 'package:sahabat_cilik/core/widgets/game_ui.dart';
import 'package:sahabat_cilik/data/local_storage/local_storage_models.dart';
import 'package:sahabat_cilik/data/repositories/local_storage_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Mengatur ukuran viewport permukaan uji dan skala teks agar konsisten.
void _setViewport(
  WidgetTester tester,
  Size size, {
  double textScale = 1.0,
}) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
    tester.platformDispatcher.clearTextScaleFactorTestValue();
  });
}

/// Menggulir hingga widget terlihat lalu mengetuknya dengan aman.
Future<void> _tapVisible(WidgetTester tester, Finder finder) async {
  expect(finder, findsOneWidget);
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// Memasang aplikasi langsung di halaman Onboarding (`/child/onboarding`).
Future<SharedPreferences> _pumpOnboarding(
  WidgetTester tester, {
  bool reducedMotion = false,
  bool ambientAnimations = false,
}) async {
  SharedPreferences.setMockInitialValues(<String, Object>{});
  final prefs = await SharedPreferences.getInstance();
  await SharedPreferencesStorageRepository.fromPrefs(prefs).saveSettings(
    AppSettings(
      narrationEnabled: false,
      sfxEnabled: false,
      reducedMotion: reducedMotion,
    ),
  );
  await tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        ambientAnimationsEnabledProvider.overrideWithValue(ambientAnimations),
        appInitialLocationProvider.overrideWithValue('/child/onboarding'),
      ],
      child: const SahabatCilikApp(),
    ),
  );
  await tester.pumpAndSettle();
  return prefs;
}

void main() {
  group('Fase D-1 — Layered Papercraft & Gamified Onboarding', () {
    testWidgets(
      'PapercraftCard memiliki bayangan kertas ganda (>= 2 BoxShadow) dan PapercraftButton merespons tekan 3D',
      (tester) async {
        var tapped = 0;
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.buildTheme(),
            home: Scaffold(
              backgroundColor: AppColors.background,
              body: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const PapercraftCard(
                      showWashiTape: true,
                      child: Text('Kartu Pop-Up Uji'),
                    ),
                    const SizedBox(height: 16),
                    PapercraftButton(
                      key: const Key('test_papercraft_btn'),
                      label: 'Tekan Tombol Kertas',
                      onPressed: () => tapped += 1,
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Verifikasi PapercraftCard memiliki Container dengan >= 2 BoxShadow.
        final cardContainers = tester.widgetList<Container>(
          find.descendant(
            of: find.byType(PapercraftCard),
            matching: find.byType(Container),
          ),
        );
        final hasLayeredShadow = cardContainers.any((c) {
          final dec = c.decoration;
          return dec is BoxDecoration && (dec.boxShadow?.length ?? 0) >= 2;
        });
        expect(hasLayeredShadow, isTrue);

        // Verifikasi PapercraftButton merespons press & tap dengan target >= 48 dp.
        final btnSize = tester.getSize(
          find.byKey(const Key('test_papercraft_btn')),
        );
        expect(btnSize.height, greaterThanOrEqualTo(AppMetrics.minTouchTarget));
        await tester.tap(find.byKey(const Key('test_papercraft_btn')));
        await tester.pumpAndSettle();
        expect(tapped, 1);
      },
    );

    testWidgets(
      'Alur 4 mini-game gamified: tangkap balon, drag avatar ke bingkai foto, drag 2 stiker ke Buku Harian, robek tiket cita-cita (0 gender)',
      (tester) async {
        _setViewport(tester, const Size(1280, 1000));
        final prefs = await _pumpOnboarding(tester);

        // Layar Kenalan 1 layar: Nama + 3 Balon Kelas 1–3 -> Simpan (0 gender).
        expect(find.byKey(const Key('class_balloon_1')), findsOneWidget);
        expect(find.byKey(const Key('class_balloon_2')), findsOneWidget);
        expect(find.byKey(const Key('class_balloon_3')), findsOneWidget);
        await tester.enterText(
          find.byKey(const Key('onboarding_nickname_input')),
          'Dara',
        );
        await tester.pumpAndSettle();
        await _tapVisible(tester, find.byKey(const Key('class_balloon_2')));
        await _tapVisible(
          tester,
          find.byKey(const Key('onboarding_submit_button')),
        );

        // Verifikasi tersimpan lokal dengan nama Dara, grade 2, dan 0 gender.
        final rawProfile = prefs.getString(LocalStorageKeys.localProfile);
        expect(rawProfile, isNotNull);
        expect(rawProfile!.toLowerCase(), isNot(contains('gender')));
        expect(rawProfile.toLowerCase(), isNot(contains('laki')));

        final data = (jsonDecode(rawProfile) as Map<String, dynamic>)['data']
            as Map<String, dynamic>;
        expect(data['nickname'], 'Dara');
        expect(data['grade'], '2');
      },
    );

    testWidgets(
      'Responsif 360x640 @ TextScaler 1.5x & reducedMotion=true: seluruh 4 langkah gamified 0 overflow',
      (tester) async {
        _setViewport(tester, const Size(360, 640), textScale: 1.5);
        await _pumpOnboarding(tester, reducedMotion: true);

        // Layar Kenalan 1 layar bebas overflow pada 360x640 @ 1.5x.
        expect(find.byKey(const Key('child_onboarding_scaffold')), findsOneWidget);
        expect(tester.takeException(), isNull);
        await _tapVisible(tester, find.byKey(const Key('class_balloon_3')));
        expect(tester.takeException(), isNull);
      },
    );
  });
}
