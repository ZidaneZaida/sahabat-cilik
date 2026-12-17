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

final class _InlineRepo implements ContentRepository {
  _InlineRepo(this.episode);

  final EpisodeDefinition episode;

  @override
  Future<ContentLoadResult> loadEpisode({
    required String episodeId,
    required GradeTrack gradeTrack,
  }) async {
    return ContentLoadSuccess(episode: episode, totalPaths: 1);
  }
}

EpisodeDefinition _makeEpisode({
  GradeTrack track = GradeTrack.grade13,
  String sceneNodeId = 'ep02_g13_sc01',
}) {
  return EpisodeDefinition(
    schemaVersion: 2,
    episodeId: 'ep02',
    gradeTrack: track,
    title: 'Uji Speak Delay & Idle Hint',
    summary: 'Episode inline untuk uji M4a audio & idle timer.',
    contentVersion: 1,
    approvalStatus: ApprovalStatus.approved,
    startNodeId: 'ep02_intro',
    learningObjectives: const <String>['LO-01'],
    nodes: <StoryNode>[
      IntroNode(
        nodeId: 'ep02_intro',
        title: 'Mulai',
        objectiveSummary: 'Tujuan singkat',
        text: 'Pembuka cerita hari ini.',
        nextNodeId: sceneNodeId,
      ),
      StorySceneNode(
        nodeId: sceneNodeId,
        speaker: 'Lala',
        text: 'Halo sahabat, mari kita lihat suasana sekolah.',
        nextNodeId: 'ep02_end',
      ),
      EndingNode(
        nodeId: 'ep02_end',
        title: 'Tamat',
        summaryPoints: const <String>['Selesai'],
        helpExampleSentence: 'Bu Sari, tolong bantu.',
        rewardId: 'badge_ep02_test',
        rewardTitle: 'Lencana',
        learningObjectives: const <String>['LO-01'],
      ),
    ],
  );
}

Future<FakeAudioService> _pumpGradeStory(
  WidgetTester tester, {
  required String grade,
  required GradeTrack track,
  required EpisodeDefinition episode,
  bool withRouter = false,
  bool narrationEnabled = true,
}) async {
  SharedPreferences.setMockInitialValues(<String, Object>{});
  final prefs = await SharedPreferences.getInstance();
  final storage = SharedPreferencesStorageRepository.fromPrefs(prefs);
  await storage.saveProfile(
    LocalProfile(
      profileId: 'child_g$grade',
      avatarId: 'avatar_01',
      gradeTrack: track,
      grade: grade,
      createdAt: DateTime.utc(2026, 5, 1),
    ),
  );
  await storage.saveSettings(
    AppSettings(
      narrationEnabled: narrationEnabled,
      sfxEnabled: true,
      reducedMotion: true,
    ),
  );

  final audio = FakeAudioService();
  addTearDown(audio.dispose);

  await tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        audioServiceProvider.overrideWithValue(audio),
        contentRepositoryProvider.overrideWithValue(_InlineRepo(episode)),
        if (withRouter)
          appInitialLocationProvider.overrideWithValue('/child/play/ep02'),
        ambientAnimationsEnabledProvider.overrideWithValue(false),
      ],
      child: withRouter
          ? Consumer(
              builder: (context, ref, _) => MaterialApp.router(
                theme: AppTheme.buildTheme(),
                routerConfig: ref.watch(appRouterProvider),
              ),
            )
          : MaterialApp(
              theme: AppTheme.buildTheme(),
              home: const StoryPlayerPage(
                episodeId: 'ep02',
                forceRestart: true,
              ),
            ),
    ),
  );
  await tester.pumpAndSettle();
  return audio;
}

