import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sahabat_cilik/app/providers/app_providers.dart';
import 'package:sahabat_cilik/app/theme/app_theme.dart';
import 'package:sahabat_cilik/data/local_storage/local_storage_models.dart';
import 'package:sahabat_cilik/data/repositories/content_repository.dart';
import 'package:sahabat_cilik/data/repositories/local_storage_repository.dart';
import 'package:sahabat_cilik/features/child/story_player/story_player_page.dart';
import 'package:sahabat_cilik/game_engine/models/episode_definition.dart';
import 'package:sahabat_cilik/game_engine/models/grade_track.dart';
import 'package:sahabat_cilik/game_engine/parser/episode_json_parser.dart';
import 'package:sahabat_cilik/game_engine/validator/story_graph_validator.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/fake_audio_service.dart';

const String _inlineV2EpisodeJson = r'''
{
  "schemaVersion": 2,
  "episodeId": "ep02",
  "gradeTrack": "grade_1_3",
  "title": "Kantin Ramah",
  "summary": "Belajar mengenali emosi campuran dan menolong teman.",
  "contentVersion": 1,
  "approvalStatus": "approved",
  "startNodeId": "ep02_g13_intro",
  "learningObjectives": ["LO-01", "LO-08"],
  "nodes": [
    {
      "nodeId": "ep02_g13_intro",
      "type": "intro",
      "title": "Kantin Ramah",
      "objectiveSummary": "Kenali perasaan teman dan tawarkan bantuan aman.",
      "text": "Hari ini ada teman baru duduk sendiri di kantin.",
      "setFlags": ["entered_intro"],
      "nextNodeId": "ep02_g13_sc01"
    },
    {
      "nodeId": "ep02_g13_sc01",
      "type": "story",
      "speaker": "Narator",
      "text": "Teks dasar adegan kantin.",
      "variants": [
        {
          "showIf": { "flag": "entered_intro", "value": true },
          "text": "Varian adegan aktif karena flag intro terset."
        }
      ],
      "nextNodeId": "ep02_g13_es01"
    },
    {
      "nodeId": "ep02_g13_es01",
      "type": "emotion_sticker",
      "prompt": "Apa yang dirasakan teman baru itu?",
      "targetCharacterId": "lala",
      "stickers": [
        {
          "id": "sedih",
          "label": "Sedih",
          "emojiKey": "sad",
          "isExpected": true,
          "reactionText": "Ia tampak sedih."
        },
        {
          "id": "takut",
          "label": "Takut",
          "emojiKey": "confused",
          "isExpected": true,
          "reactionText": "Ia tampak cemas."
        }
      ],
      "maxSelect": 2,
      "notSure": {
        "id": "belum_tahu",
        "label": "Aku belum tahu"
      },
      "responses": {
        "pair": {
          "sedih+takut": "Perasaan bisa bercampur antara sedih dan takut."
        },
        "otherPair": "Perasaan seseorang bisa lebih dari satu.",
        "notSure": "Tidak apa-apa kalau belum yakin."
      },
      "learningObjectives": ["LO-01"],
      "nextNodeId": "ep02_g13_ch01"
    },
    {
      "nodeId": "ep02_g13_ch01",
      "type": "choice",
      "prompt": "Apa langkah aman yang ingin kamu pilih?",
      "choices": [
        {
          "choiceId": "a",
          "label": "Ajak duduk bersama",
          "consequenceNodeId": "ep02_g13_con01_a",
          "setFlags": ["picked_invite"]
        },
        {
          "choiceId": "b",
          "label": "Sapa Bu Sari",
          "consequenceNodeId": "ep02_g13_con01_b"
        }
      ]
    },
    {
      "nodeId": "ep02_g13_con01_a",
      "type": "consequence",
      "speaker": "Lala",
      "text": "Teks dasar konsekuensi A tanpa flag.",
      "variants": [
        {
          "showIf": { "flag": "picked_invite", "value": true },
          "text": "Varian konsekuensi A aktif karena kamu memilih mengajak duduk."
        }
      ],
      "feedbackNodeId": "ep02_g13_fb01_a"
    },
    {
      "nodeId": "ep02_g13_fb01_a",
      "type": "feedback",
      "title": "Langkah Hangat",
      "message": "Pesan belajar dasar A.",
      "variants": [
        {
          "showIf": { "flag": "picked_invite", "value": true },
          "text": "Varian feedback aktif setelah mengajak teman."
        }
      ],
      "safeAction": "Sapa teman yang sendirian dengan ramah.",
      "learningObjectives": ["LO-01"],
      "nextNodeId": "ep02_g13_ref01"
    },
    {
      "nodeId": "ep02_g13_con01_b",
      "type": "consequence",
      "speaker": "Bu Sari",
      "text": "Teks dasar konsekuensi B.",
      "variants": [
        {
          "showIf": { "flag": "picked_invite", "value": true },
          "text": "Varian ini tidak boleh muncul saat flag sudah direset."
        }
      ],
      "feedbackNodeId": "ep02_g13_fb01_b"
    },
    {
      "nodeId": "ep02_g13_fb01_b",
      "type": "feedback",
      "title": "Berani Minta Bantuan",
      "message": "Meminta bantuan guru adalah langkah aman.",
      "safeAction": "Cerita pada guru bila melihat teman kesulitan.",
      "learningObjectives": ["LO-08"],
      "nextNodeId": "ep02_g13_ref01"
    },
    {
      "nodeId": "ep02_g13_ref01",
      "type": "reflection",
      "prompt": "Siapa yang siap membantumu di sekolah?",
      "required": true,
      "options": [
        { "optionId": "guru", "label": "Bu Sari atau guru" }
      ],
      "acknowledgementMessage": "Guru selalu siap membantu.",
      "learningObjectives": ["LO-08"],
      "nextNodeId": "ep02_g13_end"
    },
    {
      "nodeId": "ep02_g13_end",
      "type": "ending",
      "title": "Sahabat Ramah",
      "summaryPoints": ["Kita saling menjaga di sekolah."],
      "helpExampleSentence": "Bu Sari, ada teman baru yang butuh ditemani.",
      "rewardId": "badge_ep02_sahabat_ramah",
      "rewardTitle": "Lencana Sahabat Ramah",
      "learningObjectives": ["LO-01", "LO-08"]
    }
  ]
}
''';

