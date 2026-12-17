import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sahabat_cilik/app/providers/app_providers.dart';
import 'package:sahabat_cilik/app/router.dart';
import 'package:sahabat_cilik/app/theme/app_theme.dart';
import 'package:sahabat_cilik/data/local_storage/local_storage_models.dart';
import 'package:sahabat_cilik/data/repositories/local_storage_repository.dart';
import 'package:sahabat_cilik/game_engine/models/grade_track.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/fake_audio_service.dart';

Future<({SharedPreferences prefs, FakeAudioService audio})>
_seedMapEp03() async {
  SharedPreferences.setMockInitialValues(<String, Object>{});
  final prefs = await SharedPreferences.getInstance();
  final repo = SharedPreferencesStorageRepository.fromPrefs(prefs);
  const profileId = 'sc_m52_map';
  await repo.saveProfile(
    LocalProfile(
      profileId: profileId,
      avatarId: 'avatar_01',
      gradeTrack: GradeTrack.grade13,
      grade: '1',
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
  for (final epId in const <String>['ep01', 'ep02']) {
    await repo.saveProgress(
      EpisodeProgress(
        profileId: profileId,
        episodeId: epId,
        gradeTrack: GradeTrack.grade13,
        status: EpisodeStatus.completed,
        completedAt: DateTime.utc(2026, 12, 13),
      ),
    );
  }
  return (prefs: prefs, audio: FakeAudioService());
}

void main() {
  group('M5.2 — Fix T-7: Bebas Tumpukan Label Ep03 vs Node Ep05 pada Peta Mobile 360x640', () {
    testWidgets(
      '360x640: label "Perpustakaan Sekolah" tidak beririsan dengan node Ep05, '
      'Lala tidak menutupi label, CTA footer penuh, & 2x "Segera hadir" utuh',
      (tester) async {
        tester.view.physicalSize = const Size(360, 640);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final env = await _seedMapEp03();
        addTearDown(env.audio.dispose);

        await tester.pumpWidget(
          ProviderScope(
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

        final ep03LabelFinder = find.descendant(
          of: find.byKey(const Key('map_node_ep03')),
          matching: find.text('Perpustakaan Sekolah'),
        );
        final ep05NodeFinder = find.byKey(const Key('map_node_ep05'));
        expect(ep03LabelFinder, findsOneWidget);
        expect(ep05NodeFinder, findsOneWidget);

        final ep03LabelRect = tester.getRect(ep03LabelFinder);
        final ep05NodeRect = tester.getRect(ep05NodeFinder);

        // Kriteria utama T-7: rect label "Perpustakaan Sekolah" tidak beririsan
        // dan berada di atas lingkaran node Ep05.
        expect(
          ep03LabelRect.overlaps(ep05NodeRect),
          isFalse,
          reason:
              'Label Perpustakaan Sekolah ($ep03LabelRect) tidak boleh beririsan dengan node Ep05 ($ep05NodeRect).',
        );
        expect(
          ep03LabelRect.bottom,
          lessThanOrEqualTo(ep05NodeRect.top),
          reason:
              'Tepi bawah label Ep03 (${ep03LabelRect.bottom}) harus <= tepi atas node Ep05 (${ep05NodeRect.top}).',
        );

        // Sprite Lala tidak menutupi label Episode 01 maupun Taman Bermain.
        final lalaRect = tester.getRect(
          find.byKey(const Key('map_lala_mascot')),
        );
        expect(
          lalaRect.overlaps(tester.getRect(find.text('Episode 01'))),
          isFalse,
        );
        expect(
          lalaRect.overlaps(tester.getRect(find.text('Taman Bermain'))),
          isFalse,
        );

        // Tombol CTA footer "Mulai Episode 03" terlihat penuh di dalam 360x640.
        final ctaRect = tester.getRect(
          find.byKey(const Key('episode_map_start_ep03_button')),
        );
        expect(ctaRect.bottom, lessThanOrEqualTo(640.0));
      },
    );

    testWidgets(
      '1280x900 Desktop: tata letak peta proporsional, label Ep03 utuh tanpa tumpang tindih, & 2x "Segera hadir"',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final env = await _seedMapEp03();
        addTearDown(env.audio.dispose);

        await tester.pumpWidget(
          ProviderScope(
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

        final ep03LabelRect = tester.getRect(
          find.descendant(
            of: find.byKey(const Key('map_node_ep03')),
            matching: find.text('Perpustakaan Sekolah'),
          ),
        );
        final ep05NodeRect = tester.getRect(
          find.byKey(const Key('map_node_ep05')),
        );
        expect(ep03LabelRect.overlaps(ep05NodeRect), isFalse);
      },
    );
  });
}
