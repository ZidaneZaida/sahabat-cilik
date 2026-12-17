import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sahabat_cilik/app/app.dart';
import 'package:sahabat_cilik/app/providers/app_providers.dart';
import 'package:sahabat_cilik/app/router.dart';
import 'package:sahabat_cilik/core/audio/app_audio_assets.dart';
import 'package:sahabat_cilik/data/local_storage/local_storage_models.dart';
import 'package:sahabat_cilik/data/repositories/local_storage_repository.dart';
import 'package:sahabat_cilik/game_engine/models/grade_track.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/fake_audio_service.dart';

Map<String, Object> _seedProfileStorage({
  GradeTrack track = GradeTrack.grade13,
  GardenState? gardenState,
  AppSettings? settings,
}) {
  final profile = LocalProfile(
    profileId: 'prof_audio_test',
    nickname: 'Bima',
    avatarId: 'avatar_01',
    gradeTrack: track,
    createdAt: DateTime.utc(2026, 12, 6),
  );
  return <String, Object>{
    LocalStorageKeys.localProfile: jsonEncode(<String, dynamic>{
      'schemaVersion': 1,
      'data': profile.toJson(),
    }),
    if (gardenState != null)
      LocalStorageKeys.gardenState: jsonEncode(<String, dynamic>{
        'schemaVersion': 1,
        'data': gardenState.toJson(),
      }),
    if (settings != null)
      LocalStorageKeys.appSettings: jsonEncode(<String, dynamic>{
        'schemaVersion': 1,
        'data': settings.toJson(),
      }),
  };
}

Future<FakeAudioService> _pumpAppWithFakeAudio(
  WidgetTester tester, {
  Map<String, Object> initialValues = const <String, Object>{},
  Size viewport = const Size(412, 915),
  double textScale = 1.0,
}) async {
  tester.view.physicalSize = viewport;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

  SharedPreferences.setMockInitialValues(initialValues);
  final prefs = await SharedPreferences.getInstance();
  final fakeAudio = FakeAudioService();
  addTearDown(() => fakeAudio.dispose());

  await tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        ambientAnimationsEnabledProvider.overrideWithValue(false),
        audioServiceProvider.overrideWithValue(fakeAudio),
        appInitialLocationProvider.overrideWithValue('/home'),
      ],
      child: MediaQuery(
        data: MediaQueryData(
          size: viewport,
          textScaler: TextScaler.linear(textScale),
        ),
        child: const SahabatCilikApp(),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return fakeAudio;
}

