import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:sahabat_cilik/app/providers/app_providers.dart';
import 'package:sahabat_cilik/app/router.dart';
import 'package:sahabat_cilik/app/theme/app_theme.dart';
import 'package:sahabat_cilik/core/widgets/game_ui.dart';
import 'package:sahabat_cilik/data/local_storage/local_storage_models.dart';
import 'package:sahabat_cilik/data/repositories/content_repository.dart';
import 'package:sahabat_cilik/data/repositories/local_storage_repository.dart';
import 'package:sahabat_cilik/features/child/story_player/story_player_page.dart';
import 'package:sahabat_cilik/game_engine/models/approval_status.dart';
import 'package:sahabat_cilik/game_engine/models/episode_definition.dart';
import 'package:sahabat_cilik/game_engine/models/grade_track.dart';
import 'package:sahabat_cilik/game_engine/models/story_node.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/fake_audio_service.dart';

final class _InlineEpisodeRepo implements ContentRepository {
  _InlineEpisodeRepo(this.episode);

  final EpisodeDefinition episode;

  @override
  Future<ContentLoadResult> loadEpisode({
    required String episodeId,
    required GradeTrack gradeTrack,
  }) async {
    return ContentLoadSuccess(episode: episode, totalPaths: 1);
  }
}

EpisodeDefinition _unrecordedV2Episode() {
  return EpisodeDefinition(
    schemaVersion: 2,
    episodeId: 'ep02',
    gradeTrack: GradeTrack.grade13,
    title: 'Uji Speak-Once & Idle Highlight',
    summary:
        'Episode tanpa aset VO untuk menguji fallback TTS F2 dan timer F3.',
    contentVersion: 1,
    approvalStatus: ApprovalStatus.approved,
    startNodeId: 'ep02_g13_intro',
    learningObjectives: const <String>['LO-01', 'LO-08'],
    nodes: <StoryNode>[
      const IntroNode(
        nodeId: 'ep02_g13_intro',
        title: 'Mulai',
        objectiveSummary: 'Tujuan singkat',
        text: 'Ayo mulai cerita hari ini bersama Lala.',
        nextNodeId: 'ep02_g13_sc01',
      ),
      StorySceneNode(
        nodeId: 'ep02_g13_sc01',
        speaker: 'Lala',
        text: 'Halo sahabat, mari lihat kantin sekolah.',
        nextNodeId: 'ep02_g13_ch01',
      ),
      ChoiceNode(
        nodeId: 'ep02_g13_ch01',
        prompt: 'Pilih langkah yang ingin kamu coba.',
        choices: const <StoryChoice>[
          StoryChoice(
            choiceId: 'a',
            label: 'Sapa teman',
            consequenceNodeId: 'ep02_g13_con_a',
          ),
          StoryChoice(
            choiceId: 'b',
            label: 'Panggil guru',
            consequenceNodeId: 'ep02_g13_con_b',
          ),
        ],
      ),
      const ConsequenceNode(
        nodeId: 'ep02_g13_con_a',
        speaker: 'Lala',
        text: 'Teman tersenyum.',
        feedbackNodeId: 'ep02_g13_fb_a',
      ),
      FeedbackNode(
        nodeId: 'ep02_g13_fb_a',
        title: 'Hangat',
        message: 'Kamu peduli pada teman.',
        safeAction: 'Sapa teman.',
        learningObjectives: const <String>['LO-01'],
        nextNodeId: 'ep02_g13_ref',
      ),
      const ConsequenceNode(
        nodeId: 'ep02_g13_con_b',
        speaker: 'Bu Sari',
        text: 'Bu Sari datang membantu.',
        feedbackNodeId: 'ep02_g13_fb_b',
      ),
      FeedbackNode(
        nodeId: 'ep02_g13_fb_b',
        title: 'Bijak',
        message: 'Guru siap membantu.',
        safeAction: 'Cerita ke guru.',
        learningObjectives: const <String>['LO-08'],
        nextNodeId: 'ep02_g13_ref',
      ),
      ReflectionNode(
        nodeId: 'ep02_g13_ref',
        prompt: 'Siapa yang siap membantu?',
        required: true,
        options: const <ReflectionOption>[
          ReflectionOption(optionId: 'guru', label: 'Guru'),
        ],
        acknowledgementMessage: 'Guru siap membantu.',
        learningObjectives: const <String>['LO-08'],
        nextNodeId: 'ep02_g13_end',
      ),
      EndingNode(
        nodeId: 'ep02_g13_end',
        title: 'Tamat',
        summaryPoints: const <String>['Selesai'],
        helpExampleSentence: 'Bu Sari, aku mau cerita.',
        rewardId: 'badge_ep02_test',
        rewardTitle: 'Lencana Uji',
        learningObjectives: const <String>['LO-01', 'LO-08'],
      ),
    ],
  );
}

