import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:sahabat_cilik/game_engine/models/grade_track.dart';
import 'package:sahabat_cilik/game_engine/models/story_node.dart';
import 'package:sahabat_cilik/game_engine/parser/episode_json_parser.dart';

Map<String, dynamic> _buildValidV2Map({bool includeOptionalV2Fields = true}) {
  return <String, dynamic>{
    'schemaVersion': 2,
    'episodeId': 'ep02',
    'gradeTrack': 'grade_1_3',
    'title': 'Teman Baru di Kantin',
    'summary': 'Belajar mengenali perasaan campuran dan menolong teman.',
    'contentVersion': 1,
    'approvalStatus': 'review',
    'startNodeId': 'ep02_g13_intro',
    'learningObjectives': <String>['LO-01', 'LO-08'],
    'nodes': <Map<String, dynamic>>[
      <String, dynamic>{
        'nodeId': 'ep02_g13_intro',
        'type': 'intro',
        'title': 'Cerita Kantin',
        'objectiveSummary': 'Kenali perasaan teman dan cari bantuan aman.',
        'text': 'Hari ini ada teman baru duduk sendiri di kantin sekolah.',
        'nextNodeId': 'ep02_g13_sc01',
        if (includeOptionalV2Fields)
          'shortText': 'Teman baru duduk sendiri di kantin.',
        if (includeOptionalV2Fields) 'setFlags': <String>['met_new_friend'],
      },
      <String, dynamic>{
        'nodeId': 'ep02_g13_sc01',
        'type': 'story',
        'speaker': 'Narator',
        'text': 'Bima melihat Lala ragu untuk mendekat.',
        'nextNodeId': 'ep02_g13_es01',
        if (includeOptionalV2Fields) 'shortText': 'Lala tampak ragu mendekat.',
        if (includeOptionalV2Fields)
          'variants': <Map<String, dynamic>>[
            <String, dynamic>{
              'showIf': <String, dynamic>{
                'flag': 'met_new_friend',
                'value': true,
              },
              'text': 'Setelah menyapa, Bima melihat Lala masih tampak ragu.',
              'shortText': 'Lala masih tampak ragu.',
            },
          ],
      },
      <String, dynamic>{
        'nodeId': 'ep02_g13_es01',
        'type': 'emotion_sticker',
        'prompt': 'Menurutmu, apa yang dirasakan teman baru itu?',
        'targetCharacterId': 'lala',
        'stickers': <Map<String, dynamic>>[
          <String, dynamic>{
            'id': 'sedih',
            'label': 'Sedih',
            'emojiKey': 'sad_face',
            'isExpected': true,
            'reactionText': 'Bisa jadi ia merasa sedih karena sendirian.',
          },
          <String, dynamic>{
            'id': 'takut',
            'label': 'Takut',
            'emojiKey': 'scared_face',
            'isExpected': true,
            'reactionText': 'Bisa jadi ia merasa cemas di tempat baru.',
          },
          <String, dynamic>{
            'id': 'senang',
            'label': 'Senang',
            'emojiKey': 'happy_face',
            'isExpected': false,
            'reactionText': 'Terkadang wajah diam tidak selalu berarti senang.',
          },
        ],
        'nextNodeId': 'ep02_g13_ch01',
        'learningObjectives': <String>['LO-01'],
        if (includeOptionalV2Fields)
          'shortText': 'Apa perasaan teman baru itu?',
        if (includeOptionalV2Fields) 'maxSelect': 2,
        if (includeOptionalV2Fields)
          'notSure': <String, dynamic>{
            'id': 'belum_tahu',
            'label': 'Aku belum tahu',
            'shortLabel': 'Belum tahu',
          },
        if (includeOptionalV2Fields)
          'responses': <String, dynamic>{
            'single': <String, dynamic>{
              'sedih': 'Ia tampak sedih karena belum punya teman.',
              'takut': 'Ia tampak cemas di lingkungan baru.',
            },
            'pair': <String, dynamic>{
              'sedih+takut': 'Perasaan bisa bercampur antara sedih dan cemas.',
            },
            'otherPair': 'Perasaan seseorang memang bisa lebih dari satu.',
            'notSure':
                'Tidak apa-apa kalau belum yakin, mari kita amati bersama.',
          },
      },
      <String, dynamic>{
        'nodeId': 'ep02_g13_ch01',
        'type': 'choice',
        'prompt': 'Apa langkah aman yang ingin kamu pilih?',
        'choices': <Map<String, dynamic>>[
          <String, dynamic>{
            'choiceId': 'a',
            'label': 'Ajak duduk bersama',
            'consequenceNodeId': 'ep02_g13_con01_a',
            if (includeOptionalV2Fields) 'setFlags': <String>['chose_invite'],
          },
          <String, dynamic>{
            'choiceId': 'b',
            'label': 'Minta bantuan Bu Sari',
            'consequenceNodeId': 'ep02_g13_con01_b',
            if (includeOptionalV2Fields) 'setFlags': <String>['chose_teacher'],
          },
        ],
        if (includeOptionalV2Fields)
          'shortText': 'Pilih langkah aman sekarang.',
      },
      <String, dynamic>{
        'nodeId': 'ep02_g13_con01_a',
        'type': 'consequence',
        'speaker': 'Lala',
        'text': 'Teman baru tersenyum saat diajak duduk bersama.',
        'feedbackNodeId': 'ep02_g13_fb01_a',
        if (includeOptionalV2Fields) 'shortText': 'Teman baru mulai tersenyum.',
        if (includeOptionalV2Fields)
          'variants': <Map<String, dynamic>>[
            <String, dynamic>{
              'showIf': <String, dynamic>{'flag': 'chose_invite'},
              'text': 'Karena kamu mengajaknya, teman baru merasa diterima.',
              'shortText': 'Teman baru merasa diterima.',
            },
          ],
      },
      <String, dynamic>{
        'nodeId': 'ep02_g13_fb01_a',
        'type': 'feedback',
        'title': 'Langkah Hangat',
        'message': 'Menemani teman membuat suasana sekolah lebih ramah.',
        'safeAction': 'Sapa teman yang sendirian dengan lembut.',
        'learningObjectives': <String>['LO-01'],
        'nextNodeId': 'ep02_g13_ref01',
        if (includeOptionalV2Fields)
          'shortText': 'Menemani teman membuat hati hangat.',
        if (includeOptionalV2Fields)
          'variants': <Map<String, dynamic>>[
            <String, dynamic>{
              'showIf': <String, dynamic>{
                'flag': 'chose_invite',
                'value': true,
              },
              'text': 'Ajakan ramahmu membantu teman baru merasa aman.',
              'shortText': 'Ajakanmu membuat teman aman.',
            },
          ],
      },
      <String, dynamic>{
        'nodeId': 'ep02_g13_con01_b',
        'type': 'consequence',
        'speaker': 'Bu Sari',
        'text': 'Bu Sari datang menyapa dan membantu berkenalan.',
        'feedbackNodeId': 'ep02_g13_fb01_b',
      },
      <String, dynamic>{
        'nodeId': 'ep02_g13_fb01_b',
        'type': 'feedback',
        'title': 'Berani Minta Bantuan',
        'message': 'Meminta bantuan guru adalah langkah aman.',
        'safeAction': 'Ceritakan pada guru bila melihat teman kesulitan.',
        'learningObjectives': <String>['LO-08'],
        'nextNodeId': 'ep02_g13_ref01',
      },
      <String, dynamic>{
        'nodeId': 'ep02_g13_ref01',
        'type': 'reflection',
        'prompt': 'Siapa yang bisa kamu ajak bicara saat butuh bantuan?',
        'required': true,
        'options': <Map<String, dynamic>>[
          <String, dynamic>{'optionId': 'guru', 'label': 'Bu Sari atau guru'},
          <String, dynamic>{'optionId': 'ortu', 'label': 'Orang tua di rumah'},
        ],
        'acknowledgementMessage':
            'Hebat! Orang dewasa tepercaya selalu siap mendengarkan.',
        'learningObjectives': <String>['LO-08'],
        'nextNodeId': 'ep02_g13_end',
        if (includeOptionalV2Fields)
          'shortText': 'Siapa penolong yang kamu pilih?',
      },
      <String, dynamic>{
        'nodeId': 'ep02_g13_end',
        'type': 'ending',
        'title': 'Sahabat Hebat',
        'summaryPoints': <String>['Kita bisa menemani teman yang sendirian.'],
        'helpExampleSentence': 'Bu Sari, ada teman baru yang butuh ditemani.',
        'rewardId': 'badge_ep02_sahabat_ramah',
        'rewardTitle': 'Lencana Sahabat Ramah',
        'learningObjectives': <String>['LO-01', 'LO-08'],
      },
    ],
  };
}

