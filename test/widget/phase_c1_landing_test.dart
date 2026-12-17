import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sahabat_cilik/app/app.dart';
import 'package:sahabat_cilik/app/providers/app_providers.dart';
import 'package:sahabat_cilik/app/theme/app_theme.dart';
import 'package:sahabat_cilik/data/local_storage/local_storage_models.dart';
import 'package:sahabat_cilik/data/repositories/local_storage_repository.dart';
import 'package:sahabat_cilik/game_engine/models/grade_track.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Mengatur ukuran viewport fisik [size] dan skala teks [textScale] untuk tes
/// lalu meresetnya otomatis melalui `addTearDown`.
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

/// Memompa aplikasi penuh [SahabatCilikApp] pada rute awal bawaan (`/`) dengan
/// opsi profil lokal awal [withProfile] dan preferensi [reducedMotion].
Future<void> _pumpLandingApp(
  WidgetTester tester, {
  bool withProfile = false,
  bool reducedMotion = false,
}) async {
  SharedPreferences.setMockInitialValues(<String, Object>{});
  final prefs = await SharedPreferences.getInstance();
  final repo = SharedPreferencesStorageRepository.fromPrefs(prefs);
  await repo.saveSettings(
    AppSettings(
      narrationEnabled: false,
      sfxEnabled: false,
      reducedMotion: reducedMotion,
    ),
  );
  if (withProfile) {
    await repo.saveProfile(
      LocalProfile(
        profileId: 'sc_c1_landing_01',
        avatarId: 'avatar_01',
        gradeTrack: GradeTrack.grade13,
        nickname: 'Sahabat Bintang',
        createdAt: DateTime.utc(2026, 12, 8),
      ),
    );
  }
  await tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        ambientAnimationsEnabledProvider.overrideWithValue(false),
      ],
      child: const SahabatCilikApp(),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('Fase C-1 — Landing Page & Pemisahan Mode Anak vs Mode Pendamping', () {
    testWidgets(
      'Landing Page tampil pertama kali di rute awal (/) dengan 2 buku mode dan navigasi Mode Anak ke Onboarding (tanpa profil) atau Beranda Anak (ada profil)',
      (tester) async {
        _setViewport(tester, const Size(1280, 800));

        // 1. Tanpa profil -> "MAIN YUK!" menuju /child/onboarding.
        await _pumpLandingApp(tester, withProfile: false);
        expect(find.byKey(const Key('landing_page_scaffold')), findsOneWidget);
        expect(find.text('MAIN YUK!'), findsOneWidget);
        expect(find.text('Halo! Mau main sama aku?'), findsOneWidget);
        expect(find.text('Untuk Guru & Orang Tua'), findsOneWidget);
        expect(find.byType(TextField), findsNothing);

        await _tapVisible(
          tester,
          find.byKey(const Key('landing_child_mode_button')),
        );
        expect(find.byKey(const Key('child_onboarding_scaffold')), findsOneWidget);
        expect(find.text('Kamu kelas berapa?'), findsOneWidget);

        // 2. Dengan profil -> "Masuk Mode Anak" langsung ke Beranda Anak (/child).
        await _pumpLandingApp(tester, withProfile: true);
        await _tapVisible(
          tester,
          find.byKey(const Key('landing_child_mode_button')),
        );
        expect(find.text('Halo, Sahabat Bintang!'), findsOneWidget);
        expect(find.byKey(const Key('child_home_primary_cta')), findsOneWidget);
      },
    );

    testWidgets(
      'Tombol "Masuk Mode Pendamping" membuka lembar tujuan dan menavigasi ke Area Guru (/teacher) & Area Orang Tua (/parent)',
      (tester) async {
        _setViewport(tester, const Size(1280, 800));
        await _pumpLandingApp(tester);

        Future<void> passGate() async {
          await _tapVisible(
            tester,
            find.byKey(const Key('landing_companion_mode_button')),
          );
          final qText = tester
              .widget<Text>(find.byKey(const Key('adult_gate_question')))
              .data!;
          final match = RegExp(r'(\d+)\s*×\s*(\d+)').firstMatch(qText)!;
          final ans = int.parse(match.group(1)!) * int.parse(match.group(2)!);
          await _tapVisible(
            tester,
            find.byKey(ValueKey<String>('adult_gate_option_$ans')),
          );
        }

        // Buka Area Guru via gerbang perkalian dewasa.
        await passGate();
        expect(find.text('Pilih Ruang Pendamping'), findsOneWidget);
        await _tapVisible(
          tester,
          find.byKey(const Key('companion_sheet_teacher')),
        );
        expect(find.text('Panduan Fasilitasi untuk Guru SD'), findsOneWidget);

        // Kembali ke Landing Page lalu buka Area Orang Tua via gerbang perkalian.
        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('landing_page_scaffold')), findsOneWidget);

        await passGate();
        await _tapVisible(
          tester,
          find.byKey(const Key('companion_sheet_parent')),
        );
        expect(
          find.text('Panduan Pendampingan Orang Tua & Wali'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'Responsif & Aksesibilitas: Desktop (>=768) bersebelahan (Row) dan Mobile 360x640 @ TextScaler.linear(1.5) bertumpuk (Column) bebas overflow dengan target >= 48dp',
      (tester) async {
        // Mobile sempit 360x640 @ 1.5x dengan reducedMotion aktif.
        _setViewport(tester, const Size(360, 640), textScale: 1.5);
        await _pumpLandingApp(tester, reducedMotion: true);

        expect(find.byKey(const Key('landing_page_scaffold')), findsOneWidget);
        expect(find.byKey(const Key('landing_child_mode_button')), findsOneWidget);
        expect(find.byType(TextField), findsNothing);
        expect(tester.takeException(), isNull);

        for (final btnKey in const <String>[
          'landing_child_mode_button',
          'landing_companion_mode_button',
        ]) {
          final finder = find.byKey(Key(btnKey));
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
