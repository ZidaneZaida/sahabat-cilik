import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:sahabat_cilik/app/providers/app_providers.dart';
import 'package:sahabat_cilik/app/theme/app_theme.dart';
import 'package:sahabat_cilik/core/theme/stage_tokens.dart';
import 'package:sahabat_cilik/core/widgets/child_illustrations.dart';
import 'package:sahabat_cilik/core/widgets/game_ui.dart';
import 'package:sahabat_cilik/data/local_storage/local_storage_models.dart';
import 'package:sahabat_cilik/data/repositories/local_storage_repository.dart';
import 'package:sahabat_cilik/features/child/settings/child_settings_page.dart';
import 'package:sahabat_cilik/features/child/story_player/widgets/mechanics/clue_hunt_stage_overlay.dart';
import 'package:sahabat_cilik/features/child/story_player/widgets/mechanics/clue_pin_button.dart';
import 'package:sahabat_cilik/game_engine/models/grade_track.dart';
import 'package:sahabat_cilik/game_engine/models/story_node.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Mengatur ukuran viewport uji serta skala teks sementara lalu meresetnya.
void _setViewport(WidgetTester tester, Size size, {double textScale = 1.0}) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
    tester.platformDispatcher.clearTextScaleFactorTestValue();
  });
}

/// Node contoh Episode 02 (Jalur 4–6) dengan 3 petunjuk Detektif Sosial.
final ClueHuntNode _sampleEp02ClueNode = ClueHuntNode(
  nodeId: 'ep02_g46_clue',
  prompt: 'Temukan 3 tanda pengucilan di lapangan bermain sekarang!',
  assetId: 'bg_taman_bermain',
  heartWeather: HeartWeather.rainy,
  meterResultLabel: 'Pengucilan berulang menyakiti teman, bukan candaan.',
  requiredCluesCount: 3,
  learningObjectives: const <String>['social_exclusion_awareness'],
  clues: <ClueHuntItem>[
    ClueHuntItem(
      id: 'clue_ekspresi_bima',
      label: 'Ekspresi Bima murung',
      zoneKey: 'wajah_bima',
      detailText: 'Bima menunduk sedih saat ditolak ikut bermain.',
    ),
    ClueHuntItem(
      id: 'clue_jarak_berdiri',
      label: 'Jarak berdiri menjauh',
      zoneKey: 'jarak_tim',
      detailText: 'Bima berdiri sendirian jauh dari lingkaran teman.',
    ),
    ClueHuntItem(
      id: 'clue_tangan_gelisah',
      label: 'Tangan Bima gelisah',
      zoneKey: 'sikap_bima',
      detailText: 'Bima meremas ujung bajunya karena merasa cemas.',
    ),
  ],
  nextNodeId: 'ep02_g46_choice',
);

const List<StageActor> _sampleActors = <StageActor>[
  StageActor(
    character: StoryCharacterId.bima,
    expression: CharacterExpression.sedih,
  ),
  StageActor(
    character: StoryCharacterId.riko,
    expression: CharacterExpression.mengejek,
  ),
  StageActor(
    character: StoryCharacterId.lala,
    expression: CharacterExpression.khawatir,
    isSpeaking: true,
  ),
];

