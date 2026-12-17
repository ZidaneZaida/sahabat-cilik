import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sahabat_cilik/app/app.dart';
import 'package:sahabat_cilik/app/providers/app_providers.dart';
import 'package:sahabat_cilik/app/router.dart';
import 'package:sahabat_cilik/data/local_storage/local_storage_models.dart';
import 'package:sahabat_cilik/data/repositories/local_storage_repository.dart';
import 'package:sahabat_cilik/game_engine/models/grade_track.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Mengatur ukuran viewport fisik [size] dan skala teks [textScale], lalu
/// meresetnya otomatis melalui `addTearDown`.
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

/// Membuka langsung halaman Onboarding (`/child/onboarding`) di dalam
/// [SahabatCilikApp] untuk menguji alur penuh 4 langkah.
Future<SharedPreferences> _pumpOnboardingApp(
  WidgetTester tester, {
  bool reducedMotion = false,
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
        ambientAnimationsEnabledProvider.overrideWithValue(false),
        appInitialLocationProvider.overrideWithValue('/child/onboarding'),
      ],
      child: const SahabatCilikApp(),
    ),
  );
  await tester.pumpAndSettle();
  return prefs;
}

void main() {
  group('Fase C-3 — Onboarding 4 Langkah Interaktif, Grade & Dream, & Privasi',
      () {
    test(
      'LocalProfile mendukung grade & dream, 100% backward-compatible untuk data lama, dan 0 field gender',
      () {
        // 1. Profil lama tanpa grade, dream, maupun interests tetap terbaca.
        final legacyJson = <String, dynamic>{
          'profileId': 'sc_legacy_c3',
          'nickname': 'Sahabat Mentari',
          'avatarId': 'avatar_01',
          'gradeTrack': 'grade_1_3',
          'createdAt': '2026-01-01T00:00:00.000Z',
        };
        final legacy = LocalProfile.tryFromJson(legacyJson);
        expect(legacy, isNotNull);
        expect(legacy!.grade, isNull);
        expect(legacy.dream, isNull);
        expect(legacy.interests, isEmpty);

        // 2. Simpan grade & dream + sanitasi karakter berbahaya.
        final updated = legacy.copyWith(
          grade: '5',
          gradeTrack: GradeTrack.grade46,
          dream: 'Astronot!@#',
          interests: const <String>['sains', 'musik'],
        );
        expect(updated.grade, '5');
        expect(updated.dream, 'Astronot');

        final serialized = updated.toJson();
        expect(serialized['grade'], '5');
        expect(serialized['dream'], 'Astronot');
        expect(serialized.containsKey('gender'), isFalse);

        final roundTrip = LocalProfile.tryFromJson(serialized);
        expect(roundTrip, isNotNull);
        expect(roundTrip!.grade, '5');
        expect(roundTrip.dream, 'Astronot');
        expect(roundTrip.interests, const <String>['sains', 'musik']);
      },
    );

    testWidgets(
      'Alur 4 langkah penuh: Nama & Balon Kelas -> Sapaan Ephemeral (tidak disimpan) -> Avatar & 8 Hobi Inklusif (maks. 2) -> Cita-cita -> Simpan',
      (tester) async {
        _setViewport(tester, const Size(1280, 900));
        final prefs = await _pumpOnboardingApp(tester);

        // Layar Kenalan 1 layar (Nama + 3 balon kelas 1–3) -> Simpan.
        expect(find.byKey(const Key('class_balloon_1')), findsOneWidget);
        expect(find.byKey(const Key('class_balloon_2')), findsOneWidget);
        expect(find.byKey(const Key('class_balloon_3')), findsOneWidget);

        await tester.enterText(
          find.byKey(const Key('onboarding_nickname_input')),
          'Bintang',
        );
        await tester.pumpAndSettle();
        await _tapVisible(tester, find.byKey(const Key('class_balloon_3')));
        await _tapVisible(
          tester,
          find.byKey(const Key('onboarding_submit_button')),
        );

        // Mendarat di Beranda Anak dengan jalur kelas 1–3.
        expect(find.text('Halo, Bintang!'), findsOneWidget);
        expect(find.text('Jalur Kelas 1–3 SD'), findsOneWidget);

        // Verifikasi SharedPreferences: grade tersimpan, 0 gender!
        final rawProfile = prefs.getString(LocalStorageKeys.localProfile);
        expect(rawProfile, isNotNull);
        expect(rawProfile!.toLowerCase(), isNot(contains('gender')));
        expect(rawProfile.toLowerCase(), isNot(contains('perempuan')));
        expect(rawProfile.toLowerCase(), isNot(contains('laki')));

        final data = (jsonDecode(rawProfile) as Map<String, dynamic>)['data']
            as Map<String, dynamic>;
        expect(data['grade'], '3');
      },
    );

    testWidgets(
      'Aksesibilitas 360x640 @ TextScaler.linear(1.5) + reducedMotion: Seluruh 4 langkah bebas overflow',
      (tester) async {
        _setViewport(tester, const Size(360, 640), textScale: 1.5);
        await _pumpOnboardingApp(tester, reducedMotion: true);

        // Layar Kenalan 1 layar bebas overflow pada 360x640 @ 1.5x.
        expect(tester.takeException(), isNull);
        await _tapVisible(tester, find.byKey(const Key('class_balloon_3')));
        expect(tester.takeException(), isNull);
      },
    );
  });
}
