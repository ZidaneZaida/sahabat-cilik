import 'dart:collection';

import 'package:flutter/foundation.dart';

import '../models/approval_status.dart';
import '../models/episode_definition.dart';
import '../models/story_node.dart';

/// Kode kesalahan terstruktur untuk hasil validasi *Story Graph*.
enum StoryGraphErrorCode {
  duplicateNodeId,
  duplicateChoiceId,
  invalidStartNode,
  missingTargetNode,
  invalidEdgeType,
  missingFeedback,
  deadEnd,
  orphanNode,
  unintentionalCycle,
  missingLearningObjectives,
  uncoveredRootLearningObjective,
  optionalReflectionInEp01,
  unapprovedContent,
  invalidShortText,
  invalidEmotionMaxSelect,
  invalidEmotionResponseKey,
  missingEmotionNotSureResponse,
  invalidSessionFlag,
  undefinedVariantFlag,
}

@immutable
final class StoryGraphValidationError {
  /// Membuat detail satu kesalahan validasi graf cerita dengan [code], pesan [message], dan [nodeId] terkait jika ada.
  const StoryGraphValidationError({
    required this.code,
    required this.message,
    this.nodeId,
  });

  final StoryGraphErrorCode code;
  final String message;
  final String? nodeId;

  /// Memformat kode kesalahan, identitas node terkait, dan pesan diagnostik menjadi string terbaca.
  @override
  String toString() =>
      'StoryGraphValidationError(${code.name}, node=$nodeId): $message';
}

@immutable
final class StoryGraphValidationResult {
  /// Membuat hasil validasi graf berisi daftar [errors] tak dapat diubah dan jumlah jalur selesai [totalPaths].
  StoryGraphValidationResult({
    required List<StoryGraphValidationError> errors,
    required this.totalPaths,
  }) : errors = List<StoryGraphValidationError>.unmodifiable(errors);

  final List<StoryGraphValidationError> errors;

  /// Jumlah jalur penyelesaian unik dari `startNodeId` ke `ending`
  /// (jalur maju tanpa menghitung ulang *intentional rewind loop*).
  final int totalPaths;

  /// Mengembalikan `true` jika seluruh aturan graf cerita terpenuhi tanpa satu pun kesalahan.
  bool get isValid => errors.isEmpty;
}

/// Validator otomatis *Story Graph* sesuai kontrak `STORY_GRAPH_AND_DATA_SCHEMA.md`
/// Bagian 3.3 (`EC-008`–`EC-012`, `EC-034`, `FR-ENG-002`, `FR-ENG-003`).
final class StoryGraphValidator {
  /// Membuat instansi validator *Story Graph* tanpa state internal (*stateless*).
  const StoryGraphValidator();

  static final RegExp _flagPattern = RegExp(r'^[a-z0-9_]+$');
  static const int _maxShortTextLength = 120;
  static const int _maxFlagLength = 32;
  static const int _maxFlagsPerTarget = 8;

