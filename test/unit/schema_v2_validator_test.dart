import 'package:flutter_test/flutter_test.dart';
import 'package:sahabat_cilik/game_engine/models/approval_status.dart';
import 'package:sahabat_cilik/game_engine/models/episode_definition.dart';
import 'package:sahabat_cilik/game_engine/models/grade_track.dart';
import 'package:sahabat_cilik/game_engine/models/story_node.dart';
import 'package:sahabat_cilik/game_engine/validator/story_graph_validator.dart';

EpisodeDefinition _buildValidV2Episode({List<StoryNode>? customNodes}) {
  final nodes =
      customNodes ??
      <StoryNode>[
        const IntroNode(
          nodeId: 'ep02_g13_intro',
          title: 'Intro V2',
          objectiveSummary: 'Tujuan belajar',
          text: 'Bima melihat teman baru duduk sendiri.',
          shortText: 'Teman baru duduk sendiri.',
          setFlags: <String>['met_friend'],
          nextNodeId: 'ep02_g13_es01',
        ),
        EmotionStickerNode(
          nodeId: 'ep02_g13_es01',
          prompt: 'Apa yang dirasakan teman baru itu?',
          shortText: 'Apa perasaan teman baru?',
          targetCharacterId: 'lala',
          stickers: const <EmotionStickerOption>[
            EmotionStickerOption(
              id: 'sedih',
              label: 'Sedih',
              emojiKey: 'sad_face',
              isExpected: true,
              reactionText: 'Ia tampak sedih.',
            ),
            EmotionStickerOption(
              id: 'takut',
              label: 'Takut',
              emojiKey: 'scared_face',
              isExpected: true,
              reactionText: 'Ia tampak cemas.',
            ),
            EmotionStickerOption(
              id: 'senang',
              label: 'Senang',
              emojiKey: 'happy_face',
              isExpected: false,
              reactionText: 'Ia tampak ragu.',
            ),
          ],
          maxSelect: 2,
          notSure: const EmotionNotSureOption(
            id: 'belum_tahu',
            label: 'Aku belum tahu',
          ),
          responses: const EmotionResponsesConfig(
            single: <String, String>{'sedih': 'Ia mungkin merasa sedih.'},
            pair: <String, String>{
              'sedih+takut': 'Perasaan bisa bercampur antara sedih dan takut.',
            },
            otherPair: 'Seseorang bisa merasakan dua hal sekaligus.',
            notSure: 'Tidak apa-apa kalau belum yakin, mari amati bersama.',
          ),
          learningObjectives: const <String>['LO-01'],
          nextNodeId: 'ep02_g13_ch01',
        ),
        ChoiceNode(
          nodeId: 'ep02_g13_ch01',
          prompt: 'Apa yang kamu lakukan?',
          choices: const <StoryChoice>[
            StoryChoice(
              choiceId: 'a',
              label: 'Ajak duduk bersama',
              consequenceNodeId: 'ep02_g13_con01_a',
              setFlags: <String>['invited_friend'],
            ),
            StoryChoice(
              choiceId: 'b',
              label: 'Panggil Bu Sari',
              consequenceNodeId: 'ep02_g13_con01_b',
            ),
          ],
        ),
        const ConsequenceNode(
          nodeId: 'ep02_g13_con01_a',
          speaker: 'Lala',
          text: 'Teman baru merasa lebih tenang.',
          feedbackNodeId: 'ep02_g13_fb01_a',
          variants: <StoryTextVariant>[
            StoryTextVariant(
              showIf: StoryFlagCondition(flag: 'invited_friend'),
              text: 'Karena kamu mengajaknya, ia tersenyum hangat.',
              shortText: 'Ia tersenyum hangat padamu.',
            ),
          ],
        ),
        FeedbackNode(
          nodeId: 'ep02_g13_fb01_a',
          title: 'Langkah Hangat',
          message: 'Menemani teman menumbuhkan rasa aman.',
          safeAction: 'Sapa teman dengan ramah.',
          learningObjectives: const <String>['LO-01'],
          nextNodeId: 'ep02_g13_ref01',
          variants: const <StoryTextVariant>[
            StoryTextVariant(
              showIf: StoryFlagCondition(flag: 'met_friend'),
              text: 'Kamu peduli sejak pertama bertemu teman baru.',
            ),
          ],
        ),
        const ConsequenceNode(
          nodeId: 'ep02_g13_con01_b',
          speaker: 'Bu Sari',
          text: 'Bu Sari membantu berkenalan.',
          feedbackNodeId: 'ep02_g13_fb01_b',
        ),
        FeedbackNode(
          nodeId: 'ep02_g13_fb01_b',
          title: 'Cari Bantuan',
          message: 'Meminta bantuan guru adalah langkah bijak.',
          safeAction: 'Cerita pada guru saat ragu.',
          learningObjectives: const <String>['LO-08'],
          nextNodeId: 'ep02_g13_ref01',
        ),
        ReflectionNode(
          nodeId: 'ep02_g13_ref01',
          prompt: 'Siapa yang siap membantumu?',
          required: true,
          options: const <ReflectionOption>[
            ReflectionOption(optionId: 'guru', label: 'Guru'),
          ],
          acknowledgementMessage: 'Guru selalu siap membantu.',
          learningObjectives: const <String>['LO-08'],
          nextNodeId: 'ep02_g13_end',
        ),
        EndingNode(
          nodeId: 'ep02_g13_end',
          title: 'Selesai',
          summaryPoints: const <String>['Kita saling menjaga.'],
          helpExampleSentence: 'Bu Sari, aku mau cerita.',
          rewardId: 'badge_ep02_sahabat_ramah',
          rewardTitle: 'Lencana Sahabat Ramah',
          learningObjectives: const <String>['LO-01', 'LO-08'],
        ),
      ];

  return EpisodeDefinition(
    schemaVersion: 2,
    episodeId: 'ep02',
    gradeTrack: GradeTrack.grade13,
    title: 'Episode V2 Uji',
    summary: 'Ringkasan episode v2.',
    contentVersion: 1,
    approvalStatus: ApprovalStatus.approved,
    startNodeId: 'ep02_g13_intro',
    learningObjectives: const <String>['LO-01', 'LO-08'],
    nodes: nodes,
  );
}

