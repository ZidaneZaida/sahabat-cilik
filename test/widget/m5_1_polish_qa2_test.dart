import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sahabat_cilik/app/providers/app_providers.dart';
import 'package:sahabat_cilik/app/router.dart';
import 'package:sahabat_cilik/app/theme/app_theme.dart';
import 'package:sahabat_cilik/core/widgets/child_illustrations.dart';
import 'package:sahabat_cilik/data/local_storage/local_storage_models.dart';
import 'package:sahabat_cilik/data/repositories/local_storage_repository.dart';
import 'package:sahabat_cilik/features/child/progress/child_progress_page.dart';
import 'package:sahabat_cilik/features/child/story_player/widgets/mechanics/emotion_sticker_board.dart';
import 'package:sahabat_cilik/features/child/story_player/widgets/views/ending_celebration_banner.dart';
import 'package:sahabat_cilik/features/shared/widgets/activity_trail_card.dart';
import 'package:sahabat_cilik/game_engine/models/grade_track.dart';
import 'package:sahabat_cilik/game_engine/models/story_node.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/fake_audio_service.dart';

Future<({SharedPreferences prefs, FakeAudioService audio})> _seedChild({
  required String grade,
  required GradeTrack track,
  List<String> completedEpisodes = const <String>[],
  StorySession? activeSession,
}) async {
  SharedPreferences.setMockInitialValues(<String, Object>{});
  final prefs = await SharedPreferences.getInstance();
  final repo = SharedPreferencesStorageRepository.fromPrefs(prefs);
  final profileId = 'sc_m51_$grade';
  await repo.saveProfile(
    LocalProfile(
      profileId: profileId,
      avatarId: 'avatar_01',
      gradeTrack: track,
      grade: grade,
      nickname: 'Nadia',
      createdAt: DateTime.utc(2026, 12, 10),
    ),
  );
  await repo.saveSettings(
    const AppSettings(
      narrationEnabled: false,
      sfxEnabled: false,
      reducedMotion: true,
    ),
  );
  for (final epId in completedEpisodes) {
    await repo.saveProgress(
      EpisodeProgress(
        profileId: profileId,
        episodeId: epId,
        gradeTrack: track,
        status: EpisodeStatus.completed,
        completedAt: DateTime.utc(2026, 12, 13),
      ),
    );
  }
  if (activeSession != null) {
    await repo.saveCheckpoint(activeSession);
  }
  return (prefs: prefs, audio: FakeAudioService());
}