  /// Memvalidasi seluruh aturan *Story Graph* pada [episode].
  ///
  /// Atur [requireApproved] ke `true` pada mode rilis (`EC-034`) agar konten
  /// berstatus `"draft"` atau `"review"` ditolak.
  StoryGraphValidationResult validate(
    EpisodeDefinition episode, {
    bool requireApproved = false,
  }) {
    final errors = <StoryGraphValidationError>[];

    // 1. Gerbang persetujuan rilis (EC-034 / FR-ENG-006).
    if (requireApproved && episode.approvalStatus != ApprovalStatus.approved) {
      errors.add(
        StoryGraphValidationError(
          code: StoryGraphErrorCode.unapprovedContent,
          message:
              'Episode ${episode.episodeId} berstatus "${episode.approvalStatus.wireValue}", '
              'wajib "approved" untuk mode rilis.',
        ),
      );
    }

    // 2. Keunikan nodeId.
    final nodeMap = <String, StoryNode>{};
    for (final node in episode.nodes) {
      if (nodeMap.containsKey(node.nodeId)) {
        errors.add(
          StoryGraphValidationError(
            code: StoryGraphErrorCode.duplicateNodeId,
            nodeId: node.nodeId,
            message: 'Duplikasi nodeId "${node.nodeId}".',
          ),
        );
      } else {
        nodeMap[node.nodeId] = node;
      }
    }

    // 3. Validitas startNodeId (harus ada dan bertipe intro).
    final startNode = nodeMap[episode.startNodeId];
    if (startNode == null) {
      errors.add(
        StoryGraphValidationError(
          code: StoryGraphErrorCode.invalidStartNode,
          nodeId: episode.startNodeId,
          message: 'startNodeId "${episode.startNodeId}" tidak ditemukan.',
        ),
      );
    } else if (startNode is! IntroNode) {
      errors.add(
        StoryGraphValidationError(
          code: StoryGraphErrorCode.invalidStartNode,
          nodeId: startNode.nodeId,
          message:
              'startNodeId "${startNode.nodeId}" harus bertipe intro, bukan ${startNode.type.wireValue}.',
        ),
      );
    }

    // 4. Validasi edge per tipe node, keunikan choiceId, kelengkapan feedback, dan LO.
    final adjacency = <String, List<String>>{};
    final forwardAdjacency = <String, List<String>>{};
    final endings = <String>[];
    final coveredLos = <String>{};

    for (final node in episode.nodes) {
      final outgoing = <String>[];
      final forwardOut = <String>[];
      switch (node) {
        case IntroNode():
          _validateTarget(
            node.nodeId,
            node.nextNodeId,
            nodeMap,
            outgoing,
            errors,
          );
          forwardOut.addAll(outgoing);
        case StorySceneNode():
          _validateTarget(
            node.nodeId,
            node.nextNodeId,
            nodeMap,
            outgoing,
            errors,
          );
          forwardOut.addAll(outgoing);
        case EmotionStickerNode():
          if (node.learningObjectives.isEmpty) {
            errors.add(
              StoryGraphValidationError(
                code: StoryGraphErrorCode.missingLearningObjectives,
                nodeId: node.nodeId,
                message:
                    'Node emotion_sticker "${node.nodeId}" wajib memiliki learningObjectives.',
              ),
            );
          } else {
            coveredLos.addAll(node.learningObjectives);
          }
          _validateTarget(
            node.nodeId,
            node.nextNodeId,
            nodeMap,
            outgoing,
            errors,
          );
          forwardOut.addAll(outgoing);
        case ClueHuntNode():
          if (node.learningObjectives.isEmpty) {
            errors.add(
              StoryGraphValidationError(
                code: StoryGraphErrorCode.missingLearningObjectives,
                nodeId: node.nodeId,
                message:
                    'Node clue_hunt "${node.nodeId}" wajib memiliki learningObjectives.',
              ),
            );
          } else {
            coveredLos.addAll(node.learningObjectives);
          }
          _validateTarget(
            node.nodeId,
            node.nextNodeId,
            nodeMap,
            outgoing,
            errors,
          );
          forwardOut.addAll(outgoing);
        case SentenceBuilderNode():
          if (node.learningObjectives.isEmpty) {
            errors.add(
              StoryGraphValidationError(
                code: StoryGraphErrorCode.missingLearningObjectives,
                nodeId: node.nodeId,
                message:
                    'Node sentence_builder "${node.nodeId}" wajib memiliki learningObjectives.',
              ),
            );
          } else {
            coveredLos.addAll(node.learningObjectives);
          }
          _validateTarget(
            node.nodeId,
            node.nextNodeId,
            nodeMap,
            outgoing,
            errors,
          );
          forwardOut.addAll(outgoing);
        case ChoiceNode():
          final seenChoiceIds = <String>{};
          for (final choice in node.choices) {
            if (!seenChoiceIds.add(choice.choiceId)) {
              errors.add(
                StoryGraphValidationError(
                  code: StoryGraphErrorCode.duplicateChoiceId,
                  nodeId: node.nodeId,
                  message:
                      'Duplikasi choiceId "${choice.choiceId}" pada ${node.nodeId}.',
                ),
              );
            }
            final target = nodeMap[choice.consequenceNodeId];
            if (target == null) {
              errors.add(
                StoryGraphValidationError(
                  code: StoryGraphErrorCode.missingTargetNode,
                  nodeId: node.nodeId,
                  message:
                      'Target consequence "${choice.consequenceNodeId}" tidak ditemukan (EC-008).',
                ),
              );
            } else if (target is! ConsequenceNode) {
              errors.add(
                StoryGraphValidationError(
                  code: StoryGraphErrorCode.invalidEdgeType,
                  nodeId: node.nodeId,
                  message:
                      'Pilihan "${choice.choiceId}" wajib menuju node consequence, bukan ${target.type.wireValue}.',
                ),
              );
            } else {
              outgoing.add(target.nodeId);
              forwardOut.add(target.nodeId);
            }
          }
        case ConsequenceNode():
          final target = nodeMap[node.feedbackNodeId];
          if (target == null) {
            errors.add(
              StoryGraphValidationError(
                code: StoryGraphErrorCode.missingFeedback,
                nodeId: node.nodeId,
                message:
                    'Target feedback "${node.feedbackNodeId}" tidak ditemukan (EC-009).',
              ),
            );
          } else if (target is! FeedbackNode) {
            errors.add(
              StoryGraphValidationError(
                code: StoryGraphErrorCode.missingFeedback,
                nodeId: node.nodeId,
                message:
                    'Node consequence "${node.nodeId}" wajib menuju node feedback, bukan ${target.type.wireValue} (EC-009).',
              ),
            );
          } else {
            outgoing.add(target.nodeId);
            forwardOut.add(target.nodeId);
          }
        case FeedbackNode():
          if (node.learningObjectives.isEmpty) {
            errors.add(
              StoryGraphValidationError(
                code: StoryGraphErrorCode.missingLearningObjectives,
                nodeId: node.nodeId,
                message:
                    'Node feedback "${node.nodeId}" wajib memiliki learningObjectives.',
              ),
            );
          } else {
            coveredLos.addAll(node.learningObjectives);
          }
          if (node.isIntentionalRewind) {
            final target = nodeMap[node.nextNodeId];
            if (target == null) {
              errors.add(
                StoryGraphValidationError(
                  code: StoryGraphErrorCode.missingTargetNode,
                  nodeId: node.nodeId,
                  message:
                      'Target rewind "${node.nextNodeId}" dari "${node.nodeId}" tidak ditemukan (EC-008).',
                ),
              );
            } else if (target is! ChoiceNode) {
              errors.add(
                StoryGraphValidationError(
                  code: StoryGraphErrorCode.invalidEdgeType,
                  nodeId: node.nodeId,
                  message:
                      'Feedback dengan isIntentionalRewind=true wajib mengarah kembali ke node choice, bukan ${target.type.wireValue}.',
                ),
              );
            } else {
              outgoing.add(target.nodeId);
              // Edge rewind sengaja tidak dimasukkan ke forwardOut agar hitungan jalur selesai tetap deterministik.
            }
          } else {
            _validateTarget(
              node.nodeId,
              node.nextNodeId,
              nodeMap,
              outgoing,
              errors,
            );
            if (!node.allowCycle) {
              forwardOut.addAll(outgoing);
            }
          }
        case ReflectionNode():
          if (episode.episodeId == 'ep01' && !node.required) {
            errors.add(
              StoryGraphValidationError(
                code: StoryGraphErrorCode.optionalReflectionInEp01,
                nodeId: node.nodeId,
                message: 'Node reflection pada Episode 01 wajib required=true.',
              ),
            );
          }
          if (node.learningObjectives.isEmpty) {
            errors.add(
              StoryGraphValidationError(
                code: StoryGraphErrorCode.missingLearningObjectives,
                nodeId: node.nodeId,
                message:
                    'Node reflection "${node.nodeId}" wajib memiliki learningObjectives.',
              ),
            );
          } else {
            coveredLos.addAll(node.learningObjectives);
          }
          final target = nodeMap[node.nextNodeId];
          if (target == null) {
            errors.add(
              StoryGraphValidationError(
                code: StoryGraphErrorCode.missingTargetNode,
                nodeId: node.nodeId,
                message:
                    'Target ending "${node.nextNodeId}" dari reflection tidak ditemukan (EC-008).',
              ),
            );
          } else if (target is! EndingNode) {
            errors.add(
              StoryGraphValidationError(
                code: StoryGraphErrorCode.invalidEdgeType,
                nodeId: node.nodeId,
                message:
                    'Node reflection "${node.nodeId}" wajib mengarah ke ending, bukan ${target.type.wireValue}.',
              ),
            );
          } else {
            outgoing.add(target.nodeId);
            forwardOut.add(target.nodeId);
          }
        case EndingNode():
          endings.add(node.nodeId);
          if (node.learningObjectives.isEmpty) {
            errors.add(
              StoryGraphValidationError(
                code: StoryGraphErrorCode.missingLearningObjectives,
                nodeId: node.nodeId,
                message:
                    'Node ending "${node.nodeId}" wajib memiliki learningObjectives.',
              ),
            );
          } else {
            coveredLos.addAll(node.learningObjectives);
          }
      }
      adjacency[node.nodeId] = outgoing;
      forwardAdjacency[node.nodeId] = node.allowCycle
          ? const <String>[]
          : forwardOut;
    }

    // 5. Deteksi orphan / unreachable nodes melalui BFS dari startNodeId (EC-011).
    final reachableFromStart = <String>{};
    if (startNode != null) {
      final queue = Queue<String>()..add(startNode.nodeId);
      reachableFromStart.add(startNode.nodeId);
      while (queue.isNotEmpty) {
        final current = queue.removeFirst();
        for (final next in adjacency[current] ?? const <String>[]) {
          if (reachableFromStart.add(next)) {
            queue.add(next);
          }
        }
      }
      for (final node in episode.nodes) {
        if (!reachableFromStart.contains(node.nodeId)) {
          errors.add(
            StoryGraphValidationError(
              code: StoryGraphErrorCode.orphanNode,
              nodeId: node.nodeId,
              message:
                  'Node "${node.nodeId}" tidak terjangkau dari startNodeId (EC-011).',
            ),
          );
        }
      }
    }

    // 6. Deteksi dead-end melalui reverse BFS dari seluruh ending (EC-010).
    final reverseAdj = <String, List<String>>{
      for (final id in nodeMap.keys) id: <String>[],
    };
    for (final entry in adjacency.entries) {
      for (final target in entry.value) {
        reverseAdj[target]?.add(entry.key);
      }
    }
    final canReachEnding = <String>{...endings};
    final revQueue = Queue<String>()..addAll(endings);
    while (revQueue.isNotEmpty) {
      final current = revQueue.removeFirst();
      for (final prev in reverseAdj[current] ?? const <String>[]) {
        if (canReachEnding.add(prev)) {
          revQueue.add(prev);
        }
      }
    }
    for (final node in episode.nodes) {
      if (!canReachEnding.contains(node.nodeId)) {
        errors.add(
          StoryGraphValidationError(
            code: StoryGraphErrorCode.deadEnd,
            nodeId: node.nodeId,
            message:
                'Node "${node.nodeId}" tidak memiliki jalur menuju ending (EC-010).',
          ),
        );
      }
    }

    // 7. Deteksi unintentional cycle menggunakan DFS 3-warna (EC-012).
    // 0 = unvisited, 1 = visiting (on stack), 2 = visited.
    final color = <String, int>{for (final id in nodeMap.keys) id: 0};

    void dfsCycle(String nodeId) {
      color[nodeId] = 1;
      for (final next in adjacency[nodeId] ?? const <String>[]) {
        final nextColor = color[next] ?? 0;
        if (nextColor == 1) {
          final sourceNode = nodeMap[nodeId];
          final isRewindEdge =
              sourceNode is FeedbackNode && sourceNode.isIntentionalRewind;
          final isIntentional =
              isRewindEdge || (sourceNode?.allowCycle ?? false);
          if (!isIntentional) {
            errors.add(
              StoryGraphValidationError(
                code: StoryGraphErrorCode.unintentionalCycle,
                nodeId: nodeId,
                message:
                    'Siklus tak disengaja terdeteksi dari "$nodeId" ke "$next" (EC-012).',
              ),
            );
          }
        } else if (nextColor == 0) {
          dfsCycle(next);
        }
      }
      color[nodeId] = 2;
    }

    if (startNode != null && color[startNode.nodeId] == 0) {
      dfsCycle(startNode.nodeId);
    }
    for (final id in nodeMap.keys) {
      if (color[id] == 0) {
        dfsCycle(id);
      }
    }

    // 8. Cakupan Learning Objectives root episode.
    for (final lo in episode.learningObjectives) {
      if (!coveredLos.contains(lo)) {
        errors.add(
          StoryGraphValidationError(
            code: StoryGraphErrorCode.uncoveredRootLearningObjective,
            message:
                'Learning objective "$lo" tidak tercakup pada node edukatif/feedback/reflection/ending mana pun.',
          ),
        );
      }
    }

    // 8b. Validasi aturan Schema v2 (shortText, emotion board, setFlags, variants).
    _validateSchemaV2Rules(episode, errors);

    // 9. Hitung total jalur penyelesaian unik (graf maju bebas loop rewind).
    var totalPaths = 0;
    if (errors.isEmpty && startNode != null) {
      final memo = <String, int>{};
      final visiting = <String>{};
      int countPaths(String id) {
        if (memo.containsKey(id)) return memo[id]!;
        if (endings.contains(id)) return 1;
        if (!visiting.add(id)) return 0;
        var sum = 0;
        for (final next in forwardAdjacency[id] ?? const <String>[]) {
          sum += countPaths(next);
        }
        visiting.remove(id);
        memo[id] = sum;
        return sum;
      }

      totalPaths = countPaths(startNode.nodeId);
    }

    return StoryGraphValidationResult(errors: errors, totalPaths: totalPaths);
  }

