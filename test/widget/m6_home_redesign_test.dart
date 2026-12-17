import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:sahabat_cilik/app/providers/app_providers.dart';
import 'package:sahabat_cilik/app/theme/app_theme.dart';
import 'package:sahabat_cilik/core/theme/stage_tokens.dart';
import 'package:sahabat_cilik/core/widgets/game_ui.dart';
import 'package:sahabat_cilik/core/widgets/safe_back_button.dart';
import 'package:sahabat_cilik/core/widgets/stage/chunky_button.dart';
import 'package:sahabat_cilik/data/local_storage/local_storage_models.dart';
import 'package:sahabat_cilik/data/repositories/local_storage_repository.dart';
import 'package:sahabat_cilik/features/child/home/child_home_page.dart';
import 'package:sahabat_cilik/game_engine/models/grade_track.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Mengatur ukuran viewport dan skala teks sementara lalu meresetnya otomatis.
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

/// Memasang [ChildHomePage] di dalam [GoRouter] minimal untuk mencatat rute
/// tujuan saat tombol ditekan tanpa mengubah state/routing produksi.
Future<List<String>> _pumpChildHome(
  WidgetTester tester, {
  required LocalProfile profile,
  List<EpisodeProgress> progressList = const <EpisodeProgress>[],
  StorySession? activeSession,
  GardenState gardenState = GardenState.empty,
  bool reducedMotion = false,
  bool ambientAnimations = false,
}) async {
  SharedPreferences.setMockInitialValues(<String, Object>{});
  final prefs = await SharedPreferences.getInstance();
  final repo = SharedPreferencesStorageRepository.fromPrefs(prefs);
  await repo.saveProfile(profile);
  await repo.saveSettings(
    AppSettings(
      narrationEnabled: true,
      sfxEnabled: true,
      textScale: 1.0,
      reducedMotion: reducedMotion,
    ),
  );
  for (final progress in progressList) {
    await repo.saveProgress(progress);
  }
  if (activeSession != null) {
    await repo.saveCheckpoint(activeSession);
  }
  if (gardenState.unlockedStickerIds.isNotEmpty) {
    await repo.saveGardenState(gardenState);
  }
  final visitedRoutes = <String>[];

  final router = GoRouter(
    initialLocation: '/child',
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => const Scaffold(body: Text('Beranda Utama')),
      ),
      GoRoute(path: '/child', builder: (_, _) => const ChildHomePage()),
      GoRoute(
        path: '/child/play/:episodeId',
        builder: (_, state) {
          final route = '/child/play/${state.pathParameters['episodeId']}';
          visitedRoutes.add(route);
          return Scaffold(body: Text('Player:$route'));
        },
      ),
      GoRoute(
        path: '/child/episodes',
        builder: (_, _) {
          visitedRoutes.add('/child/episodes');
          return const Scaffold(body: Text('Peta Episode'));
        },
      ),
      GoRoute(
        path: '/child/garden',
        builder: (_, _) {
          visitedRoutes.add('/child/garden');
          return const Scaffold(body: Text('Halaman Taman'));
        },
      ),
      GoRoute(
        path: '/child/progress',
        builder: (_, _) {
          visitedRoutes.add('/child/progress');
          return const Scaffold(body: Text('Halaman Progres'));
        },
      ),
      GoRoute(
        path: '/child/help',
        builder: (_, _) {
          visitedRoutes.add('/child/help');
          return const Scaffold(body: Text('Halaman Bantuan'));
        },
      ),
      GoRoute(
        path: '/child/settings',
        builder: (_, _) {
          visitedRoutes.add('/child/settings');
          return const Scaffold(body: Text('Halaman Pengaturan'));
        },
      ),
      GoRoute(
        path: '/teacher',
        builder: (_, _) {
          visitedRoutes.add('/teacher');
          return const Scaffold(body: Text('Area Guru'));
        },
      ),
      GoRoute(
        path: '/parent',
        builder: (_, _) {
          visitedRoutes.add('/parent');
          return const Scaffold(body: Text('Area Orang Tua'));
        },
      ),
      GoRoute(
        path: '/about',
        builder: (_, _) {
          visitedRoutes.add('/about');
          return const Scaffold(body: Text('Tentang Aplikasi'));
        },
      ),
    ],
  );

  await tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        ambientAnimationsEnabledProvider.overrideWithValue(ambientAnimations),
      ],
      child: MaterialApp.router(
        theme: AppTheme.buildTheme(),
        routerConfig: router,
      ),
    ),
  );
  await tester.pumpAndSettle();
  return visitedRoutes;
}

/// Menghitung jumlah kata pada teks berbahasa Indonesia.
int _wordCount(String text) {
  final trimmed = text.trim();
  if (trimmed.isEmpty) return 0;
  return trimmed.split(RegExp(r'\s+')).length;
}

