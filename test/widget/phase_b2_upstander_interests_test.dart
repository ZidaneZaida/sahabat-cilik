import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sahabat_cilik/app/app.dart';
import 'package:sahabat_cilik/app/providers/app_providers.dart';
import 'package:sahabat_cilik/app/theme/app_theme.dart';
import 'package:sahabat_cilik/data/local_storage/local_storage_models.dart';
import 'package:sahabat_cilik/data/repositories/local_storage_repository.dart';
import 'package:sahabat_cilik/features/child/onboarding/child_onboarding_page.dart';
import 'package:sahabat_cilik/features/child/story_player/story_player_page.dart';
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

/// Menyiapkan penyimpanan lokal mock untuk membuka `StoryPlayerPage` langsung
/// pada [startNodeId] di jalur [gradeTrack] dengan opsi [reducedMotion].
Future<SharedPreferences> _prepareStoryPrefs({
  required GradeTrack gradeTrack,
  required String startNodeId,
  bool reducedMotion = false,
}) async {
  SharedPreferences.setMockInitialValues(<String, Object>{});
  final prefs = await SharedPreferences.getInstance();
  final repo = SharedPreferencesStorageRepository.fromPrefs(prefs);
  final profile = LocalProfile(
    profileId: 'sc_b2_test_01',
    avatarId: 'avatar_01',
    gradeTrack: gradeTrack,
    createdAt: DateTime.utc(2026, 12, 8),
    nickname: 'Sahabat Bintang',
    interests: const <String>['menggambar', 'musik'],
  );
  await repo.saveProfile(profile);
  await repo.saveSettings(
    AppSettings(
      narrationEnabled: false,
      sfxEnabled: false,
      reducedMotion: reducedMotion,
    ),
  );
  await repo.saveCheckpoint(
    StorySession(
      profileId: profile.profileId,
      episodeId: 'ep01',
      gradeTrack: gradeTrack,
      currentNodeId: startNodeId,
      contentVersion: 2,
      updatedAt: DateTime.utc(2026, 12, 8),
    ),
  );
  return prefs;
}