  /// Memvalidasi seluruh aturan Schema v2 pada [episode], termasuk batas `shortText`,
  /// `maxSelect`, kunci `responses`, kelengkapan `notSure`, format `setFlags`, serta
  /// ketersediaan flag untuk seluruh `variants[].showIf.flag`.
  void _validateSchemaV2Rules(
    EpisodeDefinition episode,
    List<StoryGraphValidationError> errors,
  ) {
    final definedFlags = <String>{};

    // Kumpulkan dan validasi seluruh setFlags dari node serta opsi pilihan.
    for (final node in episode.nodes) {
      _validateFlagList(
        nodeId: node.nodeId,
        fieldPath: 'setFlags',
        flags: node.setFlags,
        definedFlags: definedFlags,
        errors: errors,
      );
      if (node is ChoiceNode) {
        for (var i = 0; i < node.choices.length; i++) {
          _validateFlagList(
            nodeId: node.nodeId,
            fieldPath: 'choices[$i].setFlags',
            flags: node.choices[i].setFlags,
            definedFlags: definedFlags,
            errors: errors,
          );
        }
      }
    }

    // Validasi aturan spesifik per tipe node.
    for (final node in episode.nodes) {
      final String? nodeShortText = switch (node) {
        IntroNode(:final shortText) => shortText,
        StorySceneNode(:final shortText) => shortText,
        ChoiceNode(:final shortText) => shortText,
        ConsequenceNode(:final shortText) => shortText,
        FeedbackNode(:final shortText) => shortText,
        EmotionStickerNode(:final shortText) => shortText,
        ClueHuntNode(:final shortText) => shortText,
        SentenceBuilderNode(:final shortText) => shortText,
        ReflectionNode(:final shortText) => shortText,
        EndingNode() => null,
      };
      if (nodeShortText != null) {
        _validateShortText(
          nodeId: node.nodeId,
          fieldPath: 'shortText',
          shortText: nodeShortText,
          errors: errors,
        );
      }

      if (node is EmotionStickerNode) {
        _validateEmotionBoardV2(node, errors);
      }

      final List<StoryTextVariant> variants = switch (node) {
        StorySceneNode(:final variants) => variants,
        ConsequenceNode(:final variants) => variants,
        FeedbackNode(:final variants) => variants,
        _ => const <StoryTextVariant>[],
      };
      for (var i = 0; i < variants.length; i++) {
        final variant = variants[i];
        if (variant.shortText != null) {
          _validateShortText(
            nodeId: node.nodeId,
            fieldPath: 'variants[$i].shortText',
            shortText: variant.shortText!,
            errors: errors,
          );
        }
        final flag = variant.showIf.flag;
        if (flag.length > _maxFlagLength || !_flagPattern.hasMatch(flag)) {
          errors.add(
            StoryGraphValidationError(
              code: StoryGraphErrorCode.invalidSessionFlag,
              nodeId: node.nodeId,
              message:
                  'Node "${node.nodeId}" field variants[$i].showIf.flag "$flag" harus snake_case maksimal $_maxFlagLength karakter.',
            ),
          );
        } else if (!definedFlags.contains(flag)) {
          errors.add(
            StoryGraphValidationError(
              code: StoryGraphErrorCode.undefinedVariantFlag,
              nodeId: node.nodeId,
              message:
                  'Node "${node.nodeId}" field variants[$i].showIf.flag "$flag" tidak pernah diset oleh setFlags mana pun di episode ini.',
            ),
          );
        }
      }
    }
  }