List<StoryNode> _replaceNode(
  EpisodeDefinition episode,
  String nodeId,
  StoryNode replacement,
) {
  return episode.nodes
      .map((n) => n.nodeId == nodeId ? replacement : n)
      .toList();
}

void main() {
  const validator = StoryGraphValidator();

  group('StoryGraphValidator — Schema v2 rules', () {
    test('episode v2 lengkap dan sah lolos validasi dengan 2 jalur', () {
      final result = validator.validate(_buildValidV2Episode());
      expect(result.isValid, isTrue, reason: result.errors.toString());
      expect(result.totalPaths, 2);
    });

    test('maxSelect == 2 tanpa pair dan tanpa otherPair ditolak menyebut nodeId & field', () {
      final base = _buildValidV2Episode();
      final orig = base.nodeById('ep02_g13_es01') as EmotionStickerNode;
      final broken = EmotionStickerNode(
        nodeId: orig.nodeId,
        prompt: orig.prompt,
        targetCharacterId: orig.targetCharacterId,
        stickers: orig.stickers,
        maxSelect: 2,
        responses: const EmotionResponsesConfig(
          single: <String, String>{'sedih': 'Sedih.'},
        ),
        learningObjectives: orig.learningObjectives,
        nextNodeId: orig.nextNodeId,
      );

      final result = validator.validate(
        _buildValidV2Episode(
          customNodes: _replaceNode(base, orig.nodeId, broken),
        ),
      );
      expect(result.isValid, isFalse);
      expect(
        result.errors.map((e) => e.code),
        contains(StoryGraphErrorCode.invalidEmotionMaxSelect),
      );
      final err = result.errors.firstWhere(
        (e) => e.code == StoryGraphErrorCode.invalidEmotionMaxSelect,
      );
      expect(err.nodeId, 'ep02_g13_es01');
      expect(
        err.message,
        allOf(contains('ep02_g13_es01'), contains('maxSelect')),
      );
    });

    test('maxSelect == 2 dengan otherPair saja (tanpa pair) tetap valid', () {
      final base = _buildValidV2Episode();
      final orig = base.nodeById('ep02_g13_es01') as EmotionStickerNode;
      final withOtherOnly = EmotionStickerNode(
        nodeId: orig.nodeId,
        prompt: orig.prompt,
        targetCharacterId: orig.targetCharacterId,
        stickers: orig.stickers,
        maxSelect: 2,
        responses: const EmotionResponsesConfig(
          otherPair: 'Dua perasaan bisa muncul bersamaan.',
        ),
        learningObjectives: orig.learningObjectives,
        nextNodeId: orig.nextNodeId,
      );

      final result = validator.validate(
        _buildValidV2Episode(
          customNodes: _replaceNode(base, orig.nodeId, withOtherOnly),
        ),
      );
      expect(result.isValid, isTrue, reason: result.errors.toString());
    });

    test('responses.pair menolak key tidak dikenal, duplikat, atau urutan non-ordinal ASCII', () {
      final invalidKeys = <String>[
        'sedih+tidak_ada',
        'sedih+sedih',
        'takut+sedih', // salah urutan ASCII: 'sedih' < 'takut'
        'sedih',
        'sedih+senang+takut',
      ];

      for (final badKey in invalidKeys) {
        final base = _buildValidV2Episode();
        final orig = base.nodeById('ep02_g13_es01') as EmotionStickerNode;
        final broken = EmotionStickerNode(
          nodeId: orig.nodeId,
          prompt: orig.prompt,
          targetCharacterId: orig.targetCharacterId,
          stickers: orig.stickers,
          maxSelect: 2,
          responses: EmotionResponsesConfig(
            pair: <String, String>{badKey: 'Teks pasangan.'},
          ),
          learningObjectives: orig.learningObjectives,
          nextNodeId: orig.nextNodeId,
        );

        final result = validator.validate(
          _buildValidV2Episode(
            customNodes: _replaceNode(base, orig.nodeId, broken),
          ),
        );
        expect(result.isValid, isFalse, reason: 'Harus menolak pair "$badKey"');
        final err = result.errors.firstWhere(
          (e) => e.code == StoryGraphErrorCode.invalidEmotionResponseKey,
        );
        expect(err.nodeId, 'ep02_g13_es01');
        expect(
          err.message,
          allOf(contains('ep02_g13_es01'), contains('responses.pair')),
        );
      }
    });

    test('responses.single menolak stickerId yang tidak terdaftar', () {
      final base = _buildValidV2Episode();
      final orig = base.nodeById('ep02_g13_es01') as EmotionStickerNode;
      final broken = EmotionStickerNode(
        nodeId: orig.nodeId,
        prompt: orig.prompt,
        targetCharacterId: orig.targetCharacterId,
        stickers: orig.stickers,
        responses: const EmotionResponsesConfig(
          single: <String, String>{'marah': 'Tidak ada stiker marah.'},
        ),
        learningObjectives: orig.learningObjectives,
        nextNodeId: orig.nextNodeId,
      );

      final result = validator.validate(
        _buildValidV2Episode(
          customNodes: _replaceNode(base, orig.nodeId, broken),
        ),
      );
      expect(result.isValid, isFalse);
      final err = result.errors.firstWhere(
        (e) => e.code == StoryGraphErrorCode.invalidEmotionResponseKey,
      );
      expect(err.nodeId, 'ep02_g13_es01');
      expect(
        err.message,
        allOf(contains('ep02_g13_es01'), contains('responses.single')),
      );
    });

    test(
      'notSure mewajibkan responses.notSure dan menolak id bentrok stiker',
      () {
        final base = _buildValidV2Episode();
        final orig = base.nodeById('ep02_g13_es01') as EmotionStickerNode;

        final missingResp = EmotionStickerNode(
          nodeId: orig.nodeId,
          prompt: orig.prompt,
          targetCharacterId: orig.targetCharacterId,
          stickers: orig.stickers,
          notSure: const EmotionNotSureOption(
            id: 'belum_tahu',
            label: 'Aku belum tahu',
          ),
          learningObjectives: orig.learningObjectives,
          nextNodeId: orig.nextNodeId,
        );
        final resMissing = validator.validate(
          _buildValidV2Episode(
            customNodes: _replaceNode(base, orig.nodeId, missingResp),
          ),
        );
        expect(resMissing.isValid, isFalse);
        final errMissing = resMissing.errors.firstWhere(
          (e) => e.code == StoryGraphErrorCode.missingEmotionNotSureResponse,
        );
        expect(errMissing.nodeId, 'ep02_g13_es01');
        expect(
          errMissing.message,
          allOf(contains('ep02_g13_es01'), contains('responses.notSure')),
        );

        final collidingId = EmotionStickerNode(
          nodeId: orig.nodeId,
          prompt: orig.prompt,
          targetCharacterId: orig.targetCharacterId,
          stickers: orig.stickers,
          notSure: const EmotionNotSureOption(
            id: 'sedih',
            label: 'Aku belum tahu',
          ),
          responses: const EmotionResponsesConfig(
            notSure: 'Tidak apa-apa kalau belum tahu.',
          ),
          learningObjectives: orig.learningObjectives,
          nextNodeId: orig.nextNodeId,
        );
        final resCollide = validator.validate(
          _buildValidV2Episode(
            customNodes: _replaceNode(base, orig.nodeId, collidingId),
          ),
        );
        expect(resCollide.isValid, isFalse);
        expect(
          resCollide.errors.map((e) => e.code),
          contains(StoryGraphErrorCode.missingEmotionNotSureResponse),
        );
      },
    );

    test(
      'showIf.flag yang tidak pernah diset setFlags di episode sama ditolak',
      () {
        final base = _buildValidV2Episode();
        final orig = base.nodeById('ep02_g13_con01_a') as ConsequenceNode;
        final broken = ConsequenceNode(
          nodeId: orig.nodeId,
          speaker: orig.speaker,
          text: orig.text,
          feedbackNodeId: orig.feedbackNodeId,
          variants: const <StoryTextVariant>[
            StoryTextVariant(
              showIf: StoryFlagCondition(flag: 'flag_tidak_pernah_ada'),
              text: 'Varian yatim.',
            ),
          ],
        );

        final result = validator.validate(
          _buildValidV2Episode(
            customNodes: _replaceNode(base, orig.nodeId, broken),
          ),
        );
        expect(result.isValid, isFalse);
        final err = result.errors.firstWhere(
          (e) => e.code == StoryGraphErrorCode.undefinedVariantFlag,
        );
        expect(err.nodeId, 'ep02_g13_con01_a');
        expect(
          err.message,
          allOf(contains('ep02_g13_con01_a'), contains('variants')),
        );
      },
    );

    test('batas shortText > 120 dan setFlags > 8 / format invalid juga dijaga validator', () {
      final base = _buildValidV2Episode();
      final origIntro = base.nodeById('ep02_g13_intro') as IntroNode;
      final brokenIntro = IntroNode(
        nodeId: origIntro.nodeId,
        title: origIntro.title,
        objectiveSummary: origIntro.objectiveSummary,
        text: origIntro.text,
        shortText: 'x' * 121,
        setFlags: List<String>.generate(9, (i) => 'flag_$i')..add('met_friend'),
        nextNodeId: origIntro.nextNodeId,
      );

      final result = validator.validate(
        _buildValidV2Episode(
          customNodes: _replaceNode(base, origIntro.nodeId, brokenIntro),
        ),
      );
      expect(result.isValid, isFalse);
      expect(
        result.errors.map((e) => e.code),
        containsAll(<StoryGraphErrorCode>[
          StoryGraphErrorCode.invalidShortText,
          StoryGraphErrorCode.invalidSessionFlag,
        ]),
      );
    });

    test('dead end dan orphan node tetap terdeteksi pada episode v2', () {
      final base = _buildValidV2Episode();
      final withOrphan = <StoryNode>[
        ...base.nodes,
        StorySceneNode(
          nodeId: 'ep02_g13_orphan',
          speaker: 'Narator',
          text: 'Adegan tidak terjangkau.',
          nextNodeId: 'ep02_g13_end',
        ),
      ];
      final result = validator.validate(
        _buildValidV2Episode(customNodes: withOrphan),
      );
      expect(result.isValid, isFalse);
      expect(
        result.errors.map((e) => e.code),
        contains(StoryGraphErrorCode.orphanNode),
      );
    });
  });
}
