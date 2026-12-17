import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sahabat_cilik/app/app.dart';
import 'package:sahabat_cilik/app/providers/app_providers.dart';
import 'package:sahabat_cilik/data/repositories/local_storage_repository.dart';
import 'package:sahabat_cilik/features/about/about_privacy_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _mountApp(
  WidgetTester tester,
  SharedPreferences prefs, {
  Size viewport = const Size(800, 900),
}) async {
  tester.view.physicalSize = viewport;
  tester.view.devicePixelRatio = 1.0;
  await tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        ambientAnimationsEnabledProvider.overrideWithValue(false),
      ],
      child: const SahabatCilikApp(),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('Integration Test End-to-End — Vertical Slice Episode 01 v2', () {
    testWidgets(
      'Alur penuh v2: onboarding -> grade_1_3 (Stiker Emosi + Rewind + Rakit Kalimat) -> '
      'checkpoint/resume -> completed & idempotent replay -> pindah grade_4_6 (Cari 3 Petunjuk + Rewind + Rakit Kalimat 3 balok) -> '
      'companion corners & bantuan -> reset 2 langkah (EC-032)',
      (tester) async {
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        SharedPreferences.setMockInitialValues(<String, Object>{});
        final prefs = await SharedPreferences.getInstance();
        await _mountApp(tester, prefs);

        // 1. Onboarding Anak 4 langkah (kelas 2 -> grade_1_3, nama "Rara", avatar_02).
        await _tapVisible(
          tester,
          find.byKey(const Key('landing_child_mode_button')),
        );
        final nicknameField = find.byKey(
          const Key('onboarding_nickname_input'),
        );
        await tester.ensureVisible(nicknameField);
        await tester.pumpAndSettle();
        await tester.enterText(nicknameField, 'Rara');
        await tester.pumpAndSettle();
        await _tapVisible(tester, find.byKey(const Key('class_balloon_2')));
        await _tapVisible(
          tester,
          find.byKey(const Key('onboarding_submit_button')),
        );

        expect(find.text('Halo, Rara!'), findsOneWidget);
        expect(find.text('Jalur Kelas 1–3 SD'), findsOneWidget);
        // Stiker Sambutan (Kucing Sekolah) langsung terbuka (1/7) setelah onboarding.
        expect(find.text('1/7 Stiker'), findsOneWidget);

        // 2. Mulai Episode 01 v2 (grade_1_3) sampai Scene 2 lalu keluar via Exit Guard.
        await _tapVisible(
          tester,
          find.byKey(const Key('child_home_primary_cta')),
        );
        await _tapVisible(
          tester,
          find.byKey(const Key('story_intro_start_button')),
        );
        await _tapVisible(
          tester,
          find.byKey(const Key('story_scene_next_button')),
        );

        // Stiker Emosi ("Sedih") -> membuka Buku Gambar Bima (2/4) -> Lanjut ke Scene 2.
        await _tapVisible(
          tester,
          find.byKey(const Key('emotion_sticker_sedih')),
        );
        expect(
          find.text('Stiker Buku Gambar Bima terbuka di Taman Sahabatku!'),
          findsOneWidget,
        );
        await _tapVisible(
          tester,
          find.byKey(const Key('emotion_sticker_next_button')),
        );

        // Sekarang berada di ep01_g13_sc02. Keluar lewat exit guard.
        expect(find.textContaining('Besoknya Riko mengejek'), findsOneWidget);
        await _tapVisible(
          tester,
          find.byKey(const Key('story_player_exit_button')),
        );
        expect(find.text('Keluar dari cerita?'), findsOneWidget);
        await _tapVisible(
          tester,
          find.byKey(const Key('exit_dialog_confirm_exit_button')),
        );

        // 3. Simulasi restart aplikasi -> Resume checkpoint langsung di ep01_g13_sc02!
        await _mountApp(tester, prefs);
        await _tapVisible(
          tester,
          find.byKey(const Key('landing_child_mode_button')),
        );
        expect(find.text('Lanjutkan Episode 01'), findsOneWidget);

        await _tapVisible(
          tester,
          find.byKey(const Key('child_home_primary_cta')),
        );
        expect(find.textContaining('Besoknya Riko mengejek'), findsOneWidget);

        // Selesaikan ep01 grade_1_3: choice -> Rewind A -> pilih C -> Rakit Kalimat -> Reflection -> Ending.
        await _tapVisible(
          tester,
          find.byKey(const Key('story_scene_next_button')),
        );
        await _tapVisible(tester, find.byKey(const Key('choice_button_a')));
        await _tapVisible(
          tester,
          find.byKey(const Key('story_consequence_next_button')),
        );
        await _tapVisible(tester, find.byKey(const Key('story_rewind_button')));

        await _tapVisible(tester, find.byKey(const Key('choice_button_c')));
        await _tapVisible(
          tester,
          find.byKey(const Key('story_consequence_next_button')),
        );
        await _tapVisible(
          tester,
          find.byKey(const Key('story_feedback_next_button')),
        );

        // Rakit Kalimat 2 balok kata.
        await _tapVisible(
          tester,
          find.byKey(const Key('sentence_block_blk_1')),
        );
        await _tapVisible(
          tester,
          find.byKey(const Key('sentence_block_blk_2')),
        );
        expect(
          find.text('Stiker Pelangi Sekolah terbuka di Taman Sahabatku!'),
          findsOneWidget,
        );
        await _tapVisible(
          tester,
          find.byKey(const Key('sentence_builder_next_button')),
        );

        await _tapVisible(
          tester,
          find.byKey(const Key('reflection_option_guru')),
        );
        await _tapVisible(
          tester,
          find.byKey(const Key('reflection_continue_button')),
        );

        expect(
          find.text('Lencana Baru: Lencana Sahabat Peduli'),
          findsOneWidget,
        );
        expect(
          prefs.getString(LocalStorageKeys.rewardLedger),
          contains('badge_ep01_sahabat_peduli'),
        );

        // 4. Replay ep01 grade_1_3 -> verifikasi reward tetap 1 (idempotent).
        await _tapVisible(
          tester,
          find.byKey(const Key('ending_replay_button')),
        );
        await _tapVisible(
          tester,
          find.byKey(const Key('story_intro_start_button')),
        );
        await _tapVisible(
          tester,
          find.byKey(const Key('story_scene_next_button')),
        );
        await _tapVisible(
          tester,
          find.byKey(const Key('emotion_sticker_sedih')),
        );
        await _tapVisible(
          tester,
          find.byKey(const Key('emotion_sticker_next_button')),
        );
        await _tapVisible(
          tester,
          find.byKey(const Key('story_scene_next_button')),
        );
        await _tapVisible(tester, find.byKey(const Key('choice_button_b')));
        await _tapVisible(
          tester,
          find.byKey(const Key('story_consequence_next_button')),
        );
        await _tapVisible(
          tester,
          find.byKey(const Key('story_feedback_next_button')),
        );
        await _tapVisible(
          tester,
          find.byKey(const Key('sentence_block_blk_1')),
        );
        await _tapVisible(
          tester,
          find.byKey(const Key('sentence_block_blk_2')),
        );
        expect(
          find.text('Stiker Pelangi Sekolah terbuka di Taman Sahabatku!'),
          findsOneWidget,
        );
        await _tapVisible(
          tester,
          find.byKey(const Key('sentence_builder_next_button')),
        );
        await _tapVisible(
          tester,
          find.byKey(const Key('reflection_option_orang_tua')),
        );
        await _tapVisible(
          tester,
          find.byKey(const Key('reflection_continue_button')),
        );

        expect(
          find.text('Lencana Sahabat Peduli sudah kamu miliki!'),
          findsOneWidget,
        );
        await _tapVisible(
          tester,
          find.byKey(const Key('ending_back_to_home_button')),
        );
        expect(find.text('Progres & Lencana (1)'), findsOneWidget);

        // 5. Ganti jalur ke grade_4_6 di Pengaturan -> progres grade_1_3 tetap utuh (EC-016).
        await _tapVisible(
          tester,
          find.byKey(const Key('child_home_settings_button')),
        );
        await _tapVisible(
          tester,
          find.byKey(const Key('settings_reduced_motion_switch')),
        );
        await _tapVisible(tester, find.byKey(const Key('settings_track_4_6')));
        await _tapVisible(
          tester,
          find.byKey(const Key('confirm_switch_track_button')),
        );

        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(find.text('Jalur Kelas 4–6 SD'), findsOneWidget);

        // Mainkan Episode 01 v2 jalur grade_4_6 (Cari 3 Petunjuk + Rewind B + Pilihan D + Rakit 3 Balok).
        await _tapVisible(
          tester,
          find.byKey(const Key('child_home_primary_cta')),
        );
        await _tapVisible(
          tester,
          find.byKey(const Key('story_intro_start_button')),
        );
        await _tapVisible(
          tester,
          find.byKey(const Key('story_scene_next_button')),
        );

        // Cari 3 Petunjuk Detektif Sosial!
        await _tapVisible(tester, find.byKey(const Key('clue_pin_clue_face')));
        await _tapVisible(
          tester,
          find.byKey(const Key('clue_pin_clue_repeat')),
        );
        await _tapVisible(tester, find.byKey(const Key('clue_pin_clue_crowd')));
        expect(
          find.textContaining('Bukan candaan! Ini sudah berulang'),
          findsOneWidget,
        );
        await _tapVisible(
          tester,
          find.byKey(const Key('clue_hunt_next_button')),
        );

        // Scene 2 -> Choice -> pilih B ("Marahi Riko") -> Rewind -> pilih D!
        await _tapVisible(
          tester,
          find.byKey(const Key('story_scene_next_button')),
        );
        await _tapVisible(tester, find.byKey(const Key('choice_button_b')));
        await _tapVisible(
          tester,
          find.byKey(const Key('story_consequence_next_button')),
        );
        await _tapVisible(tester, find.byKey(const Key('story_rewind_button')));

        expect(find.byKey(const Key('choice_button_d')), findsOneWidget);
        await _tapVisible(tester, find.byKey(const Key('choice_button_d')));
        await _tapVisible(
          tester,
          find.byKey(const Key('story_consequence_next_button')),
        );
        await _tapVisible(
          tester,
          find.byKey(const Key('story_feedback_next_button')),
        );

        // Rakit Kalimat Berani 3 balok kata.
        await _tapVisible(
          tester,
          find.byKey(const Key('sentence_block_blk_1')),
        );
        await _tapVisible(
          tester,
          find.byKey(const Key('sentence_block_blk_2')),
        );
        await _tapVisible(
          tester,
          find.byKey(const Key('sentence_block_blk_3')),
        );
        await _tapVisible(
          tester,
          find.byKey(const Key('sentence_builder_next_button')),
        );

        await _tapVisible(
          tester,
          find.byKey(const Key('reflection_option_safe_defender_all')),
        );
        await _tapVisible(
          tester,
          find.byKey(const Key('reflection_continue_button')),
        );

        expect(
          find.text('Lencana Baru: Lencana Sahabat Peduli'),
          findsOneWidget,
        );
        // 5b. Connected Loop Taman Sahabatku dari Ending Episode 01!
        expect(
          find.byKey(const Key('ending_open_garden_button')),
          findsOneWidget,
        );
        await _tapVisible(
          tester,
          find.byKey(const Key('ending_open_garden_button')),
        );
        expect(find.text('Taman Sahabatku'), findsOneWidget);
        expect(find.textContaining('4/7 Terbuka'), findsOneWidget);

        // Pasang stiker Kucing Sekolah & geser posisinya, lalu kembali & verifikasi persistensi.
        await _tapVisible(
          tester,
          find.byKey(const Key('garden_tray_sticker_kucing_sekolah')),
        );
        await _tapVisible(
          tester,
          find.byKey(const Key('garden_move_right_button')),
        );
        expect(find.text('1/7'), findsOneWidget);
        expect(
          prefs.getString(LocalStorageKeys.gardenState),
          contains('sticker_kucing_sekolah'),
        );

        // Simulasi restart -> masuk Beranda Anak -> buka Taman Sahabatku -> stiker tetap terpasang!
        await _mountApp(tester, prefs);
        await _tapVisible(
          tester,
          find.byKey(const Key('landing_child_mode_button')),
        );
        expect(find.text('4/7 Stiker'), findsOneWidget);
        await _tapVisible(
          tester,
          find.byKey(const Key('child_home_garden_cta')),
        );
        expect(
          find.byKey(const Key('garden_placed_sticker_kucing_sekolah')),
          findsOneWidget,
        );
        expect(find.text('1/7'), findsOneWidget);
        await tester.pageBack();
        await tester.pumpAndSettle();

        // Cek Progres & Lencana: 2 lencana (grade_1_3 & grade_4_6 keduanya Selesai) + 4/7 Stiker.
        expect(find.text('Progres & Lencana (2)'), findsOneWidget);
        await _tapVisible(
          tester,
          find.byKey(const Key('child_home_progress_button')),
        );
        expect(find.text('Selesai'), findsNWidgets(2));
        expect(
          find.text('Koleksi Stiker Taman Sahabatku (4/7)'),
          findsOneWidget,
        );
        await tester.pageBack();
        await tester.pumpAndSettle();

        // 6. Uji Halaman Bantuan, Teacher Corner, Parent Corner, & Tentang/Privasi tanpa akun.
        await _tapVisible(
          tester,
          find.byKey(const Key('child_home_help_button')),
        );
        expect(
          find.text('Kamu tidak harus menghadapi ini sendirian.'),
          findsOneWidget,
        );
        expect(find.byType(TextField), findsNothing);
        await tester.pageBack();
        await tester.pumpAndSettle();

        Future<void> openCompanionViaGate() async {
          await _tapVisible(
            tester,
            find.byKey(const Key('child_home_companion_switch')),
          );
          final qText = tester
              .widget<Text>(find.byKey(const Key('adult_gate_question')))
              .data!;
          final match = RegExp(r'(\d+)\s*×\s*(\d+)').firstMatch(qText)!;
          final ans = int.parse(match.group(1)!) * int.parse(match.group(2)!);
          await _tapVisible(
            tester,
            find.byKey(ValueKey<String>('adult_gate_option_$ans')),
          );
        }

        await openCompanionViaGate();
        await _tapVisible(
          tester,
          find.byKey(const Key('companion_sheet_teacher')),
        );
        expect(find.text('Panduan Fasilitasi untuk Guru SD'), findsOneWidget);
        await tester.pageBack();
        await tester.pumpAndSettle();

        await openCompanionViaGate();
        await _tapVisible(
          tester,
          find.byKey(const Key('companion_sheet_parent')),
        );
        expect(
          find.text('Panduan Pendampingan Orang Tua & Wali'),
          findsOneWidget,
        );
        await tester.pageBack();
        await tester.pumpAndSettle();

        await openCompanionViaGate();
        await _tapVisible(
          tester,
          find.byKey(const Key('companion_sheet_about')),
        );
        expect(
          find.text(AboutPrivacyPage.contentValidationStatusLabel),
          findsOneWidget,
        );
        await tester.pageBack();
        await tester.pumpAndSettle();

        // 7. Reset Progres 2 Langkah -> full local wipe 5 entitas, AppSettings tetap ada.
        await _tapVisible(
          tester,
          find.byKey(const Key('child_home_settings_button')),
        );
        await _tapVisible(
          tester,
          find.byKey(const Key('settings_reset_progress_button')),
        );
        await _tapVisible(
          tester,
          find.byKey(const Key('reset_step1_continue_button')),
        );
        await _tapVisible(
          tester,
          find.byKey(const Key('reset_step2_confirm_button')),
        );

        expect(
          find.byKey(const Key('child_onboarding_scaffold')),
          findsOneWidget,
        );
        expect(find.text('Kamu kelas berapa?'), findsOneWidget);
        expect(prefs.getString(LocalStorageKeys.localProfile), isNull);
        expect(prefs.getString(LocalStorageKeys.storySession), isNull);
        expect(prefs.getString(LocalStorageKeys.episodeProgress), isNull);
        expect(prefs.getString(LocalStorageKeys.rewardLedger), isNull);
        expect(prefs.getString(LocalStorageKeys.gardenState), isNull);
        expect(
          prefs.getString(LocalStorageKeys.appSettings),
          contains('"reducedMotion":true'),
        );
      },
    );

    testWidgets(
      'Responsif layar kecil portrait (360x640) & rotasi landscape (640x360) tanpa RenderFlex overflow (EC-021/EC-033)',
      (tester) async {
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        SharedPreferences.setMockInitialValues(<String, Object>{});
        final prefs = await SharedPreferences.getInstance();

        // Portrait kecil 360x640 — verifikasi setiap layar bebas overflow.
        await _mountApp(tester, prefs, viewport: const Size(360, 640));
        expect(tester.takeException(), isNull, reason: 'LandingPage 360x640');
        await _tapVisible(
          tester,
          find.byKey(const Key('landing_child_mode_button')),
        );
        expect(
          tester.takeException(),
          isNull,
          reason: 'ChildOnboardingPage 360x640',
        );
        await _tapVisible(tester, find.byKey(const Key('class_balloon_1')));
        await _tapVisible(
          tester,
          find.byKey(const Key('onboarding_submit_button')),
        );
        expect(tester.takeException(), isNull, reason: 'ChildHomePage 360x640');
        await _tapVisible(tester, find.text('Lihat Peta Episode Lengkap'));
        expect(
          tester.takeException(),
          isNull,
          reason: 'EpisodeMapPage 360x640',
        );
        expect(find.text('Segera hadir'), findsNWidgets(2));
        await _tapVisible(
          tester,
          find.byKey(const Key('episode_map_back_button')),
        );

        await _tapVisible(
          tester,
          find.byKey(const Key('child_home_primary_cta')),
        );
        expect(
          tester.takeException(),
          isNull,
          reason: 'StoryPlayerPage intro 360x640',
        );
        await _tapVisible(
          tester,
          find.byKey(const Key('story_intro_start_button')),
        );
        expect(
          tester.takeException(),
          isNull,
          reason: 'StoryPlayerPage scene 360x640',
        );
        await _tapVisible(
          tester,
          find.byKey(const Key('story_scene_next_button')),
        );
        expect(
          tester.takeException(),
          isNull,
          reason: 'StoryPlayerPage emotion_sticker 360x640',
        );

        // Simulasi rotasi ke landscape 640x360: state mini-game tidak hilang & bebas overflow.
        tester.view.physicalSize = const Size(640, 360);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.byKey(const Key('emotion_sticker_sedih')), findsOneWidget);
      },
    );
  });
}
