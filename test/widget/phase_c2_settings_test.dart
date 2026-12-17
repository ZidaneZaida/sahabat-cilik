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
import 'package:sahabat_cilik/game_engine/models/grade_track.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Mengatur ukuran viewport fisik [size] dan skala teks [textScale], lalu
/// mengembalikannya otomatis pada `addTearDown`.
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

/// Memastikan target [finder] terlihat di layar lalu mengetuknya dengan aman.
Future<void> _tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// Menyiapkan profil lokal dan membuka langsung `/child/settings` lewat
/// [SahabatCilikApp] agar seluruh navigasi (`/about`, `/child/onboarding`) aktif.
Future<SharedPreferences> _pumpSettingsApp(
  WidgetTester tester, {
  bool reducedMotion = false,
}) async {
  SharedPreferences.setMockInitialValues(<String, Object>{});
  final prefs = await SharedPreferences.getInstance();
  final repo = SharedPreferencesStorageRepository.fromPrefs(prefs);
  await repo.saveProfile(
    LocalProfile(
      profileId: 'sc_c2_settings_01',
      avatarId: 'avatar_01',
      gradeTrack: GradeTrack.grade13,
      nickname: 'Sahabat Bintang',
      createdAt: DateTime.utc(2026, 12, 8),
    ),
  );
  await repo.saveSettings(
    AppSettings(
      narrationEnabled: true,
      sfxEnabled: true,
      textScale: 1.0,
      reducedMotion: reducedMotion,
    ),
  );

  await tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        ambientAnimationsEnabledProvider.overrideWithValue(false),
        appInitialLocationProvider.overrideWithValue('/child/settings'),
      ],
      child: const SahabatCilikApp(),
    ),
  );
  await tester.pumpAndSettle();
  return prefs;
}

void main() {
  group('Fase C-2 — Buku Kontrol Kertas (Pengaturan Buku Cerita)', () {
    testWidgets(
      'Halaman Pengaturan Buku Cerita menampilkan PapercraftSlider, PapercraftSwitch, StempelResetButton, dan mengubah state nyata',
      (tester) async {
        _setViewport(tester, const Size(1280, 900));
        final prefs = await _pumpSettingsApp(tester);

        expect(find.text('Pengaturan Buku Cerita'), findsOneWidget);
        expect(find.byKey(const Key('settings_book_frame')), findsOneWidget);
        expect(find.byType(PapercraftSlider), findsNWidgets(3));
        expect(find.byType(PapercraftSwitch), findsOneWidget);
        expect(find.byType(StempelResetButton), findsOneWidget);
        expect(find.byType(TextField), findsNothing);

        // 1. Ubah Narasi lewat PapercraftSlider (Nyala -> Mati).
        await _tapVisible(
          tester,
          find.byKey(const Key('settings_narration_switch')),
        );
        // 2. Ubah SFX lewat PapercraftSlider (Nyala -> Mati).
        await _tapVisible(
          tester,
          find.byKey(const Key('settings_sfx_switch')),
        );
        // 3. Ubah Ukuran Teks lewat PapercraftSlider -> "Lebih Besar" (1.3).
        await _tapVisible(tester, find.text('Lebih Besar'));
        // 4. Ubah Reduced Motion lewat PapercraftSwitch (false -> true).
        await _tapVisible(
          tester,
          find.byKey(const Key('settings_reduced_motion_switch')),
        );

        final rawSettings = prefs.getString(LocalStorageKeys.appSettings);
        expect(rawSettings, isNotNull);
        final decoded =
            (jsonDecode(rawSettings!) as Map<String, dynamic>)['data']
                as Map<String, dynamic>;
        expect(decoded['narrationEnabled'], isFalse);
        expect(decoded['sfxEnabled'], isFalse);
        expect((decoded['textScale'] as num).toDouble(), closeTo(1.3, 0.01));
        expect(decoded['reducedMotion'], isTrue);

        // 5. Tombol Tentang Aplikasi membuka rute /about.
        await _tapVisible(
          tester,
          find.byKey(const Key('settings_about_button')),
        );
        expect(find.textContaining('Tentang'), findsWidgets);
      },
    );

    testWidgets(
      'StempelResetButton memunculkan dialog konfirmasi ramah anak: batal mempertahankan data, konfirmasi mereset seluruh progres',
      (tester) async {
        _setViewport(tester, const Size(1280, 900));
        final prefs = await _pumpSettingsApp(tester);

        // 1. Klik stempel -> muncul dialog ramah anak -> Batal mempertahankan profil.
        await _tapVisible(
          tester,
          find.byKey(const Key('settings_reset_progress_button')),
        );
        expect(
          find.textContaining(
            'Yakin mau menghapus semua cerita dan stiker? (Tindakan ini tidak bisa dibatalkan)',
          ),
          findsOneWidget,
        );
        await _tapVisible(
          tester,
          find.byKey(const Key('reset_step1_cancel_button')),
        );
        expect(prefs.getString(LocalStorageKeys.localProfile), isNotNull);

        // 2. Klik stempel -> Lanjutkan -> Ya, Hapus Progres -> profil terhapus & masuk Onboarding.
        await _tapVisible(
          tester,
          find.byKey(const Key('settings_reset_progress_button')),
        );
        await _tapVisible(
          tester,
          find.byKey(const Key('reset_step1_continue_button')),
        );
        await _tapVisible(
          tester,
          find.byKey(const Key('reset_step2_confirm_button')),
        );
        expect(prefs.getString(LocalStorageKeys.localProfile), isNull);
        expect(find.byKey(const Key('child_onboarding_scaffold')), findsOneWidget);
        expect(find.text('Kamu kelas berapa?'), findsOneWidget);
      },
    );

    testWidgets(
      'Aksesibilitas 360x640 @ TextScaler.linear(1.5) + reducedMotion: Pengaturan Buku Cerita bebas overflow dan seluruh target >= 48dp',
      (tester) async {
        _setViewport(tester, const Size(360, 640), textScale: 1.5);
        await _pumpSettingsApp(tester, reducedMotion: true);

        expect(tester.takeException(), isNull);
        expect(find.byType(TextField), findsNothing);

        for (final keyName in const <String>[
          'settings_narration_switch',
          'settings_sfx_switch',
          'settings_text_scale_slider',
          'settings_reduced_motion_switch',
          'settings_reset_progress_button',
          'settings_about_button',
        ]) {
          final finder = find.byKey(Key(keyName));
          await tester.ensureVisible(finder);
          await tester.pumpAndSettle();
          expect(
            tester.getSize(finder).height,
            greaterThanOrEqualTo(AppMetrics.minTouchTarget),
          );
        }
        expect(tester.takeException(), isNull);
      },
    );
  });
}
