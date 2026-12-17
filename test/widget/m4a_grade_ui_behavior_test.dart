import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sahabat_cilik/app/providers/app_providers.dart';
import 'package:sahabat_cilik/app/theme/app_theme.dart';
import 'package:sahabat_cilik/core/widgets/child_illustrations.dart';
import 'package:sahabat_cilik/data/local_storage/local_storage_models.dart';
import 'package:sahabat_cilik/data/repositories/content_repository.dart';
import 'package:sahabat_cilik/data/repositories/local_storage_repository.dart';
import 'package:sahabat_cilik/features/child/story_player/story_player_page.dart';
import 'package:sahabat_cilik/features/child/story_player/widgets/grade_ui_config.dart';
import 'package:sahabat_cilik/features/child/story_player/widgets/mechanics/emotion_sticker_board.dart';
import 'package:sahabat_cilik/features/child/story_player/widgets/views/story_choice_card_button.dart';
import 'package:sahabat_cilik/features/child/story_player/widgets/views/story_reflection_view.dart';
import 'package:sahabat_cilik/features/child/story_player/widgets/views/story_scene_consequence_views.dart';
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

EmotionStickerNode _v2EmotionNode() {
  return EmotionStickerNode(
    nodeId: 'ep02_g13_es_cap',
    prompt: 'Apa perasaan Lala sekarang?',
    targetCharacterId: 'lala',
    stickers: const <EmotionStickerOption>[
      EmotionStickerOption(
        id: 'sedih',
        label: 'Sedih',
        emojiKey: 'sad',
        isExpected: true,
        reactionText: 'Ia tampak sedih.',
      ),
      EmotionStickerOption(
        id: 'takut',
        label: 'Takut',
        emojiKey: 'confused',
        isExpected: true,
        reactionText: 'Ia tampak cemas.',
      ),
    ],
    maxSelect: 2,
    responses: const EmotionResponsesConfig(
      single: <String, String>{
        'sedih': 'Respons tunggal sedih.',
        'takut': 'Respons tunggal takut.',
      },
      pair: <String, String>{
        'sedih+takut': 'Respons pasangan sedih dan takut.',
      },
      otherPair: 'Respons pasangan lainnya.',
    ),
    nextNodeId: 'ep02_end',
    learningObjectives: const <String>['LO-01'],
  );
}

