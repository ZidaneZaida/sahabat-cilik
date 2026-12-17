import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sahabat_cilik/game_engine/models/approval_status.dart';
import 'package:sahabat_cilik/game_engine/models/grade_track.dart';
import 'package:sahabat_cilik/game_engine/models/story_node.dart';
import 'package:sahabat_cilik/game_engine/parser/episode_json_parser.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const parser = EpisodeJsonParser();

  group('EpisodeJsonParser — aset resmi Episode 01', () {
    test('berhasil mem-parsing ep01_grade_1_3.json dari rootBundle', () async {
      final raw = await rootBundle
          .loadString('assets/content/episodes/ep01_grade_1_3.json');
      final episode = parser.parseJsonString(raw);

      expect(episode.episodeId, 'ep01');
      expect(episode.gradeTrack, GradeTrack.grade13);
      expect(episode.contentVersion, 2);
      expect(episode.approvalStatus, ApprovalStatus.review);
      expect(episode.startNodeId, 'ep01_g13_intro');
      expect(episode.nodes.length, 14);
      expect(episode.nodeById('ep01_g13_intro'), isA<IntroNode>());
      expect(episode.nodeById('ep01_g13_es01'), isA<EmotionStickerNode>());
      expect(episode.nodeById('ep01_g13_sb01'), isA<SentenceBuilderNode>());
      expect(
        (episode.nodeById('ep01_g13_fb01_a') as FeedbackNode)
            .isIntentionalRewind,
        isTrue,
      );
      expect(
        episode.nodeById('ep01_g13_sc01')!.heartWeather,
        HeartWeather.rainy,
      );
      expect(
        episode.nodeById('ep01_g13_sc01')!.activeSpeaker,
        ActiveSpeaker.bima,
      );
      expect(episode.nodeById('ep01_g13_end'), isA<EndingNode>());
    });

    test('berhasil mem-parsing ep01_grade_4_6.json dari rootBundle', () async {
      final raw = await rootBundle
          .loadString('assets/content/episodes/ep01_grade_4_6.json');
      final episode = parser.parseJsonString(raw);

      expect(episode.episodeId, 'ep01');
      expect(episode.gradeTrack, GradeTrack.grade46);
      expect(episode.contentVersion, 2);
      expect(episode.approvalStatus, ApprovalStatus.review);
      expect(episode.startNodeId, 'ep01_g46_intro');
      expect(episode.nodes.length, 16);
      expect(episode.nodeById('ep01_g46_intro'), isA<IntroNode>());
      expect(episode.nodeById('ep01_g46_cl01'), isA<ClueHuntNode>());
      expect(episode.nodeById('ep01_g46_sb01'), isA<SentenceBuilderNode>());
      expect(
        (episode.nodeById('ep01_g46_fb01_a') as FeedbackNode)
            .isIntentionalRewind,
        isTrue,
      );
      expect(
        (episode.nodeById('ep01_g46_fb01_b') as FeedbackNode)
            .isIntentionalRewind,
        isTrue,
      );
      expect(episode.nodeById('ep01_g46_end'), isA<EndingNode>());
    });
  });

  group('EpisodeJsonParser — validasi allowlist ketat', () {
    test('menolak JSON sintaks rusak', () {
      expect(
        () => parser.parseJsonString('{not valid json'),
        throwsA(isA<EpisodeParseException>()),
      );
    });

    test('menolak field root di luar allowlist', () async {
      final raw = await rootBundle
          .loadString('assets/content/episodes/ep01_grade_1_3.json');
      final map = jsonDecode(raw) as Map<String, dynamic>;
      map['unexpectedField'] = 'should_fail';

      expect(
        () => parser.parseMap(map),
        throwsA(
          isA<EpisodeParseException>().having(
            (e) => e.errors.join(' '),
            'errors',
            contains('unexpectedField'),
          ),
        ),
      );
    });

    test('menolak gradeTrack, approvalStatus, contentVersion, atau LO tidak valid',
        () async {
      final raw = await rootBundle
          .loadString('assets/content/episodes/ep01_grade_1_3.json');
      final map = jsonDecode(raw) as Map<String, dynamic>;
      map['gradeTrack'] = 'grade_7_9';
      map['approvalStatus'] = 'published';
      map['contentVersion'] = 0;
      map['learningObjectives'] = ['LO-99'];

      expect(
        () => parser.parseMap(map),
        throwsA(
          isA<EpisodeParseException>().having(
            (e) => e.errors.length,
            'error count',
            greaterThanOrEqualTo(4),
          ),
        ),
      );
    });

    test('menolak node dengan field di luar allowlist atau nodeId bukan snake_case',
        () async {
      final raw = await rootBundle
          .loadString('assets/content/episodes/ep01_grade_1_3.json');
      final map = jsonDecode(raw) as Map<String, dynamic>;
      final firstNode = (map['nodes'] as List).first as Map<String, dynamic>;
      firstNode['nodeId'] = 'EP01-G13-INTRO';
      firstNode['injectedHtml'] = '<script>alert(1)</script>';

      expect(
        () => parser.parseMap(map),
        throwsA(isA<EpisodeParseException>()),
      );
    });

    test('menolak heartWeather atau activeSpeaker di luar allowlist', () async {
      final raw = await rootBundle
          .loadString('assets/content/episodes/ep01_grade_1_3.json');
      final map = jsonDecode(raw) as Map<String, dynamic>;
      final firstNode = (map['nodes'] as List).first as Map<String, dynamic>;
      firstNode['heartWeather'] = 'tornado';
      firstNode['activeSpeaker'] = 'unknown_hero';

      expect(
        () => parser.parseMap(map),
        throwsA(isA<EpisodeParseException>()),
      );
    });

    test('menolak negative fixture 3 node interaktif v2 (emotion_sticker, clue_hunt, sentence_builder) & duplikat optionId',
        () async {
      // 1. emotion_sticker tanpa isExpected=true.
      final raw13 = await rootBundle
          .loadString('assets/content/episodes/ep01_grade_1_3.json');
      final mapEs = jsonDecode(raw13) as Map<String, dynamic>;
      final esNode = (mapEs['nodes'] as List)
          .cast<Map<String, dynamic>>()
          .firstWhere((n) => n['type'] == 'emotion_sticker');
      for (final s in (esNode['stickers'] as List).cast<Map<String, dynamic>>()) {
        s['isExpected'] = false;
      }
      expect(() => parser.parseMap(mapEs), throwsA(isA<EpisodeParseException>()));

      // 2. clue_hunt dengan requiredCluesCount > clues.length.
      final raw46 = await rootBundle
          .loadString('assets/content/episodes/ep01_grade_4_6.json');
      final mapCl = jsonDecode(raw46) as Map<String, dynamic>;
      final clNode = (mapCl['nodes'] as List)
          .cast<Map<String, dynamic>>()
          .firstWhere((n) => n['type'] == 'clue_hunt');
      clNode['requiredCluesCount'] = 9;
      expect(() => parser.parseMap(mapCl), throwsA(isA<EpisodeParseException>()));

      // 3. sentence_builder dengan orderIndex loncat/duplikat.
      final mapSb = jsonDecode(raw46) as Map<String, dynamic>;
      final sbNode = (mapSb['nodes'] as List)
          .cast<Map<String, dynamic>>()
          .firstWhere((n) => n['type'] == 'sentence_builder');
      (sbNode['blocks'] as List).cast<Map<String, dynamic>>().last['orderIndex'] = 0;
      expect(() => parser.parseMap(mapSb), throwsA(isA<EpisodeParseException>()));

      // 4. reflection dengan duplikat optionId.
      final mapRef = jsonDecode(raw13) as Map<String, dynamic>;
      final refNode = (mapRef['nodes'] as List)
          .cast<Map<String, dynamic>>()
          .firstWhere((n) => n['type'] == 'reflection');
      (refNode['options'] as List).cast<Map<String, dynamic>>()[1]['optionId'] =
          'guru';
      expect(() => parser.parseMap(mapRef), throwsA(isA<EpisodeParseException>()));
    });
  });
}