void main() {
  group('M6 — Perombakan Beranda Anak (ChildHomePage)', () {
    testWidgets(
      'Seluruh 10 Key wajib hadir unik, hanya 1 hero CTA coral raksasa, dan tombol panduan bersifat sekunder',
      (tester) async {
        _setViewport(tester, const Size(1280, 900));

        await _pumpChildHome(
          tester,
          profile: LocalProfile(
            profileId: 'sc_m6_keys',
            nickname: 'Nadia',
            avatarId: 'avatar_01',
            gradeTrack: GradeTrack.grade13,
            createdAt: DateTime(2026, 12, 14),
            interests: const <String>['menggambar'],
            grade: '2',
          ),
        );

        const requiredKeys = <String>[
          'child_home_companion_switch',
          'child_home_primary_cta',
          'child_home_settings_button',
          'child_home_garden_cta',
          'child_home_help_button',
          'child_home_progress_button',
          'child_home_guided_play_cta',
          'child_home_guide_character',
          'child_home_guided_companion_card',
          'child_home_guided_speech_bubble',
        ];
        for (final keyName in requiredKeys) {
          expect(
            find.byKey(Key(keyName)),
            findsOneWidget,
            reason: 'Key wajib $keyName harus tepat satu di tree',
          );
        }

        // Hanya ada SATU ChunkyButton raksasa (isGiant: true) yakni primary CTA coral.
        final giantButtons = tester
            .widgetList<ChunkyButton>(find.byType(ChunkyButton))
            .where((b) => b.isGiant)
            .toList();
        expect(giantButtons, hasLength(1));
        expect(giantButtons.single.key, const Key('child_home_primary_cta'));
        expect(giantButtons.single.color, StageColors.coral);

        // Tombol panduan tetap ada tetapi bukan tombol raksasa dominan.
        final guidePlayWidget = tester.widget(
          find.byKey(const Key('child_home_guided_play_cta')),
        );
        expect(
          guidePlayWidget is ChunkyButton && guidePlayWidget.isGiant,
          isFalse,
        );
      },
    );

    testWidgets(
      'Nama panggilan hanya tampil di Kartu Profil (tidak diulang di GuidedSpeechBubble) dan pesan panduan <= 8 kata',
      (tester) async {
        _setViewport(tester, const Size(1280, 900));

        // Kasus 1: Pemain baru (Bima) dengan nama & hobi.
        await _pumpChildHome(
          tester,
          profile: LocalProfile(
            profileId: 'sc_m6_nondup_new',
            nickname: 'Nadia',
            avatarId: 'avatar_01',
            gradeTrack: GradeTrack.grade13,
            createdAt: DateTime(2026, 12, 14),
            interests: const <String>['menggambar'],
            grade: '2',
          ),
        );

        expect(find.text('Halo, Nadia!'), findsOneWidget);
        expect(
          find.textContaining('Nadia'),
          findsOneWidget,
          reason: 'Nama panggilan hanya boleh muncul sekali di profil',
        );
        expect(
          find.descendant(
            of: find.byKey(const Key('child_home_guided_speech_bubble')),
            matching: find.textContaining('Nadia'),
          ),
          findsNothing,
        );
        final bubbleNew = tester.widget<GuidedSpeechBubble>(
          find.byType(GuidedSpeechBubble),
        );
        expect(
          _wordCount(bubbleNew.message),
          lessThanOrEqualTo(8),
          reason: 'Sapaan panduan baru harus <= 8 kata: "${bubbleNew.message}"',
        );

        // Kasus 2: Pemain kembali (Lala) dengan cita-cita.
        await _pumpChildHome(
          tester,
          profile: LocalProfile(
            profileId: 'sc_m6_nondup_return',
            nickname: 'Raka',
            avatarId: 'avatar_02',
            gradeTrack: GradeTrack.grade46,
            createdAt: DateTime(2026, 12, 14),
            grade: '5',
            dream: 'Astronot',
          ),
          progressList: <EpisodeProgress>[
            EpisodeProgress(
              profileId: 'sc_m6_nondup_return',
              episodeId: 'ep01',
              gradeTrack: GradeTrack.grade46,
              status: EpisodeStatus.completed,
              completedAt: DateTime(2026, 12, 14),
            ),
          ],
        );

        expect(find.text('Halo, Raka!'), findsOneWidget);
        expect(find.textContaining('Raka'), findsOneWidget);
        final bubbleReturn = tester.widget<GuidedSpeechBubble>(
          find.byType(GuidedSpeechBubble),
        );
        expect(
          _wordCount(bubbleReturn.message),
          lessThanOrEqualTo(8),
          reason:
              'Sapaan panduan kembali harus <= 8 kata: "${bubbleReturn.message}"',
        );
      },
    );

    testWidgets(
      'CTA utama dinamis: menampilkan Episode 01 sebelum selesai dan otomatis beralih ke Episode 02 setelah Ep01 selesai',
      (tester) async {
        _setViewport(tester, const Size(1280, 900));

        // 1. Sebelum Ep01 selesai -> Episode 01.
        final routes1 = await _pumpChildHome(
          tester,
          profile: LocalProfile(
            profileId: 'sc_m6_ep1',
            nickname: 'Bintang',
            avatarId: 'avatar_01',
            gradeTrack: GradeTrack.grade13,
            createdAt: DateTime(2026, 12, 14),
          ),
        );
        expect(find.text('Mulai Episode 01'), findsOneWidget);
        await tester.ensureVisible(
          find.byKey(const Key('child_home_primary_cta')),
        );
        await tester.tap(find.byKey(const Key('child_home_primary_cta')));
        await tester.pumpAndSettle();
        expect(routes1, contains('/child/play/ep01'));

        // 2. Setelah Ep01 selesai -> otomatis tawarkan Episode 02 (Taman Bermain).
        final routes2 = await _pumpChildHome(
          tester,
          profile: LocalProfile(
            profileId: 'sc_m6_ep2',
            nickname: 'Bintang',
            avatarId: 'avatar_01',
            gradeTrack: GradeTrack.grade13,
            createdAt: DateTime(2026, 12, 14),
          ),
          progressList: <EpisodeProgress>[
            EpisodeProgress(
              profileId: 'sc_m6_ep2',
              episodeId: 'ep01',
              gradeTrack: GradeTrack.grade13,
              status: EpisodeStatus.completed,
              completedAt: DateTime(2026, 12, 14),
            ),
          ],
        );
        expect(find.text('Episode 02: Taman Bermain'), findsOneWidget);
        expect(find.text('Mulai Episode 02'), findsOneWidget);
        await tester.ensureVisible(
          find.byKey(const Key('child_home_primary_cta')),
        );
        await tester.tap(find.byKey(const Key('child_home_primary_cta')));
        await tester.pumpAndSettle();
        expect(routes2, contains('/child/play/ep02'));

        // 3. Jika ada sesi aktif di Ep02 -> tombol berlabel "Lanjutkan Episode 02".
        await _pumpChildHome(
          tester,
          profile: LocalProfile(
            profileId: 'sc_m6_ep2_resume',
            nickname: 'Bintang',
            avatarId: 'avatar_01',
            gradeTrack: GradeTrack.grade13,
            createdAt: DateTime(2026, 12, 14),
          ),
          progressList: <EpisodeProgress>[
            EpisodeProgress(
              profileId: 'sc_m6_ep2_resume',
              episodeId: 'ep01',
              gradeTrack: GradeTrack.grade13,
              status: EpisodeStatus.completed,
              completedAt: DateTime(2026, 12, 14),
            ),
          ],
          activeSession: StorySession(
            profileId: 'sc_m6_ep2_resume',
            episodeId: 'ep02',
            gradeTrack: GradeTrack.grade13,
            currentNodeId: 'ep02_g13_sc01',
            contentVersion: 1,
            updatedAt: DateTime(2026, 12, 14),
          ),
        );
        expect(find.text('Lanjutkan Episode 02'), findsOneWidget);
      },
    );

    testWidgets(
      'Seluruh target sentuh >= 64 dp dan Semantics tersedia pada tombol & ikon HUD',
      (tester) async {
        _setViewport(tester, const Size(1280, 900));

        await _pumpChildHome(
          tester,
          profile: LocalProfile(
            profileId: 'sc_m6_touch',
            nickname: 'Cici',
            avatarId: 'avatar_03',
            gradeTrack: GradeTrack.grade13,
            createdAt: DateTime(2026, 12, 14),
          ),
          gardenState: GardenState(
            unlockedStickerIds: const <String>{'sticker_kucing_sekolah'},
            placedStickers: const <PlacedSticker>[],
          ),
        );

        final finders = <String, Finder>{
          'FloatingBackHudButton': find.byType(FloatingBackHudButton),
          'TopSettingsHudButton': find.byType(FloatingHudButton),
          'child_home_guided_play_cta': find.byKey(
            const Key('child_home_guided_play_cta'),
          ),
          'child_home_primary_cta': find.byKey(
            const Key('child_home_primary_cta'),
          ),
          'Lihat Peta Episode Lengkap': find.text('Lihat Peta Episode Lengkap'),
          'child_home_garden_cta': find.byKey(
            const Key('child_home_garden_cta'),
          ),
          'child_home_progress_button': find.byKey(
            const Key('child_home_progress_button'),
          ),
          'child_home_help_button': find.byKey(
            const Key('child_home_help_button'),
          ),
          'child_home_settings_button': find.byKey(
            const Key('child_home_settings_button'),
          ),
          'child_home_companion_switch': find.byKey(
            const Key('child_home_companion_switch'),
          ),
        };

        for (final entry in finders.entries) {
          final target = entry.value;
          expect(target, findsOneWidget, reason: '${entry.key} harus tampil');
          final renderSize = entry.key == 'Lihat Peta Episode Lengkap'
              ? tester.getSize(
                  find.ancestor(
                    of: target,
                    matching: find.byType(OutlinedButton),
                  ),
                )
              : tester.getSize(target);
          expect(
            renderSize.height,
            greaterThanOrEqualTo(64.0),
            reason: 'Tinggi ${entry.key} (${renderSize.height}) harus >= 64 dp',
          );
          expect(
            renderSize.width,
            greaterThanOrEqualTo(64.0),
            reason: 'Lebar ${entry.key} (${renderSize.width}) harus >= 64 dp',
          );
        }

        expect(find.bySemanticsLabel('Pengaturan'), findsOneWidget);
        expect(find.text('1/7 Stiker'), findsOneWidget);
      },
    );

    testWidgets(
      'Responsif bebas overflow di 360x640 @ 1.0x, 360x640 @ 1.5x, dan 1280x900, serta reducedMotion menghentikan animasi berulang',
      (tester) async {
        final profile = LocalProfile(
          profileId: 'sc_m6_resp',
          nickname: 'Sahabat Hebat',
          avatarId: 'avatar_02',
          gradeTrack: GradeTrack.grade46,
          createdAt: DateTime(2026, 12, 14),
          interests: const <String>['sains', 'olahraga'],
          grade: '5',
          dream: 'Guru',
        );

        // 1. Mobile 360x640 @ 1.0x.
        _setViewport(tester, const Size(360, 640), textScale: 1.0);
        await _pumpChildHome(tester, profile: profile, reducedMotion: true);
        expect(tester.takeException(), isNull);

        // 2. Mobile 360x640 @ 1.5x + ambientAnimations=true, reducedMotion=true
        // (harus tetap selesai pumpAndSettle karena animasi berulang dimatikan).
        _setViewport(tester, const Size(360, 640), textScale: 1.5);
        await _pumpChildHome(
          tester,
          profile: profile,
          reducedMotion: true,
          ambientAnimations: true,
        );
        expect(tester.takeException(), isNull);

        // 3. Desktop 1280x900 @ 1.0x.
        _setViewport(tester, const Size(1280, 900), textScale: 1.0);
        await _pumpChildHome(tester, profile: profile, reducedMotion: true);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Alur Area Guru & Orang Tua (child_home_companion_switch) tetap membuka gerbang dewasa lalu lembar Ruang Pendamping',
      (tester) async {
        _setViewport(tester, const Size(1280, 900));

        final visited = await _pumpChildHome(
          tester,
          profile: LocalProfile(
            profileId: 'sc_m6_gate',
            nickname: 'Dina',
            avatarId: 'avatar_01',
            gradeTrack: GradeTrack.grade13,
            createdAt: DateTime(2026, 12, 14),
          ),
        );

        final switchBtn = find.byKey(const Key('child_home_companion_switch'));
        await tester.ensureVisible(switchBtn);
        await tester.tap(switchBtn);
        await tester.pumpAndSettle();

        // Gerbang perkalian dewasa tampil.
        expect(find.byKey(const Key('adult_gate_dialog')), findsOneWidget);

        // Cari soal "a × b = ?" dan pilih jawaban yang benar.
        final questionWidget = tester
            .widgetList<Text>(
              find.descendant(
                of: find.byKey(const Key('adult_gate_dialog')),
                matching: find.byType(Text),
              ),
            )
            .firstWhere((t) => (t.data ?? '').contains('×'));
        final match = RegExp(r'(\d+)\s*×\s*(\d+)')
            .firstMatch(questionWidget.data!);
        expect(match, isNotNull);
        final answer = int.parse(match!.group(1)!) * int.parse(match.group(2)!);

        await tester.tap(find.text('$answer').last);
        await tester.pumpAndSettle();

        // Lembar Ruang Pendamping terbuka & dapat menuju Area Guru.
        expect(
          find.byKey(const Key('companion_sheet_teacher')),
          findsOneWidget,
        );
        await tester.tap(find.byKey(const Key('companion_sheet_teacher')));
        await tester.pumpAndSettle();
        expect(visited, contains('/teacher'));
      },
    );
  });
}