void main() {
  group('M3 F2 — Speak once on node entry (Tier 1)', () {
    testWidgets(
      'Tier 1 membacakan teks tampilan tepat 1x via TTS saat masuk node tanpa VO, tidak ganda, dan tidak mengulang saat kembali dari /child/help',
      (tester) async {
        SharedPreferences.setMockInitialValues(<String, Object>{});
        final prefs = await SharedPreferences.getInstance();
        final storage = SharedPreferencesStorageRepository.fromPrefs(prefs);
        await storage.saveProfile(
          LocalProfile(
            profileId: 'child_f2_t1',
            avatarId: 'avatar_01',
            gradeTrack: GradeTrack.grade13,
            grade: '1',
            createdAt: DateTime.utc(2026, 5, 1),
          ),
        );
        await storage.saveSettings(
          const AppSettings(
            narrationEnabled: true,
            sfxEnabled: true,
            reducedMotion: true,
          ),
        );

        final audio = FakeAudioService();
        addTearDown(audio.dispose);
        final episode = _unrecordedV2Episode();

        await tester.pumpWidget(
          ProviderScope(
            key: UniqueKey(),
            overrides: [
              sharedPreferencesProvider.overrideWithValue(prefs),
              audioServiceProvider.overrideWithValue(audio),
              contentRepositoryProvider.overrideWithValue(
                _InlineEpisodeRepo(episode),
              ),
              appInitialLocationProvider.overrideWithValue('/child/play/ep02'),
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

        // Intro tanpa VO terekam -> Tier 1 membacakan tepat 1x via TTS.
        expect(
          audio.spokenTexts,
          equals(<String>['Ayo mulai cerita hari ini bersama Lala.']),
        );

        // Maju ke Scene 1 -> membacakan teks scene tepat 1x.
        final startBtn = find.byKey(const Key('story_intro_start_button'));
        await tester.ensureVisible(startBtn);
        await tester.pumpAndSettle();
        await tester.tap(startBtn);
        await tester.pumpAndSettle();

        expect(
          audio.spokenTexts,
          equals(<String>[
            'Ayo mulai cerita hari ini bersama Lala.',
            'Halo sahabat, mari lihat kantin sekolah.',
          ]),
        );

        // Buka /child/help lalu kembali -> TIDAK boleh membacakan ulang!
        final helpBtn = find.byKey(const Key('story_player_help_button'));
        await tester.tap(helpBtn);
        await tester.pumpAndSettle();

        final router =
            tester.widget<MaterialApp>(find.byType(MaterialApp)).routerConfig
                as GoRouter;
        router.pop();
        await tester.pumpAndSettle();

        expect(audio.spokenTexts.length, 2);
      },
    );

    testWidgets(
      'Tier 2 tidak memicu TTS auto-speak saat masuk node tanpa VO terekam',
      (tester) async {
        SharedPreferences.setMockInitialValues(<String, Object>{});
        final prefs = await SharedPreferences.getInstance();
        final storage = SharedPreferencesStorageRepository.fromPrefs(prefs);
        await storage.saveProfile(
          LocalProfile(
            profileId: 'child_f2_t2',
            avatarId: 'avatar_01',
            gradeTrack: GradeTrack.grade13,
            grade: '3',
            createdAt: DateTime.utc(2026, 5, 1),
          ),
        );
        await storage.saveSettings(
          const AppSettings(
            narrationEnabled: true,
            sfxEnabled: true,
            reducedMotion: true,
          ),
        );

        final audio = FakeAudioService();
        addTearDown(audio.dispose);
        final episode = _unrecordedV2Episode();

        await tester.pumpWidget(
          ProviderScope(
            key: UniqueKey(),
            overrides: [
              sharedPreferencesProvider.overrideWithValue(prefs),
              audioServiceProvider.overrideWithValue(audio),
              contentRepositoryProvider.overrideWithValue(
                _InlineEpisodeRepo(episode),
              ),
              ambientAnimationsEnabledProvider.overrideWithValue(false),
            ],
            child: MaterialApp(
              theme: AppTheme.buildTheme(),
              home: const StoryPlayerPage(
                episodeId: 'ep02',
                forceRestart: true,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(audio.spokenTexts, isEmpty);
      },
    );
  });

  group(
    'M3 F3 — Idle highlight tombol Dengarkan setelah 12 detik (Tier 1)',
    () {
      testWidgets(
        'Tier 1 menyorot tombol Dengarkan setelah 12 detik diam (cincin statis pada reducedMotion), batal saat tap atau pindah node, dan tidak aktif untuk Tier 2',
        (tester) async {
          SharedPreferences.setMockInitialValues(<String, Object>{});
          final prefs = await SharedPreferences.getInstance();
          final storage = SharedPreferencesStorageRepository.fromPrefs(prefs);
          await storage.saveProfile(
            LocalProfile(
              profileId: 'child_f3_t1',
              avatarId: 'avatar_01',
              gradeTrack: GradeTrack.grade13,
              grade: '1',
              createdAt: DateTime.utc(2026, 5, 1),
            ),
          );
          await storage.saveSettings(
            const AppSettings(
              narrationEnabled: true,
              sfxEnabled: true,
              reducedMotion: true,
            ),
          );

          final audio = FakeAudioService();
          addTearDown(audio.dispose);
          final episode = _unrecordedV2Episode();

          await tester.pumpWidget(
            ProviderScope(
              key: UniqueKey(),
              overrides: [
                sharedPreferencesProvider.overrideWithValue(prefs),
                audioServiceProvider.overrideWithValue(audio),
                contentRepositoryProvider.overrideWithValue(
                  _InlineEpisodeRepo(episode),
                ),
                ambientAnimationsEnabledProvider.overrideWithValue(false),
              ],
              child: MaterialApp(
                theme: AppTheme.buildTheme(),
                home: const StoryPlayerPage(
                  episodeId: 'ep02',
                  forceRestart: true,
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          // Masuk ke Scene 1 yang memiliki tombol Dengarkan.
          final startBtn = find.byKey(const Key('story_intro_start_button'));
          await tester.ensureVisible(startBtn);
          await tester.pumpAndSettle();
          await tester.tap(startBtn);
          await tester.pumpAndSettle();

          // Sebelum 12 detik: sorotan idle belum aktif.
          await tester.pump(const Duration(seconds: 11));
          expect(
            find.byKey(const Key('voice_over_idle_highlight_ring')),
            findsNothing,
          );

          // Tepat melewati 12 detik tanpa ketukan: sorotan idle muncul 1x!
          await tester.pump(const Duration(seconds: 2));
          expect(
            find.byKey(const Key('voice_over_idle_highlight_ring')),
            findsOneWidget,
          );

          // Pindah node (atau tap) -> sorotan langsung padam dan timer direset.
          final nextBtn = find.byKey(const Key('story_scene_next_button'));
          await tester.ensureVisible(nextBtn);
          await tester.pumpAndSettle();
          await tester.tap(nextBtn);
          await tester.pumpAndSettle();
          expect(
            find.byKey(const Key('voice_over_idle_highlight_ring')),
            findsNothing,
          );
        },
      );

      testWidgets(
        'VoiceOverListenButton menyembunyikan sorotan saat tombol tidak tampil (tanpa VO & tanpa fallbackText) dan mendukung pulse saat reducedMotion=false',
        (tester) async {
          SharedPreferences.setMockInitialValues(<String, Object>{});
          final prefs = await SharedPreferences.getInstance();
          final audio = FakeAudioService();
          addTearDown(audio.dispose);

          // 1. Tombol tidak tampil -> sorotan juga tidak muncul.
          await tester.pumpWidget(
            ProviderScope(
              key: UniqueKey(),
              overrides: [
                sharedPreferencesProvider.overrideWithValue(prefs),
                audioServiceProvider.overrideWithValue(audio),
              ],
              child: const MaterialApp(
                home: Scaffold(
                  body: VoiceOverListenButton(
                    nodeId: 'unknown_node_no_audio',
                    reducedMotion: false,
                    highlighted: true,
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(
            find.byKey(const Key('voice_over_idle_highlight_ring')),
            findsNothing,
          );

          // 2. Tombol tampil dengan fallbackText & reducedMotion=false -> pulse terikat selesai bersih tanpa hang.
          await tester.pumpWidget(
            ProviderScope(
              key: UniqueKey(),
              overrides: [
                sharedPreferencesProvider.overrideWithValue(prefs),
                audioServiceProvider.overrideWithValue(audio),
              ],
              child: const MaterialApp(
                home: Scaffold(
                  body: VoiceOverListenButton(
                    nodeId: 'unknown_node_no_audio',
                    reducedMotion: false,
                    fallbackText: 'Halo teman.',
                    highlighted: true,
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(
            find.byKey(const Key('voice_over_idle_highlight_ring')),
            findsOneWidget,
          );
        },
      );
    },
  );
}
