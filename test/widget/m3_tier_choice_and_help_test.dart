import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:sahabat_cilik/app/providers/app_providers.dart';
import 'package:sahabat_cilik/app/router.dart';
import 'package:sahabat_cilik/app/theme/app_theme.dart';
import 'package:sahabat_cilik/core/widgets/child_illustrations.dart';
import 'package:sahabat_cilik/data/local_storage/local_storage_models.dart';
import 'package:sahabat_cilik/data/repositories/content_repository.dart';
import 'package:sahabat_cilik/data/repositories/local_storage_repository.dart';
import 'package:sahabat_cilik/features/child/story_player/story_player_page.dart';
import 'package:sahabat_cilik/features/child/story_player/widgets/views/story_choice_card_button.dart';
import 'package:sahabat_cilik/features/child/story_player/widgets/views/story_choice_view.dart';
import 'package:sahabat_cilik/features/child/story_player/widgets/views/story_scene_consequence_views.dart';
import 'package:sahabat_cilik/game_engine/models/approval_status.dart';
import 'package:sahabat_cilik/game_engine/models/episode_definition.dart';
import 'package:sahabat_cilik/game_engine/models/grade_track.dart';
import 'package:sahabat_cilik/game_engine/models/story_node.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/fake_audio_service.dart';

ChoiceNode _makeChoiceNode() {
  return ChoiceNode(
    nodeId: 'ep02_g13_ch01',
    prompt: 'Apa langkah aman yang ingin kamu pilih?',
    shortText: 'Pilih langkah amanmu.',
    choices: const <StoryChoice>[
      StoryChoice(
        choiceId: 'a',
        label: 'Ajak teman duduk bersama di meja kantin.',
        consequenceNodeId: 'ep02_con_a',
      ),
      StoryChoice(
        choiceId: 'b',
        label: 'Cerita pelan pada Bu Sari.',
        consequenceNodeId: 'ep02_con_b',
      ),
    ],
  );
}

final class _InlineRepo implements ContentRepository {
  _InlineRepo(this.episode);

  final EpisodeDefinition episode;

  @override
  Future<ContentLoadResult> loadEpisode({
    required String episodeId,
    required GradeTrack gradeTrack,
  }) async {
    return ContentLoadSuccess(episode: episode, totalPaths: 2);
  }
}