Map<String, dynamic> _clone(Map<String, dynamic> source) =>
    jsonDecode(jsonEncode(source)) as Map<String, dynamic>;

void main() {
  const parser = EpisodeJsonParser();

  group('Schema v2 Parser — parsing valid & defaults', () {
    test('mem-parsing seluruh field v2 secara lengkap dan akurat', () {
      final episode = parser.parseMap(_buildValidV2Map());

      expect(episode.schemaVersion, 2);
      expect(episode.gradeTrack, GradeTrack.grade13);

      final intro = episode.nodeById('ep02_g13_intro') as IntroNode;
      expect(intro.shortText, 'Teman baru duduk sendiri di kantin.');
      expect(intro.setFlags, <String>['met_new_friend']);
      expect(intro.textFor(true), 'Teman baru duduk sendiri di kantin.');
      expect(intro.textFor(false), intro.text);

      final scene = episode.nodeById('ep02_g13_sc01') as StorySceneNode;
      expect(scene.variants.length, 1);
      expect(scene.variants.first.showIf.flag, 'met_new_friend');
      expect(scene.variants.first.showIf.value, isTrue);
      expect(scene.variants.first.shortText, 'Lala masih tampak ragu.');

      final emotion = episode.nodeById('ep02_g13_es01') as EmotionStickerNode;
      expect(emotion.maxSelect, 2);
      expect(emotion.notSure, isNotNull);
      expect(emotion.notSure!.id, 'belum_tahu');
      expect(emotion.notSure!.label, 'Aku belum tahu');
      expect(emotion.notSure!.shortLabel, 'Belum tahu');
      expect(emotion.responses, isNotNull);
      expect(emotion.responses!.single['sedih'], isNotEmpty);
      expect(emotion.responses!.pair['sedih+takut'], isNotEmpty);
      expect(emotion.responses!.otherPair, isNotEmpty);
      expect(emotion.responses!.notSure, isNotEmpty);

      final choice = episode.nodeById('ep02_g13_ch01') as ChoiceNode;
      expect(choice.choices.first.setFlags, <String>['chose_invite']);
      expect(choice.choices.last.setFlags, <String>['chose_teacher']);

      final consequence =
          episode.nodeById('ep02_g13_con01_a') as ConsequenceNode;
      expect(consequence.variants.length, 1);
      expect(consequence.variants.first.showIf.value, isTrue);

      final feedback = episode.nodeById('ep02_g13_fb01_a') as FeedbackNode;
      expect(feedback.variants.length, 1);
      expect(feedback.shortText, 'Menemani teman membuat hati hangat.');
    });

    test(
      'v2 tanpa field opsional menghasilkan perilaku default identik v1',
      () {
        final episode = parser.parseMap(
          _buildValidV2Map(includeOptionalV2Fields: false),
        );

        expect(episode.schemaVersion, 2);
        final intro = episode.nodeById('ep02_g13_intro') as IntroNode;
        expect(intro.shortText, isNull);
        expect(intro.setFlags, isEmpty);
        expect(intro.textFor(true), intro.text);

        final emotion = episode.nodeById('ep02_g13_es01') as EmotionStickerNode;
        expect(emotion.maxSelect, 1);
        expect(emotion.notSure, isNull);
        expect(emotion.responses, isNull);

        final scene = episode.nodeById('ep02_g13_sc01') as StorySceneNode;
        expect(scene.variants, isEmpty);

        final choice = episode.nodeById('ep02_g13_ch01') as ChoiceNode;
        expect(choice.choices.first.setFlags, isEmpty);
      },
    );

    test('dokumen tanpa schemaVersion otomatis dianggap schemaVersion 1', () {
      final map = _buildValidV2Map(includeOptionalV2Fields: false)
        ..remove('schemaVersion');
      final episode = parser.parseMap(map);
      expect(episode.schemaVersion, 1);
    });
  });

  group('Schema v2 Parser — validasi schemaVersion & gating v1 vs v2', () {
    test('menolak schemaVersion tidak valid (string, bool, 0, 3, null)', () {
      for (final badValue in <Object?>['2', true, 0, 3, -1, 1.5, null]) {
        final map = _buildValidV2Map(includeOptionalV2Fields: false);
        map['schemaVersion'] = badValue;

        expect(
          () => parser.parseMap(map),
          throwsA(
            isA<EpisodeParseException>().having(
              (e) => e.errors.join(' '),
              'errors',
              contains('schemaVersion'),
            ),
          ),
          reason: 'Harus menolak schemaVersion=$badValue',
        );
      }
    });

    test('menolak setiap field khusus v2 di dokumen v1 dengan menyebut nodeId dan nama field', () {
      final cases =
          <
            ({
              String fieldName,
              String expectedNodeId,
              void Function(Map<String, dynamic> map) mutate,
            })
          >[
            (
              fieldName: 'shortText',
              expectedNodeId: 'ep02_g13_intro',
              mutate: (m) =>
                  (m['nodes'] as List)[0]['shortText'] = 'Teks singkat.',
            ),
            (
              fieldName: 'setFlags',
              expectedNodeId: 'ep02_g13_intro',
              mutate: (m) =>
                  (m['nodes'] as List)[0]['setFlags'] = <String>['flag_a'],
            ),
            (
              fieldName: 'maxSelect',
              expectedNodeId: 'ep02_g13_es01',
              mutate: (m) => (m['nodes'] as List)[2]['maxSelect'] = 2,
            ),
            (
              fieldName: 'notSure',
              expectedNodeId: 'ep02_g13_es01',
              mutate: (m) =>
                  (m['nodes'] as List)[2]['notSure'] = <String, dynamic>{
                    'id': 'belum_tahu',
                    'label': 'Aku belum tahu',
                  },
            ),
            (
              fieldName: 'responses',
              expectedNodeId: 'ep02_g13_es01',
              mutate: (m) => (m['nodes'] as List)[2]['responses'] =
                  <String, dynamic>{'otherPair': 'Perasaan bisa beragam.'},
            ),
            (
              fieldName: 'setFlags',
              expectedNodeId: 'ep02_g13_ch01',
              mutate: (m) =>
                  ((m['nodes'] as List)[3]['choices'] as List)[0]['setFlags'] =
                      <String>['flag_choice'],
            ),
            (
              fieldName: 'variants',
              expectedNodeId: 'ep02_g13_sc01',
              mutate: (m) =>
                  (m['nodes'] as List)[1]['variants'] = <Map<String, dynamic>>[
                    <String, dynamic>{
                      'showIf': <String, dynamic>{'flag': 'flag_a'},
                      'text': 'Varian teks.',
                    },
                  ],
            ),
          ];

      for (final versionValue in <Object?>[null, 1]) {
        for (final c in cases) {
          final map = _buildValidV2Map(includeOptionalV2Fields: false);
          if (versionValue == null) {
            map.remove('schemaVersion');
          } else {
            map['schemaVersion'] = versionValue;
          }
          c.mutate(map);

          expect(
            () => parser.parseMap(map),
            throwsA(
              isA<EpisodeParseException>().having(
                (e) => e.errors.join(' '),
                'errors',
                allOf(contains(c.expectedNodeId), contains(c.fieldName)),
              ),
            ),
            reason:
                'v1 ($versionValue) harus menolak ${c.fieldName} pada ${c.expectedNodeId}',
          );
        }
      }
    });
  });

  group('Schema v2 Parser — strict allowlist & batasan field v2', () {
    test('tetap menolak unknown keys di v2 termasuk field intensity di luar cakupan', () {
      // Unknown root key di v2.
      final badRoot = _buildValidV2Map();
      badRoot['unknownRoot'] = 123;
      expect(
        () => parser.parseMap(badRoot),
        throwsA(isA<EpisodeParseException>()),
      );

      // Out-of-scope intensity pada emotion_sticker.
      final badIntensity = _buildValidV2Map();
      (badIntensity['nodes'] as List)[2]['intensity'] = true;
      expect(
        () => parser.parseMap(badIntensity),
        throwsA(
          isA<EpisodeParseException>().having(
            (e) => e.errors.join(' '),
            'errors',
            contains('intensity'),
          ),
        ),
      );

      // Unknown key di dalam notSure, responses, variants, dan showIf.
      final badNotSure = _buildValidV2Map();
      ((badNotSure['nodes'] as List)[2]['notSure'] as Map)['extra'] = 'x';
      expect(
        () => parser.parseMap(badNotSure),
        throwsA(isA<EpisodeParseException>()),
      );

      final badResponses = _buildValidV2Map();
      ((badResponses['nodes'] as List)[2]['responses'] as Map)['extra'] = 'x';
      expect(
        () => parser.parseMap(badResponses),
        throwsA(isA<EpisodeParseException>()),
      );

      final badVariant = _buildValidV2Map();
      (((badVariant['nodes'] as List)[1]['variants'] as List)[0]
              as Map)['extra'] =
          'x';
      expect(
        () => parser.parseMap(badVariant),
        throwsA(isA<EpisodeParseException>()),
      );

      final badShowIf = _buildValidV2Map();
      ((((badShowIf['nodes'] as List)[1]['variants'] as List)[0]
                  as Map)['showIf']
              as Map)['extra'] =
          'x';
      expect(
        () => parser.parseMap(badShowIf),
        throwsA(isA<EpisodeParseException>()),
      );
    });

    test(
      'menolak variants pada node selain story, consequence, dan feedback',
      () {
        for (final nodeIndex in <int>[0, 2, 3, 8, 9]) {
          final map = _buildValidV2Map();
          (map['nodes']
              as List)[nodeIndex]['variants'] = <Map<String, dynamic>>[
            <String, dynamic>{
              'showIf': <String, dynamic>{'flag': 'met_new_friend'},
              'text': 'Tidak boleh ada varian di sini.',
            },
          ];
          expect(
            () => parser.parseMap(map),
            throwsA(
              isA<EpisodeParseException>().having(
                (e) => e.errors.join(' '),
                'errors',
                contains('variants'),
              ),
            ),
          );
        }
      },
    );

    test('menolak shortText > 120 karakter, maxSelect di luar 1..2, dan setFlags melanggar batas', () {
      // shortText tepat 120 karakter harus lolos.
      final ok120 = _buildValidV2Map();
      (ok120['nodes'] as List)[0]['shortText'] = 'a' * 120;
      expect(() => parser.parseMap(ok120), returnsNormally);

      // shortText 121 karakter harus gagal menyebut nodeId + shortText.
      final bad121 = _buildValidV2Map();
      (bad121['nodes'] as List)[0]['shortText'] = 'a' * 121;
      expect(
        () => parser.parseMap(bad121),
        throwsA(
          isA<EpisodeParseException>().having(
            (e) => e.errors.join(' '),
            'errors',
            allOf(contains('ep02_g13_intro'), contains('shortText')),
          ),
        ),
      );

      // maxSelect = 3 gagal menyebut nodeId + maxSelect.
      final badMaxSelect = _buildValidV2Map();
      (badMaxSelect['nodes'] as List)[2]['maxSelect'] = 3;
      expect(
        () => parser.parseMap(badMaxSelect),
        throwsA(
          isA<EpisodeParseException>().having(
            (e) => e.errors.join(' '),
            'errors',
            allOf(contains('ep02_g13_es01'), contains('maxSelect')),
          ),
        ),
      );

      // setFlags > 8 item gagal menyebut nodeId + setFlags.
      final badTooManyFlags = _buildValidV2Map();
      (badTooManyFlags['nodes'] as List)[0]['setFlags'] = List<String>.generate(
        9,
        (i) => 'flag_$i',
      );
      expect(
        () => parser.parseMap(badTooManyFlags),
        throwsA(
          isA<EpisodeParseException>().having(
            (e) => e.errors.join(' '),
            'errors',
            allOf(contains('ep02_g13_intro'), contains('setFlags')),
          ),
        ),
      );

      // setFlags > 32 karakter atau huruf besar gagal menyebut nodeId + setFlags.
      final badLongFlag = _clone(_buildValidV2Map());
      (badLongFlag['nodes'] as List)[0]['setFlags'] = <String>['a' * 33];
      expect(
        () => parser.parseMap(badLongFlag),
        throwsA(
          isA<EpisodeParseException>().having(
            (e) => e.errors.join(' '),
            'errors',
            allOf(contains('ep02_g13_intro'), contains('setFlags')),
          ),
        ),
      );

      final badCaseFlag = _clone(_buildValidV2Map());
      (badCaseFlag['nodes'] as List)[0]['setFlags'] = <String>['BadFlag'];
      expect(
        () => parser.parseMap(badCaseFlag),
        throwsA(
          isA<EpisodeParseException>().having(
            (e) => e.errors.join(' '),
            'errors',
            allOf(contains('ep02_g13_intro'), contains('setFlags')),
          ),
        ),
      );
    });
  });
}
