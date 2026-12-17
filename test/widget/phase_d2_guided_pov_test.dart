import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sahabat_cilik/app/app.dart';
import 'package:sahabat_cilik/app/providers/app_providers.dart';
import 'package:sahabat_cilik/app/router.dart';
import 'package:sahabat_cilik/app/theme/app_theme.dart';
import 'package:sahabat_cilik/core/widgets/child_illustrations.dart';
import 'package:sahabat_cilik/core/widgets/game_ui.dart';
import 'package:sahabat_cilik/data/local_storage/local_storage_models.dart';
import 'package:sahabat_cilik/data/repositories/local_storage_repository.dart';
import 'package:sahabat_cilik/features/child/story_player/widgets/views/story_scene_consequence_views.dart';
import 'package:sahabat_cilik/game_engine/models/grade_track.dart';
import 'package:sahabat_cilik/game_engine/models/story_node.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Mengatur ukuran viewport permukaan uji dan skala teks agar konsisten.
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

/// Memasang halaman Beranda Anak (`/child`) dengan profil dan progres lokal
/// tertentu untuk menguji Karakter Pemandu & [GuidedSpeechBubble].
Future<void> _pumpChildHome(
  WidgetTester tester, {
  required LocalProfile profile,
  EpisodeProgress? progress,
  bool reducedMotion = false,
}) async {
  SharedPreferences.setMockInitialValues(<String, Object>{});
  final prefs = await SharedPreferences.getInstance();
  final repo = SharedPreferencesStorageRepository.fromPrefs(prefs);
  await repo.saveSettings(
    AppSettings(
      narrationEnabled: false,
      sfxEnabled: false,
      reducedMotion: reducedMotion,
    ),
  );
  await repo.saveProfile(profile);
  if (progress != null) {
    await repo.saveProgress(progress);
  }

  await tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        ambientAnimationsEnabledProvider.overrideWithValue(false),
        appInitialLocationProvider.overrideWithValue('/child'),
      ],
      child: const SahabatCilikApp(),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('Fase D-2 — Guided Dashboard & Polaroid POV Consequences', () {
    testWidgets(
      'Dashboard Pemandu menampilkan sapaan personal Bima (nama + hobi pertama) saat baru onboarding, Lala (nama + cita-cita) saat sudah pernah main, dan sapaan default saat nama kosong',
      (tester) async {
        _setViewport(tester, const Size(1280, 900));

        // 1. Baru onboarding: nama "Nadia", hobi ["menggambar", "musik"] -> Bima menyapa.
        await _pumpChildHome(
          tester,
          profile: LocalProfile(
            profileId: 'sc_d2_new',
            nickname: 'Nadia',
            avatarId: 'avatar_01',
            gradeTrack: GradeTrack.grade13,
            createdAt: DateTime(2026, 12, 10),
            interests: const <String>['menggambar', 'musik'],
            grade: '2',
            dream: 'Dokter',
          ),
        );

        expect(find.byType(GuidedSpeechBubble), findsOneWidget);
        expect(
          find.byKey(const Key('child_home_guided_play_cta')),
          findsOneWidget,
        );
        expect(find.text('Ayo Main'), findsOneWidget);
        expect(
          find.text('Suka Menggambar? Ayo mulai petualangan pertamamu!'),
          findsOneWidget,
        );

        // 2. Sudah pernah main: nama "Raka", cita-cita "Astronot" -> Lala menyapa.
        await _pumpChildHome(
          tester,
          profile: LocalProfile(
            profileId: 'sc_d2_return',
            nickname: 'Raka',
            avatarId: 'avatar_02',
            gradeTrack: GradeTrack.grade46,
            createdAt: DateTime(2026, 12, 10),
            interests: const <String>['sains'],
            grade: '5',
            dream: 'Astronot',
          ),
          progress: EpisodeProgress(
            profileId: 'sc_d2_return',
            episodeId: 'ep01',
            gradeTrack: GradeTrack.grade46,
            status: EpisodeStatus.completed,
            completedAt: DateTime(2026, 12, 10),
          ),
        );

        expect(find.byType(GuidedSpeechBubble), findsOneWidget);
        expect(
          find.text('Calon Astronot hebat! Ayo lanjutkan ceritamu!'),
          findsOneWidget,
        );

        // 3. Nama kosong -> sapaan default Bima.
        await _pumpChildHome(
          tester,
          profile: LocalProfile(
            profileId: 'sc_d2_noname',
            nickname: null,
            avatarId: 'avatar_03',
            gradeTrack: GradeTrack.grade13,
            createdAt: DateTime(2026, 12, 10),
          ),
        );

        expect(find.byType(GuidedSpeechBubble), findsOneWidget);
        expect(
          find.text('Aku Bima! Ayo mulai petualangan hari ini!'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'StoryConsequenceView merender PolaroidPovCard dengan narasi POV dan teks reflektif negatif & positif sesuai Cuaca Hati',
      (tester) async {
        _setViewport(tester, const Size(1024, 900));
        SharedPreferences.setMockInitialValues(<String, Object>{});
        final prefs = await SharedPreferences.getInstance();

        // Kasus A: Dampak negatif (HeartWeather.rainy).
        const negativeNode = ConsequenceNode(
          nodeId: 'ep01_g13_con01_a',
          speaker: 'Lala',
          activeSpeaker: ActiveSpeaker.bima,
          heartWeather: HeartWeather.rainy,
          text: 'Bima makin sedih dan menunduk.',
          assetId: 'bg_school_corridor',
          feedbackNodeId: 'ep01_g13_fb01_a',
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              sharedPreferencesProvider.overrideWithValue(prefs),
              ambientAnimationsEnabledProvider.overrideWithValue(false),
            ],
            child: MaterialApp(
              theme: AppTheme.buildTheme(),
              home: Scaffold(
                body: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: StoryConsequenceView(
                    node: negativeNode,
                    actors: const <StageActor>[
                      StageActor(
                        character: StoryCharacterId.bima,
                        expression: CharacterExpression.sedih,
                      ),
                    ],
                    heartWeather: HeartWeather.rainy,
                    isTransitioning: false,
                    reducedMotion: false,
                    onNext: () {},
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(PolaroidPovCard), findsOneWidget);
        expect(
          find.text(
            'Dari sudut pandang Bima... Bima makin sedih dan menunduk.',
          ),
          findsOneWidget,
        );
        expect(
          find.text(PolaroidPovCard.negativeReflectionText),
          findsOneWidget,
        );

        // Kasus B: Dampak positif (HeartWeather.partlySunny).
        const positiveNode = ConsequenceNode(
          nodeId: 'ep01_g13_con01_b',
          speaker: 'Lala',
          activeSpeaker: ActiveSpeaker.bima,
          heartWeather: HeartWeather.partlySunny,
          text:
              'Kamu dan Lala duduk di dekat Bima. Bima mulai tersenyum kecil!',
          assetId: 'bg_school_corridor',
          feedbackNodeId: 'ep01_g13_fb01_b',
        );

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
                  child: StoryConsequenceView(
                    node: positiveNode,
                    actors: const <StageActor>[
                      StageActor(
                        character: StoryCharacterId.bima,
                        expression: CharacterExpression.senang,
                      ),
                    ],
                    heartWeather: HeartWeather.partlySunny,
                    isTransitioning: false,
                    reducedMotion: false,
                    onNext: () {},
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(PolaroidPovCard), findsOneWidget);
        expect(
          find.text(
            'Dari sudut pandang Bima... Kamu dan Lala duduk di dekat Bima. Bima mulai tersenyum kecil!',
          ),
          findsOneWidget,
        );
        expect(
          find.text(PolaroidPovCard.positiveReflectionText),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'Responsif 360x640 @ TextScaler 1.5x + reducedMotion=true: Dashboard Pemandu & PolaroidPovCard 0 overflow',
      (tester) async {
        _setViewport(tester, const Size(360, 640), textScale: 1.5);

        await _pumpChildHome(
          tester,
          reducedMotion: true,
          profile: LocalProfile(
            profileId: 'sc_d2_mobile',
            nickname: 'Bintang',
            avatarId: 'avatar_01',
            gradeTrack: GradeTrack.grade13,
            createdAt: DateTime(2026, 12, 10),
            interests: const <String>['membaca', 'hewan'],
            grade: '3',
            dream: 'Pilot',
          ),
        );

        expect(find.byType(GuidedSpeechBubble), findsOneWidget);
        expect(tester.takeException(), isNull);

        // Uji PolaroidPovCard pada 360x640 @ 1.5x dengan mode compact.
        SharedPreferences.setMockInitialValues(<String, Object>{});
        final prefs = await SharedPreferences.getInstance();
        const node = ConsequenceNode(
          nodeId: 'ep01_g13_con01_a',
          speaker: 'Lala',
          activeSpeaker: ActiveSpeaker.bima,
          heartWeather: HeartWeather.rainy,
          text: 'Bima makin sedih dan menunduk.',
          assetId: 'bg_school_corridor',
          feedbackNodeId: 'ep01_g13_fb01_a',
        );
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
                  padding: const EdgeInsets.all(12),
                  child: StoryConsequenceView(
                    node: node,
                    actors: const <StageActor>[
                      StageActor(
                        character: StoryCharacterId.bima,
                        expression: CharacterExpression.sedih,
                      ),
                    ],
                    heartWeather: HeartWeather.rainy,
                    isTransitioning: false,
                    reducedMotion: true,
                    compact: true,
                    onNext: () {},
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(PolaroidPovCard), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
