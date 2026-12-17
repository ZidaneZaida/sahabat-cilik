import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sahabat_cilik/game_engine/models/story_node.dart';
import 'package:sahabat_cilik/game_engine/parser/episode_json_parser.dart';
import 'package:sahabat_cilik/game_engine/validator/story_graph_validator.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const parser = EpisodeJsonParser();
  const validator = StoryGraphValidator();

  group('Schema v2 Backward Compatibility — Ep01 v1 assets', () {
    for (final spec in const <({String path, int expectedNodes})>[
      (path: 'assets/content/episodes/ep01_grade_1_3.json', expectedNodes: 14),
      (path: 'assets/content/episodes/ep01_grade_4_6.json', expectedNodes: 16),
    ]) {
      test(
        '${spec.path} tetap v1, valid, 2 jalur, dan semua default v2 netral',
        () async {
          final raw = await rootBundle.loadString(spec.path);
          final episode = parser.parseJsonString(raw);
          final validation = validator.validate(
            episode,
            requireApproved: false,
          );

          expect(episode.schemaVersion, 1);
          expect(episode.nodes.length, spec.expectedNodes);
          expect(
            validation.isValid,
            isTrue,
            reason: validation.errors.toString(),
          );
          expect(validation.totalPaths, 2);

          for (final node in episode.nodes) {
            expect(node.setFlags, isEmpty, reason: 'node ${node.nodeId}');
            switch (node) {
              case IntroNode():
                expect(node.shortText, isNull);
                expect(node.textFor(true), node.text);
                expect(node.textFor(false), node.text);
              case StorySceneNode():
                expect(node.shortText, isNull);
                expect(node.textFor(true), node.text);
                expect(node.variants, isEmpty);
              case ChoiceNode():
                expect(node.shortText, isNull);
                expect(node.textFor(true), node.prompt);
                for (final choice in node.choices) {
                  expect(choice.setFlags, isEmpty);
                }
              case ConsequenceNode():
                expect(node.shortText, isNull);
                expect(node.textFor(true), node.text);
                expect(node.variants, isEmpty);
              case FeedbackNode():
                expect(node.shortText, isNull);
                expect(node.textFor(true), node.message);
                expect(node.variants, isEmpty);
              case EmotionStickerNode():
                expect(node.shortText, isNull);
                expect(node.textFor(true), node.prompt);
                expect(node.maxSelect, 1);
                expect(node.notSure, isNull);
                expect(node.responses, isNull);
              case ClueHuntNode():
                expect(node.shortText, isNull);
                expect(node.textFor(true), node.prompt);
              case SentenceBuilderNode():
                expect(node.shortText, isNull);
                expect(node.textFor(true), node.prompt);
              case ReflectionNode():
                expect(node.shortText, isNull);
                expect(node.textFor(true), node.prompt);
              case EndingNode():
                break;
            }
          }
        },
      );
    }
  });
}
