import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sahabat_cilik/app/providers/app_providers.dart';
import 'package:sahabat_cilik/app/router.dart';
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

Future<({SharedPreferences prefs, FakeAudioService audio})> _seedChild({
  required String grade,
  required GradeTrack track,
  bool completeEp01 = false,
  StorySession? resumeSession,
}) async {
  SharedPreferences.setMockInitialValues(<String, Object>{});
  final prefs = await SharedPreferences.getInstance();
  final repo = SharedPreferencesStorageRepository.fromPrefs(prefs);
  final profileId = 'sc_m4b_g$grade';
  await repo.saveProfile(
    LocalProfile(
      profileId: profileId,
      avatarId: 'avatar_01',
      gradeTrack: track,
      grade: grade,
      nickname: 'Budi',
      createdAt: DateTime.utc(2026, 5, 1),
    ),
  );
  await repo.saveSettings(
    const AppSettings(
      narrationEnabled: true,
      sfxEnabled: false,
      reducedMotion: true,
    ),
  );
  if (completeEp01) {
    await repo.saveProgress(
      EpisodeProgress(
        profileId: profileId,
        episodeId: 'ep01',
        gradeTrack: track,
        status: EpisodeStatus.completed,
        completedAt: DateTime.utc(2026, 5, 1),
      ),
    );
  }
  if (resumeSession != null) {
    await repo.saveCheckpoint(resumeSession);
  }
  final audio = FakeAudioService();
  return (prefs: prefs, audio: audio);
}