void main() {
  group('M4a — Auto-speak delay per kelas & anti double-speak', () {
    testWidgets(
      'Kelas 2 menunggu 1000 ms sebelum speak 1x, batal bila pindah node lebih cepat, dan idle hint muncul pada 10000 ms',
      (tester) async {
        final audio = await _pumpGradeStory(
          tester,
          grade: '2',
          track: GradeTrack.grade13,
          episode: _makeEpisode(),
        );

        // Pada t=0 ms (segera setelah masuk intro): Kelas 2 belum bicara.
        expect(audio.spokenTexts, isEmpty);

        // Lewati 1000 ms -> bicara tepat 1x untuk intro.
        await tester.pump(const Duration(milliseconds: 1050));
        expect(audio.spokenTexts, equals(<String>['Pembuka cerita hari ini.']));

        // Masuk ke Scene 1 -> belum bicara di 500 ms, lalu bicara tepat 1x di 1050 ms.
        final startBtn = find.byKey(const Key('story_intro_start_button'));
        await tester.ensureVisible(startBtn);
        await tester.pumpAndSettle();
        await tester.tap(startBtn);
        await tester.pumpAndSettle();

        await tester.pump(const Duration(milliseconds: 500));
        expect(audio.spokenTexts.length, 1);

        await tester.pump(const Duration(milliseconds: 600));
        expect(
          audio.spokenTexts,
          equals(<String>[
            'Pembuka cerita hari ini.',
            'Halo sahabat, mari kita lihat suasana sekolah.',
          ]),
        );

        // Idle hint Kelas 2 = 10000 ms (belum muncul di total 9.1s, muncul setelah melewati 10s).
        await tester.pump(const Duration(milliseconds: 8000));
        expect(
          find.byKey(const Key('voice_over_idle_highlight_ring')),
          findsNothing,
        );
        await tester.pump(const Duration(milliseconds: 1500));
        expect(
          find.byKey(const Key('voice_over_idle_highlight_ring')),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'Kelas 3 menunggu 3000 ms sebelum speak 1x, tidak mengulang setelah kembali dari /child/help, dan Kelas 4 manual (tidak auto-speak)',
      (tester) async {
        // 1. Kelas 3 dengan router -> speak setelah 3000 ms, tidak ulang setelah /child/help.
        final audioG3 = await _pumpGradeStory(
          tester,
          grade: '3',
          track: GradeTrack.grade13,
          episode: _makeEpisode(),
          withRouter: true,
        );

        expect(audioG3.spokenTexts, isEmpty);
        await tester.pump(const Duration(milliseconds: 2500));
        expect(audioG3.spokenTexts, isEmpty);

        await tester.pump(const Duration(milliseconds: 600));
        expect(
          audioG3.spokenTexts,
          equals(<String>['Pembuka cerita hari ini.']),
        );

        // Buka /child/help lalu kembali -> tidak membacakan ulang.
        await tester.tap(find.byKey(const Key('story_player_help_button')));
        await tester.pumpAndSettle();
        final router =
            tester.widget<MaterialApp>(find.byType(MaterialApp)).routerConfig
                as GoRouter;
        router.pop();
        await tester.pumpAndSettle();
        await tester.pump(const Duration(seconds: 4));
        expect(audioG3.spokenTexts.length, 1);

        // 2. Kelas 4 -> speakDelayMs = null (manual, tidak pernah auto-speak).
        final audioG4 = await _pumpGradeStory(
          tester,
          grade: '4',
          track: GradeTrack.grade46,
          episode: _makeEpisode(track: GradeTrack.grade46),
        );
        await tester.pump(const Duration(seconds: 5));
        expect(audioG4.spokenTexts, isEmpty);
      },
    );

    testWidgets(
      'VoiceOverHighlightScope mengekspos parameter opsional speakDelayMs dan idleHintMs',
      (tester) async {
        int? capturedSpeakDelay;
        int? capturedIdleHint;

        await tester.pumpWidget(
          MaterialApp(
            home: VoiceOverHighlightScope(
              highlighted: true,
              speakDelayMs: 1000,
              idleHintMs: 10000,
              child: Builder(
                builder: (context) {
                  final scope = VoiceOverHighlightScope.maybeOf(context);
                  capturedSpeakDelay = scope?.speakDelayMs;
                  capturedIdleHint = scope?.idleHintMs;
                  return const SizedBox.shrink();
                },
              ),
            ),
          ),
        );

        expect(capturedSpeakDelay, 1000);
        expect(capturedIdleHint, 10000);
      },
    );
  });
}