Future<void> _tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  group('Integrasi Audio Story Player, Taman Sahabatku, Pengaturan & Responsif', () {
    testWidgets(
      'Story Player Kelas 1–3: auto-play 1x per node, Dengarkan/Stop, mute HUD, seluruh SFX & stop saat keluar',
      (tester) async {
        final audio = await _pumpAppWithFakeAudio(
          tester,
          initialValues: _seedProfileStorage(track: GradeTrack.grade13),
        );

        // Masuk ke Beranda Anak -> Episode 01.
        await _tapVisible(tester, find.byKey(const Key('home_play_cta')));
        await _tapVisible(
          tester,
          find.byKey(const Key('child_home_primary_cta')),
        );

        // 1. Masuk intro -> narasi diputar tepat 1 kali.
        expect(audio.playedVoiceOvers, <String>['ep01_g13_intro']);
        expect(audio.isSpeaking, isTrue);
        expect(find.text('Stop'), findsOneWidget);

        // 2. Ketuk "Stop" -> narasi berhenti & tombol berubah ke "Dengarkan".
        await _tapVisible(tester, find.byKey(const Key('story_listen_button')));
        expect(audio.isSpeaking, isFalse);
        expect(find.text('Dengarkan'), findsOneWidget);

        // Ketuk "Dengarkan" -> memutar ulang narasi node aktif.
        await _tapVisible(tester, find.byKey(const Key('story_listen_button')));
        expect(audio.playedVoiceOvers, <String>[
          'ep01_g13_intro',
          'ep01_g13_intro',
        ]);
        expect(audio.isSpeaking, isTrue);

        // 3. Ketuk tombol mute cepat di HUD -> membisukan seketika.
        await _tapVisible(
          tester,
          find.byKey(const Key('story_player_sound_toggle_button')),
        );
        expect(audio.isSpeaking, isFalse);
        expect(audio.narrationEnabled, isFalse);
        expect(audio.sfxEnabled, isFalse);
        expect(find.text('Narasi Mati'), findsOneWidget);

        // Nyalakan kembali dari HUD agar seluruh alur SFX & VO bisa diverifikasi.
        await _tapVisible(
          tester,
          find.byKey(const Key('story_player_sound_toggle_button')),
        );
        expect(audio.narrationEnabled, isTrue);
        expect(audio.sfxEnabled, isTrue);

        // 4. Lanjut Intro -> Story 1 -> EmotionStickerNode.
        audio.clearLogs();
        await _tapVisible(
          tester,
          find.byKey(const Key('story_intro_start_button')),
        );
        expect(audio.playedSfx, contains(SoundEffect.buttonTap));
        expect(audio.playedVoiceOvers, <String>['ep01_g13_sc01']);

        await _tapVisible(
          tester,
          find.byKey(const Key('story_scene_next_button')),
        );
        expect(audio.playedVoiceOvers.last, 'ep01_g13_es01');

        // Pilih stiker belum pas -> sfx_gentle_try_again.
        audio.clearLogs();
        await _tapVisible(
          tester,
          find.byKey(const Key('emotion_sticker_senang')),
        );
        expect(audio.playedSfx, <SoundEffect>[SoundEffect.gentleTryAgain]);

        // Pilih stiker benar (stiker Buku Gambar Bima baru terbuka) -> 1 SFX tanpa pemotongan (stickerUnlock).
        audio.clearLogs();
        await _tapVisible(
          tester,
          find.byKey(const Key('emotion_sticker_sedih')),
        );
        expect(audio.playedSfx, <SoundEffect>[SoundEffect.stickerUnlock]);

        // Uji tombol Bantuan di HUD menghentikan narasi aktif & kembali aman.
        final stopsBeforeHelp = audio.stopVoiceOverCount;
        await _tapVisible(
          tester,
          find.byKey(const Key('story_player_help_button')),
        );
        expect(audio.stopVoiceOverCount, greaterThan(stopsBeforeHelp));
        expect(audio.isSpeaking, isFalse);
        await tester.pageBack();
        await tester.pumpAndSettle();

        // Lanjut ke Story 2 -> Choice -> pilih "a" -> Consequence -> Rewind Feedback.
        await _tapVisible(
          tester,
          find.byKey(const Key('emotion_sticker_next_button')),
        );
        await _tapVisible(
          tester,
          find.byKey(const Key('story_scene_next_button')),
        );
        await _tapVisible(tester, find.byKey(const Key('choice_button_a')));
        await _tapVisible(
          tester,
          find.byKey(const Key('story_consequence_next_button')),
        );

        // Tekan Rewind -> memicu sfx_rewind (tanpa sfx_button_tap ganda!) & memutar ulang VO choice.
        audio.clearLogs();
        await _tapVisible(tester, find.byKey(const Key('story_rewind_button')));
        expect(audio.playedSfx, <SoundEffect>[SoundEffect.rewind]);
        expect(audio.playedVoiceOvers, <String>['ep01_g13_ch01']);

        // Pilih jalur baik "c" -> Consequence -> Feedback -> SentenceBuilder.
        await _tapVisible(tester, find.byKey(const Key('choice_button_c')));
        await _tapVisible(
          tester,
          find.byKey(const Key('story_consequence_next_button')),
        );
        await _tapVisible(
          tester,
          find.byKey(const Key('story_feedback_next_button')),
        );

        // Rakit kalimat salah urutan dulu -> gentleTryAgain.
        audio.clearLogs();
        await _tapVisible(
          tester,
          find.byKey(const Key('sentence_block_blk_2')),
        );
        await _tapVisible(
          tester,
          find.byKey(const Key('sentence_block_blk_1')),
        );
        expect(audio.playedSfx, contains(SoundEffect.gentleTryAgain));

        // Lepas & rakit urutan benar (stiker Pelangi Sekolah baru terbuka) -> 1 SFX (stickerUnlock).
        await _tapVisible(
          tester,
          find.byKey(const Key('sentence_placed_blk_2')),
        );
        await _tapVisible(
          tester,
          find.byKey(const Key('sentence_placed_blk_1')),
        );
        audio.clearLogs();
        await _tapVisible(
          tester,
          find.byKey(const Key('sentence_block_blk_1')),
        );
        await _tapVisible(
          tester,
          find.byKey(const Key('sentence_block_blk_2')),
        );
        expect(audio.playedSfx, <SoundEffect>[SoundEffect.stickerUnlock]);

        // Lanjut ke Reflection -> Ending -> memicu sfx_badge_celebration (tanpa buttonTap ganda!) & VO ending.
        await _tapVisible(
          tester,
          find.byKey(const Key('sentence_builder_next_button')),
        );
        await _tapVisible(
          tester,
          find.byKey(const Key('reflection_option_guru')),
        );
        audio.clearLogs();
        await _tapVisible(
          tester,
          find.byKey(const Key('reflection_continue_button')),
        );
        expect(audio.playedVoiceOvers, <String>['ep01_g13_end']);
        expect(audio.playedSfx, <SoundEffect>[SoundEffect.badgeCelebration]);

        // Uji Ulangi Episode 01: narasi ending berhenti & intro diputar ulang, lalu
        // saat stiker sudah terbuka sebelumnya, EmotionStickerNode memutar sparkleSuccess!
        audio.clearLogs();
        await _tapVisible(
          tester,
          find.byKey(const Key('ending_replay_button')),
        );
        expect(audio.playedVoiceOvers, <String>['ep01_g13_intro']);
        await _tapVisible(
          tester,
          find.byKey(const Key('story_intro_start_button')),
        );
        await _tapVisible(
          tester,
          find.byKey(const Key('story_scene_next_button')),
        );
        audio.clearLogs();
        await _tapVisible(
          tester,
          find.byKey(const Key('emotion_sticker_sedih')),
        );
        expect(audio.playedSfx, <SoundEffect>[SoundEffect.sparkleSuccess]);

        // Uji dialog Exit: batal keluar mempertahankan sesi & VO, konfirmasi keluar menghentikan VO.
        await _tapVisible(
          tester,
          find.byKey(const Key('story_player_exit_button')),
        );
        await _tapVisible(
          tester,
          find.byKey(const Key('exit_dialog_continue_button')),
        );
        expect(audio.isSpeaking, isTrue);

        final stopsBeforeExit = audio.stopVoiceOverCount;
        await _tapVisible(
          tester,
          find.byKey(const Key('story_player_exit_button')),
        );
        await _tapVisible(
          tester,
          find.byKey(const Key('exit_dialog_confirm_exit_button')),
        );
        expect(audio.stopVoiceOverCount, greaterThan(stopsBeforeExit));
        expect(audio.isSpeaking, isFalse);
      },
    );

    testWidgets(
      'Story Player Kelas 4–6: ClueHunt memicu sparkleSuccess pada petunjuk 1–2 & stickerUnlock pada petunjuk ke-3 tanpa pemotongan',
      (tester) async {
        final audio = await _pumpAppWithFakeAudio(
          tester,
          initialValues: _seedProfileStorage(track: GradeTrack.grade46),
        );

        await _tapVisible(tester, find.byKey(const Key('home_play_cta')));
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

        expect(audio.playedVoiceOvers.last, 'ep01_g46_cl01');
        audio.clearLogs();

        await _tapVisible(tester, find.byKey(const Key('clue_pin_clue_face')));
        await _tapVisible(
          tester,
          find.byKey(const Key('clue_pin_clue_repeat')),
        );
        await _tapVisible(tester, find.byKey(const Key('clue_pin_clue_crowd')));

        expect(audio.playedSfx, <SoundEffect>[
          SoundEffect.sparkleSuccess,
          SoundEffect.sparkleSuccess,
          SoundEffect.stickerUnlock,
        ]);
      },
    );

    testWidgets(
      'Taman Sahabatku: tempel/ketuk stiker memicu stickerPop, 4/4 memicu rainbowMagic, & mute HUD membisukan',
      (tester) async {
        final allUnlockedGarden = GardenState(
          unlockedStickerIds: Set<String>.from(GardenStickerCatalog.allowedIds),
          placedStickers: const <PlacedSticker>[],
        );
        final audio = await _pumpAppWithFakeAudio(
          tester,
          initialValues: _seedProfileStorage(gardenState: allUnlockedGarden),
        );

        await _tapVisible(tester, find.byKey(const Key('home_play_cta')));
        await _tapVisible(
          tester,
          find.byKey(const Key('child_home_garden_cta')),
        );
        audio.clearLogs();

        // Pasang stiker 1, 2, 3 -> masing-masing memicu stickerPop.
        await _tapVisible(
          tester,
          find.byKey(const Key('garden_tray_sticker_kucing_sekolah')),
        );
        await _tapVisible(
          tester,
          find.byKey(const Key('garden_tray_sticker_buku_bima')),
        );
        await _tapVisible(
          tester,
          find.byKey(const Key('garden_tray_sticker_pelangi_sekolah')),
        );
        expect(audio.playedSfx, <SoundEffect>[
          SoundEffect.stickerPop,
          SoundEffect.stickerPop,
          SoundEffect.stickerPop,
        ]);

        // Ketuk stiker yang sudah terpasang -> memicu stickerPop.
        audio.clearLogs();
        await _tapVisible(
          tester,
          find.byKey(const Key('garden_placed_sticker_kucing_sekolah')),
        );
        expect(audio.playedSfx, <SoundEffect>[SoundEffect.stickerPop]);

        // Pasang stiker ke-4, ke-5, ke-6 -> stickerPop, lalu stiker ke-7 -> pelangi muncul & memicu rainbowMagic!
        audio.clearLogs();
        await _tapVisible(
          tester,
          find.byKey(const Key('garden_tray_sticker_ayunan_ceria')),
        );
        expect(audio.playedSfx, <SoundEffect>[SoundEffect.stickerPop]);
        audio.clearLogs();
        await _tapVisible(
          tester,
          find.byKey(const Key('garden_tray_sticker_bola_kebersamaan')),
        );
        expect(audio.playedSfx, <SoundEffect>[SoundEffect.stickerPop]);
        audio.clearLogs();
        await _tapVisible(
          tester,
          find.byKey(const Key('garden_tray_sticker_buku_ceria')),
        );
        expect(audio.playedSfx, <SoundEffect>[SoundEffect.stickerPop]);
        audio.clearLogs();
        await _tapVisible(
          tester,
          find.byKey(const Key('garden_tray_sticker_lampu_belajar')),
        );
        expect(audio.playedSfx, <SoundEffect>[SoundEffect.rainbowMagic]);

        // Tekan tombol mute HUD Taman -> hanya mematikan SFX tanpa mematikan narasi!
        await _tapVisible(
          tester,
          find.byKey(const Key('garden_sound_toggle_button')),
        );
        expect(audio.sfxEnabled, isFalse);
        expect(audio.narrationEnabled, isTrue);
        audio.clearLogs();
        await _tapVisible(
          tester,
          find.byKey(const Key('garden_placed_sticker_kucing_sekolah')),
        );
        expect(audio.playedSfx, isEmpty);
      },
    );

    testWidgets(
      'Pengaturan: 2 sakelar audio independen bertahan melewati Reset 2 Langkah & Privasi sebut audio offline',
      (tester) async {
        final audio = await _pumpAppWithFakeAudio(
          tester,
          initialValues: _seedProfileStorage(),
        );

        // Cek halaman Tentang & Privasi menyebut audio 100% lokal/offline.
        await _tapVisible(
          tester,
          find.byKey(const Key('home_companion_appbar_button')),
        );
        await _tapVisible(
          tester,
          find.byKey(const Key('companion_sheet_about')),
        );
        expect(
          find.textContaining('100% secara lokal (offline)'),
          findsOneWidget,
        );
        await tester.pageBack();
        await tester.pumpAndSettle();

        // Masuk ke Pengaturan Anak.
        await _tapVisible(tester, find.byKey(const Key('home_play_cta')));
        await _tapVisible(
          tester,
          find.byKey(const Key('child_home_settings_button')),
        );

        expect(find.text('Suara Narasi Cerita'), findsOneWidget);
        expect(find.text('Efek Suara Game'), findsOneWidget);

        // Matikan Narasi saja, biarkan SFX aktif.
        await _tapVisible(
          tester,
          find.byKey(const Key('settings_narration_switch')),
        );
        expect(audio.narrationEnabled, isFalse);
        expect(audio.sfxEnabled, isTrue);

        // Jalankan Reset 2 Langkah.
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

        // Pengaturan audio tetap dipertahankan setelah reset!
        expect(audio.narrationEnabled, isFalse);
        expect(audio.sfxEnabled, isTrue);
      },
    );

    for (final spec in const <(String, Size)>[
      ('360x640 portrait', Size(360, 640)),
      ('640x360 landscape', Size(640, 360)),
      ('1280x800 desktop', Size(1280, 800)),
    ]) {
      testWidgets(
        'Responsif 0 overflow & touch target >= 48dp pada ${spec.$1} @ 1.4x + reducedMotion',
        (tester) async {
          await _pumpAppWithFakeAudio(
            tester,
            initialValues: _seedProfileStorage(
              settings: const AppSettings(
                narrationEnabled: true,
                sfxEnabled: true,
                textScale: 1.4,
                reducedMotion: true,
              ),
              gardenState: GardenState.welcome(),
            ),
            viewport: spec.$2,
            textScale: 1.0,
          );

          // 1. Story Player: cek HUD suara & tombol Dengarkan >= 48x48dp, 0 overflow.
          await _tapVisible(tester, find.byKey(const Key('home_play_cta')));
          await _tapVisible(
            tester,
            find.byKey(const Key('child_home_primary_cta')),
          );

          final hudSoundSize = tester.getSize(
            find.byKey(const Key('story_player_sound_toggle_button')),
          );
          expect(hudSoundSize.width, greaterThanOrEqualTo(48));
          expect(hudSoundSize.height, greaterThanOrEqualTo(48));

          final listenBtnFinder = find.byKey(const Key('story_listen_button'));
          await tester.ensureVisible(listenBtnFinder);
          await tester.pumpAndSettle();
          final listenSize = tester.getSize(listenBtnFinder);
          expect(listenSize.width, greaterThanOrEqualTo(48));
          expect(listenSize.height, greaterThanOrEqualTo(48));

          // 2. StorySceneNode (_ComicSpeechBubble): cek tombol Dengarkan >= 48dp & 0 overflow.
          await _tapVisible(
            tester,
            find.byKey(const Key('story_intro_start_button')),
          );
          final bubbleListenFinder = find.byKey(
            const Key('story_listen_button'),
          );
          await tester.ensureVisible(bubbleListenFinder);
          await tester.pumpAndSettle();
          final bubbleListenSize = tester.getSize(bubbleListenFinder);
          expect(bubbleListenSize.width, greaterThanOrEqualTo(48));
          expect(bubbleListenSize.height, greaterThanOrEqualTo(48));

          // 3. Keluar ke Beranda Anak -> buka Taman Sahabatku.
          await _tapVisible(
            tester,
            find.byKey(const Key('story_player_exit_button')),
          );
          await _tapVisible(
            tester,
            find.byKey(const Key('exit_dialog_confirm_exit_button')),
          );
          await _tapVisible(
            tester,
            find.byKey(const Key('child_home_garden_cta')),
          );

          final gardenSoundSize = tester.getSize(
            find.byKey(const Key('garden_sound_toggle_button')),
          );
          expect(gardenSoundSize.width, greaterThanOrEqualTo(48));
          expect(gardenSoundSize.height, greaterThanOrEqualTo(48));

          // 4. Kembali ke Beranda Anak -> Pengaturan (2 switch audio + dialog reset scrollable).
          await tester.pageBack();
          await tester.pumpAndSettle();
          await _tapVisible(
            tester,
            find.byKey(const Key('child_home_settings_button')),
          );
          expect(
            find.byKey(const Key('settings_narration_switch')),
            findsOneWidget,
          );
          expect(find.byKey(const Key('settings_sfx_switch')), findsOneWidget);
          await _tapVisible(
            tester,
            find.byKey(const Key('settings_reset_progress_button')),
          );
          await _tapVisible(
            tester,
            find.byKey(const Key('reset_step1_cancel_button')),
          );
        },
      );
    }
  });
}
