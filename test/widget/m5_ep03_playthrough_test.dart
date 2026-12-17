import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sahabat_cilik/app/providers/app_providers.dart';
import 'package:sahabat_cilik/app/theme/app_theme.dart';
import 'package:sahabat_cilik/data/local_storage/local_storage_models.dart';
import 'package:sahabat_cilik/data/repositories/local_storage_repository.dart';
import 'package:sahabat_cilik/features/child/story_player/story_player_page.dart';
import 'package:sahabat_cilik/game_engine/models/grade_track.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/fake_audio_service.dart';

Future<void> _tapVisible(WidgetTester tester, Finder finder) async {
  expect(finder, findsOneWidget);
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<({SharedPreferences prefs, FakeAudioService audio})> _seedEp03Child({
  required String grade,
  required GradeTrack track,
  StorySession? resumeSession,
}) async {
  SharedPreferences.setMockInitialValues(<String, Object>{});
  final prefs = await SharedPreferences.getInstance();
  final repo = SharedPreferencesStorageRepository.fromPrefs(prefs);
  final profileId = 'sc_m5_g$grade';
  await repo.saveProfile(
    LocalProfile(
      profileId: profileId,
      avatarId: 'avatar_01',
      gradeTrack: track,
      grade: grade,
      nickname: 'Nadia',
      createdAt: DateTime.utc(2026, 6, 1),
    ),
  );
  await repo.saveSettings(
    const AppSettings(
      narrationEnabled: true,
      sfxEnabled: false,
      reducedMotion: true,
    ),
  );
  for (final epId in const <String>['ep01', 'ep02']) {
    await repo.saveProgress(
      EpisodeProgress(
        profileId: profileId,
        episodeId: epId,
        gradeTrack: track,
        status: EpisodeStatus.completed,
        completedAt: DateTime.utc(2026, 6, 1),
      ),
    );
  }
  if (resumeSession != null) {
    await repo.saveCheckpoint(resumeSession);
  }
  return (prefs: prefs, audio: FakeAudioService());
}

void main() {
  group('M5 — Episode 03 Playthrough, Reward Idempotent, Resume, & Responsif', () {
    testWidgets(
      'Playthrough lengkap 3 pilihan jalur grade_1_3 (Kelas 1 & 3) + deteksi '
      'Upstander/Empathy + reward sticker_buku_ceria tepat 1x (idempotent) + '
      'tombol Listen di setiap node + bebas overflow 360x640 @ 1.0x & 1.5x',
      (tester) async {
        for (final cfg
            in const <
              ({
                String grade,
                String choiceId,
                double scale,
                String expectedVariantSnippet,
              })
            >[
              (
                grade: '1',
                choiceId: 'a',
                scale: 1.0,
                expectedVariantSnippet: 'menemani Bima membaca bersama',
              ),
              (
                grade: '1',
                choiceId: 'b',
                scale: 1.5,
                expectedVariantSnippet: 'mengembalikan buku kepada Bima',
              ),
              (
                grade: '3',
                choiceId: 'c',
                scale: 1.5,
                expectedVariantSnippet: 'menenangkan suasana dengan ramah',
              ),
            ]) {
          tester.view.physicalSize = const Size(360, 640);
          tester.view.devicePixelRatio = 1.0;

          final env = await _seedEp03Child(
            grade: cfg.grade,
            track: GradeTrack.grade13,
          );
          addTearDown(env.audio.dispose);

          await tester.pumpWidget(
            ProviderScope(
              key: UniqueKey(),
              overrides: [
                sharedPreferencesProvider.overrideWithValue(env.prefs),
                audioServiceProvider.overrideWithValue(env.audio),
                ambientAnimationsEnabledProvider.overrideWithValue(false),
              ],
              child: MaterialApp(
                theme: AppTheme.buildTheme(),
                builder: (context, child) => MediaQuery(
                  data: MediaQuery.of(context)
                      .copyWith(textScaler: TextScaler.linear(cfg.scale)),
                  child: child!,
                ),
                home: const StoryPlayerPage(
                  episodeId: 'ep03',
                  forceRestart: true,
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);

          // 1. Intro -> Listen button wajib ada + lokasi Perpustakaan Sekolah.
          expect(find.byKey(const Key('story_listen_button')), findsOneWidget);
          expect(find.text('Perpustakaan Sekolah'), findsWidgets);
          await _tapVisible(
            tester,
            find.byKey(const Key('story_intro_start_button')),
          );
          expect(tester.takeException(), isNull);

          // 2. Story setup
          expect(find.byKey(const Key('story_listen_button')), findsOneWidget);
          await _tapVisible(
            tester,
            find.byKey(const Key('story_scene_next_button')),
          );
          expect(tester.takeException(), isNull);

          // 3. Story conflict -> Kacamata Empati & Jurus Upstander dikenali!
          expect(find.byKey(const Key('story_listen_button')), findsOneWidget);
          expect(
            find.byKey(const Key('story_empathy_lens_button')),
            findsOneWidget,
          );
          expect(
            find.byKey(const Key('story_upstander_button')),
            findsOneWidget,
          );
          await _tapVisible(
            tester,
            find.byKey(const Key('story_scene_next_button')),
          );
          expect(tester.takeException(), isNull);

          // 4. Emotion sticker board (v2)
          expect(find.byKey(const Key('story_listen_button')), findsOneWidget);
          await _tapVisible(
            tester,
            find.byKey(const Key('emotion_sticker_sedih')),
          );
          await _tapVisible(
            tester,
            find.byKey(const Key('emotion_board_confirm')),
          );
          await _tapVisible(
            tester,
            find.byKey(const Key('emotion_sticker_next_button')),
          );
          expect(tester.takeException(), isNull);

          // 5. Choice -> 3 pilihan + tombol Listen
          expect(find.byKey(const Key('story_listen_button')), findsOneWidget);
          await _tapVisible(
            tester,
            find.byKey(Key('choice_button_${cfg.choiceId}')),
          );
          expect(tester.takeException(), isNull);

          // 6. Consequence -> varian sesuai pilihan + tombol Listen
          expect(find.byKey(const Key('story_listen_button')), findsOneWidget);
          expect(find.textContaining(cfg.expectedVariantSnippet), findsWidgets);
          await _tapVisible(
            tester,
            find.byKey(const Key('story_consequence_next_button')),
          );
          expect(tester.takeException(), isNull);

          // 7. Feedback -> tombol Listen
          expect(find.byKey(const Key('story_listen_button')), findsOneWidget);
          await _tapVisible(
            tester,
            find.byKey(const Key('story_feedback_next_button')),
          );
          expect(tester.takeException(), isNull);

          // 8. Ending -> reward tepat 1x, label Ulangi Episode 03, & GardenState unlock!
          expect(find.byKey(const Key('story_listen_button')), findsOneWidget);
          expect(find.text('Membaca Bersama dengan Gembira'), findsOneWidget);
          expect(find.text('Ulangi Episode 03'), findsOneWidget);
          expect(tester.takeException(), isNull);

          final repo = SharedPreferencesStorageRepository.fromPrefs(env.prefs);
          final ledger = (await repo.readRewardLedger()).data ?? const [];
          final ep03Entries = ledger
              .where((e) => e.sourceEpisodeId == 'ep03')
              .toList();
          expect(ep03Entries.length, 1);
          expect(ep03Entries.first.rewardId, 'sticker_buku_ceria');

          final garden = (await repo.readGardenState()).data!;
          expect(garden.isUnlocked('sticker_buku_ceria'), isTrue);

          final rawGardenEnvelope = jsonDecode(
            env.prefs.getString(LocalStorageKeys.gardenState)!,
          ) as Map<String, dynamic>;
          final data = rawGardenEnvelope['data'] as Map<String, dynamic>;
          expect(
            data.keys.toSet(),
            equals(const <String>{'unlockedStickerIds', 'placedStickers'}),
          );
        }

        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      },
    );

    testWidgets(
      'Playthrough lengkap 3 pilihan jalur grade_4_6 (Kelas 5) + ClueHunt + '
      'Reflection + deteksi Upstander/Empathy + reward sticker_lampu_belajar '
      'tepat 1x + bebas overflow 360x640 @ 1.0x & 1.5x',
      (tester) async {
        for (final cfg
            in const <
              ({String choiceId, double scale, String expectedVariantSnippet})
            >[
              (
                choiceId: 'a',
                scale: 1.0,
                expectedVariantSnippet:
                    'lipatan kertas yang memang sudah usang',
              ),
              (
                choiceId: 'b',
                scale: 1.5,
                expectedVariantSnippet: 'teguranmu yang sopan',
              ),
              (
                choiceId: 'c',
                scale: 1.5,
                expectedVariantSnippet: 'menemani Bima menghampiri Bu Sari',
              ),
            ]) {
          tester.view.physicalSize = const Size(360, 640);
          tester.view.devicePixelRatio = 1.0;

          final env = await _seedEp03Child(
            grade: '5',
            track: GradeTrack.grade46,
          );
          addTearDown(env.audio.dispose);

          await tester.pumpWidget(
            ProviderScope(
              key: UniqueKey(),
              overrides: [
                sharedPreferencesProvider.overrideWithValue(env.prefs),
                audioServiceProvider.overrideWithValue(env.audio),
                ambientAnimationsEnabledProvider.overrideWithValue(false),
              ],
              child: MaterialApp(
                theme: AppTheme.buildTheme(),
                builder: (context, child) => MediaQuery(
                  data: MediaQuery.of(context)
                      .copyWith(textScaler: TextScaler.linear(cfg.scale)),
                  child: child!,
                ),
                home: const StoryPlayerPage(
                  episodeId: 'ep03',
                  forceRestart: true,
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);

          // 1. Intro
          expect(find.byKey(const Key('story_listen_button')), findsOneWidget);
          await _tapVisible(
            tester,
            find.byKey(const Key('story_intro_start_button')),
          );
          expect(tester.takeException(), isNull);

          // 2. Story setup
          expect(find.byKey(const Key('story_listen_button')), findsOneWidget);
          await _tapVisible(
            tester,
            find.byKey(const Key('story_scene_next_button')),
          );
          expect(tester.takeException(), isNull);

          // 3. Story conflict -> Kacamata Empati & Jurus Upstander dikenali!
          expect(find.byKey(const Key('story_listen_button')), findsOneWidget);
          expect(
            find.byKey(const Key('story_empathy_lens_button')),
            findsOneWidget,
          );
          expect(
            find.byKey(const Key('story_upstander_button')),
            findsOneWidget,
          );
          await _tapVisible(
            tester,
            find.byKey(const Key('story_scene_next_button')),
          );
          expect(tester.takeException(), isNull);

          // 4. Clue Hunt (3 petunjuk fakta & empati di perpustakaan)
          expect(find.byKey(const Key('story_listen_button')), findsOneWidget);
          await _tapVisible(
            tester,
            find.byKey(const Key('clue_pin_clue_lipatan_lama')),
          );
          await _tapVisible(
            tester,
            find.byKey(const Key('clue_pin_clue_ekspresi_bima')),
          );
          await _tapVisible(
            tester,
            find.byKey(const Key('clue_pin_clue_kursi_menjauh')),
          );
          await _tapVisible(
            tester,
            find.byKey(const Key('clue_hunt_next_button')),
          );
          expect(tester.takeException(), isNull);

          // 5. Choice
          expect(find.byKey(const Key('story_listen_button')), findsOneWidget);
          await _tapVisible(
            tester,
            find.byKey(Key('choice_button_${cfg.choiceId}')),
          );
          expect(tester.takeException(), isNull);

          // 6. Consequence -> varian sesuai pilihan
          expect(find.byKey(const Key('story_listen_button')), findsOneWidget);
          expect(find.textContaining(cfg.expectedVariantSnippet), findsWidgets);
          await _tapVisible(
            tester,
            find.byKey(const Key('story_consequence_next_button')),
          );
          expect(tester.takeException(), isNull);

          // 7. Feedback
          expect(find.byKey(const Key('story_listen_button')), findsOneWidget);
          await _tapVisible(
            tester,
            find.byKey(const Key('story_feedback_next_button')),
          );
          expect(tester.takeException(), isNull);

          // 8. Reflection
          expect(find.byKey(const Key('story_listen_button')), findsOneWidget);
          await _tapVisible(
            tester,
            find.byKey(Key('reflection_option_${cfg.choiceId}')),
          );
          await _tapVisible(
            tester,
            find.byKey(const Key('reflection_continue_button')),
          );
          expect(tester.takeException(), isNull);

          // 9. Ending -> reward tepat 1x & stiker lampu_belajar terbuka!
          expect(find.byKey(const Key('story_listen_button')), findsOneWidget);
          expect(find.text('Penjaga Keadilan di Perpustakaan'), findsOneWidget);
          expect(find.text('Ulangi Episode 03'), findsOneWidget);
          expect(tester.takeException(), isNull);

          final repo = SharedPreferencesStorageRepository.fromPrefs(env.prefs);
          final ledger = (await repo.readRewardLedger()).data ?? const [];
          final ep03Entries = ledger
              .where((e) => e.sourceEpisodeId == 'ep03')
              .toList();
          expect(ep03Entries.length, 1);
          expect(ep03Entries.first.rewardId, 'sticker_lampu_belajar');

          final garden = (await repo.readGardenState()).data!;
          expect(garden.isUnlocked('sticker_lampu_belajar'), isTrue);
        }

        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      },
    );

    testWidgets(
      'Resume checkpoint Ep03 (sessionFlags kosong) menampilkan teks dasar netral secara aman',
      (tester) async {
        final env = await _seedEp03Child(
          grade: '5',
          track: GradeTrack.grade46,
          resumeSession: StorySession(
            profileId: 'sc_m5_g5',
            episodeId: 'ep03',
            gradeTrack: GradeTrack.grade46,
            currentNodeId: 'ep03_g46_consequence',
            contentVersion: 1,
            updatedAt: DateTime.utc(2026, 6, 1),
          ),
        );
        addTearDown(env.audio.dispose);

        await tester.pumpWidget(
          ProviderScope(
            key: UniqueKey(),
            overrides: [
              sharedPreferencesProvider.overrideWithValue(env.prefs),
              audioServiceProvider.overrideWithValue(env.audio),
              ambientAnimationsEnabledProvider.overrideWithValue(false),
            ],
            child: MaterialApp(
              theme: AppTheme.buildTheme(),
              home: const StoryPlayerPage(
                episodeId: 'ep03',
                forceRestart: false,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.byKey(const Key('story_listen_button')), findsOneWidget);
        expect(
          find.textContaining('suasana di meja baca kembali jernih'),
          findsWidgets,
        );
        expect(
          find.byKey(const Key('story_consequence_next_button')),
          findsOneWidget,
        );
      },
    );
  });
}
