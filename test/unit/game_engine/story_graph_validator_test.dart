import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sahabat_cilik/game_engine/models/approval_status.dart';
import 'package:sahabat_cilik/game_engine/models/episode_definition.dart';
import 'package:sahabat_cilik/game_engine/models/grade_track.dart';
import 'package:sahabat_cilik/game_engine/models/story_node.dart';
import 'package:sahabat_cilik/game_engine/parser/episode_json_parser.dart';
import 'package:sahabat_cilik/game_engine/validator/story_graph_validator.dart';

EpisodeDefinition _buildMinimalValidEpisode({
  String episodeId = 'ep01',
  ApprovalStatus approvalStatus = ApprovalStatus.approved,
  List<StoryNode>? customNodes,
  List<String>? rootLos,
}) {
  final nodes = customNodes ??
      <StoryNode>[
        const IntroNode(
          nodeId: 'ep01_g13_intro',
          title: 'Intro',
          objectiveSummary: 'Tujuan',
          text: 'Teks intro',
          nextNodeId: 'ep01_g13_sc01',
        ),
        StorySceneNode(
          nodeId: 'ep01_g13_sc01',
          speaker: 'Narator',
          text: 'Adegan awal',
          nextNodeId: 'ep01_g13_ch01',
        ),
        ChoiceNode(
          nodeId: 'ep01_g13_ch01',
          prompt: 'Pilih tindakan',
          choices: const [
            StoryChoice(
              choiceId: 'a',
              label: 'Opsi A',
              consequenceNodeId: 'ep01_g13_con01_a',
            ),
            StoryChoice(
              choiceId: 'b',
              label: 'Opsi B',
              consequenceNodeId: 'ep01_g13_con01_b',
            ),
          ],
        ),
        const ConsequenceNode(
          nodeId: 'ep01_g13_con01_a',
          speaker: 'Lala',
          text: 'Konsekuensi A',
          feedbackNodeId: 'ep01_g13_fb01_a',
        ),
        FeedbackNode(
          nodeId: 'ep01_g13_fb01_a',
          title: 'Feedback A',
          message: 'Pesan A',
          safeAction: 'Aksi aman A',
          learningObjectives: const ['LO-01'],
          nextNodeId: 'ep01_g13_ref01',
        ),
        const ConsequenceNode(
          nodeId: 'ep01_g13_con01_b',
          speaker: 'Lala',
          text: 'Konsekuensi B',
          feedbackNodeId: 'ep01_g13_fb01_b',
        ),
        FeedbackNode(
          nodeId: 'ep01_g13_fb01_b',
          title: 'Feedback B',
          message: 'Pesan B',
          safeAction: 'Aksi aman B',
          learningObjectives: const ['LO-01', 'LO-08'],
          nextNodeId: 'ep01_g13_ref01',
        ),
        ReflectionNode(
          nodeId: 'ep01_g13_ref01',
          prompt: 'Refleksi',
          required: true,
          options: const [
            ReflectionOption(optionId: 'guru', label: 'Guru'),
          ],
          acknowledgementMessage: 'Bagus!',
          learningObjectives: const ['LO-08'],
          nextNodeId: 'ep01_g13_end',
        ),
        EndingNode(
          nodeId: 'ep01_g13_end',
          title: 'Selesai',
          summaryPoints: const ['Poin 1'],
          helpExampleSentence: 'Bu Sari, aku mau cerita.',
          rewardId: 'badge_ep01_sahabat_peduli',
          rewardTitle: 'Badge Sahabat Peduli',
          learningObjectives: const ['LO-01', 'LO-08'],
        ),
      ];

  return EpisodeDefinition(
    episodeId: episodeId,
    gradeTrack: GradeTrack.grade13,
    title: 'Episode Uji',
    summary: 'Ringkasan uji',
    contentVersion: 1,
    approvalStatus: approvalStatus,
    startNodeId: 'ep01_g13_intro',
    learningObjectives: rootLos ?? const ['LO-01', 'LO-08'],
    nodes: nodes,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const parser = EpisodeJsonParser();
  const validator = StoryGraphValidator();

  group('StoryGraphValidator — Episode 01 aktual (contentVersion: 2)', () {
    test('ep01_grade_1_3.json valid dengan 2 jalur maju & rewind loop sah (mode review)',
        () async {
      final raw = await rootBundle
          .loadString('assets/content/episodes/ep01_grade_1_3.json');
      final episode = parser.parseJsonString(raw);
      final result = validator.validate(episode, requireApproved: false);

      expect(result.isValid, isTrue, reason: result.errors.toString());
      expect(result.totalPaths, 2);
    });

    test('ep01_grade_4_6.json valid dengan 2 jalur maju & 2 rewind loop sah (mode review)',
        () async {
      final raw = await rootBundle
          .loadString('assets/content/episodes/ep01_grade_4_6.json');
      final episode = parser.parseJsonString(raw);
      final result = validator.validate(episode, requireApproved: false);

      expect(result.isValid, isTrue, reason: result.errors.toString());
      expect(result.totalPaths, 2);
    });
  });

  group('StoryGraphValidator — 6+ Negative Fixtures (EC-008..EC-012, EC-034)',
      () {
    test('EC-008: mendeteksi target node hilang (missingTargetNode)', () {
      final base = _buildMinimalValidEpisode();
      final brokenNodes = base.nodes.map((n) {
        if (n.nodeId == 'ep01_g13_sc01') {
          return StorySceneNode(
            nodeId: 'ep01_g13_sc01',
            speaker: 'Narator',
            text: 'Menuju node hilang',
            nextNodeId: 'ep01_g13_missing',
          );
        }
        return n;
      }).toList();

      final result = validator.validate(
        _buildMinimalValidEpisode(customNodes: brokenNodes),
      );
      expect(result.isValid, isFalse);
      expect(
        result.errors.map((e) => e.code),
        contains(StoryGraphErrorCode.missingTargetNode),
      );
    });

    test('EC-009: mendeteksi consequence tanpa feedback valid (missingFeedback)',
        () {
      final base = _buildMinimalValidEpisode();
      final brokenNodes = base.nodes.map((n) {
        if (n.nodeId == 'ep01_g13_con01_a') {
          return const ConsequenceNode(
            nodeId: 'ep01_g13_con01_a',
            speaker: 'Lala',
            text: 'Melompati feedback',
            feedbackNodeId: 'ep01_g13_ref01',
          );
        }
        return n;
      }).toList();

      final result = validator.validate(
        _buildMinimalValidEpisode(customNodes: brokenNodes),
      );
      expect(result.isValid, isFalse);
      expect(
        result.errors.map((e) => e.code),
        contains(StoryGraphErrorCode.missingFeedback),
      );
    });

    test('EC-010: mendeteksi dead-end yang tidak bisa mencapai ending', () {
      final base = _buildMinimalValidEpisode();
      final noEndingNodes =
          base.nodes.where((n) => n.nodeId != 'ep01_g13_end').toList();

      final result = validator.validate(
        _buildMinimalValidEpisode(customNodes: noEndingNodes),
      );
      expect(result.isValid, isFalse);
      expect(
        result.errors.map((e) => e.code),
        contains(StoryGraphErrorCode.deadEnd),
      );
    });

    test('EC-011: mendeteksi orphan node yang tidak terjangkau dari start', () {
      final base = _buildMinimalValidEpisode();
      final withOrphan = <StoryNode>[
        ...base.nodes,
        StorySceneNode(
          nodeId: 'ep01_g13_orphan',
          speaker: 'Narator',
          text: 'Node yatim',
          nextNodeId: 'ep01_g13_end',
        ),
      ];

      final result = validator.validate(
        _buildMinimalValidEpisode(customNodes: withOrphan),
      );
      expect(result.isValid, isFalse);
      expect(
        result.errors.map((e) => e.code),
        contains(StoryGraphErrorCode.orphanNode),
      );
    });

    test('EC-012: mendeteksi unintentional cycle (loop tak disengaja)', () {
      final base = _buildMinimalValidEpisode();
      final cyclicNodes = base.nodes.map((n) {
        if (n.nodeId == 'ep01_g13_fb01_a') {
          return FeedbackNode(
            nodeId: 'ep01_g13_fb01_a',
            title: 'Loop',
            message: 'Kembali ke choice tanpa allowCycle',
            safeAction: 'Aksi',
            learningObjectives: const ['LO-01'],
            nextNodeId: 'ep01_g13_ch01',
          );
        }
        return n;
      }).toList();

      final result = validator.validate(
        _buildMinimalValidEpisode(customNodes: cyclicNodes),
      );
      expect(result.isValid, isFalse);
      expect(
        result.errors.map((e) => e.code),
        contains(StoryGraphErrorCode.unintentionalCycle),
      );
    });

    test('EC-034: menolak konten draft atau review pada mode rilis', () {
      final draftEpisode = _buildMinimalValidEpisode(
        approvalStatus: ApprovalStatus.draft,
      );
      final reviewEpisode = _buildMinimalValidEpisode(
        approvalStatus: ApprovalStatus.review,
      );

      final draftResult =
          validator.validate(draftEpisode, requireApproved: true);
      final reviewResult =
          validator.validate(reviewEpisode, requireApproved: true);

      expect(draftResult.isValid, isFalse);
      expect(
        draftResult.errors.map((e) => e.code),
        contains(StoryGraphErrorCode.unapprovedContent),
      );
      expect(reviewResult.isValid, isFalse);
      expect(
        reviewResult.errors.map((e) => e.code),
        contains(StoryGraphErrorCode.unapprovedContent),
      );
    });

    test('mendukung intentional cycle (allowCycle: true) jika ada jalur ke ending',
        () {
      final base = _buildMinimalValidEpisode();
      final intentionalLoopNodes = base.nodes.map((n) {
        if (n.nodeId == 'ep01_g13_fb01_a') {
          return FeedbackNode(
            nodeId: 'ep01_g13_fb01_a',
            title: 'Retry aman',
            message: 'Coba pilihan lain',
            safeAction: 'Pilih langkah aman',
            learningObjectives: const ['LO-01'],
            nextNodeId: 'ep01_g13_ch01',
            allowCycle: true,
          );
        }
        return n;
      }).toList();

      final result = validator.validate(
        _buildMinimalValidEpisode(customNodes: intentionalLoopNodes),
      );
      expect(result.isValid, isTrue, reason: result.errors.toString());
    });

    test('mendukung isIntentionalRewind menuju choice, menolak rewind ke non-choice',
        () {
      final base = _buildMinimalValidEpisode();
      final validRewind = base.nodes.map((n) {
        if (n.nodeId == 'ep01_g13_fb01_a') {
          return FeedbackNode(
            nodeId: 'ep01_g13_fb01_a',
            title: 'Putar ulang',
            message: 'Coba lagi',
            safeAction: 'Pilih cara aman',
            learningObjectives: const ['LO-01'],
            nextNodeId: 'ep01_g13_ch01',
            isIntentionalRewind: true,
          );
        }
        return n;
      }).toList();
      final okRes = validator.validate(
        _buildMinimalValidEpisode(customNodes: validRewind),
      );
      expect(okRes.isValid, isTrue, reason: okRes.errors.toString());

      final invalidRewind = base.nodes.map((n) {
        if (n.nodeId == 'ep01_g13_fb01_a') {
          return FeedbackNode(
            nodeId: 'ep01_g13_fb01_a',
            title: 'Rewind salah target',
            message: 'Salah target',
            safeAction: 'Aksi',
            learningObjectives: const ['LO-01'],
            nextNodeId: 'ep01_g13_sc01',
            isIntentionalRewind: true,
          );
        }
        return n;
      }).toList();
      final badRes = validator.validate(
        _buildMinimalValidEpisode(customNodes: invalidRewind),
      );
      expect(badRes.isValid, isFalse);
      expect(
        badRes.errors.map((e) => e.code),
        contains(StoryGraphErrorCode.invalidEdgeType),
      );

      // Jika seluruh cabang choice hanya rewind tanpa jalan keluar ke ending -> deadEnd!
      final trappedRewind = base.nodes.map((n) {
        if (n is FeedbackNode) {
          return FeedbackNode(
            nodeId: n.nodeId,
            title: n.title,
            message: n.message,
            safeAction: n.safeAction,
            learningObjectives: n.learningObjectives,
            nextNodeId: 'ep01_g13_ch01',
            isIntentionalRewind: true,
          );
        }
        return n;
      }).toList();
      final deadRes = validator.validate(
        _buildMinimalValidEpisode(customNodes: trappedRewind),
      );
      expect(deadRes.isValid, isFalse);
      expect(
        deadRes.errors.map((e) => e.code),
        contains(StoryGraphErrorCode.deadEnd),
      );
    });

    test('mendeteksi LO root yang tidak tercakup & reflection opsional di ep01',
        () {
      final base = _buildMinimalValidEpisode(rootLos: const ['LO-01', 'LO-05']);
      final optionalRefNodes = base.nodes.map((n) {
        if (n is ReflectionNode) {
          return ReflectionNode(
            nodeId: n.nodeId,
            prompt: n.prompt,
            required: false,
            options: n.options,
            acknowledgementMessage: n.acknowledgementMessage,
            learningObjectives: n.learningObjectives,
            nextNodeId: n.nextNodeId,
          );
        }
        return n;
      }).toList();

      final result = validator.validate(
        _buildMinimalValidEpisode(
          customNodes: optionalRefNodes,
          rootLos: const ['LO-01', 'LO-05'],
        ),
      );
      expect(result.isValid, isFalse);
      expect(
        result.errors.map((e) => e.code),
        containsAll(<StoryGraphErrorCode>[
          StoryGraphErrorCode.optionalReflectionInEp01,
          StoryGraphErrorCode.uncoveredRootLearningObjective,
        ]),
      );
    });
  });
}
