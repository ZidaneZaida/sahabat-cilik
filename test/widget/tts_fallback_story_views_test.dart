import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sahabat_cilik/app/providers/app_providers.dart';
import 'package:sahabat_cilik/app/theme/app_theme.dart';
import 'package:sahabat_cilik/core/audio/app_audio_assets.dart';
import 'package:sahabat_cilik/core/audio/audio_service.dart';
import 'package:sahabat_cilik/core/widgets/child_illustrations.dart';
import 'package:sahabat_cilik/data/local_storage/local_storage_models.dart';
import 'package:sahabat_cilik/data/repositories/local_storage_repository.dart';
import 'package:sahabat_cilik/features/child/story_player/widgets/views/story_choice_view.dart';
import 'package:sahabat_cilik/features/child/story_player/widgets/views/story_feedback_view.dart';
import 'package:sahabat_cilik/game_engine/models/story_node.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Implementasi tiruan [AudioService] untuk merekam pemutaran VO aset lokal
/// maupun pemanggilan fallback TTS [speakText] selama pengujian widget.
final class _RecordingAudioService implements AudioService {
  final ValueNotifier<bool> _speaking = ValueNotifier<bool>(false);
  final ValueNotifier<String?> _activeNodeId = ValueNotifier<String?>(null);

  final List<String> playedVoiceOverNodeIds = <String>[];
  final List<String> spokenTexts = <String>[];
  final List<SoundEffect> playedSfx = <SoundEffect>[];

  @override
  ValueListenable<bool> get isSpeakingListenable => _speaking;

  @override
  ValueListenable<String?> get activeVoiceOverNodeIdListenable => _activeNodeId;

  @override
  bool get isSpeaking => _speaking.value;

  @override
  String? get activeVoiceOverNodeId => _activeNodeId.value;

  @override
  Map<String, String> get localAudioForText => const <String, String>{};

  @override
  void syncSettings({
    required bool narrationEnabled,
    required bool sfxEnabled,
  }) {}

  @override
  Future<void> playVoiceOver(String nodeId) async {
    playedVoiceOverNodeIds.add(nodeId);
    _activeNodeId.value = nodeId;
    _speaking.value = true;
  }

  @override
  Future<void> stopVoiceOver() async {
    _speaking.value = false;
    _activeNodeId.value = null;
  }

  @override
  Future<bool> speakText(String text) async {
    spokenTexts.add(text);
    return true;
  }

  @override
  Future<void> playSfx(SoundEffect effect) async {
    playedSfx.add(effect);
  }

  @override
  Future<void> dispose() async {
    _speaking.dispose();
    _activeNodeId.dispose();
  }
}