void main() {
  group('Polish Visual QA (M4b.1 + M8.1 + M6.1) — 4 Perbaikan Temuan', () {
    testWidgets(
      'FIX-1: ClueHuntStageOverlay menampilkan 3 pin di bawah panggung pada mobile 360x640 (1.0x & 1.5x) tanpa terpotong, semua >= 64dp & tappable, serta Desktop tetap di overlay',
      (tester) async {
        SharedPreferences.setMockInitialValues(<String, Object>{});
        final prefs = await SharedPreferences.getInstance();

        // 1. Mobile 360x640 @ 1.0x: pin keluar dari overlay kartu ilustrasi.
        _setViewport(tester, const Size(360, 640), textScale: 1.0);
        var completedCalled = false;
        await tester.pumpWidget(
          ProviderScope(
            key: UniqueKey(),
            overrides: [
              sharedPreferencesProvider.overrideWithValue(prefs),
              ambientAnimationsEnabledProvider.overrideWithValue(false),
            ],
            child: MaterialApp(
              theme: AppTheme.buildTheme(),
              home: Scaffold(
                body: SingleChildScrollView(
                  padding: const EdgeInsets.all(14),
                  child: ClueHuntStageOverlay(
                    node: _sampleEp02ClueNode,
                    actors: _sampleActors,
                    isTransitioning: false,
                    reducedMotion: true,
                    onCompleted: () => completedCalled = true,
                    onContinue: () {},
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        // Di mobile (< 480 dp), 3 CluePinButton tidak menumpuk di dalam SceneIllustrationCard.
        expect(
          find.descendant(
            of: find.byType(SceneIllustrationCard),
            matching: find.byType(CluePinButton),
          ),
          findsNothing,
        );
        expect(find.byType(CluePinButton), findsNWidgets(3));

        for (final clue in _sampleEp02ClueNode.clues) {
          final pinFinder = find.byKey(Key('clue_pin_${clue.id}'));
          expect(pinFinder, findsOneWidget);
          final currentSceneRect = tester.getRect(
            find.byType(SceneIllustrationCard),
          );
          final pinRect = tester.getRect(pinFinder);
          expect(
            pinRect.top,
            greaterThanOrEqualTo(currentSceneRect.bottom - 1.0),
            reason: 'Pin ${clue.id} di mobile harus di bawah kartu ilustrasi',
          );
          expect(
            pinRect.height,
            greaterThanOrEqualTo(64.0),
            reason: 'Tinggi pin ${clue.id} harus >= 64 dp',
          );
          await tester.ensureVisible(pinFinder);
          await tester.tap(pinFinder);
          await tester.pumpAndSettle();
        }
        expect(completedCalled, isTrue);
        expect(
          find.text('Meteran Candaan vs Menyakiti: 3 dari 3'),
          findsOneWidget,
        );

        // 2. Mobile 360x640 @ 1.5x: bebas overflow & 3 pin tampil utuh.
        _setViewport(tester, const Size(360, 640), textScale: 1.5);
        await tester.pumpWidget(
          ProviderScope(
            key: UniqueKey(),
            overrides: [
              sharedPreferencesProvider.overrideWithValue(prefs),
              ambientAnimationsEnabledProvider.overrideWithValue(false),
            ],
            child: MaterialApp(
              theme: AppTheme.buildTheme(),
              home: Scaffold(
                body: SingleChildScrollView(
                  padding: const EdgeInsets.all(14),
                  child: ClueHuntStageOverlay(
                    node: _sampleEp02ClueNode,
                    actors: _sampleActors,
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
        expect(tester.takeException(), isNull);
        expect(find.byType(CluePinButton), findsNWidgets(3));

        // 3. Desktop 1280x900: 3 pin tetap rapi di overlay SceneIllustrationCard.
        _setViewport(tester, const Size(1280, 900), textScale: 1.0);
        await tester.pumpWidget(
          ProviderScope(
            key: UniqueKey(),
            overrides: [
              sharedPreferencesProvider.overrideWithValue(prefs),
              ambientAnimationsEnabledProvider.overrideWithValue(false),
            ],
            child: MaterialApp(
              theme: AppTheme.buildTheme(),
              home: Scaffold(
                body: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: ClueHuntStageOverlay(
                    node: _sampleEp02ClueNode,
                    actors: _sampleActors,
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
        expect(tester.takeException(), isNull);
        expect(
          find.descendant(
            of: find.byType(SceneIllustrationCard),
            matching: find.byType(CluePinButton),
          ),
          findsNWidgets(3),
        );
      },
    );

    testWidgets(
      'FIX-2: SceneIllustrationCard menampilkan badge "Taman Bermain" + ikon taman untuk bg_taman_bermain tanpa mengubah lokasi lama',
      (tester) async {
        SharedPreferences.setMockInitialValues(<String, Object>{});
        final prefs = await SharedPreferences.getInstance();
        _setViewport(tester, const Size(800, 600));

        Future<void> pumpScene(String assetId) async {
          await tester.pumpWidget(
            ProviderScope(
              key: UniqueKey(),
              overrides: [
                sharedPreferencesProvider.overrideWithValue(prefs),
                ambientAnimationsEnabledProvider.overrideWithValue(false),
              ],
              child: MaterialApp(
                theme: AppTheme.buildTheme(),
                home: Scaffold(
                  body: Center(
                    child: SceneIllustrationCard(
                      assetId: assetId,
                      characters: const <String>['Bima'],
                      reducedMotion: true,
                      compact: true,
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
        }

        // Kasus baru: bg_taman_bermain -> "Taman Bermain" + Icons.park_rounded.
        await pumpScene('bg_taman_bermain');
        expect(find.text('Taman Bermain'), findsOneWidget);
        expect(find.byIcon(Icons.park_rounded), findsOneWidget);

        // Kasus lama tetap utuh.
        await pumpScene('bg_school_yard');
        expect(find.text('Halaman Sekolah'), findsOneWidget);

        await pumpScene('bg_school_corridor');
        expect(find.text('Koridor Sekolah'), findsOneWidget);

        await pumpScene('bg_teacher_room');
        expect(find.text('Ruang Guru'), findsOneWidget);

        await pumpScene('unknown_location');
        expect(find.text('Sekolah Sahabat Cilik'), findsOneWidget);
      },
    );

    testWidgets(
      'FIX-3: Selotip kuning GuidedSpeechBubble menempel pada sudut kanan atas balon di Desktop 1280x900 dan bebas overflow di Mobile 360x640 (1.0x & 1.5x)',
      (tester) async {
        // 1. Desktop 1280x900 dengan teks pendek (<= 8 kata) pada wadah lebar 780 dp.
        _setViewport(tester, const Size(1280, 900), textScale: 1.0);
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.buildTheme(),
            home: const Scaffold(
              body: Center(
                child: SizedBox(
                  width: 780,
                  child: GuidedSpeechBubble(
                    guideName: 'Bima',
                    message: 'Ayo main!',
                    tailDirection: GuidedBubbleTailDirection.left,
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        // Cari kotak balon (borderRadius 20 + border width 2) dan selotip (Transform.rotate).
        final bubbleFinder = find.descendant(
          of: find.byType(GuidedSpeechBubble),
          matching: find.byWidgetPredicate((w) {
            if (w is! Container) return false;
            final dec = w.decoration;
            return dec is BoxDecoration &&
                dec.borderRadius == BorderRadius.circular(20);
          }),
        );
        final tapeFinder = find.descendant(
          of: find.byType(GuidedSpeechBubble),
          matching: find.byType(Transform),
        );
        expect(bubbleFinder, findsOneWidget);
        expect(tapeFinder, findsOneWidget);

        final bubbleRect = tester.getRect(bubbleFinder);
        final tapeRect = tester.getRect(tapeFinder);
        // Selotip harus berada di sudut kanan atas balon (~22 dp dari tepi kanan balon).
        final rightInset = bubbleRect.right - tapeRect.right;
        expect(
          rightInset,
          inInclusiveRange(10.0, 34.0),
          reason:
              'Selotip harus menempel di sudut kanan atas balon (inset aktual: $rightInset dp)',
        );
        expect(
          tapeRect.center.dy,
          lessThanOrEqualTo(bubbleRect.top + 8.0),
          reason: 'Selotip harus berada di tepi atas balon',
        );

        // 2. Mobile 360x640 @ 1.0x & 1.5x (tail top): bebas overflow.
        for (final scale in <double>[1.0, 1.5]) {
          _setViewport(tester, const Size(360, 640), textScale: scale);
          await tester.pumpWidget(
            MaterialApp(
              theme: AppTheme.buildTheme(),
              home: const Scaffold(
                body: SingleChildScrollView(
                  padding: EdgeInsets.all(16),
                  child: GuidedSpeechBubble(
                    guideName: 'Lala',
                    message: 'Calon Dokter hebat! Ayo lanjutkan ceritamu!',
                    tailDirection: GuidedBubbleTailDirection.top,
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        }
      },
    );

    testWidgets(
      'FIX-4: Tombol "Tentang Aplikasi & Privasi Anak" memiliki latar opaque di wadah boxShadow sehingga bayangan tidak bocor ke dalam, Key & navigasi /about tetap bekerja',
      (tester) async {
        _setViewport(tester, const Size(1280, 900));
        SharedPreferences.setMockInitialValues(<String, Object>{});
        final prefs = await SharedPreferences.getInstance();
        final repo = SharedPreferencesStorageRepository.fromPrefs(prefs);
        await repo.saveProfile(
          LocalProfile(
            profileId: 'sc_polish_m8',
            nickname: 'Nadia',
            avatarId: 'avatar_01',
            gradeTrack: GradeTrack.grade13,
            createdAt: DateTime(2026, 12, 14),
          ),
        );
        await repo.saveSettings(
          const AppSettings(
            narrationEnabled: false,
            sfxEnabled: false,
            reducedMotion: true,
          ),
        );

        var visitedAbout = false;
        final router = GoRouter(
          initialLocation: '/child/settings',
          routes: [
            GoRoute(
              path: '/child/settings',
              builder: (_, _) => const ChildSettingsPage(),
            ),
            GoRoute(
              path: '/about',
              builder: (_, _) {
                visitedAbout = true;
                return const Scaffold(body: Text('Halaman Tentang'));
              },
            ),
          ],
        );

        await tester.pumpWidget(
          ProviderScope(
            key: UniqueKey(),
            overrides: [
              sharedPreferencesProvider.overrideWithValue(prefs),
              ambientAnimationsEnabledProvider.overrideWithValue(false),
            ],
            child: MaterialApp.router(
              theme: AppTheme.buildTheme(),
              routerConfig: router,
            ),
          ),
        );
        await tester.pumpAndSettle();

        final aboutFinder = find.byKey(const Key('settings_about_button'));
        expect(aboutFinder, findsOneWidget);
        expect(tester.getSize(aboutFinder).height, greaterThanOrEqualTo(64.0));

        // Setiap Container ber-boxShadow di dalam tombol Tentang wajib punya color opaque (cardWhite),
        // bukan transparan/null di dalam Material.
        final shadowContainers = tester
            .widgetList<Container>(
              find.descendant(
                of: aboutFinder,
                matching: find.byType(Container),
              ),
            )
            .where((c) {
              final d = c.decoration;
              return d is BoxDecoration &&
                  d.boxShadow != null &&
                  d.boxShadow!.isNotEmpty;
            })
            .toList();
        expect(shadowContainers, hasLength(1));
        final dec = shadowContainers.single.decoration! as BoxDecoration;
        expect(
          dec.color,
          equals(StageColors.cardWhite),
          reason: 'Container ber-boxShadow harus memiliki latar StageColors.cardWhite opaque agar bayangan tidak bocor ke isi tombol',
        );

        // Pastikan navigasi ke /about tetap bekerja.
        await tester.ensureVisible(aboutFinder);
        await tester.tap(aboutFinder);
        await tester.pumpAndSettle();
        expect(visitedAbout, isTrue);
      },
    );
  });
}