  /// Memvalidasi batas panjang dan isi teks singkat [shortText] pada [nodeId].
  void _validateShortText({
    required String nodeId,
    required String fieldPath,
    required String shortText,
    required List<StoryGraphValidationError> errors,
  }) {
    if (shortText.trim().isEmpty || shortText.length > _maxShortTextLength) {
      errors.add(
        StoryGraphValidationError(
          code: StoryGraphErrorCode.invalidShortText,
          nodeId: nodeId,
          message:
              'Node "$nodeId" field $fieldPath harus non-kosong dan maksimal $_maxShortTextLength karakter.',
        ),
      );
    }
  }

  /// Memvalidasi batas jumlah dan format daftar [flags] pada [nodeId] sambil mendaftarkan flag valid ke [definedFlags].
  void _validateFlagList({
    required String nodeId,
    required String fieldPath,
    required List<String> flags,
    required Set<String> definedFlags,
    required List<StoryGraphValidationError> errors,
  }) {
    if (flags.length > _maxFlagsPerTarget) {
      errors.add(
        StoryGraphValidationError(
          code: StoryGraphErrorCode.invalidSessionFlag,
          nodeId: nodeId,
          message:
              'Node "$nodeId" field $fieldPath melebihi batas maksimal $_maxFlagsPerTarget flag.',
        ),
      );
    }
    for (var i = 0; i < flags.length; i++) {
      final flag = flags[i];
      if (flag.length > _maxFlagLength || !_flagPattern.hasMatch(flag)) {
        errors.add(
          StoryGraphValidationError(
            code: StoryGraphErrorCode.invalidSessionFlag,
            nodeId: nodeId,
            message:
                'Node "$nodeId" field $fieldPath[$i] "$flag" harus snake_case maksimal $_maxFlagLength karakter.',
          ),
        );
      } else {
        definedFlags.add(flag);
      }
    }
  }

