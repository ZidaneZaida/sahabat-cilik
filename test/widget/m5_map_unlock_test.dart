import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sahabat_cilik/app/providers/app_providers.dart';
import 'package:sahabat_cilik/app/router.dart';
import 'package:sahabat_cilik/app/theme/app_theme.dart';
import 'package:sahabat_cilik/data/local_storage/local_storage_models.dart';
import 'package:sahabat_cilik/data/repositories/local_storage_repository.dart';
import 'package:sahabat_cilik/features/child/story_player/story_player_page.dart';
import 'package:sahabat_cilik/game_engine/models/grade_track.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/fake_audio_service.dart';

Future<void> _tapVisible(WidgetTester tester, Finder finder) async {
  expect(finder, findsOneWidget);
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<({SharedPreferences prefs, FakeAudioService audio})> _seedMap({
  required String grade,
  required GradeTrack track,
  List<({String episodeId, GradeTrack track})> completed = const [],
  StorySession? activeSession,
}) async {
  SharedPreferences.setMockInitialValues(<String, Object>{});
  final prefs = await SharedPreferences.getInstance();
  final repo = SharedPreferencesStorageRepository.fromPrefs(prefs);
  final profileId = 'sc_m5_map_$grade';
  await repo.saveProfile(
    LocalProfile(
      profileId: profileId,
      avatarId: 'avatar_01',
      gradeTrack: track,
      grade: grade,
      nickname: 'Rani',
      createdAt: DateTime.utc(2026, 6, 1),
    ),
  );
  await repo.saveSettings(
    const AppSettings(
      narrationEnabled: true,
      sfxEnabled: false,
      reducedMotion: true,
    ),
  );
  for (final item in completed) {
    await repo.saveProgress(
      EpisodeProgress(
        profileId: profileId,
        episodeId: item.episodeId,
        gradeTrack: item.track,
        status: EpisodeStatus.completed,
        completedAt: DateTime.utc(2026, 6, 1),
      ),
    );
  }
  if (activeSession != null) {
    await repo.saveCheckpoint(activeSession);
  }
  return (prefs: prefs, audio: FakeAudioService());
}

void main() {
  group('M5 — Peta Episode 03 Lock/Unlock Berantai & CTA Dinamis', () {
    testWidgets(
      'ep03 berlabel "Perpustakaan Sekolah", terkunci sebelum ep02 selesai, '
      'terbuka setelah ep02 selesai di track sama, dan ep04/ep05 tetap "Segera hadir"',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        // 1. Ep01 selesai, Ep02 BELUM selesai -> Ep03 tetap terkunci!
        final locked = await _seedMap(
          grade: '2',
          track: GradeTrack.grade13,
          completed: const [(episodeId: 'ep01', track: GradeTrack.grade13)],
        );
        addTearDown(locked.audio.dispose);

        await tester.pumpWidget(
          ProviderScope(
            key: UniqueKey(),
            overrides: [
              sharedPreferencesProvider.overrideWithValue(locked.prefs),
              audioServiceProvider.overrideWithValue(locked.audio),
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

        expect(find.text('Perpustakaan Sekolah'), findsOneWidget);
        expect(find.text('Segera hadir'), findsNWidgets(2));
        expect(find.text('Mulai Episode 02'), findsOneWidget);

        await _tapVisible(tester, find.byKey(const Key('map_node_ep03')));
        expect(find.textContaining('belum terbuka'), findsOneWidget);
        expect(find.byType(StoryPlayerPage), findsNothing);

        // 2. Ep02 selesai di track BERBEDA -> Ep03 pada track aktif tetap terkunci!
        final wrongTrack = await _seedMap(
          grade: '5',
          track: GradeTrack.grade46,
          completed: const [
            (episodeId: 'ep01', track: GradeTrack.grade13),
            (episodeId: 'ep02', track: GradeTrack.grade13),
          ],
        );
        addTearDown(wrongTrack.audio.dispose);

        await tester.pumpWidget(
          ProviderScope(
            key: UniqueKey(),
            overrides: [
              sharedPreferencesProvider.overrideWithValue(wrongTrack.prefs),
              audioServiceProvider.overrideWithValue(wrongTrack.audio),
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

        await _tapVisible(tester, find.byKey(const Key('map_node_ep03')));
        expect(find.textContaining('belum terbuka'), findsOneWidget);
        expect(find.byType(StoryPlayerPage), findsNothing);

        // 3. Ep01 & Ep02 selesai di track sama -> Ep03 terbuka, CTA "Mulai Episode 03",
        //    ketuk node membuka StoryPlayerPage Ep03!
        final unlocked = await _seedMap(
          grade: '2',
          track: GradeTrack.grade13,
          completed: const [
            (episodeId: 'ep01', track: GradeTrack.grade13),
            (episodeId: 'ep02', track: GradeTrack.grade13),
          ],
        );
        addTearDown(unlocked.audio.dispose);

        await tester.pumpWidget(
          ProviderScope(
            key: UniqueKey(),
            overrides: [
              sharedPreferencesProvider.overrideWithValue(unlocked.prefs),
              audioServiceProvider.overrideWithValue(unlocked.audio),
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

        expect(find.text('Mulai Episode 03'), findsOneWidget);
        expect(find.text('Episode 03 · Perpustakaan Sekolah'), findsOneWidget);

        await _tapVisible(tester, find.byKey(const Key('map_node_ep03')));
        expect(find.byType(StoryPlayerPage), findsOneWidget);
        expect(
          find.byKey(const Key('story_intro_start_button')),
          findsOneWidget,
        );
        expect(find.byKey(const Key('story_listen_button')), findsOneWidget);
      },
    );

    testWidgets(
      'Footer CTA menampilkan "Lanjutkan Episode 03" ketika ada sesi aktif Ep03',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final env = await _seedMap(
          grade: '5',
          track: GradeTrack.grade46,
          completed: const [
            (episodeId: 'ep01', track: GradeTrack.grade46),
            (episodeId: 'ep02', track: GradeTrack.grade46),
          ],
          activeSession: StorySession(
            profileId: 'sc_m5_map_5',
            episodeId: 'ep03',
            gradeTrack: GradeTrack.grade46,
            currentNodeId: 'ep03_g46_clue',
            contentVersion: 1,
            updatedAt: DateTime.utc(2026, 6, 1),
          ),
        );
        addTearDown(env.audio.dispose);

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

        expect(find.text('Lanjutkan Episode 03'), findsOneWidget);
      },
    );
  });
}