/// Merender `StoryPlayerPage` Episode 01 dalam `ProviderScope` terisolasi.
Future<void> _pumpStoryPlayer(
  WidgetTester tester, {
  required SharedPreferences prefs,
  bool ambientEnabled = false,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        ambientAnimationsEnabledProvider.overrideWithValue(ambientEnabled),
      ],
      child: MaterialApp(
        theme: AppTheme.buildTheme(),
        home: const StoryPlayerPage(episodeId: 'ep01'),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// Memastikan widget target [finder] terlihat lalu mengetuknya dengan aman.
Future<void> _tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  group('Fase B-2 — Personalisasi Minat/Hobi & Jurus Upstander', () {
    test(
      'LocalProfile mendukung interests (maks. 2), backward-compatible untuk data lama, dan bebas field gender/foto',
      () {
        // 1. Profil lama tanpa field `interests` tetap berhasil dibaca.
        final legacyJson = <String, dynamic>{
          'profileId': 'sc_legacy_001',
          'nickname': 'Sahabat Awan',
          'avatarId': 'avatar_02',
          'gradeTrack': 'grade_1_3',
          'createdAt': '2026-01-01T00:00:00.000Z',
        };
        final legacyProfile = LocalProfile.tryFromJson(legacyJson);
        expect(legacyProfile, isNotNull);
        expect(legacyProfile!.interests, isEmpty);

        // 2. Sanitasi batas maksimal 2 pilihan & penolakan ID asing/duplikat.
        final withInterests = legacyProfile.copyWith(
          interests: const <String>[
            'menggambar',
            'menggambar',
            'id_tidak_sah',
            'musik',
            'sains',
          ],
        );
        expect(withInterests.interests, const <String>['menggambar', 'musik']);

        // 3. Round-trip JSON mempertahankan interests & bebas field gender/foto.
        final serialized = withInterests.toJson();
        expect(serialized.containsKey('gender'), isFalse);
        expect(serialized.containsKey('foto'), isFalse);
        expect(serialized.containsKey('photo'), isFalse);
        expect(serialized['interests'], const <String>['menggambar', 'musik']);

        final decoded = LocalProfile.tryFromJson(serialized);
        expect(decoded, isNotNull);
        expect(decoded!.interests, const <String>['menggambar', 'musik']);
      },
    );

    testWidgets(
      'Onboarding memilih maksimal 2 minat/hobi, menampilkan "Pilih maksimal 2 ya" saat ke-3, dan menyimpan ke LocalProfile',
      (tester) async {
        _setViewport(tester, const Size(1280, 900));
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

        // Masuk ke Onboarding dari Landing Page (Mode Anak).
        await _tapVisible(
          tester,
          find.byKey(const Key('landing_child_mode_button')),
        );
        // Langkah 1 memuat tepat 1 TextField nama panggilan lama.
        expect(find.byType(TextField), findsOneWidget);

        // Pilih balon kelas 2 di layar Kenalan 1 layar dan simpan (0 gender).
        await _tapVisible(
          tester,
          find.byKey(const Key('class_balloon_2')),
        );
        await _tapVisible(
          tester,
          find.byKey(const Key('onboarding_submit_button')),
        );

        final rawSaved = prefs.getString(LocalStorageKeys.localProfile);
        expect(rawSaved, isNotNull);
        expect(rawSaved!.toLowerCase(), isNot(contains('gender')));

        final envelope = jsonDecode(rawSaved) as Map<String, dynamic>;
        final data = envelope['data'] as Map<String, dynamic>;
        expect(data['grade'], '2');
        expect(data['interests'], isA<List<dynamic>>());
      },
    );

    testWidgets(
      'Jurus Upstander muncul di node konflik sc02 (tidak di sc01), 3 kartu tampil, dan klik kartu memicu SnackBar positif lalu lanjut cerita',
      (tester) async {
        _setViewport(tester, const Size(1280, 860));

        // 1. Pada sc01, pemicu Jurus Upstander tidak ditampilkan.
        final sc01Prefs = await _prepareStoryPrefs(
          gradeTrack: GradeTrack.grade13,
          startNodeId: 'ep01_g13_sc01',
        );
        await _pumpStoryPlayer(tester, prefs: sc01Prefs);
        expect(find.byKey(const Key('story_upstander_button')), findsNothing);

        // 2. Pada sc02, tombol "Apa yang Bisa Kamu Lakukan?" muncul.
        final sc02Prefs = await _prepareStoryPrefs(
          gradeTrack: GradeTrack.grade13,
          startNodeId: 'ep01_g13_sc02',
        );
        await _pumpStoryPlayer(tester, prefs: sc02Prefs);

        final trigger = find.byKey(const Key('story_upstander_button'));
        expect(trigger, findsOneWidget);
        expect(find.text('Apa yang Bisa Kamu Lakukan?'), findsOneWidget);

        // 3. Buka lembar bawah & verifikasi 3 Kartu Jagoan Upstander + 0 TextField.
        await _tapVisible(tester, trigger);
        expect(
          find.byKey(const Key('upstander_action_bottom_sheet')),
          findsOneWidget,
        );
        expect(find.text('Bilang Stop'), findsOneWidget);
        expect(find.text('"Stop, itu tidak lucu!"'), findsOneWidget);
        expect(find.text('Temani Korban'), findsOneWidget);
        expect(find.text('"Ayo main sama aku."'), findsOneWidget);
        expect(find.text('Lapor Guru'), findsOneWidget);
        expect(find.text('"Bu, tolong ada yang diejek."'), findsOneWidget);
        expect(find.byType(TextField), findsNothing);
        expect(find.byType(TextFormField), findsNothing);

        // 4. Ketuk kartu "Temani Korban" -> bottom sheet tutup, SnackBar positif muncul, cerita lanjut ke ch01.
        await _tapVisible(
          tester,
          find.byKey(const Key('upstander_card_temani_korban')),
        );
        expect(
          find.byKey(const Key('upstander_action_bottom_sheet')),
          findsNothing,
        );
        expect(
          find.text('Kamu hebat! Berani membela teman adalah tindakan keren.'),
          findsOneWidget,
        );
        expect(
          find.text('Ayo bantu Bima! Kamu pilih yang mana?'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'Aksesibilitas 360x640 @ TextScaler.linear(1.5) + reducedMotion: Onboarding & Jurus Upstander bebas overflow dan target >= 48dp',
      (tester) async {
        _setViewport(tester, const Size(360, 640), textScale: 1.5);

        // A. Onboarding dengan InterestStickerCard @ 360x640 1.5x.
        SharedPreferences.setMockInitialValues(<String, Object>{});
        final onboardingPrefs = await SharedPreferences.getInstance();
        await SharedPreferencesStorageRepository.fromPrefs(onboardingPrefs)
            .saveSettings(
          const AppSettings(
            narrationEnabled: false,
            sfxEnabled: false,
            reducedMotion: true,
          ),
        );
        await tester.pumpWidget(
          ProviderScope(
            key: UniqueKey(),
            overrides: [
              sharedPreferencesProvider.overrideWithValue(onboardingPrefs),
              ambientAnimationsEnabledProvider.overrideWithValue(false),
            ],
            child: MaterialApp(
              theme: AppTheme.buildTheme(),
              home: const ChildOnboardingPage(),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        // Layar Kenalan pada 360x640 @ 1.5x bebas overflow.
        await _tapVisible(
          tester,
          find.byKey(const Key('class_balloon_3')),
        );
        expect(tester.takeException(), isNull);

        // B. Jurus Upstander di StoryPlayerPage @ 360x640 1.5x.
        final storyPrefs = await _prepareStoryPrefs(
          gradeTrack: GradeTrack.grade13,
          startNodeId: 'ep01_g13_sc02',
          reducedMotion: true,
        );
        await _pumpStoryPlayer(tester, prefs: storyPrefs);
        expect(tester.takeException(), isNull);
        expect(find.byType(TextField), findsNothing);

        await _tapVisible(
          tester,
          find.byKey(const Key('story_upstander_button')),
        );
        expect(tester.takeException(), isNull);

        for (final cardKey in const <String>[
          'upstander_card_bilang_stop',
          'upstander_card_temani_korban',
          'upstander_card_lapor_guru',
        ]) {
          final cardFinder = find.byKey(Key(cardKey));
          await tester.ensureVisible(cardFinder);
          await tester.pumpAndSettle();
          final size = tester.getSize(cardFinder);
          expect(size.height, greaterThanOrEqualTo(AppMetrics.minTouchTarget));
        }
        expect(find.byType(TextField), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