EpisodeDefinition _emotionCapEpisode() {
  return EpisodeDefinition(
    schemaVersion: 2,
    episodeId: 'ep02',
    gradeTrack: GradeTrack.grade13,
    title: 'Uji Cap Emosi',
    summary: 'Episode uji cap pilihan emosi per kelas.',
    contentVersion: 1,
    approvalStatus: ApprovalStatus.approved,
    startNodeId: 'ep02_intro',
    learningObjectives: const <String>['LO-01'],
    nodes: <StoryNode>[
      const IntroNode(
        nodeId: 'ep02_intro',
        title: 'Mulai',
        objectiveSummary: 'Tujuan singkat',
        text: 'Pembuka.',
        nextNodeId: 'ep02_g13_es_cap',
      ),
      _v2EmotionNode(),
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

Future<void> _tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  const actors = <StageActor>[
    StageActor(
      character: StoryCharacterId.lala,
      expression: CharacterExpression.suportif,
    ),
  ];

  group(
    'M4a — Cap pilihan EmotionStickerBoard per kelas (Kelas 1 vs Kelas 3)',
    () {
      testWidgets(
        'StoryPlayerPage membatasi node maxSelect=2 menjadi 1 pilihan untuk Kelas 1 dan 2 pilihan untuk Kelas 3',
        (tester) async {
          final episode = _emotionCapEpisode();

          // 1. Kelas 1 -> maxSelectCap=1 -> ketuk sedih lalu takut hanya menyisakan takut (single response).
          SharedPreferences.setMockInitialValues(<String, Object>{});
          final prefsG1 = await SharedPreferences.getInstance();
          final storageG1 = SharedPreferencesStorageRepository.fromPrefs(
            prefsG1,
          );
          await storageG1.saveProfile(
            LocalProfile(
              profileId: 'child_m4a_g1',
              avatarId: 'avatar_01',
              gradeTrack: GradeTrack.grade13,
              grade: '1',
              createdAt: DateTime.utc(2026, 5, 1),
            ),
          );
          await storageG1.saveSettings(
            const AppSettings(
              narrationEnabled: false,
              sfxEnabled: false,
              reducedMotion: true,
            ),
          );
          final audioG1 = FakeAudioService();
          addTearDown(audioG1.dispose);

          await tester.pumpWidget(
            ProviderScope(
              key: UniqueKey(),
              overrides: [
                sharedPreferencesProvider.overrideWithValue(prefsG1),
                audioServiceProvider.overrideWithValue(audioG1),
                contentRepositoryProvider.overrideWithValue(
                  _InlineRepo(episode),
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

          await _tapVisible(
            tester,
            find.byKey(const Key('story_intro_start_button')),
          );
          await _tapVisible(
            tester,
            find.byKey(const Key('emotion_sticker_sedih')),
          );
          await _tapVisible(
            tester,
            find.byKey(const Key('emotion_sticker_takut')),
          );
          await _tapVisible(
            tester,
            find.byKey(const Key('emotion_board_confirm')),
          );

          expect(find.text('Respons tunggal takut.'), findsOneWidget);
          expect(find.text('Respons pasangan sedih dan takut.'), findsNothing);

          // 2. Kelas 3 -> maxSelectCap=2 -> ketuk sedih lalu takut menghasilkan respons pasangan!
          SharedPreferences.setMockInitialValues(<String, Object>{});
          final prefsG3 = await SharedPreferences.getInstance();
          final storageG3 = SharedPreferencesStorageRepository.fromPrefs(
            prefsG3,
          );
          await storageG3.saveProfile(
            LocalProfile(
              profileId: 'child_m4a_g3',
              avatarId: 'avatar_01',
              gradeTrack: GradeTrack.grade13,
              grade: '3',
              createdAt: DateTime.utc(2026, 5, 1),
            ),
          );
          await storageG3.saveSettings(
            const AppSettings(
              narrationEnabled: false,
              sfxEnabled: false,
              reducedMotion: true,
            ),
          );
          final audioG3 = FakeAudioService();
          addTearDown(audioG3.dispose);

          await tester.pumpWidget(
            ProviderScope(
              key: UniqueKey(),
              overrides: [
                sharedPreferencesProvider.overrideWithValue(prefsG3),
                audioServiceProvider.overrideWithValue(audioG3),
                contentRepositoryProvider.overrideWithValue(
                  _InlineRepo(episode),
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

          await _tapVisible(
            tester,
            find.byKey(const Key('story_intro_start_button')),
          );
          await _tapVisible(
            tester,
            find.byKey(const Key('emotion_sticker_sedih')),
          );
          await _tapVisible(
            tester,
            find.byKey(const Key('emotion_sticker_takut')),
          );
          await _tapVisible(
            tester,
            find.byKey(const Key('emotion_board_confirm')),
          );

          expect(
            find.text('Respons pasangan sedih dan takut.'),
            findsOneWidget,
          );
        },
      );

      testWidgets(
        'EmotionStickerBoard langsung mendukung parameter opsional effectiveMaxSelect',
        (tester) async {
          SharedPreferences.setMockInitialValues(<String, Object>{});
          final prefs = await SharedPreferences.getInstance();
          final audio = FakeAudioService();
          addTearDown(audio.dispose);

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
                    child: EmotionStickerBoard(
                      node: _v2EmotionNode(),
                      actors: actors,
                      isTransitioning: false,
                      reducedMotion: true,
                      effectiveMaxSelect: 1,
                      onContinue: () {},
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.text('Pilih 1 stiker perasaan.'), findsOneWidget);
        },
      );
    },
  );

  group(
    'M4a — Kartu pilihan, Upstander prominence 3 level, & Reflection promotion',
    () {
      testWidgets(
        'StoryChoiceCardButton mendukung overrideMinHeight & overrideFontSize (88dp/22sp vs 64dp/17.5sp)',
        (tester) async {
          const choice = StoryChoice(
            choiceId: 'a',
            label: 'Temani teman',
            consequenceNodeId: 'c1',
          );

          await tester.pumpWidget(
            MaterialApp(
              theme: AppTheme.buildTheme(),
              home: Scaffold(
                body: Column(
                  children: [
                    StoryChoiceCardButton(
                      key: const Key('g1_override_card'),
                      choice: choice,
                      wasTried: false,
                      reducedMotion: true,
                      overrideMinHeight: 88.0,
                      overrideFontSize: 22.0,
                      onPressed: () {},
                    ),
                    const SizedBox(height: 12),
                    StoryChoiceCardButton(
                      key: const Key('g4_override_card'),
                      choice: choice,
                      wasTried: false,
                      reducedMotion: true,
                      overrideMinHeight: 64.0,
                      overrideFontSize: 17.5,
                      onPressed: () {},
                    ),
                  ],
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(
            tester.getSize(find.byKey(const Key('g1_override_card'))).height,
            greaterThanOrEqualTo(88.0),
          );
          final g1Text = tester.widget<Text>(
            find.descendant(
              of: find.byKey(const Key('g1_override_card')),
              matching: find.text('Temani teman'),
            ),
          );
          expect(g1Text.style?.fontSize, 22.0);

          final g4Size = tester.getSize(
            find.byKey(const Key('g4_override_card')),
          );
          expect(g4Size.height, greaterThanOrEqualTo(64.0));
          expect(g4Size.height, lessThan(88.0));
          final g4Text = tester.widget<Text>(
            find.descendant(
              of: find.byKey(const Key('g4_override_card')),
              matching: find.text('Temani teman'),
            ),
          );
          expect(g4Text.style?.fontSize, 17.5);
        },
      );

      testWidgets(
        'StorySceneView merender UpstanderProminence normal, medium, & prominent secara berbeda dan bebas overflow di 360x640 skala 1.0x & 1.5x',
        (tester) async {
          final node = StorySceneNode(
            nodeId: 'ep02_g46_sc_up',
            speaker: 'Narator',
            text: 'Adegan konflik untuk uji prominence Upstander.',
            nextNodeId: 'next',
          );

          SharedPreferences.setMockInitialValues(<String, Object>{});
          final prefs = await SharedPreferences.getInstance();
          final audio = FakeAudioService();
          addTearDown(audio.dispose);

          for (final scale in const <double>[1.0, 1.5]) {
            tester.view.physicalSize = const Size(360, 640);
            tester.view.devicePixelRatio = 1.0;

            for (final prominence in UpstanderProminence.values) {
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
                    builder: (context, child) => MediaQuery(
                      data: MediaQuery.of(context)
                          .copyWith(textScaler: TextScaler.linear(scale)),
                      child: child!,
                    ),
                    home: Scaffold(
                      body: SingleChildScrollView(
                        padding: const EdgeInsets.all(16),
                        child: StorySceneView(
                          node: node,
                          actors: actors,
                          heartWeather: HeartWeather.cloudy,
                          isTransitioning: false,
                          reducedMotion: true,
                          upstanderProminence: prominence,
                          onOpenEmpathyLens: () {},
                          onOpenUpstanderActions: () {},
                          onNext: () {},
                        ),
                      ),
                    ),
                  ),
                ),
              );
              await tester.pumpAndSettle();
              expect(tester.takeException(), isNull);

              final upBtn = find.byKey(const Key('story_upstander_button'));
              expect(upBtn, findsOneWidget);
              expect(tester.getSize(upBtn).height, greaterThanOrEqualTo(64.0));
              if (prominence == UpstanderProminence.prominent) {
                expect(
                  tester.getSize(upBtn).height,
                  greaterThanOrEqualTo(76.0),
                );
                expect(
                  tester.getTopLeft(upBtn).dy,
                  lessThan(
                    tester
                        .getTopLeft(
                          find.byKey(const Key('story_empathy_lens_button')),
                        )
                        .dy,
                  ),
                );
              }
              if (prominence == UpstanderProminence.medium) {
                expect(
                  tester.getSize(upBtn).height,
                  greaterThanOrEqualTo(68.0),
                );
              }
            }
          }
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        },
      );

      testWidgets(
        'StoryReflectionView mendukung promoteReflection=true di 360x640 skala 1.0x & 1.5x dengan target >= 64dp dan bebas overflow',
        (tester) async {
          final refNode = ReflectionNode(
            nodeId: 'ep02_g46_ref',
            prompt: 'Langkah apa yang paling kamu ingat hari ini?',
            required: true,
            options: const <ReflectionOption>[
              ReflectionOption(optionId: 'guru', label: 'Cerita pada guru'),
              ReflectionOption(optionId: 'teman', label: 'Temani teman'),
            ],
            acknowledgementMessage: 'Pilihan refleksimu sangat baik.',
            learningObjectives: const <String>['LO-08'],
            nextNodeId: 'ep02_end',
          );

          SharedPreferences.setMockInitialValues(<String, Object>{});
          final prefs = await SharedPreferences.getInstance();
          final audio = FakeAudioService();
          addTearDown(audio.dispose);

          for (final scale in const <double>[1.0, 1.5]) {
            tester.view.physicalSize = const Size(360, 640);
            tester.view.devicePixelRatio = 1.0;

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
                  builder: (context, child) => MediaQuery(
                    data: MediaQuery.of(context)
                        .copyWith(textScaler: TextScaler.linear(scale)),
                    child: child!,
                  ),
                  home: Scaffold(
                    body: SingleChildScrollView(
                      padding: const EdgeInsets.all(16),
                      child: StoryReflectionView(
                        node: refNode,
                        actors: actors,
                        heartWeather: HeartWeather.partlySunny,
                        selectedOptionId: 'guru',
                        isTransitioning: false,
                        reducedMotion: true,
                        promoteReflection: true,
                        onSelectOption: (_) {},
                        onContinue: () {},
                      ),
                    ),
                  ),
                ),
              ),
            );
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);

            expect(
              find.byKey(const Key('reflection_promoted_badge')),
              findsOneWidget,
            );
            expect(
              tester
                  .getSize(find.byKey(const Key('reflection_option_guru')))
                  .height,
              greaterThanOrEqualTo(64.0),
            );
            expect(
              tester
                  .getSize(find.byKey(const Key('reflection_continue_button')))
                  .height,
              greaterThanOrEqualTo(64.0),
            );
          }
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        },
      );

      test('snapshot persistensi toJson() tetap byte-identical pasca-M4a', () {
        final ts = DateTime.utc(2026, 5, 1, 10, 30, 0);
        expect(
          jsonEncode(
            StorySession(
              profileId: 'child_abc123',
              episodeId: 'ep01',
              gradeTrack: GradeTrack.grade13,
              currentNodeId: 'ep01_g13_ch01',
              contentVersion: 2,
              updatedAt: ts,
            ).toJson(),
          ),
          '{"profileId":"child_abc123","episodeId":"ep01","gradeTrack":"grade_1_3","currentNodeId":"ep01_g13_ch01","contentVersion":2,"updatedAt":"2026-05-01T10:30:00.000Z"}',
        );
      });
    },
  );
}