  /// Memvalidasi konfigurasi Schema v2 pada [EmotionStickerNode] (`maxSelect`, `notSure`, dan `responses`).
  void _validateEmotionBoardV2(
    EmotionStickerNode node,
    List<StoryGraphValidationError> errors,
  ) {
    final stickerIds = <String>{for (final s in node.stickers) s.id};
    final responses = node.responses;

    if (node.maxSelect < 1 || node.maxSelect > 2) {
      errors.add(
        StoryGraphValidationError(
          code: StoryGraphErrorCode.invalidEmotionMaxSelect,
          nodeId: node.nodeId,
          message:
              'Node "${node.nodeId}" field maxSelect (${node.maxSelect}) harus bernilai 1 atau 2.',
        ),
      );
    } else if (node.maxSelect == 2) {
      final hasPair = responses != null && responses.pair.isNotEmpty;
      final hasOtherPair =
          responses?.otherPair != null &&
          responses!.otherPair!.trim().isNotEmpty;
      if (!hasPair && !hasOtherPair) {
        errors.add(
          StoryGraphValidationError(
            code: StoryGraphErrorCode.invalidEmotionMaxSelect,
            nodeId: node.nodeId,
            message:
                'Node "${node.nodeId}" dengan maxSelect=2 wajib menyediakan responses.pair atau responses.otherPair.',
          ),
        );
      }
    }

    if (node.notSure != null) {
      if (stickerIds.contains(node.notSure!.id)) {
        errors.add(
          StoryGraphValidationError(
            code: StoryGraphErrorCode.missingEmotionNotSureResponse,
            nodeId: node.nodeId,
            message:
                'Node "${node.nodeId}" field notSure.id "${node.notSure!.id}" bentrok dengan id stiker yang sudah ada.',
          ),
        );
      }
      final notSureResp = responses?.notSure;
      if (notSureResp == null || notSureResp.trim().isEmpty) {
        errors.add(
          StoryGraphValidationError(
            code: StoryGraphErrorCode.missingEmotionNotSureResponse,
            nodeId: node.nodeId,
            message:
                'Node "${node.nodeId}" memiliki opsi notSure sehingga wajib menyediakan responses.notSure.',
          ),
        );
      }
    }

    if (responses != null) {
      for (final singleKey in responses.single.keys) {
        if (!stickerIds.contains(singleKey)) {
          errors.add(
            StoryGraphValidationError(
              code: StoryGraphErrorCode.invalidEmotionResponseKey,
              nodeId: node.nodeId,
              message:
                  'Node "${node.nodeId}" field responses.single merujuk id stiker tidak dikenal "$singleKey".',
            ),
          );
        }
      }
      for (final pairKey in responses.pair.keys) {
        final parts = pairKey.split('+');
        final isValidFormat =
            parts.length == 2 &&
            parts[0].isNotEmpty &&
            parts[1].isNotEmpty &&
            parts[0] != parts[1] &&
            stickerIds.contains(parts[0]) &&
            stickerIds.contains(parts[1]) &&
            parts[0].compareTo(parts[1]) < 0;
        if (!isValidFormat) {
          errors.add(
            StoryGraphValidationError(
              code: StoryGraphErrorCode.invalidEmotionResponseKey,
              nodeId: node.nodeId,
              message:
                  'Node "${node.nodeId}" field responses.pair memiliki key tidak valid "$pairKey" (wajib dua id stiker berbeda dalam urutan ordinal "idA+idB").',
            ),
          );
        }
      }
    }
  }

  /// Memastikan [targetNodeId] dari [sourceNodeId] terdaftar di [nodeMap]; menambahkan ke [outgoing] atau mencatat galat ke [errors].
  void _validateTarget(
    String sourceNodeId,
    String targetNodeId,
    Map<String, StoryNode> nodeMap,
    List<String> outgoing,
    List<StoryGraphValidationError> errors,
  ) {
    if (!nodeMap.containsKey(targetNodeId)) {
      errors.add(
        StoryGraphValidationError(
          code: StoryGraphErrorCode.missingTargetNode,
          nodeId: sourceNodeId,
          message:
              'Target node "$targetNodeId" dari "$sourceNodeId" tidak ditemukan (EC-008).',
        ),
      );
    } else {
      outgoing.add(targetNodeId);
    }
  }
}
