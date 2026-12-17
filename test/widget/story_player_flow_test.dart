import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sahabat_cilik/app/app.dart';
import 'package:sahabat_cilik/app/providers/app_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _startOnboardedChild(WidgetTester tester) async {
  SharedPreferences.setMockInitialValues(<String, Object>{});
  final prefs = await SharedPreferences.getInstance();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        ambientAnimationsEnabledProvider.overrideWithValue(false),
      ],
      child: const SahabatCilikApp(),
    ),
  );
  await tester.pumpAndSettle();

  await _tapVisible(tester, find.byKey(const Key('landing_child_mode_button')));
  await _tapVisible(tester, find.byKey(const Key('class_balloon_1')));
  await _tapVisible(
    tester,
    find.byKey(const Key('onboarding_submit_button')),
  );
}

void main() {
  group(
    'Story Player v2 (Stiker Emosi, Putar Ulang Momen, Rakit Kalimat, Exit Guard, & Reward Idempotent)',
    () {
      testWidgets(
        'Alur lengkap Kelas 1–3: intro -> stiker emosi -> choice -> Putar Ulang Momen -> rakit kalimat -> reflection -> ending & reward idempotent saat replay',
        (tester) async {
          await _startOnboardedChild(tester);

          // Mulai Episode 01 (jalur grade_1_3).
          await _tapVisible(
            tester,
            find.byKey(const Key('child_home_primary_cta')),
          );
          expect(find.text('Mulai Cerita'), findsOneWidget);

          // Intro -> Scene 1 -> Emotion Sticker.
          await _tapVisible(
            tester,
            find.byKey(const Key('story_intro_start_button')),
          );
          await _tapVisible(
            tester,
            find.byKey(const Key('story_scene_next_button')),
          );

          // Coba stiker belum pas dulu ("Senang") -> reaksi no-shame, lalu ketuk "Sedih".
          await _tapVisible(
            tester,
            find.byKey(const Key('emotion_sticker_senang')),
          );
          expect(find.textContaining('Coba lihat Bima lagi'), findsOneWidget);
          expect(
            find.byKey(const Key('emotion_sticker_next_button')),
            findsNothing,
          );

          await _tapVisible(
            tester,
            find.byKey(const Key('emotion_sticker_sedih')),
          );
          expect(find.textContaining('Iya! Bima sedih'), findsOneWidget);
          await _tapVisible(
            tester,
            find.byKey(const Key('emotion_sticker_next_button')),
          );

          // Scene 2 -> Choice 1 -> pilih A ("Ikut ketawa") -> Putar Ulang Momen ↺!
          await _tapVisible(
            tester,
            find.byKey(const Key('story_scene_next_button')),
          );
          await _tapVisible(tester, find.byKey(const Key('choice_button_a')));
          await _tapVisible(
            tester,
            find.byKey(const Key('story_consequence_next_button')),
          );
          expect(
            find.byKey(const Key('story_rewind_button')),
            findsOneWidget,
          );
          await _tapVisible(
            tester,
            find.byKey(const Key('story_rewind_button')),
          );

          // Kembali ke Choice 1 -> pilihan A bertanda halus "Sudah dicoba sebelumnya".
          expect(find.text('Sudah dicoba sebelumnya'), findsOneWidget);
          // Pilih C ("Beri tahu Bu Sari") -> Consequence -> Feedback.
          await _tapVisible(tester, find.byKey(const Key('choice_button_c')));
          await _tapVisible(
            tester,
            find.byKey(const Key('story_consequence_next_button')),
          );
          expect(find.textContaining('Berani sekali!'), findsOneWidget);
          await _tapVisible(
            tester,
            find.byKey(const Key('story_feedback_next_button')),
          );

          // Rakit Kalimat Berani (uji urutan terbalik dulu -> hint ramah -> hapus -> susun benar).
          await _tapVisible(
            tester,
            find.byKey(const Key('sentence_block_blk_2')),
          );
          await _tapVisible(
            tester,
            find.byKey(const Key('sentence_block_blk_1')),
          );
          expect(find.textContaining('mulai dari sapaan'), findsOneWidget);
          await _tapVisible(
            tester,
            find.byKey(const Key('sentence_placed_blk_2')),
          );
          await _tapVisible(
            tester,
            find.byKey(const Key('sentence_placed_blk_1')),
          );

          // Susun urutan tepat (1 lalu 2) -> kalimat utuh tampil & Bu Sari membalas!
          await _tapVisible(
            tester,
            find.byKey(const Key('sentence_block_blk_1')),
          );
          await _tapVisible(
            tester,
            find.byKey(const Key('sentence_block_blk_2')),
          );
          expect(
            find.textContaining('Kalimat Beranimu:'),
            findsOneWidget,
          );
          expect(
            find.textContaining('Terima kasih sudah berani cerita'),
            findsOneWidget,
          );
          expect(find.text('Hati Pelangi'), findsOneWidget);
          await _tapVisible(
            tester,
            find.byKey(const Key('sentence_builder_next_button')),
          );

          // Reflection wajib: tombol lanjut belum aktif sampai memilih opsi.
          final continueBtn = tester.widget<FilledButton>(
            find.byKey(const Key('reflection_continue_button')),
          );
          expect(continueBtn.onPressed, isNull);

          await _tapVisible(
            tester,
            find.byKey(const Key('reflection_option_guru')),
          );
          await _tapVisible(
            tester,
            find.byKey(const Key('reflection_continue_button')),
          );

          // Ending & Lencana Baru pertama kali.
          expect(
            find.text('Lencana Baru: Lencana Sahabat Peduli'),
            findsOneWidget,
          );
          expect(find.textContaining('Bu Sari, tolong'), findsOneWidget);

          // Replay episode -> pastikan reward idempotent (tidak digandakan).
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

          // Kembali ke Beranda Anak & cek jumlah lencana tetap 1.
          await _tapVisible(
            tester,
            find.byKey(const Key('ending_back_to_home_button')),
          );
          expect(find.text('Progres & Lencana (1)'), findsOneWidget);
        },
      );

      testWidgets(
        'Story Player menampilkan tombol Bantuan & exit guard konfirmasi keluar dengan checkpoint tersimpan',
        (tester) async {
          await _startOnboardedChild(tester);

          await _tapVisible(
            tester,
            find.byKey(const Key('child_home_primary_cta')),
          );
          await _tapVisible(
            tester,
            find.byKey(const Key('story_intro_start_button')),
          );

          // Buka "Aku Butuh Bantuan" langsung dari Floating HUD Story Player.
          await _tapVisible(
            tester,
            find.byKey(const Key('story_player_help_button')),
          );
          expect(
            find.text('Kamu tidak harus menghadapi ini sendirian.'),
            findsOneWidget,
          );
          expect(find.byType(TextField), findsNothing);

          // Kembali ke Story Player.
          await tester.pageBack();
          await tester.pumpAndSettle();

          // Tekan tombol keluar -> dialog konfirmasi muncul -> pilih "Lanjut Bermain".
          await _tapVisible(
            tester,
            find.byKey(const Key('story_player_exit_button')),
          );
          expect(find.text('Keluar dari cerita?'), findsOneWidget);
          await _tapVisible(
            tester,
            find.byKey(const Key('exit_dialog_continue_button')),
          );
          expect(
            find.byKey(const Key('story_scene_next_button')),
            findsOneWidget,
          );

          // Tekan tombol keluar lagi -> pilih "Kembali ke Beranda" -> tombol Lanjutkan tampil.
          await _tapVisible(
            tester,
            find.byKey(const Key('story_player_exit_button')),
          );
          await _tapVisible(
            tester,
            find.byKey(const Key('exit_dialog_confirm_exit_button')),
          );
          expect(find.text('Lanjutkan Episode 01'), findsOneWidget);
        },
      );
    },
  );
}
