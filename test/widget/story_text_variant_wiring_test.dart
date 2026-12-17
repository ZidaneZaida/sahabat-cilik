import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sahabat_cilik/app/providers/app_providers.dart';
import 'package:sahabat_cilik/app/theme/app_theme.dart';
import 'package:sahabat_cilik/core/audio/app_audio_assets.dart';
import 'package:sahabat_cilik/core/widgets/child_illustrations.dart';
import 'package:sahabat_cilik/data/local_storage/local_storage_models.dart';
import 'package:sahabat_cilik/data/repositories/content_repository.dart';
import 'package:sahabat_cilik/data/repositories/local_storage_repository.dart';
import 'package:sahabat_cilik/features/child/story_player/story_player_page.dart';
import 'package:sahabat_cilik/features/child/story_player/widgets/views/comic_speech_bubble.dart';
import 'package:sahabat_cilik/features/child/story_player/widgets/views/story_choice_view.dart';
import 'package:sahabat_cilik/features/child/story_player/widgets/views/story_feedback_view.dart';
import 'package:sahabat_cilik/features/child/story_player/widgets/views/story_scene_consequence_views.dart';
import 'package:sahabat_cilik/game_engine/models/approval_status.dart';
import 'package:sahabat_cilik/game_engine/models/episode_definition.dart';
import 'package:sahabat_cilik/game_engine/models/grade_track.dart';
import 'package:sahabat_cilik/game_engine/models/story_node.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/fake_audio_service.dart';

final class _InlineContentRepository implements ContentRepository {
  _InlineContentRepository(this.episode);

  final EpisodeDefinition episode;

  @override
  Future<ContentLoadResult> loadEpisode({
    required String episodeId,
    required GradeTrack gradeTrack,
  }) async {
    return ContentLoadSuccess(episode: episode, totalPaths: 1);
  }
}