void main() {
  group('M4b — Peta Episode 02 Lock/Unlock, Playthrough 3 Pilihan, Resume, & Responsif', () {
    testWidgets(
      'Peta: Ep02 terkunci sebelum Ep01 selesai dan terbuka serta dapat dimainkan setelah Ep01 selesai',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        // 1. Sebelum Ep01 selesai -> ketuk map_node_ep02 menampilkan pesan terkunci.
        final locked = await _seedChild(
          grade: '2',
          track: GradeTrack.grade13,
          completeEp01: false,
        );
        addTearDown(locked.audio.dispose);

        await tester.pumpWidget(
          ProviderScope(
            key: UniqueKey(),
            overrides: [
              sharedPreferencesProvider.overrideWithValue(locked.prefs),
              audioServiceProvider.overrideWithValue(locked.audio),
              appInitialLocationProvider.overrideWithValue('/child/episodes'),
              ambientAnimationsEnabledProvider.overrideWithValue(false),
            ],
            child: Consumer(
              builder: (context, ref, _) => MaterialApp.router(
                theme: AppTheme.buildTheme(),
                routerConfig: ref.watch(appRouterProvider),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await _tapVisible(tester, find.byKey(const Key('map_node_ep02')));
        expect(find.textContaining('belum terbuka'), findsOneWidget);
        expect(find.byType(StoryPlayerPage), findsNothing);

        // 2. Setelah Ep01 selesai -> ketuk map_node_ep02 membuka StoryPlayerPage Ep02!
        final unlocked = await _seedChild(
          grade: '2',
          track: GradeTrack.grade13,
          completeEp01: true,
        );
        addTearDown(unlocked.audio.dispose);

        await tester.pumpWidget(
          ProviderScope(
            key: UniqueKey(),
            overrides: [
              sharedPreferencesProvider.overrideWithValue(unlocked.prefs),
              audioServiceProvider.overrideWithValue(unlocked.audio),
              appInitialLocationProvider.overrideWithValue('/child/episodes'),
              ambientAnimationsEnabledProvider.overrideWithValue(false),
            ],
            child: Consumer(
              builder: (context, ref, _) => MaterialApp.router(
                theme: AppTheme.buildTheme(),
                routerConfig: ref.watch(appRouterProvider),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await _tapVisible(tester, find.byKey(const Key('map_node_ep02')));
        expect(find.byType(StoryPlayerPage), findsOneWidget);
        expect(
          find.byKey(const Key('story_intro_start_button')),
          findsOneWidget,
        );
        expect(find.byKey(const Key('story_listen_button')), findsOneWidget);
      },
    );

    testWidgets(
      'Playthrough lengkap 3 pilihan jalur grade_1_3 (Kelas 1 & 3) + reward tepat 1x + tombol Listen di setiap node + bebas overflow 360x640 @ 1.0x & 1.5x',
      (tester) async {
        for (final cfg
            in const <({String grade, String choiceId, double scale})>[
              (grade: '1', choiceId: 'a', scale: 1.0),
              (grade: '1', choiceId: 'b', scale: 1.5),
              (grade: '3', choiceId: 'c', scale: 1.5),
            ]) {
          tester.view.physicalSize = const Size(360, 640);
          tester.view.devicePixelRatio = 1.0;

          final env = await _seedChild(
            grade: cfg.grade,
            track: GradeTrack.grade13,
            completeEp01: true,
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
                  episodeId: 'ep02',
                  forceRestart: true,
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);

          // 1. Intro -> Listen button wajib ada
          expect(find.byKey(const Key('story_listen_button')), findsOneWidget);
          await _tapVisible(
            tester,
            find.byKey(const Key('story_intro_start_button')),
          );
          expect(tester.takeException(), isNull);

          // 2. Story setup -> Listen button wajib ada
          expect(find.byKey(const Key('story_listen_button')), findsOneWidget);
          await _tapVisible(
            tester,
            find.byKey(const Key('story_scene_next_button')),
          );
          expect(tester.takeException(), isNull);

          // 3. Story conflict -> Listen button wajib ada
          expect(find.byKey(const Key('story_listen_button')), findsOneWidget);
          await _tapVisible(
            tester,
            find.byKey(const Key('story_scene_next_button')),
          );
          expect(tester.takeException(), isNull);

          // 4. Emotion sticker board (v2) -> Listen button wajib ada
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

          // 5. Choice -> Listen button + 3 pilihan + tombol Aku belum berani
          expect(find.byKey(const Key('story_listen_button')), findsOneWidget);
          expect(
            find.byKey(const Key('story_not_brave_yet_button')),
            findsOneWidget,
          );
          await _tapVisible(
            tester,
            find.byKey(Key('choice_button_${cfg.choiceId}')),
          );
          expect(tester.takeException(), isNull);

          // 6. Consequence -> Listen button wajib ada
          expect(find.byKey(const Key('story_listen_button')), findsOneWidget);
          await _tapVisible(
            tester,
            find.byKey(const Key('story_consequence_next_button')),
          );
          expect(tester.takeException(), isNull);

          // 7. Feedback -> Listen button wajib ada
          expect(find.byKey(const Key('story_listen_button')), findsOneWidget);
          await _tapVisible(
            tester,
            find.byKey(const Key('story_feedback_next_button')),
          );
          expect(tester.takeException(), isNull);

          // 8. Ending -> Listen button wajib ada, reward tercatat tepat 1x!
          expect(find.byKey(const Key('story_listen_button')), findsOneWidget);
          expect(find.text('Ayunan Milik Bersama'), findsOneWidget);

          final repo = SharedPreferencesStorageRepository.fromPrefs(env.prefs);
          final ledger = (await repo.readRewardLedger()).data ?? const [];
          final ep02Entries = ledger
              .where((e) => e.sourceEpisodeId == 'ep02')
              .toList();
          expect(ep02Entries.length, 1);
          expect(ep02Entries.first.rewardId, 'sticker_ayunan_ceria');
        }

        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      },
    );

    testWidgets(
      'Playthrough lengkap 3 pilihan jalur grade_4_6 (Kelas 5) + ClueHunt + Reflection + stiker bola_kebersamaan unlock idempotent + bebas overflow 360x640 @ 1.0x & 1.5x',
      (tester) async {
        for (final cfg in const <({String choiceId, double scale})>[
          (choiceId: 'a', scale: 1.0),
          (choiceId: 'b', scale: 1.5),
          (choiceId: 'c', scale: 1.5),
        ]) {
          tester.view.physicalSize = const Size(360, 640);
          tester.view.devicePixelRatio = 1.0;

          final env = await _seedChild(
            grade: '5',
            track: GradeTrack.grade46,
            completeEp01: true,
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
                  episodeId: 'ep02',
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

          // 2. Setup
          expect(find.byKey(const Key('story_listen_button')), findsOneWidget);
          await _tapVisible(
            tester,
            find.byKey(const Key('story_scene_next_button')),
          );

          // 3. Conflict (dengan tombol Upstander prominent Kelas 5!)
          expect(find.byKey(const Key('story_listen_button')), findsOneWidget);
          expect(
            find.byKey(const Key('story_upstander_button')),
            findsOneWidget,
          );
          await _tapVisible(
            tester,
            find.byKey(const Key('story_scene_next_button')),
          );

          // 4. Clue Hunt (3 tanda pengucilan)
          expect(find.byKey(const Key('story_listen_button')), findsOneWidget);
          await _tapVisible(
            tester,
            find.byKey(const Key('clue_pin_clue_ekspresi_bima')),
          );
          await _tapVisible(
            tester,
            find.byKey(const Key('clue_pin_clue_jarak_berdiri')),
          );
          await _tapVisible(
            tester,
            find.byKey(const Key('clue_pin_clue_tangan_gelisah')),
          );
          await _tapVisible(
            tester,
            find.byKey(const Key('clue_hunt_next_button')),
          );

          // 5. Choice
          expect(find.byKey(const Key('story_listen_button')), findsOneWidget);
          await _tapVisible(
            tester,
            find.byKey(Key('choice_button_${cfg.choiceId}')),
          );

          // 6. Consequence
          expect(find.byKey(const Key('story_listen_button')), findsOneWidget);
          await _tapVisible(
            tester,
            find.byKey(const Key('story_consequence_next_button')),
          );

          // 7. Feedback
          expect(find.byKey(const Key('story_listen_button')), findsOneWidget);
          await _tapVisible(
            tester,
            find.byKey(const Key('story_feedback_next_button')),
          );

          // 8. Reflection (promoteReflection=true untuk Kelas 5!)
          expect(find.byKey(const Key('story_listen_button')), findsOneWidget);
          expect(
            find.byKey(const Key('reflection_promoted_badge')),
            findsOneWidget,
          );
          await _tapVisible(
            tester,
            find.byKey(const Key('reflection_option_ref_ajak_gabung')),
          );
          await _tapVisible(
            tester,
            find.byKey(const Key('reflection_continue_button')),
          );

          // 9. Ending -> reward tepat 1x & stiker bola_kebersamaan terbuka di GardenState!
          expect(find.byKey(const Key('story_listen_button')), findsOneWidget);
          expect(find.text('Pembela di Lapangan Bola'), findsOneWidget);
          expect(tester.takeException(), isNull);

          final repo = SharedPreferencesStorageRepository.fromPrefs(env.prefs);
          final ledger = (await repo.readRewardLedger()).data ?? const [];
          final ep02Entries = ledger
              .where((e) => e.sourceEpisodeId == 'ep02')
              .toList();
          expect(ep02Entries.length, 1);
          expect(ep02Entries.first.rewardId, 'sticker_bola_kebersamaan');

          final garden = (await repo.readGardenState()).data!;
          expect(
            garden.isUnlocked(GardenStickerCatalog.bolaKebersamaanId),
            isTrue,
          );
          // Verifikasi bentuk JSON tersimpan tidak berubah.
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
      'Resume checkpoint Ep02 (sessionFlags kosong) menampilkan teks dasar netral secara aman',
      (tester) async {
        final env = await _seedChild(
          grade: '4',
          track: GradeTrack.grade46,
          completeEp01: true,
          resumeSession: StorySession(
            profileId: 'sc_m4b_g4',
            episodeId: 'ep02',
            gradeTrack: GradeTrack.grade46,
            currentNodeId: 'ep02_g46_consequence',
            contentVersion: 1,
            updatedAt: DateTime.utc(2026, 5, 1),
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
                episodeId: 'ep02',
                forceRestart: false,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.byKey(const Key('story_listen_button')), findsOneWidget);
        expect(
          find.byKey(const Key('story_consequence_next_button')),
          findsOneWidget,
        );
      },
    );
  });
}
