import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sahabat_cilik/app/providers/app_providers.dart';
import 'package:sahabat_cilik/app/theme/app_theme.dart';
import 'package:sahabat_cilik/core/assets/app_assets.dart';
import 'package:sahabat_cilik/core/widgets/child_illustrations.dart';
import 'package:sahabat_cilik/core/widgets/game_ui.dart';
import 'package:sahabat_cilik/data/local_storage/local_storage_models.dart';
import 'package:sahabat_cilik/data/repositories/local_storage_repository.dart';
import 'package:sahabat_cilik/features/child/story_player/story_player_page.dart';
import 'package:sahabat_cilik/features/child/story_player/widgets/views/comic_speech_bubble.dart';
import 'package:sahabat_cilik/features/child/story_player/widgets/views/story_player_hud.dart';
import 'package:sahabat_cilik/game_engine/models/grade_track.dart';
import 'package:sahabat_cilik/game_engine/models/story_node.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Membangun instansi `SharedPreferences` uji yang telah memuat profil anak,
/// preferensi lokal, dan checkpoint sesi cerita pada [gradeTrack] serta
/// [nodeId] tertentu agar `StoryPlayerPage` langsung membuka node target.
Future<SharedPreferences> _createSeededPrefs({
  required GradeTrack gradeTrack,
  required String nodeId,
  double textScale = 1.0,
  bool reducedMotion = true,
}) async {
  SharedPreferences.setMockInitialValues(<String, Object>{});
  final prefs = await SharedPreferences.getInstance();
  final repo = SharedPreferencesStorageRepository.fromPrefs(prefs);
  await repo.saveProfile(
    LocalProfile(
      profileId: 'qa_a1_core',
      avatarId: 'avatar_01',
      gradeTrack: gradeTrack,
      nickname: 'Sahabat Bintang',
      createdAt: DateTime.utc(2026, 12, 8),
    ),
  );
  await repo.saveSettings(
    AppSettings(
      narrationEnabled: false,
      sfxEnabled: false,
      textScale: textScale,
      reducedMotion: reducedMotion,
    ),
  );
  await repo.saveCheckpoint(
    StorySession(
      profileId: 'qa_a1_core',
      episodeId: 'ep01',
      gradeTrack: gradeTrack,
      currentNodeId: nodeId,
      contentVersion: 2,
      updatedAt: DateTime.utc(2026, 12, 8),
    ),
  );
  return prefs;
}

/// Mengatur ukuran viewport fisik [size] dengan `devicePixelRatio = 1.0` dan
/// skala teks [textScale], lalu mengembalikannya otomatis setelah tes selesai.
void _configureViewport(
  WidgetTester tester,
  Size size, {
  double textScale = 1.0,
}) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
    tester.platformDispatcher.clearTextScaleFactorTestValue();
  });
}