Future<void> _pumpView(
  WidgetTester tester, {
  required FakeAudioService audio,
  required Widget child,
}) async {
  SharedPreferences.setMockInitialValues(<String, Object>{});
  final prefs = await SharedPreferences.getInstance();
  await SharedPreferencesStorageRepository.fromPrefs(prefs).saveSettings(
    const AppSettings(
      narrationEnabled: true,
      sfxEnabled: true,
      reducedMotion: true,
    ),
  );

  await tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        audioServiceProvider.overrideWithValue(audio),
        ambientAnimationsEnabledProvider.overrideWithValue(false),
      ],
      child: MaterialApp(
        theme: AppTheme.buildTheme(),
        home: Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: child,
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _pumpStoryPlayer(
  WidgetTester tester, {
  required FakeAudioService audio,
  required LocalProfile profile,
  required ContentRepository contentRepo,
  String episodeId = 'ep02',
}) async {
  SharedPreferences.setMockInitialValues(<String, Object>{});
  final prefs = await SharedPreferences.getInstance();
  final storage = SharedPreferencesStorageRepository.fromPrefs(prefs);
  await storage.saveProfile(profile);
  await storage.saveSettings(
    const AppSettings(
      narrationEnabled: true,
      sfxEnabled: true,
      reducedMotion: true,
    ),
  );

  await tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        audioServiceProvider.overrideWithValue(audio),
        contentRepositoryProvider.overrideWithValue(contentRepo),
        ambientAnimationsEnabledProvider.overrideWithValue(false),
      ],
      child: MaterialApp(
        theme: AppTheme.buildTheme(),
        home: StoryPlayerPage(episodeId: episodeId, forceRestart: true),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

EpisodeDefinition _buildTierTextEpisode({
  String sceneNodeId = 'ep01_g13_sc01',
}) {
  return EpisodeDefinition(
    schemaVersion: 2,
    episodeId: 'ep02',
    gradeTrack: GradeTrack.grade13,
    title: 'Uji Teks Singkat & Varian',
    summary: 'Episode inline untuk uji M2 Step 1.',
    contentVersion: 1,
    approvalStatus: ApprovalStatus.approved,
    startNodeId: 'ep02_intro',
    learningObjectives: const <String>['LO-01', 'LO-08'],
    nodes: <StoryNode>[
      IntroNode(
        nodeId: 'ep02_intro',
        title: 'Mulai',
        objectiveSummary: 'Tujuan singkat',
        text: 'Pembuka panjang.',
        setFlags: const <String>['helped_before'],
        nextNodeId: sceneNodeId,
      ),
      StorySceneNode(
        nodeId: sceneNodeId,
        speaker: 'Lala',
        text: 'Teks dasar adegan yang cukup panjang untuk kelas lebih tinggi.',
        shortText: 'Teks singkat adegan.',
        variants: const <StoryTextVariant>[
          StoryTextVariant(
            showIf: StoryFlagCondition(flag: 'helped_before'),
            text: 'Varian panjang karena kamu sudah menolong teman sebelumnya.',
            shortText: 'Kamu sudah menolong teman.',
          ),
        ],
        nextNodeId: 'ep02_ref',
      ),
      ReflectionNode(
        nodeId: 'ep02_ref',
        prompt: 'Siapa penolongmu?',
        required: true,
        options: const <ReflectionOption>[
          ReflectionOption(optionId: 'guru', label: 'Guru'),
        ],
        acknowledgementMessage: 'Guru siap mendengarkan.',
        learningObjectives: const <String>['LO-08'],
        nextNodeId: 'ep02_end',
      ),
      EndingNode(
        nodeId: 'ep02_end',
        title: 'Selesai',
        summaryPoints: const <String>['Ringkasan'],
        helpExampleSentence: 'Bu Sari, aku butuh bantuan.',
        rewardId: 'badge_ep02_test',
        rewardTitle: 'Lencana Uji',
        learningObjectives: const <String>['LO-01', 'LO-08'],
      ),
    ],
  );
}

void main() {
  const actors = <StageActor>[
    StageActor(
      character: StoryCharacterId.lala,
      expression: CharacterExpression.suportif,
    ),
  ];

  group('M2 Step 1 — Wiring shortText, variants, & aturan audio TTS vs WAV', () {
    testWidgets(
      'StorySceneView memakai varian & shortText, serta beralih ke TTS saat teks berbeda meski ada .wav',
      (tester) async {
        // Pastikan ep01_g13_sc01 memang punya aset .wav terekam.
        const recordedId = 'ep01_g13_sc01';
        expect(AppAudioAssets.voiceOverForNode(recordedId), isNotNull);

        final node = StorySceneNode(
          nodeId: recordedId,
          speaker: 'Lala',
          text: 'Teks dasar lengkap adegan cerita.',
          shortText: 'Teks singkat dasar.',
          variants: const <StoryTextVariant>[
            StoryTextVariant(
              showIf: StoryFlagCondition(flag: 'greeted'),
              text: 'Varian lengkap setelah menyapa teman.',
              shortText: 'Varian singkat menyapa.',
            ),
          ],
          nextNodeId: 'next',
        );

        // 1. Flag aktif + preferShortText=true -> variant.shortText + TTS (bukan WAV).
        final audioShortVar = FakeAudioService();
        addTearDown(audioShortVar.dispose);
        await _pumpView(
          tester,
          audio: audioShortVar,
          child: StorySceneView(
            node: node,
            actors: actors,
            heartWeather: HeartWeather.partlySunny,
            isTransitioning: false,
            reducedMotion: true,
            preferShortText: true,
            sessionFlags: const <String>{'greeted'},
            onNext: () {},
          ),
        );
        expect(find.text('Varian singkat menyapa.'), findsOneWidget);
        await tester.tap(find.byKey(const Key('story_listen_button')));
        await tester.pumpAndSettle();
        expect(
          audioShortVar.spokenTexts,
          equals(<String>['Varian singkat menyapa.']),
        );
        expect(audioShortVar.playedVoiceOvers, isEmpty);

        // 2. Flag aktif + preferShortText=false -> variant.text + TTS (bukan WAV).
        final audioFullVar = FakeAudioService();
        addTearDown(audioFullVar.dispose);
        await _pumpView(
          tester,
          audio: audioFullVar,
          child: StorySceneView(
            node: node,
            actors: actors,
            heartWeather: HeartWeather.partlySunny,
            isTransitioning: false,
            reducedMotion: true,
            preferShortText: false,
            sessionFlags: const <String>{'greeted'},
            onNext: () {},
          ),
        );
        expect(
          find.text('Varian lengkap setelah menyapa teman.'),
          findsOneWidget,
        );
        await tester.tap(find.byKey(const Key('story_listen_button')));
        await tester.pumpAndSettle();
        expect(
          audioFullVar.spokenTexts,
          equals(<String>['Varian lengkap setelah menyapa teman.']),
        );
        expect(audioFullVar.playedVoiceOvers, isEmpty);

        // 3. Flag kosong + preferShortText=false -> teks dasar + memutar WAV asli.
        final audioBase = FakeAudioService();
        addTearDown(audioBase.dispose);
        await _pumpView(
          tester,
          audio: audioBase,
          child: StorySceneView(
            node: node,
            actors: actors,
            heartWeather: HeartWeather.partlySunny,
            isTransitioning: false,
            reducedMotion: true,
            preferShortText: false,
            sessionFlags: const <String>{},
            onNext: () {},
          ),
        );
        expect(find.text('Teks dasar lengkap adegan cerita.'), findsOneWidget);
        await tester.tap(find.byKey(const Key('story_listen_button')));
        await tester.pumpAndSettle();
        expect(audioBase.playedVoiceOvers, equals(<String>[recordedId]));
        expect(audioBase.spokenTexts, isEmpty);
      },
    );

    testWidgets(
      'StoryConsequenceView, StoryFeedbackView, StoryChoiceView, & ComicSpeechBubble memakai teks teresolusi dan TTS sinkron',
      (tester) async {
        // A. StoryConsequenceView
        final audioCon = FakeAudioService();
        addTearDown(audioCon.dispose);
        const conNode = ConsequenceNode(
          nodeId: 'ep01_g13_con01_a',
          speaker: 'Lala',
          text: 'Dampak dasar panjang.',
          shortText: 'Dampak singkat.',
          variants: <StoryTextVariant>[
            StoryTextVariant(
              showIf: StoryFlagCondition(flag: 'invited'),
              text: 'Dampak varian panjang.',
              shortText: 'Teman tersenyum hangat.',
            ),
          ],
          feedbackNodeId: 'fb',
        );
        await _pumpView(
          tester,
          audio: audioCon,
          child: StoryConsequenceView(
            node: conNode,
            actors: actors,
            heartWeather: HeartWeather.partlySunny,
            isTransitioning: false,
            reducedMotion: true,
            preferShortText: true,
            sessionFlags: const <String>{'invited'},
            onNext: () {},
          ),
        );
        expect(find.text('Teman tersenyum hangat.'), findsAtLeastNWidgets(1));
        await tester.tap(find.byKey(const Key('story_listen_button')));
        await tester.pumpAndSettle();
        expect(
          audioCon.spokenTexts,
          equals(<String>['Teman tersenyum hangat.']),
        );
        expect(audioCon.playedVoiceOvers, isEmpty);

        // B. StoryFeedbackView
        final audioFb = FakeAudioService();
        addTearDown(audioFb.dispose);
        final fbNode = FeedbackNode(
          nodeId: 'ep01_g13_fb01_b',
          title: 'Hebat!',
          message: 'Pesan belajar dasar yang panjang.',
          shortText: 'Pesan belajar singkat.',
          variants: const <StoryTextVariant>[
            StoryTextVariant(
              showIf: StoryFlagCondition(flag: 'invited'),
              text: 'Pesan belajar varian panjang.',
              shortText: 'Kamu teman yang hangat.',
            ),
          ],
          safeAction: 'Sapa teman dengan ramah.',
          learningObjectives: const <String>['LO-01'],
          nextNodeId: 'ref',
        );
        await _pumpView(
          tester,
          audio: audioFb,
          child: StoryFeedbackView(
            node: fbNode,
            actors: actors,
            heartWeather: HeartWeather.partlySunny,
            isTransitioning: false,
            reducedMotion: true,
            preferShortText: true,
            sessionFlags: const <String>{'invited'},
            onNext: () {},
          ),
        );
        expect(find.text('Kamu teman yang hangat.'), findsOneWidget);
        await tester.tap(find.byKey(const Key('story_listen_button')));
        await tester.pumpAndSettle();
        expect(
          audioFb.spokenTexts,
          equals(<String>['Kamu teman yang hangat.']),
        );
        expect(audioFb.playedVoiceOvers, isEmpty);

        // C. StoryChoiceView
        final audioCh = FakeAudioService();
        addTearDown(audioCh.dispose);
        final chNode = ChoiceNode(
          nodeId: 'ep01_g13_ch01',
          prompt: 'Apa langkah panjang yang ingin kamu pilih hari ini?',
          shortText: 'Pilih langkah amanmu.',
          choices: const <StoryChoice>[
            StoryChoice(
              choiceId: 'a',
              label: 'Ajak main',
              consequenceNodeId: 'c1',
            ),
            StoryChoice(
              choiceId: 'b',
              label: 'Panggil guru',
              consequenceNodeId: 'c2',
            ),
          ],
        );
        await _pumpView(
          tester,
          audio: audioCh,
          child: StoryChoiceView(
            node: chNode,
            actors: actors,
            heartWeather: HeartWeather.cloudy,
            isTransitioning: false,
            reducedMotion: true,
            preferShortText: true,
            triedChoiceIds: const <String>{},
            onSelect: (_) {},
          ),
        );
        expect(find.text('Pilih langkah amanmu.'), findsOneWidget);
        await tester.tap(find.byKey(const Key('story_listen_button')));
        await tester.pumpAndSettle();
        expect(audioCh.spokenTexts, equals(<String>['Pilih langkah amanmu.']));
        expect(audioCh.playedVoiceOvers, isEmpty);

        // D. ComicSpeechBubble langsung
        final audioBubble = FakeAudioService();
        addTearDown(audioBubble.dispose);
        await _pumpView(
          tester,
          audio: audioBubble,
          child: const ComicSpeechBubble(
            nodeId: 'ep01_g13_sc01',
            speaker: 'Lala',
            text: 'Kalimat dasar balon panjang.',
            shortText: 'Kalimat balon singkat.',
            preferShortText: true,
            reducedMotion: true,
          ),
        );
        expect(find.text('Kalimat balon singkat.'), findsOneWidget);
        await tester.tap(find.byKey(const Key('story_listen_button')));
        await tester.pumpAndSettle();
        expect(
          audioBubble.spokenTexts,
          equals(<String>['Kalimat balon singkat.']),
        );
        expect(audioBubble.playedVoiceOvers, isEmpty);
      },
    );

    testWidgets(
      'StoryPlayerPage memetakan tier1 -> preferShortText=true dan tier2/3 -> false, serta Ep01 tetap identik',
      (tester) async {
        final v2Episode = _buildTierTextEpisode();
        final repo = _InlineContentRepository(v2Episode);

        // 1. Tier 1 (Kelas 1) -> melihat shortText varian & auto-play pakai TTS (bukan WAV).
        final audioTier1 = FakeAudioService();
        addTearDown(audioTier1.dispose);
        await _pumpStoryPlayer(
          tester,
          audio: audioTier1,
          contentRepo: repo,
          profile: LocalProfile(
            profileId: 'child_t1',
            avatarId: 'avatar_01',
            gradeTrack: GradeTrack.grade13,
            grade: '1',
            createdAt: DateTime.utc(2026, 1, 1),
          ),
        );
        final startBtn1 = find.byKey(const Key('story_intro_start_button'));
        await tester.ensureVisible(startBtn1);
        await tester.pumpAndSettle();
        await tester.tap(startBtn1);
        await tester.pumpAndSettle();

        expect(find.text('Kamu sudah menolong teman.'), findsOneWidget);
        expect(audioTier1.spokenTexts, contains('Kamu sudah menolong teman.'));
        expect(audioTier1.playedVoiceOvers, isNot(contains('ep01_g13_sc01')));

        // 2. Tier 2 (Kelas 3) -> melihat teks penuh varian (bukan shortText).
        final audioTier2 = FakeAudioService();
        addTearDown(audioTier2.dispose);
        await _pumpStoryPlayer(
          tester,
          audio: audioTier2,
          contentRepo: repo,
          profile: LocalProfile(
            profileId: 'child_t2',
            avatarId: 'avatar_01',
            gradeTrack: GradeTrack.grade13,
            grade: '3',
            createdAt: DateTime.utc(2026, 1, 1),
          ),
        );
        final startBtn2 = find.byKey(const Key('story_intro_start_button'));
        await tester.ensureVisible(startBtn2);
        await tester.pumpAndSettle();
        await tester.tap(startBtn2);
        await tester.pumpAndSettle();

        expect(
          find.text(
            'Varian panjang karena kamu sudah menolong teman sebelumnya.',
          ),
          findsOneWidget,
        );
        expect(find.text('Kamu sudah menolong teman.'), findsNothing);

        // 2b. Tier 3 (Kelas 5) -> melihat teks penuh varian (bukan shortText).
        final audioTier3 = FakeAudioService();
        addTearDown(audioTier3.dispose);
        await _pumpStoryPlayer(
          tester,
          audio: audioTier3,
          contentRepo: repo,
          profile: LocalProfile(
            profileId: 'child_t3',
            avatarId: 'avatar_01',
            gradeTrack: GradeTrack.grade46,
            grade: '5',
            createdAt: DateTime.utc(2026, 1, 1),
          ),
        );
        final startBtn3 = find.byKey(const Key('story_intro_start_button'));
        await tester.ensureVisible(startBtn3);
        await tester.pumpAndSettle();
        await tester.tap(startBtn3);
        await tester.pumpAndSettle();

        expect(
          find.text(
            'Varian panjang karena kamu sudah menolong teman sebelumnya.',
          ),
          findsOneWidget,
        );
        expect(find.text('Kamu sudah menolong teman.'), findsNothing);

        // 3. Ep01 asli (v1) untuk Tier 1 -> tetap tampil teks Ep01 & putar WAV asli.
        final audioEp01 = FakeAudioService();
        addTearDown(audioEp01.dispose);
        await _pumpStoryPlayer(
          tester,
          audio: audioEp01,
          contentRepo: LocalAssetContentRepository(),
          episodeId: 'ep01',
          profile: LocalProfile(
            profileId: 'child_ep01',
            avatarId: 'avatar_01',
            gradeTrack: GradeTrack.grade13,
            grade: '1',
            createdAt: DateTime.utc(2026, 1, 1),
          ),
        );
        final startBtnEp01 = find.byKey(const Key('story_intro_start_button'));
        await tester.ensureVisible(startBtnEp01);
        await tester.pumpAndSettle();
        await tester.tap(startBtnEp01);
        await tester.pumpAndSettle();

        expect(audioEp01.playedVoiceOvers, contains('ep01_g13_sc01'));
        expect(audioEp01.spokenTexts, isEmpty);
      },
    );
  });
}
