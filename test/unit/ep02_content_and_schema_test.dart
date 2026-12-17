import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sahabat_cilik/core/assets/app_assets.dart';
import 'package:sahabat_cilik/data/local_storage/local_storage_models.dart';
import 'package:sahabat_cilik/game_engine/models/approval_status.dart';
import 'package:sahabat_cilik/game_engine/models/grade_track.dart';
import 'package:sahabat_cilik/game_engine/models/story_node.dart';
import 'package:sahabat_cilik/game_engine/parser/episode_json_parser.dart';
import 'package:sahabat_cilik/game_engine/validator/story_graph_validator.dart';

import 'story_content_safety_lint_test.dart';

void main() {
  const parser = EpisodeJsonParser();
  const validator = StoryGraphValidator();

  group('M4b — Episode 02 JSON Schema v2, Graf, Lint, & Batas Kata Tier 1', () {
    test('ep02_grade_1_3.json & ep02_grade_4_6.json valid di parser/validator, schemaVersion=2, approvalStatus=draft, 0 blaming hit', () {
      for (final entry
          in const <
            ({
              String path,
              GradeTrack track,
              int expectedNodes,
              String expectedRewardId,
            })
          >[
            (
              path: 'assets/content/episodes/ep02_grade_1_3.json',
              track: GradeTrack.grade13,
              expectedNodes: 8,
              expectedRewardId: 'sticker_ayunan_ceria',
            ),
            (
              path: 'assets/content/episodes/ep02_grade_4_6.json',
              track: GradeTrack.grade46,
              expectedNodes: 9,
              expectedRewardId: 'sticker_bola_kebersamaan',
            ),
          ]) {
        final file = File(entry.path);
        expect(
          file.existsSync(),
          isTrue,
          reason: 'File ${entry.path} wajib ada.',
        );

        final raw = file.readAsStringSync();
        final doc = jsonDecode(raw) as Map<String, dynamic>;
        final ep = parser.parseJsonString(raw);
        final validation = validator.validate(ep, requireApproved: false);

        expect(ep.schemaVersion, 2);
        expect(ep.episodeId, 'ep02');
        expect(ep.gradeTrack, entry.track);
        expect(ep.approvalStatus, ApprovalStatus.draft);
        expect(ep.nodes.length, entry.expectedNodes);
        expect(
          validation.isValid,
          isTrue,
          reason: 'Validasi gagal untuk ${entry.path}: ${validation.errors}',
        );
        expect(validation.totalPaths, 3);

        // Lint anti-kata-menyalahkan: 0 hit.
        final lintHits = scanEpisodeForBlamingTerms(
          file.uri.pathSegments.last,
          doc,
        );
        expect(
          lintHits,
          isEmpty,
          reason: 'Lint hit di ${entry.path}: $lintHits',
        );

        // Pastikan ending memiliki 3 summaryPoints, helpExampleSentence, & rewardId eksak.
        final endings = ep.nodes.whereType<EndingNode>().toList();
        expect(endings.length, 1);
        expect(endings.first.summaryPoints.length, 3);
        expect(endings.first.helpExampleSentence.trim(), isNotEmpty);
        expect(endings.first.rewardId, entry.expectedRewardId);
      }
    });

    test('ep02_grade_1_3.json memenuhi batas <= 8 kata untuk SEMUA string anak Tier 1 & kelengkapan 6 pasangan emosi', () {
      final raw = File('assets/content/episodes/ep02_grade_1_3.json')
          .readAsStringSync();
      final ep = parser.parseJsonString(raw);
      final violations = <String>[];

      void checkLimit(String loc, String text) {
        final w = countWords(text);
        if (w > 8) {
          violations.add('$loc ($w kata > 8): "$text"');
        }
      }

      for (final node in ep.nodes) {
        switch (node) {
          case IntroNode():
            checkLimit('${node.nodeId}.title', node.title);
            checkLimit(
              '${node.nodeId}.objectiveSummary',
              node.objectiveSummary,
            );
            checkLimit('${node.nodeId}.textFor(true)', node.textFor(true));
          case StorySceneNode():
            checkLimit('${node.nodeId}.textFor(true)', node.textFor(true));
            for (var i = 0; i < node.variants.length; i++) {
              checkLimit(
                '${node.nodeId}.variants[$i]',
                node.variants[i].textFor(true),
              );
            }
          case EmotionStickerNode():
            checkLimit('${node.nodeId}.textFor(true)', node.textFor(true));
            expect(node.maxSelect, 2);
            expect(
              node.stickers.map((s) => s.id).toSet(),
              equals(const <String>{'bingung', 'marah', 'sedih', 'takut'}),
            );
            for (final s in node.stickers) {
              checkLimit('${node.nodeId}.sticker[${s.id}].label', s.label);
              checkLimit(
                '${node.nodeId}.sticker[${s.id}].reactionText',
                s.reactionText,
              );
            }
            expect(node.notSure, isNotNull);
            expect(node.notSure!.label, 'Aku belum tahu');
            checkLimit(
              '${node.nodeId}.notSure.labelFor(true)',
              node.notSure!.labelFor(true),
            );
            final resp = node.responses!;
            for (final k in const <String>[
              'bingung',
              'marah',
              'sedih',
              'takut',
            ]) {
              expect(resp.single[k], isNotNull, reason: 'single[$k]');
              checkLimit(
                '${node.nodeId}.responses.single[$k]',
                resp.single[k]!,
              );
            }
            const expectedPairs = <String>[
              'bingung+marah',
              'bingung+sedih',
              'bingung+takut',
              'marah+sedih',
              'marah+takut',
              'sedih+takut',
            ];
            for (final p in expectedPairs) {
              expect(resp.pair[p], isNotNull, reason: 'pair[$p]');
              checkLimit('${node.nodeId}.responses.pair[$p]', resp.pair[p]!);
            }
            expect(resp.otherPair, isNotNull);
            checkLimit('${node.nodeId}.responses.otherPair', resp.otherPair!);
            expect(resp.notSure, isNotNull);
            checkLimit('${node.nodeId}.responses.notSure', resp.notSure!);
          case ChoiceNode():
            checkLimit('${node.nodeId}.textFor(true)', node.textFor(true));
            expect(node.choices.length, 3);
            for (final c in node.choices) {
              checkLimit('${node.nodeId}.choice[${c.choiceId}]', c.label);
            }
          case ConsequenceNode():
            checkLimit('${node.nodeId}.textFor(true)', node.textFor(true));
            expect(node.variants.length, 3);
            for (var i = 0; i < node.variants.length; i++) {
              checkLimit(
                '${node.nodeId}.variants[$i]',
                node.variants[i].textFor(true),
              );
            }
          case FeedbackNode():
            checkLimit('${node.nodeId}.title', node.title);
            checkLimit('${node.nodeId}.textFor(true)', node.textFor(true));
            checkLimit('${node.nodeId}.safeAction', node.safeAction);
            expect(node.variants.length, 3);
            for (var i = 0; i < node.variants.length; i++) {
              checkLimit(
                '${node.nodeId}.variants[$i]',
                node.variants[i].textFor(true),
              );
            }
          case EndingNode():
            checkLimit('${node.nodeId}.title', node.title);
            for (var i = 0; i < node.summaryPoints.length; i++) {
              checkLimit(
                '${node.nodeId}.summaryPoints[$i]',
                node.summaryPoints[i],
              );
            }
            checkLimit(
              '${node.nodeId}.helpExampleSentence',
              node.helpExampleSentence,
            );
            checkLimit('${node.nodeId}.rewardTitle', node.rewardTitle);
          case ClueHuntNode():
          case SentenceBuilderNode():
          case ReflectionNode():
            break;
        }
      }

      expect(
        violations,
        isEmpty,
        reason: 'Pelanggaran batas <= 8 kata Tier 1:\n${violations.join('\n')}',
      );
    });

    test('AppAssets & GardenStickerCatalog mendaftarkan bg_taman_bermain dan sticker_bola_kebersamaan tanpa ubah bentuk toJson', () {
      expect(
        AppAssets.backgroundForAssetId('bg_taman_bermain'),
        AppAssets.bgTamanBermain,
      );
      expect(File(AppAssets.bgTamanBermain).existsSync(), isTrue);

      expect(
        AppAssets.stickerById('sticker_bola_kebersamaan'),
        AppAssets.stickerBolaKebersamaan,
      );
      expect(File(AppAssets.stickerBolaKebersamaan).existsSync(), isTrue);

      expect(
        AppAssets.rewardBadge('sticker_ayunan_ceria'),
        AppAssets.stickerAyunanCeria,
      );
      expect(
        AppAssets.rewardBadge('sticker_bola_kebersamaan'),
        AppAssets.stickerBolaKebersamaan,
      );

      expect(GardenStickerCatalog.isValidId('sticker_ayunan_ceria'), isTrue);
      expect(
        GardenStickerCatalog.isValidId('sticker_bola_kebersamaan'),
        isTrue,
      );
      expect(
        GardenStickerCatalog.byId('sticker_bola_kebersamaan')?.assetPath,
        AppAssets.stickerBolaKebersamaan,
      );

      // Snapshot bentuk toJson GardenState tetap identik (hanya unlockedStickerIds & placedStickers).
      final garden = GardenState.welcome().unlockStickers(const <String>[
        GardenStickerCatalog.bolaKebersamaanId,
      ]);
      final jsonMap = garden.toJson();
      expect(
        jsonMap.keys.toSet(),
        equals(const <String>{'unlockedStickerIds', 'placedStickers'}),
      );
      expect(garden.isUnlocked(GardenStickerCatalog.bolaKebersamaanId), isTrue);
    });
  });
}
