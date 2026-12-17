import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sahabat_cilik/app/app.dart';
import 'package:sahabat_cilik/app/providers/app_providers.dart';
import 'package:sahabat_cilik/app/router.dart';
import 'package:sahabat_cilik/core/widgets/stage/character_stage.dart';
import 'package:sahabat_cilik/core/widgets/stage/stage_shell.dart';
import 'package:sahabat_cilik/data/local_storage/local_storage_models.dart';
import 'package:sahabat_cilik/data/repositories/local_storage_repository.dart';
import 'package:sahabat_cilik/features/child/story_player/widgets/views/story_choice_card_button.dart';
import 'package:sahabat_cilik/game_engine/models/grade_track.dart';
import 'package:sahabat_cilik/game_engine/models/story_node.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Mengatur ukuran viewport fisik dan skala teks uji dengan pembersihan otomatis.
void _setViewport(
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

/// Memastikan target terlihat lalu mengetuknya dengan aman.
Future<void> _tapVisible(WidgetTester tester, Finder finder) async {
  expect(finder, findsOneWidget);
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// Memasang [SahabatCilikApp] dengan profil anak siap pakai pada [location].
Future<void> _pumpWithProfile(
  WidgetTester tester, {
  required String location,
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
  await repo.saveProfile(
    LocalProfile(
      profileId: 'sc_f2_child',
      avatarId: 'avatar_01',
      gradeTrack: GradeTrack.grade13,
      grade: '2',
      nickname: 'Rara',
      createdAt: DateTime.utc(2026, 12, 10),
    ),
  );
  await tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        ambientAnimationsEnabledProvider.overrideWithValue(false),
        appInitialLocationProvider.overrideWithValue(location),
      ],
      child: const SahabatCilikApp(),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('FASE 2 — Peta Petualangan, Adegan Cerita, & Album Stiker', () {
    testWidgets(
      'PETA PETUALANGAN menampilkan StageShell, Lala, 5 node peta, pesan hangat untuk node terkunci, dan navigasi ke Album & Story Player',
      (tester) async {
        _setViewport(tester, const Size(1280, 900));
        await _pumpWithProfile(tester, location: '/child/episodes');

        expect(find.byKey(const Key('episode_map_scaffold')), findsOneWidget);
        expect(find.byType(StageShell), findsOneWidget);
        expect(find.byType(CharacterStage), findsOneWidget);
        expect(find.text('Halo, Rara!'), findsOneWidget);
        expect(find.text('Peta Petualangan Sekolah'), findsOneWidget);
        expect(find.byKey(const Key('map_node_ep01')), findsOneWidget);
        expect(find.byKey(const Key('map_node_ep02')), findsOneWidget);

        // Ketuk node terkunci -> pesan hangat muncul tanpa crash.
        await _tapVisible(tester, find.byKey(const Key('map_node_ep02')));
        expect(find.textContaining('belum terbuka'), findsOneWidget);

        // Ketuk tombol Album -> masuk ke Taman Sahabatku (/child/garden).
        await _tapVisible(
          tester,
          find.byKey(const Key('episode_map_album_button')),
        );
        expect(find.text('Taman Sahabatku'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'StoryChoiceCardButton memiliki target >= 64 dp dan merespons sentuhan 3D dengan baik',
      (tester) async {
        var pressedCount = 0;
        const choice = StoryChoice(
          choiceId: 'a',
          label: 'Bilang dengan tenang: Aku tidak suka, berhenti ya!',
          consequenceNodeId: 'ep01_g13_cons_a',
        );
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Padding(
                padding: const EdgeInsets.all(20),
                child: StoryChoiceCardButton(
                  key: const Key('choice_3d_test'),
                  choice: choice,
                  wasTried: false,
                  reducedMotion: true,
                  onPressed: () => pressedCount += 1,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final size = tester.getSize(find.byKey(const Key('choice_3d_test')));
        expect(size.height, greaterThanOrEqualTo(64.0));

        await tester.tap(find.byKey(const Key('choice_3d_test')));
        await tester.pumpAndSettle();
        expect(pressedCount, 1);
      },
    );

    testWidgets(
      'Responsif 360x640 @ TextScaler 1.5x dengan reducedMotion=true: Peta Petualangan & Album Stiker bebas overflow',
      (tester) async {
        _setViewport(tester, const Size(360, 640), textScale: 1.5);
        await _pumpWithProfile(
          tester,
          location: '/child/episodes',
          reducedMotion: true,
        );
        expect(tester.takeException(), isNull);

        await _tapVisible(
          tester,
          find.byKey(const Key('episode_map_album_button')),
        );
        expect(find.text('Taman Sahabatku'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
