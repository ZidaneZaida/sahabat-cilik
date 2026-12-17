import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:sahabat_cilik/app/providers/app_providers.dart';
import 'package:sahabat_cilik/app/theme/app_theme.dart';
import 'package:sahabat_cilik/core/widgets/child_illustrations.dart';
import 'package:sahabat_cilik/core/widgets/safe_back_button.dart';
import 'package:sahabat_cilik/core/widgets/stage/speech_bubble.dart';
import 'package:sahabat_cilik/data/local_storage/local_storage_models.dart';
import 'package:sahabat_cilik/data/repositories/local_storage_repository.dart';
import 'package:sahabat_cilik/features/child/progress/child_progress_page.dart';
import 'package:sahabat_cilik/features/parent/parent_corner_page.dart';
import 'package:sahabat_cilik/features/teacher/teacher_corner_page.dart';
import 'package:sahabat_cilik/game_engine/models/grade_track.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Mengatur ukuran viewport uji & skala teks lalu mereset otomatis di teardown.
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

/// Menghitung jumlah kata pada satu kalimat berbahasa Indonesia.
int _wordCount(String text) {
  final trimmed = text.trim();
  if (trimmed.isEmpty) return 0;
  return trimmed.split(RegExp(r'\s+')).length;
}

/// Memasang halaman dalam [GoRouter] minimal dengan data lokal tertentu.
Future<SharedPreferences> _pumpRoute(
  WidgetTester tester, {
  required String initialLocation,
  LocalProfile? profile,
  List<EpisodeProgress> progressList = const <EpisodeProgress>[],
  List<RewardLedgerEntry> rewards = const <RewardLedgerEntry>[],
  GardenState? gardenState,
  StorySession? activeSession,
  bool reducedMotion = false,
  bool ambientAnimations = false,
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
  if (profile != null) {
    await repo.saveProfile(profile);
  }
  for (final progress in progressList) {
    await repo.saveProgress(progress);
  }
  if (rewards.isNotEmpty) {
    await prefs.setString(
      LocalStorageKeys.rewardLedger,
      jsonEncode(<String, dynamic>{
        'schemaVersion': LocalStorageKeys.schemaVersion,
        'data': rewards.map((r) => r.toJson()).toList(),
      }),
    );
  }
  if (gardenState != null) {
    await repo.saveGardenState(gardenState);
  }
  if (activeSession != null) {
    await repo.saveCheckpoint(activeSession);
  }

  final router = GoRouter(
    initialLocation: initialLocation,
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => const Scaffold(body: Text('Beranda Utama')),
      ),
      GoRoute(
        path: '/child',
        builder: (_, _) => const Scaffold(body: Text('Beranda Anak')),
      ),
      GoRoute(
        path: '/child/progress',
        builder: (_, _) => const ChildProgressPage(),
      ),
      GoRoute(
        path: '/child/garden',
        builder: (_, _) => const Scaffold(body: Text('Taman Sahabatku')),
      ),
      GoRoute(path: '/parent', builder: (_, _) => const ParentCornerPage()),
      GoRoute(path: '/teacher', builder: (_, _) => const TeacherCornerPage()),
      GoRoute(
        path: '/about',
        builder: (_, _) => const Scaffold(body: Text('Tentang Aplikasi')),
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
  return prefs;
}

void main() {
  group('M7 — Progres & Lencana Hidup + Jejak Aktivitas Non-Evaluatif', () {
    testWidgets(
      'Progres & Lencana: Key lama utuh, ketuk lencana didapat membuka modal apresiasi SpeechBubble (<= 8 kata) + Tutup >= 64dp, lencana belum ada tidak membuka modal',
      (tester) async {
        _setViewport(tester, const Size(1280, 900));

        await _pumpRoute(
          tester,
          initialLocation: '/child/progress',
          profile: LocalProfile(
            profileId: 'sc_m7_badges',
            nickname: 'Nadia',
            avatarId: 'avatar_01',
            gradeTrack: GradeTrack.grade13,
            grade: '1',
            createdAt: DateTime(2026, 12, 10),
          ),
          progressList: <EpisodeProgress>[
            EpisodeProgress(
              profileId: 'sc_m7_badges',
              episodeId: 'ep01',
              gradeTrack: GradeTrack.grade13,
              status: EpisodeStatus.completed,
              completedAt: DateTime(2026, 12, 12),
            ),
          ],
          rewards: <RewardLedgerEntry>[
            RewardLedgerEntry(
              profileId: 'sc_m7_badges',
              gradeTrack: GradeTrack.grade13,
              sourceEpisodeId: 'ep01',
              contentVersion: 1,
              rewardId: 'badge_ep01_sahabat_peduli',
              awardedAt: DateTime(2026, 12, 12),
            ),
          ],
          gardenState: GardenState(
            unlockedStickerIds: const <String>{
              GardenStickerCatalog.kucingSekolahId,
              GardenStickerCatalog.bukuBimaId,
              GardenStickerCatalog.pelangiSekolahId,
              GardenStickerCatalog.ayunanCeriaId,
            },
            placedStickers: const <PlacedSticker>[],
          ),
        );

        // Key lama wajib dipertahankan.
        expect(
          find.byKey(
            const Key(
              'progress_reward_badge_grade_1_3_badge_ep01_sahabat_peduli',
            ),
          ),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('progress_open_garden_button')),
          findsOneWidget,
        );
        expect(
          find.text('Koleksi Stiker Taman Sahabatku (4/7)'),
          findsOneWidget,
        );
        expect(find.text('Halo, Nadia!'), findsOneWidget);

        // Target sentuh tombol utama >= 64 dp.
        expect(
          tester.getSize(find.byType(FloatingBackHudButton)).height,
          greaterThanOrEqualTo(64.0),
        );
        expect(
          tester
              .getSize(find.byKey(const Key('progress_open_garden_button')))
              .height,
          greaterThanOrEqualTo(64.0),
        );
        expect(
          tester
              .getSize(find.byKey(const Key('progress_back_to_home_button')))
              .height,
          greaterThanOrEqualTo(64.0),
        );

        // Ketuk lencana yang sudah didapat -> modal apresiasi hidup muncul.
        final earnedBadgeFinder = find.byKey(
          const Key(
            'progress_earned_badge_grade_1_3_badge_ep01_sahabat_peduli',
          ),
        );
        expect(earnedBadgeFinder, findsOneWidget);
        expect(
          tester.getSize(earnedBadgeFinder).height,
          greaterThanOrEqualTo(64.0),
        );
        await tester.ensureVisible(earnedBadgeFinder);
        await tester.tap(earnedBadgeFinder);
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('living_badge_modal')), findsOneWidget);
        expect(
          find.descendant(
            of: find.byKey(const Key('living_badge_modal')),
            matching: find.byType(CartoonCharacterPortrait),
          ),
          findsOneWidget,
        );
        final bubbleFinder = find.descendant(
          of: find.byKey(const Key('living_badge_modal')),
          matching: find.byType(SpeechBubble),
        );
        expect(bubbleFinder, findsOneWidget);
        final bubble = tester.widget<SpeechBubble>(bubbleFinder);
        expect(
          _wordCount(bubble.text),
          lessThanOrEqualTo(8),
          reason: 'Apresiasi lencana harus <= 8 kata: "${bubble.text}"',
        );

        final closeBtn = find.byKey(const Key('living_badge_close_button'));
        expect(closeBtn, findsOneWidget);
        expect(tester.getSize(closeBtn).height, greaterThanOrEqualTo(64.0));
        await tester.tap(closeBtn);
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('living_badge_modal')), findsNothing);

        // Lencana belum didapat tampil "Belum ada" dan ketuk tidak memicu modal hadiah.
        final lockedBadge = find.byKey(const Key('progress_locked_badge_ep02'));
        expect(lockedBadge, findsOneWidget);
        expect(find.text('Belum ada'), findsWidgets);
        await tester.ensureVisible(lockedBadge);
        await tester.tap(lockedBadge);
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('living_badge_modal')), findsNothing);
      },
    );

    testWidgets(
      'Jejak Ceritamu: langkah Ep01 (selesai) dan Ep02 (aktif) bisa diketuk, tampilkan ringkasan <= 8 kata, bebas skor/peringkat',
      (tester) async {
        _setViewport(tester, const Size(1280, 900));

        await _pumpRoute(
          tester,
          initialLocation: '/child/progress',
          profile: LocalProfile(
            profileId: 'sc_m7_trail',
            nickname: 'Bintang',
            avatarId: 'avatar_02',
            gradeTrack: GradeTrack.grade13,
            grade: '2',
            createdAt: DateTime(2026, 12, 10),
          ),
          progressList: <EpisodeProgress>[
            EpisodeProgress(
              profileId: 'sc_m7_trail',
              episodeId: 'ep01',
              gradeTrack: GradeTrack.grade13,
              status: EpisodeStatus.completed,
              completedAt: DateTime(2026, 12, 12),
            ),
          ],
        );

        // Tidak ada skor, peringkat, atau leaderboard.
        expect(find.textContaining('Peringkat'), findsNothing);
        expect(find.textContaining('Skor'), findsNothing);
        expect(find.textContaining('Leaderboard'), findsNothing);

        final ep01Step = find.byKey(const Key('progress_trail_step_ep01'));
        final ep02Step = find.byKey(const Key('progress_trail_step_ep02'));
        expect(ep01Step, findsOneWidget);
        expect(ep02Step, findsOneWidget);
        expect(tester.getSize(ep01Step).height, greaterThanOrEqualTo(64.0));
        expect(tester.getSize(ep02Step).height, greaterThanOrEqualTo(64.0));

        // 1. Ketuk langkah Ep01 selesai -> modal tanggal + ringkasan belajar <= 8 kata.
        await tester.ensureVisible(ep01Step);
        await tester.tap(ep01Step);
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('progress_trail_detail_sheet')),
          findsOneWidget,
        );
        expect(find.textContaining('12 Des 2026'), findsOneWidget);
        final summaryWidget = tester.widget<Text>(
          find.byKey(const Key('progress_trail_summary_text')),
        );
        expect(_wordCount(summaryWidget.data ?? ''), lessThanOrEqualTo(8));
        await tester.tap(
          find.byKey(const Key('progress_trail_sheet_close_button')),
        );
        await tester.pumpAndSettle();

        // 2. Ketuk langkah Ep02 belum selesai -> ajakan singkat <= 8 kata.
        await tester.ensureVisible(ep02Step);
        await tester.tap(ep02Step);
        await tester.pumpAndSettle();
        expect(find.text('Ayo selesaikan dulu ya!'), findsOneWidget);
        await tester.tap(
          find.byKey(const Key('progress_trail_sheet_close_button')),
        );
        await tester.pumpAndSettle();
      },
    );

    testWidgets(
      'Progres & Lencana responsif 360x640 @ 1.0x, 360x640 @ 1.5x, dan 1280x900 bebas overflow, serta reducedMotion=true menghentikan animasi',
      (tester) async {
        final profile = LocalProfile(
          profileId: 'sc_m7_resp',
          nickname: 'Sahabat Hebat',
          avatarId: 'avatar_03',
          gradeTrack: GradeTrack.grade46,
          grade: '5',
          createdAt: DateTime(2026, 12, 10),
        );
        final rewards = <RewardLedgerEntry>[
          RewardLedgerEntry(
            profileId: 'sc_m7_resp',
            gradeTrack: GradeTrack.grade46,
            sourceEpisodeId: 'ep01',
            contentVersion: 1,
            rewardId: 'badge_ep01_sahabat_peduli',
            awardedAt: DateTime(2026, 12, 12),
          ),
        ];

        for (final entry in <(Size, double, bool)>[
          (const Size(360, 640), 1.0, false),
          (const Size(360, 640), 1.5, true),
          (const Size(1280, 900), 1.0, false),
        ]) {
          _setViewport(tester, entry.$1, textScale: entry.$2);
          await _pumpRoute(
            tester,
            initialLocation: '/child/progress',
            profile: profile,
            rewards: rewards,
            reducedMotion: true,
            ambientAnimations: entry.$3,
          );
          expect(tester.takeException(), isNull);
        }
      },
    );

    testWidgets(
      'Jejak Aktivitas di Area Orang Tua & Area Guru bersifat deskriptif, bebas kata menilai, kosong tampil pesan hangat, dan 0 penulisan storage',
      (tester) async {
        _setViewport(tester, const Size(1280, 900));

        final profile = LocalProfile(
          profileId: 'sc_m7_adult',
          nickname: 'Raka',
          avatarId: 'avatar_01',
          gradeTrack: GradeTrack.grade13,
          grade: '2',
          createdAt: DateTime(2026, 12, 10),
        );
        final progressList = <EpisodeProgress>[
          EpisodeProgress(
            profileId: 'sc_m7_adult',
            episodeId: 'ep01',
            gradeTrack: GradeTrack.grade13,
            status: EpisodeStatus.completed,
            completedAt: DateTime(2026, 12, 12),
          ),
        ];
        final rewards = <RewardLedgerEntry>[
          RewardLedgerEntry(
            profileId: 'sc_m7_adult',
            gradeTrack: GradeTrack.grade13,
            sourceEpisodeId: 'ep01',
            contentVersion: 1,
            rewardId: 'badge_ep01_sahabat_peduli',
            awardedAt: DateTime(2026, 12, 12),
          ),
        ];
        final garden = GardenState(
          unlockedStickerIds: const <String>{
            GardenStickerCatalog.kucingSekolahId,
            GardenStickerCatalog.bukuBimaId,
            GardenStickerCatalog.pelangiSekolahId,
            GardenStickerCatalog.ayunanCeriaId,
          },
          placedStickers: <PlacedSticker>[
            PlacedSticker(
              stickerId: GardenStickerCatalog.kucingSekolahId,
              x: 0.4,
              y: 0.6,
            ),
            PlacedSticker(
              stickerId: GardenStickerCatalog.bukuBimaId,
              x: 0.6,
              y: 0.6,
            ),
          ],
        );
        final session = StorySession(
          profileId: 'sc_m7_adult',
          episodeId: 'ep02',
          gradeTrack: GradeTrack.grade13,
          currentNodeId: 'ep02_g13_story_setup',
          contentVersion: 1,
          updatedAt: DateTime(2026, 12, 13),
        );

        const forbiddenWords = <String>[
          'rajin',
          'malas',
          'kurang',
          'gagal',
          'tidak berhasil',
        ];

        for (final target in <(String, String)>[
          ('/parent', 'parent_activity_trail_card'),
          ('/teacher', 'teacher_activity_trail_card'),
        ]) {
          final prefs = await _pumpRoute(
            tester,
            initialLocation: target.$1,
            profile: profile,
            progressList: progressList,
            rewards: rewards,
            gardenState: garden,
            activeSession: session,
          );
          final beforeSnapshot = Map<String, Object?>.fromEntries(
            prefs.getKeys().map((k) => MapEntry(k, prefs.get(k))),
          );

          final cardFinder = find.byKey(Key(target.$2));
          expect(cardFinder, findsOneWidget);
          expect(
            find.descendant(
              of: cardFinder,
              matching: find.text('Jejak Aktivitas (di perangkat ini)'),
            ),
            findsOneWidget,
          );

          final texts = tester
              .widgetList<Text>(
                find.descendant(of: cardFinder, matching: find.byType(Text)),
              )
              .map((t) => t.data ?? '')
              .join(' ')
              .toLowerCase();

          expect(texts, contains('kelas 2'));
          expect(texts, contains('episode 01 selesai pada 12 des 2026'));
          expect(texts, contains('membuka 1 lencana pada 12 des 2026'));
          expect(texts, contains('4/7 stiker'));
          expect(texts, contains('memasang 2 di taman'));
          expect(texts, contains('terakhir berhenti'));

          for (final bad in forbiddenWords) {
            expect(
              texts.contains(bad),
              isFalse,
              reason: 'Jejak Aktivitas dilarang memuat kata menilai "$bad"',
            );
          }

          // Pastikan tidak ada penulisan storage saat membuka halaman dewasa.
          final afterSnapshot = Map<String, Object?>.fromEntries(
            prefs.getKeys().map((k) => MapEntry(k, prefs.get(k))),
          );
          expect(afterSnapshot, equals(beforeSnapshot));
        }

        // Kondisi kosong -> tampilkan pesan hangat "Belum ada aktivitas tercatat."
        for (final target in <(String, String)>[
          ('/parent', 'parent_activity_trail_card'),
          ('/teacher', 'teacher_activity_trail_card'),
        ]) {
          await _pumpRoute(
            tester,
            initialLocation: target.$1,
            profile: profile,
          );
          expect(
            find.descendant(
              of: find.byKey(Key(target.$2)),
              matching: find.text('Belum ada aktivitas tercatat.'),
            ),
            findsOneWidget,
          );
        }
      },
    );

    test(
      'Bentuk JSON persisten seluruh model tetap identik (0 field baru)',
      () {
        final profileJson = LocalProfile(
          profileId: 'sc_snap',
          nickname: 'Nadia',
          avatarId: 'avatar_01',
          gradeTrack: GradeTrack.grade13,
          grade: '1',
          interests: const <String>['membaca'],
          dream: 'Guru',
          createdAt: DateTime.utc(2026, 12, 14),
        ).toJson();
        expect(
          profileJson.keys.toSet(),
          equals(<String>{
            'profileId',
            'gradeTrack',
            'avatarId',
            'nickname',
            'createdAt',
            'interests',
            'grade',
            'dream',
          }),
        );

        final progressJson = EpisodeProgress(
          profileId: 'sc_snap',
          episodeId: 'ep01',
          gradeTrack: GradeTrack.grade13,
          status: EpisodeStatus.completed,
          completedAt: DateTime.utc(2026, 12, 14),
        ).toJson();
        expect(
          progressJson.keys.toSet(),
          equals(<String>{
            'profileId',
            'episodeId',
            'gradeTrack',
            'status',
            'completedAt',
          }),
        );

        final rewardJson = RewardLedgerEntry(
          profileId: 'sc_snap',
          gradeTrack: GradeTrack.grade13,
          sourceEpisodeId: 'ep01',
          contentVersion: 1,
          rewardId: 'badge_ep01_sahabat_peduli',
          awardedAt: DateTime.utc(2026, 12, 14),
        ).toJson();
        expect(
          rewardJson.keys.toSet(),
          equals(<String>{
            'profileId',
            'gradeTrack',
            'sourceEpisodeId',
            'contentVersion',
            'rewardId',
            'awardedAt',
          }),
        );

        final gardenJson = GardenState.welcome().toJson();
        expect(
          gardenJson.keys.toSet(),
          equals(<String>{'unlockedStickerIds', 'placedStickers'}),
        );

        final sessionJson = StorySession(
          profileId: 'sc_snap',
          episodeId: 'ep01',
          gradeTrack: GradeTrack.grade13,
          currentNodeId: 'ep01_g13_intro',
          contentVersion: 1,
          updatedAt: DateTime.utc(2026, 12, 14),
        ).toJson();
        expect(
          sessionJson.keys.toSet(),
          equals(<String>{
            'profileId',
            'episodeId',
            'gradeTrack',
            'currentNodeId',
            'contentVersion',
            'updatedAt',
          }),
        );

        final settingsJson = AppSettings.defaults.toJson();
        expect(
          settingsJson.keys.toSet(),
          equals(<String>{
            'audioEnabled',
            'narrationEnabled',
            'sfxEnabled',
            'textScale',
            'reducedMotion',
          }),
        );
      },
    );
  });
}
