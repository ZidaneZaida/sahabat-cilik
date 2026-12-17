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

EmotionStickerNode _layoutV2Node() {
  return EmotionStickerNode(
    nodeId: 'ep02_g13_es_layout',
    prompt: 'Menurutmu, perasaan apa saja yang mungkin muncul di hati temanmu?',
    targetCharacterId: 'lala',
    stickers: const <EmotionStickerOption>[
      EmotionStickerOption(
        id: 'sedih',
        label: 'Sedih',
        emojiKey: 'sad',
        isExpected: true,
        reactionText: 'Ia tampak sedih.',
      ),
      EmotionStickerOption(
        id: 'takut',
        label: 'Takut',
        emojiKey: 'confused',
        isExpected: true,
        reactionText: 'Ia tampak cemas.',
      ),
      EmotionStickerOption(
        id: 'senang',
        label: 'Senang',
        emojiKey: 'happy',
        isExpected: false,
        reactionText: 'Wajah diam belum tentu senang.',
      ),
    ],
    maxSelect: 2,
    notSure: const EmotionNotSureOption(
      id: 'belum_tahu',
      label: 'Aku belum tahu',
    ),
    responses: const EmotionResponsesConfig(
      pair: <String, String>{
        'sedih+takut': 'Perasaan bisa bercampur antara sedih dan takut saat menghadapi situasi baru.',
      },
      otherPair: 'Seseorang bisa merasakan dua emosi sekaligus.',
      notSure: 'Tidak apa-apa kalau belum yakin, mari kita amati bersama.',
    ),
    nextNodeId: 'ep02_g13_ch01',
    learningObjectives: const <String>['LO-01'],
  );
}

Future<void> _pumpLayoutBoard(
  WidgetTester tester, {
  required FakeAudioService audio,
  required double textScale,
  required bool reducedMotion,
}) async {
  tester.view.physicalSize = const Size(360, 640);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

  SharedPreferences.setMockInitialValues(<String, Object>{});
  final prefs = await SharedPreferences.getInstance();
  await SharedPreferencesStorageRepository.fromPrefs(prefs).saveSettings(
    AppSettings(
      narrationEnabled: true,
      sfxEnabled: true,
      reducedMotion: reducedMotion,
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
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: EmotionStickerBoard(
              node: _layoutV2Node(),
              actors: const <StageActor>[
                StageActor(
                  character: StoryCharacterId.lala,
                  expression: CharacterExpression.sedih,
                ),
              ],
              isTransitioning: false,
              reducedMotion: reducedMotion,
              onContinue: () {},
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('M2 Step 2 — Layout EmotionStickerBoard v2 di 360x640', () {
    for (final scale in const <double>[1.0, 1.5]) {
      testWidgets(
        'bebas overflow dan semua target sentuh >= 64 dp pada 360x640 skala teks ${scale}x (reducedMotion: true)',
        (tester) async {
          final audio = FakeAudioService();
          addTearDown(audio.dispose);

          await _pumpLayoutBoard(
            tester,
            audio: audio,
            textScale: scale,
            reducedMotion: true,
          );
          expect(tester.takeException(), isNull);

          final sedih = find.byKey(const Key('emotion_sticker_sedih'));
          final takut = find.byKey(const Key('emotion_sticker_takut'));
          final notSure = find.byKey(const Key('emotion_board_not_sure'));

          for (final target in <Finder>[sedih, takut, notSure]) {
            final size = tester.getSize(target);
            expect(size.height, greaterThanOrEqualTo(64.0));
            expect(size.width, greaterThanOrEqualTo(64.0));
          }

          await tester.ensureVisible(sedih);
          await tester.pumpAndSettle();
          await tester.tap(sedih);
          await tester.pumpAndSettle();

          await tester.ensureVisible(takut);
          await tester.pumpAndSettle();
          await tester.tap(takut);
          await tester.pumpAndSettle();

          final confirm = find.byKey(const Key('emotion_board_confirm'));
          expect(confirm, findsOneWidget);
          expect(tester.getSize(confirm).height, greaterThanOrEqualTo(64.0));
          expect(tester.getSize(confirm).width, greaterThanOrEqualTo(64.0));

          await tester.ensureVisible(confirm);
          await tester.pumpAndSettle();
          await tester.tap(confirm);
          await tester.pumpAndSettle();

          final nextBtn = find.byKey(const Key('emotion_sticker_next_button'));
          expect(nextBtn, findsOneWidget);
          expect(tester.getSize(nextBtn).height, greaterThanOrEqualTo(64.0));

          final respListen = find.byKey(
            const Key('emotion_board_response_listen_button'),
          );
          expect(respListen, findsOneWidget);
          expect(tester.getSize(respListen).height, greaterThanOrEqualTo(64.0));

          expect(tester.takeException(), isNull);
        },
      );
    }
  });
}
