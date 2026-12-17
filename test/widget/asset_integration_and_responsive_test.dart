import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sahabat_cilik/app/app.dart';
import 'package:sahabat_cilik/app/providers/app_providers.dart';
import 'package:sahabat_cilik/app/router.dart';
import 'package:sahabat_cilik/core/widgets/child_illustrations.dart';
import 'package:sahabat_cilik/core/widgets/game_ui.dart';
import 'package:sahabat_cilik/data/local_storage/local_storage_models.dart';
import 'package:sahabat_cilik/data/repositories/content_repository.dart';
import 'package:sahabat_cilik/data/repositories/local_storage_repository.dart';
import 'package:sahabat_cilik/features/child/progress/child_progress_page.dart';
import 'package:sahabat_cilik/game_engine/models/grade_track.dart';
import 'package:sahabat_cilik/game_engine/models/story_node.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  group('Integrasi Aset Ilustrasi, Fallback EC-013, & Responsivitas', () {
    testWidgets(
      'EC-013: errorBuilder fallback bekerja aman tanpa crash saat path aset gagal dimuat',
      (tester) async {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              ambientAnimationsEnabledProvider.overrideWithValue(false),
            ],
            child: const MaterialApp(
              home: Scaffold(
                body: AtmosphericStageLayer(
                  overrideBackgroundAssetPath: 'assets/images/missing_stage.jpg',
                  heartWeather: HeartWeather.rainy,
                  reducedMotion: true,
                  child: SingleChildScrollView(
                    child: Column(
                      children: [
                        SceneIllustrationCard(
                          assetId: 'bg_school_yard',
                          overrideBackgroundAssetPath:
                              'assets/images/missing_scene.jpg',
                          actors: <StageActor>[
                            StageActor(
                              character: StoryCharacterId.bima,
                              expression: CharacterExpression.sedih,
                              isSpeaking: true,
                            ),
                          ],
                          reducedMotion: true,
                        ),
                        SizedBox(height: 12),
                        CartoonCharacterPortrait(
                          character: StoryCharacterId.bima,
                          expression: CharacterExpression.sedih,
                          overrideAssetPath: 'assets/images/missing_bima.png',
                          reducedMotion: true,
                        ),
                        SizedBox(height: 12),
                        CartoonCharacterPortrait(
                          character: StoryCharacterId.lala,
                          expression: CharacterExpression.khawatir,
                          fullBodyStage: false,
                          size: 64,
                          overrideAssetPath: 'assets/images/missing_lala.png',
                          reducedMotion: true,
                        ),
                        SizedBox(height: 12),
                        RewardBadgeImage(
                          overrideAssetPath: 'assets/images/missing_badge.png',
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(
          find.byKey(const Key('atmospheric_background_fallback')),
          findsOneWidget,
        );
        expect(find.byKey(const Key('scene_background_fallback')), findsOneWidget);
        expect(find.byKey(const Key('fallback_bima')), findsOneWidget);
        expect(find.byKey(const Key('fallback_lala')), findsOneWidget);
        expect(find.byKey(const Key('reward_badge_fallback')), findsOneWidget);
      },
    );

    Future<void> verifyNoOverflowAcrossApp(
      WidgetTester tester, {
      required Size viewportSize,
      required double textScale,
      required bool selectGrade46,
    }) async {
      tester.view.physicalSize = viewportSize;
      tester.view.devicePixelRatio = 1.0;
      tester.platformDispatcher.textScaleFactorTestValue = textScale;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        tester.platformDispatcher.clearTextScaleFactorTestValue();
      });

      SharedPreferences.setMockInitialValues(<String, Object>{});
      final prefs = await SharedPreferences.getInstance();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            ambientAnimationsEnabledProvider.overrideWithValue(false),
            appInitialLocationProvider.overrideWithValue('/home'),
          ],
          child: const SahabatCilikApp(),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Layar Judul (HomeAreaPage)
      expect(find.byKey(const Key('home_play_cta')), findsOneWidget);
      await _tapVisible(tester, find.byKey(const Key('home_play_cta')));

      // 2. Onboarding 1 layar Kenalan (pilih balon kelas 1–3 -> Lanjut).
      await _tapVisible(
        tester,
        find.byKey(const Key('class_balloon_2')),
      );
      await _tapVisible(
        tester,
        find.byKey(const Key('onboarding_submit_button')),
      );
      if (selectGrade46) {
        // Jalur kelas 4–6 tetap didukung melalui Pengaturan Anak.
        await _tapVisible(
          tester,
          find.byKey(const Key('child_home_settings_button')),
        );
        await _tapVisible(tester, find.text('Kelas 4–6 SD'));
        await _tapVisible(
          tester,
          find.byKey(const Key('confirm_switch_track_button')),
        );
        await tester.pageBack();
        await tester.pumpAndSettle();
      }

      // 3. Beranda Anak (ChildHomePage) -> Peta Episode (EpisodeMapPage) -> Mulai Story Player
      expect(find.byKey(const Key('child_home_primary_cta')), findsOneWidget);
      await _tapVisible(tester, find.text('Lihat Peta Episode Lengkap'));
      expect(find.text('Peta Petualangan Sekolah'), findsOneWidget);
      await _tapVisible(tester, find.text('Mulai Episode 01'));

      // 4. Story Player: Intro -> Scene 1 -> Mekanik 1 -> Scene 2 -> Choice (4 karakter!)
      await _tapVisible(
        tester,
        find.byKey(const Key('story_intro_start_button')),
      );
      await _tapVisible(
        tester,
        find.byKey(const Key('story_scene_next_button')),
      );

      if (selectGrade46) {
        // Clue Hunt (3 petunjuk)
        await _tapVisible(tester, find.byKey(const Key('clue_pin_clue_face')));
        await _tapVisible(tester, find.byKey(const Key('clue_pin_clue_repeat')));
        await _tapVisible(tester, find.byKey(const Key('clue_pin_clue_crowd')));
        await _tapVisible(tester, find.byKey(const Key('clue_hunt_next_button')));
      } else {
        // Emotion Sticker
        await _tapVisible(
          tester,
          find.byKey(const Key('emotion_sticker_sedih')),
        );
        await _tapVisible(
          tester,
          find.byKey(const Key('emotion_sticker_next_button')),
        );
      }

      // Scene 2 -> Choice (4 karakter berdiri sejajar)
      await _tapVisible(
        tester,
        find.byKey(const Key('story_scene_next_button')),
      );
      expect(find.byKey(const Key('choice_button_c')), findsOneWidget);

      if (selectGrade46) {
        // Cek juga Riko terkejut di Choice B -> Rewind -> Choice D -> Sentence Builder 3 balok -> Ending
        await _tapVisible(tester, find.byKey(const Key('choice_button_b')));
        await _tapVisible(
          tester,
          find.byKey(const Key('story_consequence_next_button')),
        );
        await _tapVisible(tester, find.byKey(const Key('story_rewind_button')));
        await _tapVisible(tester, find.byKey(const Key('choice_button_d')));
      } else {
        await _tapVisible(tester, find.byKey(const Key('choice_button_c')));
      }

      await _tapVisible(
        tester,
        find.byKey(const Key('story_consequence_next_button')),
      );
      await _tapVisible(
        tester,
        find.byKey(const Key('story_feedback_next_button')),
      );

      // Sentence Builder
      await _tapVisible(tester, find.byKey(const Key('sentence_block_blk_1')));
      await _tapVisible(tester, find.byKey(const Key('sentence_block_blk_2')));
      if (selectGrade46) {
        await _tapVisible(
          tester,
          find.byKey(const Key('sentence_block_blk_3')),
        );
      }
      await _tapVisible(
        tester,
        find.byKey(const Key('sentence_builder_next_button')),
      );

      // Reflection -> Ending (RewardBadgeImage)
      await _tapVisible(
        tester,
        find.byKey(
          Key(
            selectGrade46
                ? 'reflection_option_safe_defender_all'
                : 'reflection_option_guru',
          ),
        ),
      );
      await _tapVisible(
        tester,
        find.byKey(const Key('reflection_continue_button')),
      );
      expect(
        find.byKey(const Key('ending_reward_badge_image')),
        findsOneWidget,
      );

      // Kembali ke Beranda -> buka Progres & Lencana (RewardBadgeImage di daftar lencana)
      await _tapVisible(
        tester,
        find.byKey(const Key('ending_back_to_home_button')),
      );
      await _tapVisible(
        tester,
        find.byKey(const Key('child_home_progress_button')),
      );
      final expectedTrackKey = selectGrade46 ? 'grade_4_6' : 'grade_1_3';
      expect(
        find.byKey(
          Key(
            'progress_reward_badge_${expectedTrackKey}_badge_ep01_sahabat_peduli',
          ),
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    }

    testWidgets(
      'Bebas overflow pada 360x640 portrait + textScale 1.3x (jalur Kelas 1–3)',
      (tester) async {
        await verifyNoOverflowAcrossApp(
          tester,
          viewportSize: const Size(360, 640),
          textScale: 1.3,
          selectGrade46: false,
        );
      },
    );

    testWidgets(
      'Bebas overflow pada 640x360 landscape + textScale 1.3x (jalur Kelas 1–3)',
      (tester) async {
        await verifyNoOverflowAcrossApp(
          tester,
          viewportSize: const Size(640, 360),
          textScale: 1.3,
          selectGrade46: false,
        );
      },
    );

    testWidgets(
      'Bebas overflow pada 360x640 portrait + textScale 1.3x (jalur Kelas 4–6)',
      (tester) async {
        await verifyNoOverflowAcrossApp(
          tester,
          viewportSize: const Size(360, 640),
          textScale: 1.3,
          selectGrade46: true,
        );
      },
    );

    testWidgets(
      'Bebas overflow pada 640x360 landscape + textScale 1.3x (jalur Kelas 4–6)',
      (tester) async {
        await verifyNoOverflowAcrossApp(
          tester,
          viewportSize: const Size(640, 360),
          textScale: 1.3,
          selectGrade46: true,
        );
      },
    );

    testWidgets(
      'Desktop Web (1280x800) bebas overflow pada breakpoint lebar (isWide && !isShortViewport)',
      (tester) async {
        await verifyNoOverflowAcrossApp(
          tester,
          viewportSize: const Size(1280, 800),
          textScale: 1.0,
          selectGrade46: false,
        );
      },
    );

    testWidgets(
      'ChildProgressPage merender 2 lencana (grade_1_3 & grade_4_6) dengan key unik tanpa bentrok',
      (tester) async {
        SharedPreferences.setMockInitialValues(<String, Object>{});
        final prefs = await SharedPreferences.getInstance();
        final repo = SharedPreferencesStorageRepository.fromPrefs(prefs);
        final contentRepo = LocalAssetContentRepository();
        final ep13 = await contentRepo.loadEpisode(
          episodeId: 'ep01',
          gradeTrack: GradeTrack.grade13,
        );
        final ep46 = await contentRepo.loadEpisode(
          episodeId: 'ep01',
          gradeTrack: GradeTrack.grade46,
        );
        await repo.saveProfile(
          LocalProfile(
            profileId: 'p_dual_badge',
            gradeTrack: GradeTrack.grade13,
            avatarId: 'avatar_01',
            nickname: 'Bintang',
            createdAt: DateTime(2026, 12, 1),
          ),
        );
        await repo.recordEpisodeCompletion(
          profileId: 'p_dual_badge',
          episode: (ep13 as ContentLoadSuccess).episode,
          rewardId: 'badge_ep01_sahabat_peduli',
          completedAt: DateTime(2026, 12, 1),
        );
        await repo.recordEpisodeCompletion(
          profileId: 'p_dual_badge',
          episode: (ep46 as ContentLoadSuccess).episode,
          rewardId: 'badge_ep01_sahabat_peduli',
          completedAt: DateTime(2026, 12, 2),
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              sharedPreferencesProvider.overrideWithValue(prefs),
              ambientAnimationsEnabledProvider.overrideWithValue(false),
            ],
            child: const MaterialApp(home: ChildProgressPage()),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(
            const Key(
              'progress_reward_badge_grade_1_3_badge_ep01_sahabat_peduli',
            ),
          ),
          findsOneWidget,
        );
        expect(
          find.byKey(
            const Key(
              'progress_reward_badge_grade_4_6_badge_ep01_sahabat_peduli',
            ),
          ),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      },
    );
  });
}