EpisodeDefinition _makeChoiceEpisode() {
  return EpisodeDefinition(
    schemaVersion: 2,
    episodeId: 'ep02',
    gradeTrack: GradeTrack.grade13,
    title: 'Uji Pilihan & Bantuan',
    summary: 'Episode inline untuk uji F1 & F4.',
    contentVersion: 1,
    approvalStatus: ApprovalStatus.approved,
    startNodeId: 'ep02_intro',
    learningObjectives: const <String>['LO-01', 'LO-08'],
    nodes: <StoryNode>[
      const IntroNode(
        nodeId: 'ep02_intro',
        title: 'Mulai',
        objectiveSummary: 'Tujuan uji',
        text: 'Pembuka cerita.',
        nextNodeId: 'ep02_g13_ch01',
      ),
      _makeChoiceNode(),
      const ConsequenceNode(
        nodeId: 'ep02_con_a',
        speaker: 'Lala',
        text: 'Teman tersenyum.',
        feedbackNodeId: 'ep02_fb_a',
      ),
      FeedbackNode(
        nodeId: 'ep02_fb_a',
        title: 'Bagus',
        message: 'Langkah ramah.',
        safeAction: 'Temani teman.',
        learningObjectives: const <String>['LO-01'],
        nextNodeId: 'ep02_ref',
      ),
      const ConsequenceNode(
        nodeId: 'ep02_con_b',
        speaker: 'Bu Sari',
        text: 'Bu Sari membantu.',
        feedbackNodeId: 'ep02_fb_b',
      ),
      FeedbackNode(
        nodeId: 'ep02_fb_b',
        title: 'Bijak',
        message: 'Minta bantuan guru.',
        safeAction: 'Cerita ke guru.',
        learningObjectives: const <String>['LO-08'],
        nextNodeId: 'ep02_ref',
      ),
      ReflectionNode(
        nodeId: 'ep02_ref',
        prompt: 'Siapa penolongmu?',
        required: true,
        options: const <ReflectionOption>[
          ReflectionOption(optionId: 'guru', label: 'Guru'),
        ],
        acknowledgementMessage: 'Guru siap membantu.',
        learningObjectives: const <String>['LO-08'],
        nextNodeId: 'ep02_end',
      ),
      EndingNode(
        nodeId: 'ep02_end',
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
  const actors = <StageActor>[
    StageActor(
      character: StoryCharacterId.lala,
      expression: CharacterExpression.suportif,
    ),
  ];

  group('M3 F1 — Kartu pilihan lebih besar untuk Tier 1 (88dp, 20sp)', () {
    testWidgets(
      'StoryChoiceCardButton memakai minHeight 88dp & font 20sp saat diatur Tier 1 dan 64dp/17.5sp secara default',
      (tester) async {
        const choice = StoryChoice(
          choiceId: 'a',
          label: 'Temani Bima',
          consequenceNodeId: 'c1',
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.buildTheme(),
            home: Scaffold(
              body: Column(
                children: [
                  StoryChoiceCardButton(
                    key: const Key('default_card'),
                    choice: choice,
                    wasTried: false,
                    reducedMotion: true,
                    onPressed: () {},
                  ),
                  const SizedBox(height: 12),
                  StoryChoiceCardButton(
                    key: const Key('tier1_card'),
                    choice: choice,
                    wasTried: false,
                    reducedMotion: true,
                    minHeight: 88.0,
                    labelFontSize: 20.0,
                    onPressed: () {},
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final defaultSize = tester.getSize(
          find.byKey(const Key('default_card')),
        );
        final tier1Size = tester.getSize(find.byKey(const Key('tier1_card')));
        expect(defaultSize.height, greaterThanOrEqualTo(64.0));
        expect(defaultSize.height, lessThan(88.0));
        expect(tier1Size.height, greaterThanOrEqualTo(88.0));

        final tier1Label = tester.widget<Text>(
          find.descendant(
            of: find.byKey(const Key('tier1_card')),
            matching: find.text('Temani Bima'),
          ),
        );
        expect(tier1Label.style?.fontSize, 20.0);
      },
    );

    for (final scale in const <double>[1.0, 1.5]) {
      testWidgets(
        'StoryChoiceView Tier 1 + tombol "Aku belum berani" bebas overflow di 360x640 skala teks ${scale}x',
        (tester) async {
          tester.view.physicalSize = const Size(360, 640);
          tester.view.devicePixelRatio = 1.0;
          addTearDown(() {
            tester.view.resetPhysicalSize();
            tester.view.resetDevicePixelRatio();
          });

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
                builder: (context, child) => MediaQuery(
                  data: MediaQuery.of(context)
                      .copyWith(textScaler: TextScaler.linear(scale)),
                  child: child!,
                ),
                home: Scaffold(
                  body: SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: StoryChoiceView(
                      node: _makeChoiceNode(),
                      actors: actors,
                      heartWeather: HeartWeather.cloudy,
                      isTransitioning: false,
                      reducedMotion: true,
                      preferShortText: true,
                      choiceCardMinHeight: 88.0,
                      choiceCardFontSize: 20.0,
                      triedChoiceIds: const <String>{},
                      onSelect: (_) {},
                      onNotBraveYet: () {},
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);

          final cardA = find.byKey(const Key('choice_button_a'));
          final cardB = find.byKey(const Key('choice_button_b'));
          final notBraveBtn = find.byKey(
            const Key('story_not_brave_yet_button'),
          );

          expect(cardA, findsOneWidget);
          expect(cardB, findsOneWidget);
          expect(notBraveBtn, findsOneWidget);
          expect(tester.getSize(cardA).height, greaterThanOrEqualTo(88.0));
          expect(tester.getSize(cardB).height, greaterThanOrEqualTo(88.0));
          expect(
            tester.getSize(notBraveBtn).height,
            greaterThanOrEqualTo(64.0),
          );
        },
      );
    }
  });

  group(
    'M3 F4 — Tombol "Aku belum berani" membuka /child/help tanpa ubah progres',
    () {
      testWidgets(
        'tampil di layar pilihan semua tier, punya Semantics, dan kembali dari /child/help mempertahankan node tanpa menulis state',
        (tester) async {
          final semantics = tester.ensureSemantics();
          try {
            SharedPreferences.setMockInitialValues(<String, Object>{});
            final prefs = await SharedPreferences.getInstance();
            final storage = SharedPreferencesStorageRepository.fromPrefs(prefs);
            await storage.saveProfile(
              LocalProfile(
                profileId: 'child_f4_01',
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
            final episode = _makeChoiceEpisode();

            await tester.pumpWidget(
              ProviderScope(
                key: UniqueKey(),
                overrides: [
                  sharedPreferencesProvider.overrideWithValue(prefs),
                  audioServiceProvider.overrideWithValue(audio),
                  contentRepositoryProvider.overrideWithValue(
                    _InlineRepo(episode),
                  ),
                  appInitialLocationProvider.overrideWithValue(
                    '/child/play/ep02',
                  ),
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

            final startBtn = find.byKey(const Key('story_intro_start_button'));
            await tester.ensureVisible(startBtn);
            await tester.pumpAndSettle();
            await tester.tap(startBtn);
            await tester.pumpAndSettle();

            final notBraveBtn = find.byKey(
              const Key('story_not_brave_yet_button'),
            );
            expect(notBraveBtn, findsOneWidget);
            expect(find.text('Aku belum berani'), findsOneWidget);
            expect(
              tester.getSize(notBraveBtn).height,
              greaterThanOrEqualTo(64.0),
            );
            expect(
              tester.getSemantics(notBraveBtn).label,
              contains('Aku belum berani'),
            );

            // Catat seluruh snapshot SharedPreferences sebelum membuka /child/help.
            final prefsBefore = <String, Object?>{
              for (final k in prefs.getKeys()) k: prefs.get(k),
            };

            await tester.ensureVisible(notBraveBtn);
            await tester.pumpAndSettle();
            await tester.tap(notBraveBtn);
            await tester.pumpAndSettle();

            // Berada di halaman Bantuan (/child/help).
            expect(
              find.text('Kamu tidak harus menghadapi ini sendirian.'),
              findsOneWidget,
            );

            // Kembali ke StoryPlayerPage.
            final GoRouter router =
                tester
                        .widget<MaterialApp>(find.byType(MaterialApp))
                        .routerConfig
                    as GoRouter;
            router.pop();
            await tester.pumpAndSettle();

            // Masih di ChoiceNode yang sama & 0 perubahan penyimpanan!
            expect(find.byType(StoryPlayerPage), findsOneWidget);
            expect(find.byKey(const Key('choice_button_a')), findsOneWidget);
            final prefsAfter = <String, Object?>{
              for (final k in prefs.getKeys()) k: prefs.get(k),
            };
            expect(jsonEncode(prefsAfter), equals(jsonEncode(prefsBefore)));
          } finally {
            semantics.dispose();
          }
        },
      );
    },
  );

  group('M3 F6 — Upstander prominence generik untuk Tier 3', () {
    testWidgets(
      'StorySceneView menonjolkan tombol Upstander saat prominentUpstanderTrigger=true dan tidak mengubah posisi saat false',
      (tester) async {
        final node = StorySceneNode(
          nodeId: 'ep02_g46_sc_generic',
          speaker: 'Narator',
          text: 'Adegan konflik generik tanpa nodeId hardcoded baru.',
          nextNodeId: 'next',
        );

        SharedPreferences.setMockInitialValues(<String, Object>{});
        final prefs = await SharedPreferences.getInstance();
        final audio = FakeAudioService();
        addTearDown(audio.dispose);

        // Tier 2 (prominent = false): Empathy Lens tampil di atas Upstander.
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
                  child: StorySceneView(
                    node: node,
                    actors: actors,
                    heartWeather: HeartWeather.cloudy,
                    isTransitioning: false,
                    reducedMotion: true,
                    prominentUpstanderTrigger: false,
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

        final empStdY = tester
            .getTopLeft(find.byKey(const Key('story_empathy_lens_button')))
            .dy;
        final upStdY = tester
            .getTopLeft(find.byKey(const Key('story_upstander_button')))
            .dy;
        final upStdHeight = tester
            .getSize(find.byKey(const Key('story_upstander_button')))
            .height;
        expect(empStdY, lessThan(upStdY));

        // Tier 3 (prominent = true): Upstander tampil lebih menonjol (di atas Empathy Lens & >= 72 dp).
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
                  child: StorySceneView(
                    node: node,
                    actors: actors,
                    heartWeather: HeartWeather.cloudy,
                    isTransitioning: false,
                    reducedMotion: true,
                    prominentUpstanderTrigger: true,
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

        final empT3Y = tester
            .getTopLeft(find.byKey(const Key('story_empathy_lens_button')))
            .dy;
        final upT3Y = tester
            .getTopLeft(find.byKey(const Key('story_upstander_button')))
            .dy;
        final upT3Height = tester
            .getSize(find.byKey(const Key('story_upstander_button')))
            .height;
        expect(upT3Y, lessThan(empT3Y));
        expect(upT3Height, greaterThanOrEqualTo(72.0));
        expect(upT3Height, greaterThan(upStdHeight));
      },
    );
  });
}
