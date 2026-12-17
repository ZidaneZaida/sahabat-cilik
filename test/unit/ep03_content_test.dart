import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sahabat_cilik/app/theme/app_theme.dart';
import 'package:sahabat_cilik/core/assets/app_assets.dart';
import 'package:sahabat_cilik/core/widgets/child_illustrations.dart';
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

  group('M5 — Episode 03 JSON Schema v2, Graf, Lint, Batas Kata, & Aset', () {
    test('ep03_grade_1_3.json & ep03_grade_4_6.json valid di parser/validator, '
        'graf lengkap 0 dead end, schemaVersion=2, approvalStatus=draft, 0 blaming hit', () {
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
              path: 'assets/content/episodes/ep03_grade_1_3.json',
              track: GradeTrack.grade13,
              expectedNodes: 8,
              expectedRewardId: 'sticker_buku_ceria',
            ),
            (
              path: 'assets/content/episodes/ep03_grade_4_6.json',
              track: GradeTrack.grade46,
              expectedNodes: 9,
              expectedRewardId: 'sticker_lampu_belajar',
            ),
          ]) {
        final file = File(entry.path);
        expect(
          file.existsSync(),
          isTrue,
          reason: 'Berkas ${entry.path} wajib ada.',
        );

        final raw = file.readAsStringSync();
        final doc = jsonDecode(raw) as Map<String, dynamic>;
        final ep = parser.parseJsonString(raw);
        final validation = validator.validate(ep, requireApproved: false);

        expect(ep.schemaVersion, 2);
        expect(ep.episodeId, 'ep03');
        expect(ep.gradeTrack, entry.track);
        expect(ep.contentVersion, 1);
        expect(ep.approvalStatus, ApprovalStatus.draft);
        expect(ep.nodes.length, entry.expectedNodes);
        expect(
          validation.isValid,
          isTrue,
          reason:
              'Validasi graf gagal untuk ${entry.path}: ${validation.errors}',
        );
        expect(validation.totalPaths, 3);

        // Lint anti-kata-menyalahkan: wajib 0 hit.
        final lintHits = scanEpisodeForBlamingTerms(
          file.uri.pathSegments.last,
          doc,
        );
        expect(
          lintHits,
          isEmpty,
          reason: 'Lint hit di ${entry.path}: $lintHits',
        );

        // Pastikan setiap flag showIf pada variants di-set oleh setFlags di episode sama.
        final definedFlags = <String>{};
        final usedFlags = <String>{};
        for (final node in ep.nodes) {
          definedFlags.addAll(node.setFlags);
          if (node is ChoiceNode) {
            for (final c in node.choices) {
              definedFlags.addAll(c.setFlags);
            }
          }
          final variants = switch (node) {
            StorySceneNode(:final variants) => variants,
            ConsequenceNode(:final variants) => variants,
            FeedbackNode(:final variants) => variants,
            _ => const <StoryTextVariant>[],
          };
          for (final v in variants) {
            usedFlags.add(v.showIf.flag);
          }
        }
        expect(usedFlags, isNotEmpty);
        expect(
          usedFlags.difference(definedFlags),
          isEmpty,
          reason: 'Ada flag showIf yang tidak di-set pada ${entry.path}',
        );

        // Pastikan ending memiliki 3 summaryPoints, helpExampleSentence, & rewardId eksak.
        final endings = ep.nodes.whereType<EndingNode>().toList();
        expect(endings.length, 1);
        expect(endings.first.summaryPoints.length, 3);
        expect(endings.first.helpExampleSentence.trim(), isNotEmpty);
        expect(endings.first.rewardId, entry.expectedRewardId);
      }
    });

    test('ep03_grade_1_3.json memenuhi batas <= 8 kata untuk SEMUA string anak Tier 1 '
        '& kelengkapan 6 pasangan emosi urut ASCII', () {
      final raw = File('assets/content/episodes/ep03_grade_1_3.json')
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
            expect(resp.pair.keys.toSet(), equals(expectedPairs.toSet()));
            for (final p in expectedPairs) {
              final parts = p.split('+');
              expect(parts[0].compareTo(parts[1]), lessThan(0));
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

    test('AppAssets & GardenStickerCatalog mendaftarkan 3 aset Ep03 (total 7 stiker) '
        'tanpa mengubah bentuk toJson GardenState', () {
      const expectedBg = 'assets/images/backgrounds/bg_perpustakaan.jpeg';
      const expectedBukuCeria = 'assets/images/stickers/sticker_buku_ceria.png';
      const expectedLampuBelajar =
          'assets/images/stickers/sticker_lampu_belajar.png';

      expect(AppAssets.backgroundForAssetId('bg_perpustakaan'), expectedBg);
      expect(File(expectedBg).existsSync(), isTrue);

      expect(AppAssets.stickerById('sticker_buku_ceria'), expectedBukuCeria);
      expect(File(expectedBukuCeria).existsSync(), isTrue);

      expect(
        AppAssets.stickerById('sticker_lampu_belajar'),
        expectedLampuBelajar,
      );
      expect(File(expectedLampuBelajar).existsSync(), isTrue);

      expect(AppAssets.rewardBadge('sticker_buku_ceria'), expectedBukuCeria);
      expect(
        AppAssets.rewardBadge('sticker_lampu_belajar'),
        expectedLampuBelajar,
      );

      expect(GardenStickerCatalog.all.length, 7);
      expect(GardenStickerCatalog.isValidId('sticker_buku_ceria'), isTrue);
      expect(GardenStickerCatalog.isValidId('sticker_lampu_belajar'), isTrue);
      expect(
        GardenStickerCatalog.byId('sticker_buku_ceria')?.assetPath,
        expectedBukuCeria,
      );
      expect(
        GardenStickerCatalog.byId('sticker_lampu_belajar')?.assetPath,
        expectedLampuBelajar,
      );

      // Snapshot bentuk toJson GardenState tetap byte-identical.
      final garden = GardenState.welcome().unlockStickers(const <String>[
        'sticker_buku_ceria',
        'sticker_lampu_belajar',
      ]);
      final jsonMap = garden.toJson();
      expect(
        jsonMap.keys.toSet(),
        equals(const <String>{'unlockedStickerIds', 'placedStickers'}),
      );
      expect(garden.isUnlocked('sticker_buku_ceria'), isTrue);
      expect(garden.isUnlocked('sticker_lampu_belajar'), isTrue);
    });

    testWidgets(
      'SceneIllustrationCard menampilkan label "Perpustakaan Sekolah" & ikon '
      'local_library_rounded untuk bg_perpustakaan',
      (tester) async {
        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp(
              theme: AppTheme.buildTheme(),
              home: const Scaffold(
                body: SizedBox(
                  width: 400,
                  child: SceneIllustrationCard(
                    assetId: 'bg_perpustakaan',
                    reducedMotion: true,
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Perpustakaan Sekolah'), findsOneWidget);
        expect(find.byIcon(Icons.local_library_rounded), findsOneWidget);
      },
    );

    test('resolveStageCastForNode membedakan ekspresi story_setup (senang) vs story_conflict (mengejek/sedih)', () {
      final setupCast = resolveStageCastForNode(
        StorySceneNode(
          nodeId: 'ep03_g13_story_setup',
          speaker: 'Bima',
          text: 'Bima membaca buku.',
          characters: const <String>['bima', 'lala'],
          nextNodeId: 'ep03_g13_story_conflict',
        ),
      );
      expect(setupCast.map((a) => a.character), [
        StoryCharacterId.bima,
        StoryCharacterId.lala,
      ]);
      expect(
        setupCast
            .firstWhere((a) => a.character == StoryCharacterId.bima)
            .expression,
        CharacterExpression.senang,
      );
      expect(
        setupCast
            .firstWhere((a) => a.character == StoryCharacterId.lala)
            .expression,
        CharacterExpression.senang,
      );

      final conflictCast = resolveStageCastForNode(
        StorySceneNode(
          nodeId: 'ep03_g13_story_conflict',
          speaker: 'Riko',
          text: 'Riko mengejek Bima.',
          characters: const <String>['riko', 'bima'],
          nextNodeId: 'ep03_g13_emotion',
        ),
      );
      expect(conflictCast.map((a) => a.character), [
        StoryCharacterId.riko,
        StoryCharacterId.bima,
      ]);
      expect(
        conflictCast
            .firstWhere((a) => a.character == StoryCharacterId.riko)
            .expression,
        CharacterExpression.mengejek,
      );
      expect(
        conflictCast
            .firstWhere((a) => a.character == StoryCharacterId.bima)
            .expression,
        CharacterExpression.sedih,
      );
    });
  });
}