void main() {
  group('M5.1 — Verifikasi 6 Perbaikan Polish Visual QA Ke-2 (T-1 s/d T-6)', () {
    testWidgets(
      'T-1: EmotionStickerBoard memetakan ikon & warna eksplisit non-merah untuk "angry" & "scared" (bukan default senyum)',
      (tester) async {
        final audio = FakeAudioService();
        addTearDown(audio.dispose);

        final node = EmotionStickerNode(
          nodeId: 'ep03_g13_emotion',
          prompt: 'Bagaimana perasaan Bima saat diejek Riko?',
          targetCharacterId: 'bima',
          maxSelect: 2,
          stickers: const <EmotionStickerOption>[
            EmotionStickerOption(
              id: 'bingung',
              label: 'Bingung',
              emojiKey: 'confused',
              isExpected: true,
              reactionText: 'Bima bingung.',
            ),
            EmotionStickerOption(
              id: 'marah',
              label: 'Marah',
              emojiKey: 'angry',
              isExpected: true,
              reactionText: 'Hati Bima kesal.',
            ),
            EmotionStickerOption(
              id: 'sedih',
              label: 'Sedih',
              emojiKey: 'sad',
              isExpected: true,
              reactionText: 'Bima sedih.',
            ),
            EmotionStickerOption(
              id: 'takut',
              label: 'Takut',
              emojiKey: 'scared',
              isExpected: false,
              reactionText: 'Bima cemas.',
            ),
          ],
          notSure: const EmotionNotSureOption(
            id: 'belum_tahu',
            label: 'Aku belum tahu',
            shortLabel: 'Belum tahu',
          ),
          nextNodeId: 'ep03_g13_choice',
          learningObjectives: const <String>['LO-02'],
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              audioServiceProvider.overrideWithValue(audio),
              ambientAnimationsEnabledProvider.overrideWithValue(false),
            ],
            child: MaterialApp(
              theme: AppTheme.buildTheme(),
              home: Scaffold(
                body: SingleChildScrollView(
                  child: EmotionStickerBoard(
                    node: node,
                    actors: const <StageActor>[
                      StageActor(
                        character: StoryCharacterId.bima,
                        expression: CharacterExpression.sedih,
                      ),
                    ],
                    isTransitioning: false,
                    reducedMotion: true,
                    onContinue: () {},
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final marahFinder = find.byKey(const Key('emotion_sticker_marah'));
        final takutFinder = find.byKey(const Key('emotion_sticker_takut'));
        expect(marahFinder, findsOneWidget);
        expect(takutFinder, findsOneWidget);

        final marahIcon = tester.widget<Icon>(
          find.descendant(of: marahFinder, matching: find.byType(Icon)).first,
        );
        final takutIcon = tester.widget<Icon>(
          find.descendant(of: takutFinder, matching: find.byType(Icon)).first,
        );

        // Tidak boleh jatuh ke ikon senyum default (Icons.emoji_emotions_rounded).
        expect(marahIcon.icon, isNot(Icons.emoji_emotions_rounded));
        expect(takutIcon.icon, isNot(Icons.emoji_emotions_rounded));
        expect(marahIcon.icon, isNot(takutIcon.icon));

        // Warna harus kontras AA non-merah (bukan Colors.red / 0xFFD32F2F / AppColors.danger).
        expect(marahIcon.color, isNot(AppColors.danger));
        expect(marahIcon.color, isNot(Colors.red));
        expect(takutIcon.color, isNot(AppColors.danger));
        expect(takutIcon.color, isNot(Colors.red));

        // Semantics tetap mencantumkan label Marah & Takut.
        expect(find.bySemanticsLabel(RegExp('Marah')), findsWidgets);
        expect(find.bySemanticsLabel(RegExp('Takut')), findsWidgets);
      },
    );

    testWidgets(
      'T-2: ChildProgressPage menampilkan Episode 03 di Jejak Ceritamu & counter X/3 Episode',
      (tester) async {
        final env = await _seedChild(
          grade: '1',
          track: GradeTrack.grade13,
          completedEpisodes: const <String>['ep01', 'ep02'],
        );
        addTearDown(env.audio.dispose);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              sharedPreferencesProvider.overrideWithValue(env.prefs),
              audioServiceProvider.overrideWithValue(env.audio),
              ambientAnimationsEnabledProvider.overrideWithValue(false),
            ],
            child: MaterialApp(
              theme: AppTheme.buildTheme(),
              home: const ChildProgressPage(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('2/3 Episode'), findsOneWidget);
        expect(
          find.byKey(const Key('progress_trail_step_ep03')),
          findsOneWidget,
        );
        expect(find.text('Episode 03: Perpustakaan Sekolah'), findsOneWidget);
        expect(
          find.byKey(const Key('progress_locked_badge_ep03')),
          findsOneWidget,
        );
      },
    );

    test('T-3: buildActivityTrailLines menampilkan "Episode 03" (bukan "ep03") dan mencatat penyelesaian Ep03', () {
      final state = AppState(
        profile: LocalProfile(
          profileId: 'sc_m51_t3',
          nickname: 'Nadia',
          avatarId: 'avatar_01',
          gradeTrack: GradeTrack.grade13,
          grade: '2',
          createdAt: DateTime.utc(2026, 12, 10),
        ),
        progressList: <EpisodeProgress>[
          EpisodeProgress(
            profileId: 'sc_m51_t3',
            episodeId: 'ep03',
            gradeTrack: GradeTrack.grade13,
            status: EpisodeStatus.completed,
            completedAt: DateTime.utc(2026, 12, 14),
          ),
        ],
        activeSession: StorySession(
          profileId: 'sc_m51_t3',
          episodeId: 'ep03',
          gradeTrack: GradeTrack.grade13,
          currentNodeId: 'ep03_g13_intro',
          contentVersion: 1,
          updatedAt: DateTime.utc(2026, 12, 14),
        ),
      );

      final lines = buildActivityTrailLines(
        state,
        now: DateTime.utc(2026, 12, 20),
      );
      final joined = lines.join('\n');

      expect(joined, contains('Episode 03 selesai pada 14 Des 2026.'));
      expect(
        joined,
        contains('Terakhir berhenti di bagian Episode 03 pada 14 Des 2026.'),
      );
      expect(joined.contains('bagian ep03'), isFalse);
    });

    testWidgets(
      'T-4 & T-5: EpisodeMapPage menampilkan "Perpustakaan Sekolah" utuh (maxLines >= 2, tanpa ellipsis) di 1280x900 & 360x640, '
      'Lala tidak menutupi label Episode 01, dan CTA "Mulai Episode 03" terlihat penuh di 360x640 tanpa overflow',
      (tester) async {
        final env = await _seedChild(
          grade: '1',
          track: GradeTrack.grade13,
          completedEpisodes: const <String>['ep01', 'ep02'],
        );
        addTearDown(env.audio.dispose);

        for (final size in const <Size>[Size(1280, 900), Size(360, 640)]) {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1.0;

          await tester.pumpWidget(
            ProviderScope(
              key: UniqueKey(),
              overrides: [
                sharedPreferencesProvider.overrideWithValue(env.prefs),
                audioServiceProvider.overrideWithValue(env.audio),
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

          expect(tester.takeException(), isNull);
          expect(find.text('Segera hadir'), findsNWidgets(2));

          // T-4: Pil label node ep03 tidak memakai TextOverflow.ellipsis & mengizinkan >= 2 baris.
          final ep03LabelFinder = find.descendant(
            of: find.byKey(const Key('map_node_ep03')),
            matching: find.text('Perpustakaan Sekolah'),
          );
          expect(ep03LabelFinder, findsOneWidget);
          final ep03LabelWidget = tester.widget<Text>(ep03LabelFinder);
          expect(ep03LabelWidget.maxLines, greaterThanOrEqualTo(2));
          expect(ep03LabelWidget.overflow, isNot(TextOverflow.ellipsis));

          if (size.width == 360) {
            // T-5a: Sprite Lala di mobile tidak menabrak kotak label "Episode 01".
            final lalaFinder = find.byKey(const Key('map_lala_mascot'));
            expect(lalaFinder, findsOneWidget);
            final lalaRect = tester.getRect(lalaFinder);
            final ep01LabelRect = tester.getRect(find.text('Episode 01'));
            expect(
              lalaRect.overlaps(ep01LabelRect),
              isFalse,
              reason:
                  'Sprite Lala ($lalaRect) tidak boleh menutupi label Episode 01 ($ep01LabelRect).',
            );

            // T-5b: Tombol CTA footer "Mulai Episode 03" utuh berada di dalam viewport 360x640.
            final ctaFinder = find.byKey(
              const Key('episode_map_start_ep03_button'),
            );
            expect(ctaFinder, findsOneWidget);
            final ctaRect = tester.getRect(ctaFinder);
            expect(
              ctaRect.bottom,
              lessThanOrEqualTo(size.height),
              reason:
                  'CTA Mulai Episode 03 (bottom=${ctaRect.bottom}) harus terlihat penuh di tinggi ${size.height}.',
            );
          }
        }

        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      },
    );

    testWidgets(
      'T-6: EndingCelebrationBanner menghilangkan duplikasi "Stiker Baru: Stiker ..." menjadi "Hadiah Baru: Stiker ..." tanpa mengubah label non-duplikat',
      (tester) async {
        final audio = FakeAudioService();
        addTearDown(audio.dispose);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              audioServiceProvider.overrideWithValue(audio),
              ambientAnimationsEnabledProvider.overrideWithValue(false),
            ],
            child: MaterialApp(
              theme: AppTheme.buildTheme(),
              home: const Scaffold(
                body: SingleChildScrollView(
                  child: EndingCelebrationBanner(
                    nodeId: 'ep03_g13_ending',
                    title: 'Membaca Bersama dengan Gembira',
                    rewardId: 'sticker_buku_ceria',
                    rewardLabel: 'Stiker Baru: Stiker Buku Ceria',
                    actors: <StageActor>[
                      StageActor(
                        character: StoryCharacterId.bima,
                        expression: CharacterExpression.senang,
                      ),
                    ],
                    reducedMotion: true,
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Hadiah Baru: Stiker Buku Ceria'), findsOneWidget);
        expect(find.text('Stiker Baru: Stiker Buku Ceria'), findsNothing);

        // Label non-duplikat tetap dipertahankan.
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              audioServiceProvider.overrideWithValue(audio),
              ambientAnimationsEnabledProvider.overrideWithValue(false),
            ],
            child: MaterialApp(
              theme: AppTheme.buildTheme(),
              home: const Scaffold(
                body: SingleChildScrollView(
                  child: EndingCelebrationBanner(
                    nodeId: 'ep02_g13_ending',
                    title: 'Ayunan Milik Bersama',
                    rewardId: 'sticker_ayunan_ceria',
                    rewardLabel: 'Stiker Baru: Ayunan Ceria',
                    actors: <StageActor>[
                      StageActor(
                        character: StoryCharacterId.bima,
                        expression: CharacterExpression.senang,
                      ),
                    ],
                    reducedMotion: true,
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Stiker Baru: Ayunan Ceria'), findsOneWidget);
      },
    );
  });
}
