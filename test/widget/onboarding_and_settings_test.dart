import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sahabat_cilik/app/app.dart';
import 'package:sahabat_cilik/app/providers/app_providers.dart';
import 'package:sahabat_cilik/data/repositories/local_storage_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<SharedPreferences> _pumpApp(WidgetTester tester) async {
  SharedPreferences.setMockInitialValues(<String, Object>{});
  final prefs = await SharedPreferences.getInstance();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        ambientAnimationsEnabledProvider.overrideWithValue(false),
      ],
      child: const SahabatCilikApp(),
    ),
  );
  await tester.pumpAndSettle();
  return prefs;
}

Future<void> _tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  group('Onboarding Nama Panggilan Aman, Navigasi Back, Child Home, & Reset 2 Langkah',
      () {
    testWidgets(
      'Onboarding menerima ketik nama panggilan kustom aman (maks 15 char + filter simbol), chip preset, & navigasi Back',
      (tester) async {
        final prefs = await _pumpApp(tester);

        // Masuk ke Onboarding Anak dari Landing Page (Mode Anak).
        await _tapVisible(
          tester,
          find.byKey(const Key('landing_child_mode_button')),
        );
        expect(find.byKey(const Key('child_onboarding_scaffold')), findsOneWidget);
        expect(find.text('Kamu kelas berapa?'), findsOneWidget);

        // Uji tombol Kembali dari Onboarding kembali ke Landing Page.
        await _tapVisible(tester, find.byKey(const Key('onboarding_back_link')));
        expect(find.byKey(const Key('landing_child_mode_button')), findsOneWidget);

        // Masuk lagi ke Onboarding Anak.
        await _tapVisible(
          tester,
          find.byKey(const Key('landing_child_mode_button')),
        );

        // Pastikan kolom input nama panggilan tersedia.
        final nicknameField = find.byKey(const Key('onboarding_nickname_input'));
        expect(nicknameField, findsOneWidget);

        await tester.ensureVisible(nicknameField);
        await tester.pumpAndSettle();
        await tester.enterText(nicknameField, 'Kiki!@# 5');
        await tester.pumpAndSettle();

        // Pilih balon kelas 2 -> Lanjut -> simpan profil lokal.
        await _tapVisible(tester, find.byKey(const Key('class_balloon_2')));
        await _tapVisible(
          tester,
          find.byKey(const Key('onboarding_submit_button')),
        );

        // Mendarat di Beranda Anak dengan sapaan kustom tersanitasi & jalur Kelas 1–3 SD.
        expect(find.text('Halo, Kiki 5!'), findsOneWidget);
        expect(find.text('Jalur Kelas 1–3 SD'), findsOneWidget);
        expect(
          find.byKey(const Key('child_home_help_button')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('child_home_companion_switch')),
          findsOneWidget,
        );

        // Tombol Back pada Beranda Anak kembali ke Landing Page.
        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('landing_child_mode_button')), findsOneWidget);
        expect(prefs.getString(LocalStorageKeys.localProfile), isNotNull);
      },
    );

    testWidgets(
      'Pengaturan: reset 2 langkah batal mempertahankan data, konfirmasi 2 langkah menghapus 4 entitas & menjaga reducedMotion',
      (tester) async {
        final prefs = await _pumpApp(tester);

        // Buat profil dulu.
        await _tapVisible(
          tester,
          find.byKey(const Key('landing_child_mode_button')),
        );
        await _tapVisible(
          tester,
          find.byKey(const Key('class_balloon_1')),
        );
        await _tapVisible(
          tester,
          find.byKey(const Key('onboarding_submit_button')),
        );

        // Buka Pengaturan & aktifkan reducedMotion.
        await _tapVisible(
          tester,
          find.byKey(const Key('child_home_settings_button')),
        );
        await _tapVisible(
          tester,
          find.byKey(const Key('settings_reduced_motion_switch')),
        );

        // Uji Reset Langkah 1 -> Batal (EC-031 / TC-011).
        await _tapVisible(
          tester,
          find.byKey(const Key('settings_reset_progress_button')),
        );
        expect(find.textContaining('Langkah 1 dari 2'), findsOneWidget);
        await _tapVisible(
          tester,
          find.byKey(const Key('reset_step1_cancel_button')),
        );
        expect(prefs.getString(LocalStorageKeys.localProfile), isNotNull);

        // Uji Reset Langkah 1 -> Lanjutkan -> Langkah 2 -> Batal.
        await _tapVisible(
          tester,
          find.byKey(const Key('settings_reset_progress_button')),
        );
        await _tapVisible(
          tester,
          find.byKey(const Key('reset_step1_continue_button')),
        );
        expect(find.textContaining('Langkah 2 dari 2'), findsOneWidget);
        await _tapVisible(
          tester,
          find.byKey(const Key('reset_step2_cancel_button')),
        );
        expect(prefs.getString(LocalStorageKeys.localProfile), isNotNull);

        // Uji Reset Langkah 1 -> Lanjutkan -> Langkah 2 -> Ya, Hapus Progres (EC-032 / TC-012).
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

        // Kembali ke onboarding, 4 entitas terhapus, tetapi AppSettings tetap tersimpan.
        expect(find.byKey(const Key('child_onboarding_scaffold')), findsOneWidget);
        expect(find.text('Kamu kelas berapa?'), findsOneWidget);
        expect(prefs.getString(LocalStorageKeys.localProfile), isNull);
        expect(prefs.getString(LocalStorageKeys.storySession), isNull);
        expect(prefs.getString(LocalStorageKeys.episodeProgress), isNull);
        expect(prefs.getString(LocalStorageKeys.rewardLedger), isNull);
        expect(prefs.getString(LocalStorageKeys.appSettings), isNotNull);
        expect(
          prefs.getString(LocalStorageKeys.appSettings),
          contains('"reducedMotion":true'),
        );
      },
    );
  });
}
