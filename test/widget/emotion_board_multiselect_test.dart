import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sahabat_cilik/app/providers/app_providers.dart';
import 'package:sahabat_cilik/app/theme/app_theme.dart';
import 'package:sahabat_cilik/core/widgets/child_illustrations.dart';
import 'package:sahabat_cilik/data/local_storage/local_storage_models.dart';
import 'package:sahabat_cilik/data/repositories/local_storage_repository.dart';
import 'package:sahabat_cilik/features/child/story_player/widgets/mechanics/emotion_sticker_board.dart';
import 'package:sahabat_cilik/game_engine/models/story_node.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/fake_audio_service.dart';

EmotionStickerNode _v1Node() {
  return EmotionStickerNode(
    nodeId: 'ep01_g13_es01',
    prompt: 'Menurutmu, apa yang dirasakan Bima sekarang?',
    targetCharacterId: 'bima',
    stickers: const <EmotionStickerOption>[
      EmotionStickerOption(
        id: 'senang',
        label: 'Senang',
        emojiKey: 'happy',
        isExpected: false,
        reactionText: 'Coba lihat wajah Bima lagi, ya.',
      ),
      EmotionStickerOption(
        id: 'sedih',
        label: 'Sedih',
        emojiKey: 'sad',
        isExpected: true,
        reactionText: 'Iya! Bima sedih karena diejek.',
      ),
    ],
    nextNodeId: 'ep01_g13_sc02',
    learningObjectives: const <String>['LO-02'],
  );
}

EmotionStickerNode _v2MultiSelectNode() {
  return EmotionStickerNode(
    nodeId: 'ep02_g13_es01',
    prompt: 'Menurutmu, perasaan apa saja yang mungkin muncul di hati Lala?',
    shortText: 'Apa perasaan Lala sekarang?',
    targetCharacterId: 'lala',
    stickers: const <EmotionStickerOption>[
      EmotionStickerOption(
        id: 'sedih',
        label: 'Sedih',
        emojiKey: 'sad',
        isExpected: true,
        reactionText: 'Reaksi bawaan sedih.',
      ),
      EmotionStickerOption(
        id: 'takut',
        label: 'Takut',
        emojiKey: 'confused',
        isExpected: true,
        reactionText: 'Reaksi bawaan takut.',
      ),
      EmotionStickerOption(
        id: 'bingung',
        label: 'Bingung',
        emojiKey: 'confused',
        isExpected: false,
        reactionText: 'Bisa jadi Lala masih bingung melihat situasi itu.',
      ),
    ],
    maxSelect: 2,
    notSure: const EmotionNotSureOption(
      id: 'belum_tahu',
      label: 'Aku belum tahu',
      shortLabel: 'Belum tahu',
    ),
    responses: const EmotionResponsesConfig(
      single: <String, String>{
        'sedih': 'Lala mungkin merasa sedih saat duduk sendiri.',
        'takut': 'Lala mungkin merasa cemas di lingkungan baru.',
      },
      pair: <String, String>{
        'sedih+takut': 'Perasaan bisa bercampur antara sedih dan takut.',
      },
      otherPair: 'Seseorang memang bisa merasakan dua perasaan sekaligus.',
      notSure: 'Tidak apa-apa kalau belum yakin, mari kita amati bersama.',
    ),
    nextNodeId: 'ep02_g13_ch01',
    learningObjectives: const <String>['LO-01'],
  );
}