final class _InlineJsonContentRepository implements ContentRepository {
  _InlineJsonContentRepository(this.episode);

  final EpisodeDefinition episode;

  @override
  Future<ContentLoadResult> loadEpisode({
    required String episodeId,
    required GradeTrack gradeTrack,
  }) async {
    return ContentLoadSuccess(episode: episode, totalPaths: 2);
  }
}

Future<void> _tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  group('M2 Step 3 — Session flags wiring end-to-end & persistensi byte-identical', () {
    testWidgets(
      'flag diset pada node entry & choice, berubah varian, direset saat replay, dan 0 kebocoran persistensi',
      (tester) async {
        const parser = EpisodeJsonParser();
        const validator = StoryGraphValidator();
        final episode = parser.parseJsonString(_inlineV2EpisodeJson);
        final validation = validator.validate(episode, requireApproved: true);
        expect(
          validation.isValid,
          isTrue,
          reason: validation.errors.toString(),
        );

        SharedPreferences.setMockInitialValues(<String, Object>{});
        final prefs = await SharedPreferences.getInstance();
        final storage = SharedPreferencesStorageRepository.fromPrefs(prefs);
        await storage.saveProfile(
          LocalProfile(
            profileId: 'child_m2_01',
            avatarId: 'avatar_01',
            gradeTrack: GradeTrack.grade13,
            grade: '3',
            createdAt: DateTime.utc(2026, 5, 1),
          ),
        );
        await storage.saveSettings(
          const AppSettings(
            narrationEnabled: true,
            sfxEnabled: true,
            reducedMotion: true,
          ),
        );

        final audio = FakeAudioService();
        addTearDown(audio.dispose);

        await tester.pumpWidget(
          ProviderScope(
            key: UniqueKey(),
            overrides: [
              sharedPreferencesProvider.overrideWithValue(prefs),
              audioServiceProvider.overrideWithValue(audio),
              contentRepositoryProvider.overrideWithValue(
                _InlineJsonContentRepository(episode),
              ),
              ambientAnimationsEnabledProvider.overrideWithValue(false),
            ],
            child: MaterialApp(
              theme: AppTheme.buildTheme(),
              home: const StoryPlayerPage(
                episodeId: 'ep02',
                forceRestart: true,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // 1. Intro (setFlags: ['entered_intro']) -> Scene 1 menampilkan varian!
        await _tapVisible(
          tester,
          find.byKey(const Key('story_intro_start_button')),
        );
        expect(
          find.text('Varian adegan aktif karena flag intro terset.'),
          findsOneWidget,
        );

        // 2. Maju ke EmotionStickerBoard v2 -> pilih 2 emosi, konfirmasi, lanjut.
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
          find.byKey(const Key('emotion_sticker_takut')),
        );
        await _tapVisible(
          tester,
          find.byKey(const Key('emotion_board_confirm')),
        );
        expect(
          find.text('Perasaan bisa bercampur antara sedih dan takut.'),
          findsOneWidget,
        );
        await _tapVisible(
          tester,
          find.byKey(const Key('emotion_sticker_next_button')),
        );

        // 3. Choice -> pilih A (setFlags: ['picked_invite']) -> Consequence & Feedback menampilkan varian!
        await _tapVisible(tester, find.byKey(const Key('choice_button_a')));
        expect(
          find.text(
            'Varian konsekuensi A aktif karena kamu memilih mengajak duduk.',
          ),
          findsAtLeastNWidgets(1),
        );
        await _tapVisible(
          tester,
          find.byKey(const Key('story_consequence_next_button')),
        );
        expect(
          find.text('Varian feedback aktif setelah mengajak teman.'),
          findsOneWidget,
        );

        // 4. Lanjut ke Reflection -> Ending -> Replay (harus reset sessionFlags!).
        await _tapVisible(
          tester,
          find.byKey(const Key('story_feedback_next_button')),
        );
        await _tapVisible(
          tester,
          find.byKey(const Key('reflection_option_guru')),
        );
        await _tapVisible(
          tester,
          find.byKey(const Key('reflection_continue_button')),
        );
        await _tapVisible(
          tester,
          find.byKey(const Key('ending_replay_button')),
        );

        // 5. Setelah replay: lewati intro -> scene -> emotion -> pilih B (tanpa picked_invite).
        //    Consequence B WAJIB menampilkan teks dasar, BUKAN varian picked_invite!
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
          find.byKey(const Key('emotion_board_not_sure')),
        );
        await _tapVisible(
          tester,
          find.byKey(const Key('emotion_board_confirm')),
        );
        await _tapVisible(
          tester,
          find.byKey(const Key('emotion_sticker_next_button')),
        );
        await _tapVisible(tester, find.byKey(const Key('choice_button_b')));

        expect(find.text('Teks dasar konsekuensi B.'), findsAtLeastNWidgets(1));
        expect(
          find.text('Varian ini tidak boleh muncul saat flag sudah direset.'),
          findsNothing,
        );

        // 6. Pastikan SharedPreferences tidak menyimpan flag sesi maupun pilihan emosi.
        for (final key in prefs.getKeys()) {
          expect(key, startsWith('sc_v1_'));
          final raw = '${prefs.get(key)}'.toLowerCase();
          expect(raw, isNot(contains('picked_invite')));
          expect(raw, isNot(contains('entered_intro')));
          expect(raw, isNot(contains('sedih')));
          expect(raw, isNot(contains('takut')));
          expect(raw, isNot(contains('belum_tahu')));
          expect(raw, isNot(contains('flag')));
        }
      },
    );

    testWidgets(
      'resume dari checkpoint memulai dengan sessionFlags kosong sehingga varian turun ke teks dasar',
      (tester) async {
        const parser = EpisodeJsonParser();
        final episode = parser.parseJsonString(_inlineV2EpisodeJson);

        SharedPreferences.setMockInitialValues(<String, Object>{});
        final prefs = await SharedPreferences.getInstance();
        final storage = SharedPreferencesStorageRepository.fromPrefs(prefs);
        final ts = DateTime.utc(2026, 5, 1, 12, 0, 0);

        await storage.saveProfile(
          LocalProfile(
            profileId: 'child_resume_01',
            avatarId: 'avatar_01',
            gradeTrack: GradeTrack.grade13,
            grade: '3',
            createdAt: ts,
          ),
        );
        await storage.saveSettings(
          const AppSettings(
            narrationEnabled: true,
            sfxEnabled: true,
            reducedMotion: true,
          ),
        );
        // Simpan checkpoint langsung di node consequence A.
        await storage.saveCheckpoint(
          StorySession(
            profileId: 'child_resume_01',
            episodeId: 'ep02',
            gradeTrack: GradeTrack.grade13,
            currentNodeId: 'ep02_g13_con01_a',
            contentVersion: 1,
            updatedAt: ts,
          ),
        );

        final audio = FakeAudioService();
        addTearDown(audio.dispose);

        await tester.pumpWidget(
          ProviderScope(
            key: UniqueKey(),
            overrides: [
              sharedPreferencesProvider.overrideWithValue(prefs),
              audioServiceProvider.overrideWithValue(audio),
              contentRepositoryProvider.overrideWithValue(
                _InlineJsonContentRepository(episode),
              ),
              ambientAnimationsEnabledProvider.overrideWithValue(false),
            ],
            child: MaterialApp(
              theme: AppTheme.buildTheme(),
              home: const StoryPlayerPage(
                episodeId: 'ep02',
                forceRestart: false,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Karena resume dari checkpoint memiliki sessionFlags kosong,
        // ConsequenceNode turun aman ke teks dasar.
        expect(
          find.text('Teks dasar konsekuensi A tanpa flag.'),
          findsAtLeastNWidgets(1),
        );
        expect(
          find.text(
            'Varian konsekuensi A aktif karena kamu memilih mengajak duduk.',
          ),
          findsNothing,
        );
      },
    );

    test('snapshot toJson() StorySession, EpisodeProgress, RewardLedgerEntry, GardenState, & AppSettings tetap byte-identical tanpa flag/emosi', () {
      final ts = DateTime.utc(2026, 5, 1, 10, 30, 0);

      expect(
        jsonEncode(
          StorySession(
            profileId: 'child_abc123',
            episodeId: 'ep01',
            gradeTrack: GradeTrack.grade13,
            currentNodeId: 'ep01_g13_ch01',
            contentVersion: 2,
            updatedAt: ts,
          ).toJson(),
        ),
        '{"profileId":"child_abc123","episodeId":"ep01","gradeTrack":"grade_1_3","currentNodeId":"ep01_g13_ch01","contentVersion":2,"updatedAt":"2026-05-01T10:30:00.000Z"}',
      );

      expect(
        jsonEncode(
          EpisodeProgress(
            profileId: 'child_abc123',
            episodeId: 'ep01',
            gradeTrack: GradeTrack.grade13,
            status: EpisodeStatus.completed,
            completedAt: ts,
          ).toJson(),
        ),
        '{"profileId":"child_abc123","episodeId":"ep01","gradeTrack":"grade_1_3","status":"completed","completedAt":"2026-05-01T10:30:00.000Z"}',
      );

      expect(
        jsonEncode(
          RewardLedgerEntry(
            profileId: 'child_abc123',
            gradeTrack: GradeTrack.grade13,
            sourceEpisodeId: 'ep01',
            contentVersion: 2,
            rewardId: 'badge_ep01_sahabat_peduli',
            awardedAt: ts,
          ).toJson(),
        ),
        '{"profileId":"child_abc123","gradeTrack":"grade_1_3","sourceEpisodeId":"ep01","contentVersion":2,"rewardId":"badge_ep01_sahabat_peduli","awardedAt":"2026-05-01T10:30:00.000Z"}',
      );

      expect(
        jsonEncode(
          GardenState(
            unlockedStickerIds: const <String>{
              GardenStickerCatalog.kucingSekolahId,
            },
            placedStickers: <PlacedSticker>[
              PlacedSticker(
                stickerId: GardenStickerCatalog.kucingSekolahId,
                x: 0.25,
                y: 0.75,
              ),
            ],
          ).toJson(),
        ),
        '{"unlockedStickerIds":["sticker_kucing_sekolah"],"placedStickers":[{"stickerId":"sticker_kucing_sekolah","x":0.25,"y":0.75}]}',
      );

      expect(
        jsonEncode(
          const AppSettings(
            narrationEnabled: true,
            sfxEnabled: false,
            textScale: 1.2,
            reducedMotion: true,
          ).toJson(),
        ),
        '{"audioEnabled":true,"narrationEnabled":true,"sfxEnabled":false,"textScale":1.2,"reducedMotion":true}',
      );
    });
  });
}