/// Memasang [child] di dalam [ProviderScope] dengan [audioService] tiruan
/// serta preferensi lokal `narrationEnabled: true`.
Future<void> _pumpStoryView(
  WidgetTester tester, {
  required _RecordingAudioService audioService,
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
        audioServiceProvider.overrideWithValue(audioService),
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

ChoiceNode _makeChoiceNode({
  required String nodeId,
  required String prompt,
}) {
  return ChoiceNode(
    nodeId: nodeId,
    prompt: prompt,
    speaker: 'Lala',
    assetId: 'bg_school_corridor',
    choices: const <StoryChoice>[
      StoryChoice(
        choiceId: 'a',
        label: 'Temani Bima',
        consequenceNodeId: 'ep02_g13_con01_a',
      ),
      StoryChoice(
        choiceId: 'b',
        label: 'Beri tahu Bu Sari',
        consequenceNodeId: 'ep02_g13_con01_b',
      ),
    ],
  );
}

FeedbackNode _makeFeedbackNode({
  required String nodeId,
  required String title,
  required String message,
  required String safeAction,
}) {
  return FeedbackNode(
    nodeId: nodeId,
    title: title,
    message: message,
    safeAction: safeAction,
    tone: FeedbackTone.supportive,
    learningObjectives: const <String>['LO-04'],
    nextNodeId: 'ep02_g13_ref01',
    assetId: 'bg_school_yard',
  );
}

void main() {
  group('Modul 2a — TTS Fallback pada StoryChoiceView & StoryFeedbackView', () {
    testWidgets(
      'StoryChoiceView dengan nodeId tanpa aset audio menampilkan tombol Dengarkan (>= 64dp) dan memanggil TTS dengan node.prompt',
      (tester) async {
        final fakeAudio = _RecordingAudioService();
        addTearDown(fakeAudio.dispose);

        const promptText = 'Bima sedang sedih. Apa yang mau kamu lakukan?';
        const unrecordedNodeId = 'ep02_g13_ch01';
        expect(AppAudioAssets.voiceOverForNode(unrecordedNodeId), isNull);

        await _pumpStoryView(
          tester,
          audioService: fakeAudio,
          child: StoryChoiceView(
            node: _makeChoiceNode(
              nodeId: unrecordedNodeId,
              prompt: promptText,
            ),
            actors: const <StageActor>[
              StageActor(
                character: StoryCharacterId.lala,
                expression: CharacterExpression.suportif,
              ),
            ],
            heartWeather: HeartWeather.cloudy,
            isTransitioning: false,
            reducedMotion: true,
            triedChoiceIds: const <String>{},
            onSelect: (_) {},
          ),
        );

        final listenFinder = find.byKey(const Key('story_listen_button'));
        expect(listenFinder, findsOneWidget);
        expect(find.text('Dengarkan'), findsOneWidget);
        expect(
          tester.getSize(listenFinder).height,
          greaterThanOrEqualTo(64.0),
        );

        await tester.ensureVisible(listenFinder);
        await tester.pumpAndSettle();
        await tester.tap(listenFinder);
        await tester.pumpAndSettle();

        expect(fakeAudio.spokenTexts, equals(<String>[promptText]));
        expect(fakeAudio.playedVoiceOverNodeIds, isEmpty);
      },
    );

    testWidgets(
      'StoryChoiceView dengan nodeId yang memiliki aset rekaman tetap memutar playVoiceOver dan tidak mengubah tampilan',
      (tester) async {
        final fakeAudio = _RecordingAudioService();
        addTearDown(fakeAudio.dispose);

        const recordedNodeId = 'ep01_g13_ch01';
        expect(AppAudioAssets.voiceOverForNode(recordedNodeId), isNotNull);

        await _pumpStoryView(
          tester,
          audioService: fakeAudio,
          child: StoryChoiceView(
            node: _makeChoiceNode(
              nodeId: recordedNodeId,
              prompt: 'Kamu melihat Bima diejek. Apa pilihanmu?',
            ),
            actors: const <StageActor>[
              StageActor(
                character: StoryCharacterId.bima,
                expression: CharacterExpression.sedih,
              ),
            ],
            heartWeather: HeartWeather.cloudy,
            isTransitioning: false,
            reducedMotion: true,
            triedChoiceIds: const <String>{},
            onSelect: (_) {},
          ),
        );

        final listenFinder = find.byKey(const Key('story_listen_button'));
        expect(listenFinder, findsOneWidget);
        expect(find.text('Dengarkan'), findsOneWidget);

        await tester.ensureVisible(listenFinder);
        await tester.pumpAndSettle();
        await tester.tap(listenFinder);
        await tester.pumpAndSettle();

        expect(
          fakeAudio.playedVoiceOverNodeIds,
          equals(<String>[recordedNodeId]),
        );
        expect(fakeAudio.spokenTexts, isEmpty);
      },
    );

    testWidgets(
      'StoryFeedbackView dengan nodeId tanpa aset audio menampilkan tombol Dengarkan (>= 64dp) dan memanggil TTS dengan node.message',
      (tester) async {
        final fakeAudio = _RecordingAudioService();
        addTearDown(fakeAudio.dispose);

        const feedbackMessage =
            'Hebat! Kamu menemani teman sehingga ia tidak merasa sendirian.';
        const unrecordedNodeId = 'ep02_g13_fb01_a';
        expect(AppAudioAssets.voiceOverForNode(unrecordedNodeId), isNull);

        await _pumpStoryView(
          tester,
          audioService: fakeAudio,
          child: StoryFeedbackView(
            node: _makeFeedbackNode(
              nodeId: unrecordedNodeId,
              title: 'Hebat! Kamu Peduli!',
              message: feedbackMessage,
              safeAction: 'Temani teman lalu ceritakan ke guru.',
            ),
            actors: const <StageActor>[
              StageActor(
                character: StoryCharacterId.lala,
                expression: CharacterExpression.senang,
              ),
            ],
            heartWeather: HeartWeather.partlySunny,
            isTransitioning: false,
            reducedMotion: true,
            onNext: () {},
          ),
        );

        final listenFinder = find.byKey(const Key('story_listen_button'));
        expect(listenFinder, findsOneWidget);
        expect(find.text('Dengarkan'), findsOneWidget);
        expect(
          tester.getSize(listenFinder).height,
          greaterThanOrEqualTo(64.0),
        );

        await tester.ensureVisible(listenFinder);
        await tester.pumpAndSettle();
        await tester.tap(listenFinder);
        await tester.pumpAndSettle();

        expect(fakeAudio.spokenTexts, equals(<String>[feedbackMessage]));
        expect(fakeAudio.playedVoiceOverNodeIds, isEmpty);
      },
    );

    testWidgets(
      'StoryFeedbackView dengan nodeId yang memiliki aset rekaman tetap memutar playVoiceOver dan tidak mengubah tampilan',
      (tester) async {
        final fakeAudio = _RecordingAudioService();
        addTearDown(fakeAudio.dispose);

        const recordedNodeId = 'ep01_g13_fb01_b';
        expect(AppAudioAssets.voiceOverForNode(recordedNodeId), isNotNull);

        await _pumpStoryView(
          tester,
          audioService: fakeAudio,
          child: StoryFeedbackView(
            node: _makeFeedbackNode(
              nodeId: recordedNodeId,
              title: 'Hebat! Kamu Peduli!',
              message: 'Hebat! Bima jadi tidak sendirian.',
              safeAction: 'Temani teman saat aman, lalu ceritakan ke guru.',
            ),
            actors: const <StageActor>[
              StageActor(
                character: StoryCharacterId.lala,
                expression: CharacterExpression.suportif,
              ),
            ],
            heartWeather: HeartWeather.partlySunny,
            isTransitioning: false,
            reducedMotion: true,
            onNext: () {},
          ),
        );

        final listenFinder = find.byKey(const Key('story_listen_button'));
        expect(listenFinder, findsOneWidget);
        expect(find.text('Dengarkan'), findsOneWidget);

        await tester.ensureVisible(listenFinder);
        await tester.pumpAndSettle();
        await tester.tap(listenFinder);
        await tester.pumpAndSettle();

        expect(
          fakeAudio.playedVoiceOverNodeIds,
          equals(<String>[recordedNodeId]),
        );
        expect(fakeAudio.spokenTexts, isEmpty);
      },
    );
  });
}