/// Merender `StoryPlayerHud` terisolasi untuk verifikasi jarak tombol,
/// breakpoint lebar, target sentuh minimal `48 dp`, dan ketahanan skala teks.
Future<void> _pumpHud(
  WidgetTester tester, {
  required bool isWideHud,
  double textScale = 1.0,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        ambientAnimationsEnabledProvider.overrideWithValue(false),
      ],
      child: MaterialApp(
        theme: AppTheme.buildTheme(),
        home: MediaQuery(
          data: MediaQueryData(
            size: tester.view.physicalSize / tester.view.devicePixelRatio,
            textScaler: TextScaler.linear(textScale),
          ),
          child: Scaffold(
            body: StoryPlayerHud(
              effectiveWeather: HeartWeather.partlySunny,
              soundActive: true,
              narrationEnabled: true,
              sfxEnabled: true,
              reducedMotion: true,
              isWideHud: isWideHud,
              onExit: () {},
              onToggleSound: () {},
              onHelp: () {},
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// Menjalankan seluruh skenario tes regresi visual Fase A-1 Core (A-1a HUD gap,
/// A-1b panel cerita papercraft, A-1c mode ringkas & Sticky CTA di 360x640,
/// serta kepatuhan `reducedMotion`).
void main() {
  group('Fase A-1 Core — Regresi Visual & Aksesibilitas Panggung Cerita', () {
    testWidgets(
      'A-1a: jarak antar elemen HUD bernilai tepat 10 dp di 360x640 dan 440x800',
      (tester) async {
        for (final entry in <(Size, bool)>[
          (const Size(360, 640), false),
          (const Size(440, 800), true),
        ]) {
          _configureViewport(tester, entry.$1);
          await _pumpHud(tester, isWideHud: entry.$2);

          final hudRow = tester.widget<Row>(
            find.descendant(
              of: find.byType(StoryPlayerHud),
              matching: find.byType(Row),
            ).first,
          );
          final gapBoxes = hudRow.children
              .whereType<SizedBox>()
              .where((box) => box.width != null)
              .toList(growable: false);

          expect(gapBoxes, hasLength(3));
          for (final box in gapBoxes) {
            expect(box.width, equals(10.0));
          }

          final soundRect = tester.getRect(
            find.byKey(const Key('story_player_sound_toggle_button')),
          );
          final helpRect = tester.getRect(
            find.byKey(const Key('story_player_help_button')),
          );
          final exitRect = tester.getRect(
            find.byKey(const Key('story_player_exit_button')),
          );
          expect(helpRect.left - soundRect.right, closeTo(10.0, 0.5));
          expect(exitRect.width, greaterThanOrEqualTo(48.0));
          expect(exitRect.height, greaterThanOrEqualTo(48.0));
          expect(soundRect.width, greaterThanOrEqualTo(48.0));
          expect(soundRect.height, greaterThanOrEqualTo(48.0));
          expect(helpRect.width, greaterThanOrEqualTo(48.0));
          expect(helpRect.height, greaterThanOrEqualTo(48.0));
          expect(tester.takeException(), isNull);
        }
      },
    );

    testWidgets(
      'A-1a: HUD di 360x640 dengan TextScaler.linear(1.5) bebas overflow',
      (tester) async {
        _configureViewport(tester, const Size(360, 640), textScale: 1.5);
        await _pumpHud(tester, isWideHud: false, textScale: 1.5);

        expect(tester.takeException(), isNull);
        expect(find.byType(HeartWeatherPill), findsOneWidget);
        final helpRect = tester.getRect(
          find.byKey(const Key('story_player_help_button')),
        );
        expect(helpRect.right, lessThanOrEqualTo(360.0));
        expect(helpRect.height, greaterThanOrEqualTo(48.0));
      },
    );

    testWidgets(
      'A-1b: SceneIllustrationCard memakai panel papercraft berfokus & cacheWidth berbeda dari AtmosphericStageLayer',
      (tester) async {
        _configureViewport(tester, const Size(768, 1024));
        const assetId = 'bg_school_yard';
        final expectedBgPath = AppAssets.backgroundForAssetId(assetId);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              ambientAnimationsEnabledProvider.overrideWithValue(false),
            ],
            child: MaterialApp(
              theme: AppTheme.buildTheme(),
              home: const Scaffold(
                body: AtmosphericStageLayer(
                  backgroundAssetId: assetId,
                  heartWeather: HeartWeather.partlySunny,
                  reducedMotion: true,
                  child: Center(
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: SceneIllustrationCard(
                        assetId: assetId,
                        heartWeather: HeartWeather.partlySunny,
                        reducedMotion: true,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('scene_papercraft_window')), findsOneWidget);

        // Gambar latar AtmosphericStageLayer harus tetap pakai ValueKey(bgPath) & AssetImage.
        final atmosphericImage = tester.widget<Image>(
          find.byKey(ValueKey<String>(expectedBgPath)),
        );
        expect(atmosphericImage.image, isA<AssetImage>());

        // Pastikan tidak ada satu pun Image di dalam SceneIllustrationCard yang
        // memakai ValueKey atau ImageProvider identik dengan AtmosphericStageLayer.
        final sceneImages = tester.widgetList<Image>(
          find.descendant(
            of: find.byType(SceneIllustrationCard),
            matching: find.byType(Image),
          ),
        );
        for (final img in sceneImages) {
          expect(img.key, isNot(equals(atmosphericImage.key)));
          expect(img.image, isNot(equals(atmosphericImage.image)));
        }

        final panelImageFinder = find.byKey(
          ValueKey<String>('papercraft_panel_$expectedBgPath'),
        );
        expect(panelImageFinder, findsOneWidget);
        final panelImage = tester.widget<Image>(panelImageFinder);

        expect(panelImage.image, isA<ResizeImage>());
        final resized = panelImage.image as ResizeImage;
        expect(resized.width, equals(600));
        expect(panelImage.alignment, isNot(equals(Alignment.center)));
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'A-1c: CTA utama terlihat tanpa scroll di 360x640 pada StorySceneView dan StoryConsequenceView (1.0x & 1.5x)',
      (tester) async {
        final cases = <(GradeTrack, String, Key, double)>[
          (
            GradeTrack.grade13,
            'ep01_g13_sc01',
            const Key('story_scene_next_button'),
            1.0,
          ),
          (
            GradeTrack.grade13,
            'ep01_g13_con01_b',
            const Key('story_consequence_next_button'),
            1.0,
          ),
          (
            GradeTrack.grade46,
            'ep01_g46_sc01',
            const Key('story_scene_next_button'),
            1.0,
          ),
          (
            GradeTrack.grade46,
            'ep01_g46_con01_c',
            const Key('story_consequence_next_button'),
            1.0,
          ),
          (
            GradeTrack.grade13,
            'ep01_g13_sc01',
            const Key('story_scene_next_button'),
            1.5,
          ),
          (
            GradeTrack.grade13,
            'ep01_g13_con01_b',
            const Key('story_consequence_next_button'),
            1.5,
          ),
        ];

        for (final testCase in cases) {
          _configureViewport(
            tester,
            const Size(360, 640),
            textScale: testCase.$4,
          );
          final prefs = await _createSeededPrefs(
            gradeTrack: testCase.$1,
            nodeId: testCase.$2,
            textScale: testCase.$4,
          );

          await tester.pumpWidget(
            ProviderScope(
              key: ValueKey<String>(
                'scope_${testCase.$1.wireValue}_${testCase.$2}_${testCase.$4}',
              ),
              overrides: [
                sharedPreferencesProvider.overrideWithValue(prefs),
                ambientAnimationsEnabledProvider.overrideWithValue(false),
              ],
              child: MaterialApp(
                theme: AppTheme.buildTheme(),
                home: const StoryPlayerPage(episodeId: 'ep01'),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.byType(StickyStoryActionBar), findsOneWidget);
          final ctaFinder = find.byKey(testCase.$3);
          expect(ctaFinder, findsOneWidget);

          final ctaRect = tester.getRect(ctaFinder);
          expect(ctaRect.top, greaterThanOrEqualTo(0.0));
          expect(ctaRect.bottom, lessThanOrEqualTo(640.0));
          expect(ctaRect.height, greaterThanOrEqualTo(48.0));

          // Pastikan mode ringkas pada ComicSpeechBubble aktif (pointer 8 dp, padding 14 dp).
          final bubble = tester.widget<ComicSpeechBubble>(
            find.byType(ComicSpeechBubble),
          );
          expect(bubble.compact, isTrue);

          final pointerPaint = tester.widget<CustomPaint>(
            find
                .descendant(
                  of: find.byType(ComicSpeechBubble),
                  matching: find.byType(CustomPaint),
                )
                .first,
          );
          expect(pointerPaint.size, equals(const Size(22, 8)));

          final bubbleCard = tester.widget<GameCard>(
            find.descendant(
              of: find.byType(ComicSpeechBubble),
              matching: find.byType(GameCard),
            ),
          );
          expect(bubbleCard.padding, equals(const EdgeInsets.all(14)));
          expect(tester.takeException(), isNull);
        }
      },
    );

    testWidgets(
      'reducedMotion=true menghentikan animasi berjalan dan langsung menampilkan teks penuh',
      (tester) async {
        _configureViewport(tester, const Size(360, 640));
        const sampleDialog =
            'Bima merasa tenang saat teman-temannya hadir membantu dengan cara aman.';

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              // Tetap aktifkan ambient provider agar bukti berasal dari reducedMotion=true.
              ambientAnimationsEnabledProvider.overrideWithValue(true),
            ],
            child: MaterialApp(
              theme: AppTheme.buildTheme(),
              home: const Scaffold(
                body: AtmosphericStageLayer(
                  backgroundAssetId: 'bg_school_yard',
                  heartWeather: HeartWeather.rainbow,
                  reducedMotion: true,
                  child: SingleChildScrollView(
                    child: Column(
                      children: [
                        HeartWeatherPill(
                          weather: HeartWeather.rainbow,
                          reducedMotion: true,
                        ),
                        SceneIllustrationCard(
                          assetId: 'bg_school_yard',
                          heartWeather: HeartWeather.rainbow,
                          reducedMotion: true,
                          compact: true,
                        ),
                        ComicSpeechBubble(
                          nodeId: 'test_rm_node',
                          speaker: 'Narator',
                          text: sampleDialog,
                          reducedMotion: true,
                          compact: true,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );

        // Satu pump tunggal cukup karena tidak ada animasi typewriter atau ambient berjalan.
        await tester.pump();
        expect(find.text(sampleDialog), findsOneWidget);

        // pumpAndSettle harus segera selesai tanpa timeout ticker yang terus berputar.
        final settledFrames = await tester.pumpAndSettle();
        expect(settledFrames, equals(1));
        expect(tester.binding.hasScheduledFrame, isFalse);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