Future<SharedPreferences> _pumpBoard(
  WidgetTester tester, {
  required FakeAudioService audio,
  required EmotionStickerNode node,
  bool preferShortText = false,
  VoidCallback? onSolved,
  VoidCallback? onWrongSticker,
  VoidCallback? onContinue,
}) async {
  SharedPreferences.setMockInitialValues(<String, Object>{});
  final prefs = await SharedPreferences.getInstance();
  await SharedPreferencesStorageRepository.fromPrefs(prefs).saveSettings(
    const AppSettings(
      narrationEnabled: true,
      sfxEnabled: true,
      reducedMotion: true,
    ),
  );

  await tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        audioServiceProvider.overrideWithValue(audio),
        ambientAnimationsEnabledProvider.overrideWithValue(false),
      ],
      child: MaterialApp(
        theme: AppTheme.buildTheme(),
        home: Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: EmotionStickerBoard(
              node: node,
              actors: const <StageActor>[
                StageActor(
                  character: StoryCharacterId.lala,
                  expression: CharacterExpression.sedih,
                ),
              ],
              isTransitioning: false,
              reducedMotion: true,
              preferShortText: preferShortText,
              onSolved: onSolved,
              onWrongSticker: onWrongSticker,
              onContinue: onContinue ?? () {},
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return prefs;
}

Future<void> _tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  group('M2 Step 2 — EmotionStickerBoard v1 backward compat & v2 multi-select', () {
    testWidgets(
      'mode v1 (maxSelect == 1 tanpa notSure/responses) identik Ep01',
      (tester) async {
        final audio = FakeAudioService();
        addTearDown(audio.dispose);
        var solvedCount = 0;
        var wrongCount = 0;

        await _pumpBoard(
          tester,
          audio: audio,
          node: _v1Node(),
          onSolved: () => solvedCount++,
          onWrongSticker: () => wrongCount++,
        );

        expect(find.byKey(const Key('emotion_board_confirm')), findsNothing);
        expect(find.byKey(const Key('emotion_board_not_sure')), findsNothing);

        await _tapVisible(
          tester,
          find.byKey(const Key('emotion_sticker_senang')),
        );
        expect(wrongCount, 1);
        expect(solvedCount, 0);
        expect(find.text('Coba lihat wajah Bima lagi, ya.'), findsOneWidget);
        expect(
          find.byKey(const Key('emotion_sticker_next_button')),
          findsNothing,
        );

        await _tapVisible(
          tester,
          find.byKey(const Key('emotion_sticker_sedih')),
        );
        expect(solvedCount, 1);
        expect(find.text('Iya! Bima sedih karena diejek.'), findsOneWidget);
        expect(
          find.byKey(const Key('emotion_sticker_next_button')),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'maxSelect == 2: toggle, ganti pilihan terlama diam-diam, tombol Lanjut (>= 64dp), dan Semantics terpilih/belum dipilih',
      (tester) async {
        final semantics = tester.ensureSemantics();
        try {
          final audio = FakeAudioService();
          addTearDown(audio.dispose);

          await _pumpBoard(tester, audio: audio, node: _v2MultiSelectNode());

          // Awalnya belum ada pilihan -> tombol konfirmasi belum tampil.
          expect(find.byKey(const Key('emotion_board_confirm')), findsNothing);
          expect(
            find.byKey(const Key('emotion_sticker_next_button')),
            findsNothing,
          );

          // Ketuk 'sedih' -> terpilih (ikon centang + Semantics terpilih) & tombol Lanjut muncul.
          final sedihFinder = find.byKey(const Key('emotion_sticker_sedih'));
          final takutFinder = find.byKey(const Key('emotion_sticker_takut'));
          final bingungFinder = find.byKey(
            const Key('emotion_sticker_bingung'),
          );

          await _tapVisible(tester, sedihFinder);
          expect(
            find.byKey(const Key('emotion_board_confirm')),
            findsOneWidget,
          );
          expect(
            tester
                .getSize(find.byKey(const Key('emotion_board_confirm')))
                .height,
            greaterThanOrEqualTo(64.0),
          );
          expect(tester.getSemantics(sedihFinder).label, contains('terpilih'));
          expect(
            tester.getSemantics(takutFinder).label,
            contains('belum dipilih'),
          );

          // Ketuk 'sedih' lagi -> toggle off -> tombol konfirmasi hilang lagi.
          await _tapVisible(tester, sedihFinder);
          expect(find.byKey(const Key('emotion_board_confirm')), findsNothing);
          expect(
            tester.getSemantics(sedihFinder).label,
            contains('belum dipilih'),
          );

          // Pilih 'sedih' (terlama), lalu 'takut', lalu 'bingung' -> mengganti 'sedih' diam-diam!
          await _tapVisible(tester, sedihFinder);
          await _tapVisible(tester, takutFinder);
          await _tapVisible(tester, bingungFinder);

          expect(
            tester.getSemantics(sedihFinder).label,
            contains('belum dipilih'),
          );
          expect(tester.getSemantics(takutFinder).label, contains('terpilih'));
          expect(
            tester.getSemantics(bingungFinder).label,
            contains('terpilih'),
          );
        } finally {
          semantics.dispose();
        }
      },
    );

    testWidgets(
      'notSure eksklusif dengan pilihan emosi, memakai shortLabel di tier1, dan menampilkan respons notSure + TTS',
      (tester) async {
        final semantics = tester.ensureSemantics();
        try {
          final audio = FakeAudioService();
          addTearDown(audio.dispose);
          var solvedCount = 0;
          var wrongCount = 0;

          await _pumpBoard(
            tester,
            audio: audio,
            node: _v2MultiSelectNode(),
            preferShortText: true,
            onSolved: () => solvedCount++,
            onWrongSticker: () => wrongCount++,
          );

          expect(find.text('Apa perasaan Lala sekarang?'), findsOneWidget);
          expect(find.text('Belum tahu'), findsOneWidget);

          final sedihFinder = find.byKey(const Key('emotion_sticker_sedih'));
          final notSureFinder = find.byKey(const Key('emotion_board_not_sure'));
          final confirmFinder = find.byKey(const Key('emotion_board_confirm'));

          // Pilih emosi dulu lalu ketuk notSure -> emosi terhapus, notSure aktif.
          await _tapVisible(tester, sedihFinder);
          await _tapVisible(tester, notSureFinder);
          expect(
            tester.getSemantics(sedihFinder).label,
            contains('belum dipilih'),
          );
          expect(
            tester.getSemantics(notSureFinder).label,
            contains('terpilih'),
          );

          // Ketuk emosi lagi -> notSure otomatis bersih.
          await _tapVisible(tester, sedihFinder);
          expect(
            tester.getSemantics(notSureFinder).label,
            contains('belum dipilih'),
          );
          expect(tester.getSemantics(sedihFinder).label, contains('terpilih'));

          // Pilih notSure lalu konfirmasi -> tampilkan responses.notSure & selesaikan tanpa wrong state.
          await _tapVisible(tester, notSureFinder);
          await _tapVisible(tester, confirmFinder);

          const expectedNotSureResp =
              'Tidak apa-apa kalau belum yakin, mari kita amati bersama.';
          expect(find.text(expectedNotSureResp), findsOneWidget);
          expect(solvedCount, 1);
          expect(wrongCount, 0);
          expect(
            find.byKey(const Key('emotion_sticker_next_button')),
            findsOneWidget,
          );

          // Ketuk tombol dengarkan pada respons -> TTS membacakan teks respons persis.
          final respListenFinder = find.byKey(
            const Key('emotion_board_response_listen_button'),
          );
          await _tapVisible(tester, respListenFinder);
          expect(audio.spokenTexts, contains(expectedNotSureResp));
        } finally {
          semantics.dispose();
        }
      },
    );

    testWidgets(
      'respons single, pair (urutan B lalu A == A lalu B), otherPair, fallback reactionText, pilih ulang setelah respons, & 0 persistensi',
      (tester) async {
        final audio = FakeAudioService();
        addTearDown(audio.dispose);
        var solvedCount = 0;
        var wrongCount = 0;
        var continued = false;

        final prefs = await _pumpBoard(
          tester,
          audio: audio,
          node: _v2MultiSelectNode(),
          onSolved: () => solvedCount++,
          onWrongSticker: () => wrongCount++,
          onContinue: () => continued = true,
        );

        final sedihFinder = find.byKey(const Key('emotion_sticker_sedih'));
        final takutFinder = find.byKey(const Key('emotion_sticker_takut'));
        final bingungFinder = find.byKey(const Key('emotion_sticker_bingung'));
        final confirmFinder = find.byKey(const Key('emotion_board_confirm'));

        // 1. Single response dari responses.single['sedih'].
        await _tapVisible(tester, sedihFinder);
        await _tapVisible(tester, confirmFinder);
        expect(
          find.text('Lala mungkin merasa sedih saat duduk sendiri.'),
          findsOneWidget,
        );
        expect(solvedCount, 1);
        expect(wrongCount, 0);

        // 2. Pilih ulang setelah respons: pilih 'takut' lalu 'sedih' (B lalu A -> kunci 'sedih+takut').
        await _tapVisible(tester, sedihFinder); // unselect sedih
        await _tapVisible(tester, takutFinder); // select B
        await _tapVisible(tester, sedihFinder); // select A
        await _tapVisible(tester, confirmFinder);
        const pairResp = 'Perasaan bisa bercampur antara sedih dan takut.';
        expect(find.text(pairResp), findsOneWidget);

        // Cek TTS respons pair.
        await _tapVisible(
          tester,
          find.byKey(const Key('emotion_board_response_listen_button')),
        );
        expect(audio.spokenTexts.last, pairResp);

        // 3. Pair tidak terdaftar ('bingung+sedih') -> fallback responses.otherPair.
        await _tapVisible(
          tester,
          takutFinder,
        ); // unselect takut -> tinggal sedih
        await _tapVisible(
          tester,
          bingungFinder,
        ); // pilih bingung -> sedih + bingung
        await _tapVisible(tester, confirmFinder);
        expect(
          find.text('Seseorang memang bisa merasakan dua perasaan sekaligus.'),
          findsOneWidget,
        );

        // 4. Single tanpa entri di responses.single ('bingung') -> fallback reactionText.
        await _tapVisible(
          tester,
          sedihFinder,
        ); // unselect sedih -> tinggal bingung
        await _tapVisible(tester, confirmFinder);
        expect(
          find.text('Bisa jadi Lala masih bingung melihat situasi itu.'),
          findsOneWidget,
        );

        // onSolved tidak dipanggil berkali-kali atau memicu onWrongSticker.
        expect(solvedCount, 1);
        expect(wrongCount, 0);

        // Tombol lanjut cerita aktif & memanggil onContinue.
        await _tapVisible(
          tester,
          find.byKey(const Key('emotion_sticker_next_button')),
        );
        expect(continued, isTrue);

        // Pastikan 0 penyimpanan pilihan emosi di SharedPreferences.
        for (final key in prefs.getKeys()) {
          final val = '${prefs.get(key)}'.toLowerCase();
          expect(val, isNot(contains('sedih')));
          expect(val, isNot(contains('takut')));
          expect(val, isNot(contains('belum_tahu')));
        }
      },
    );
  });
}
