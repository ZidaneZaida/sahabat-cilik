import 'dart:convert';

import '../models/approval_status.dart';
import '../models/episode_definition.dart';
import '../models/grade_track.dart';
import '../models/story_node.dart';

/// Pengecualian terstruktur ketika JSON episode melanggar skema *allowlist*.
final class EpisodeParseException implements Exception {
  /// Membuat pengecualian parsing berisi daftar pesan kesalahan validasi [errors].
  const EpisodeParseException(this.errors);

  final List<String> errors;

  /// Menggabungkan seluruh pesan kesalahan parsing menjadi representasi string diagnostik.
  @override
  String toString() => 'EpisodeParseException(${errors.join('; ')})';
}

/// Parser JSON episode lokal dengan validasi *allowlist* ketat sesuai
/// `docs/architecture/STORY_GRAPH_AND_DATA_SCHEMA.md` (`contentVersion: 2`).
final class EpisodeJsonParser {
  /// Membuat instansi parser JSON episode tanpa state internal (*stateless*).
  const EpisodeJsonParser();

  static final RegExp _snakeIdPattern = RegExp(r'^[a-z0-9_]+$');
  static final RegExp _choiceIdPattern = RegExp(r'^[a-z]$');
  static final RegExp _loPattern = RegExp(r'^LO-0[1-8]$');

  static const int maxShortTextLength = 120;
  static const int maxFlagLength = 32;
  static const int maxFlagsPerTarget = 8;

  static const Set<String> _commonNodeKeys = <String>{
    'nodeId',
    'type',
    'allowCycle',
    'assetId',
    'heartWeather',
    'activeSpeaker',
  };

  static const Set<String> _allowedRootKeys = <String>{
    'schemaVersion',
    'episodeId',
    'gradeTrack',
    'title',
    'summary',
    'contentVersion',
    'approvalStatus',
    'startNodeId',
    'learningObjectives',
    'nodes',
  };

  static const Set<String> _v2FlagOnlyKeys = <String>{'setFlags'};
  static const Set<String> _v2ShortAndFlagKeys = <String>{
    'shortText',
    'setFlags',
  };
  static const Set<String> _v2VariantNodeKeys = <String>{
    'shortText',
    'setFlags',
    'variants',
  };
  static const Set<String> _v2EmotionStickerKeys = <String>{
    'shortText',
    'setFlags',
    'maxSelect',
    'notSure',
    'responses',
  };

  static const Set<String> _allowedNotSureKeys = <String>{
    'id',
    'label',
    'shortLabel',
  };

  static const Set<String> _allowedResponsesKeys = <String>{
    'single',
    'pair',
    'otherPair',
    'notSure',
  };

  static const Set<String> _allowedVariantKeys = <String>{
    'showIf',
    'text',
    'shortText',
  };

  static const Set<String> _allowedShowIfKeys = <String>{'flag', 'value'};

  static final Set<String> _allowedIntroKeys = <String>{
    ..._commonNodeKeys,
    'title',
    'objectiveSummary',
    'text',
    'nextNodeId',
    'speaker',
  };

  static final Set<String> _allowedStoryKeys = <String>{
    ..._commonNodeKeys,
    'speaker',
    'text',
    'nextNodeId',
    'characters',
  };

  static final Set<String> _allowedChoiceKeys = <String>{
    ..._commonNodeKeys,
    'speaker',
    'prompt',
    'choices',
  };

  static const Set<String> _allowedChoiceItemKeys = <String>{
    'choiceId',
    'label',
    'consequenceNodeId',
  };

  static final Set<String> _allowedConsequenceKeys = <String>{
    ..._commonNodeKeys,
    'speaker',
    'text',
    'feedbackNodeId',
  };

  static final Set<String> _allowedFeedbackKeys = <String>{
    ..._commonNodeKeys,
    'tone',
    'title',
    'message',
    'safeAction',
    'learningObjectives',
    'nextNodeId',
    'isIntentionalRewind',
  };

  static final Set<String> _allowedEmotionStickerKeys = <String>{
    ..._commonNodeKeys,
    'prompt',
    'targetCharacterId',
    'stickers',
    'nextNodeId',
    'learningObjectives',
  };

  static const Set<String> _allowedEmotionStickerItemKeys = <String>{
    'id',
    'label',
    'emojiKey',
    'isExpected',
    'reactionText',
  };

  static final Set<String> _allowedClueHuntKeys = <String>{
    ..._commonNodeKeys,
    'prompt',
    'clues',
    'requiredCluesCount',
    'meterResultLabel',
    'nextNodeId',
    'learningObjectives',
  };

  static const Set<String> _allowedClueItemKeys = <String>{
    'id',
    'label',
    'zoneKey',
    'detailText',
  };

  static final Set<String> _allowedSentenceBuilderKeys = <String>{
    ..._commonNodeKeys,
    'prompt',
    'targetCharacterId',
    'blocks',
    'completedSentence',
    'adultReply',
    'nextNodeId',
    'learningObjectives',
  };

  static const Set<String> _allowedSentenceBlockKeys = <String>{
    'id',
    'text',
    'orderIndex',
  };

  static final Set<String> _allowedReflectionKeys = <String>{
    ..._commonNodeKeys,
    'prompt',
    'required',
    'options',
    'acknowledgementMessage',
    'learningObjectives',
    'nextNodeId',
  };

  static const Set<String> _allowedReflectionOptionKeys = <String>{
    'optionId',
    'label',
  };

  static final Set<String> _allowedEndingKeys = <String>{
    ..._commonNodeKeys,
    'title',
    'summaryPoints',
    'helpExampleSentence',
    'rewardId',
    'rewardTitle',
    'learningObjectives',
  };

  /// Mem-parsing string JSON mentah menjadi [EpisodeDefinition].
  EpisodeDefinition parseJsonString(String rawJson) {
    final Object? decoded;
    try {
      decoded = jsonDecode(rawJson);
    } on FormatException catch (e) {
      throw EpisodeParseException(['JSON tidak valid: ${e.message}']);
    }

    if (decoded is! Map<String, dynamic>) {
      throw const EpisodeParseException([
        'Root JSON episode harus berupa objek JSON.',
      ]);
    }
    return parseMap(decoded);
  }

  /// Mem-parsing map JSON menjadi [EpisodeDefinition] dengan validasi *allowlist*.
  EpisodeDefinition parseMap(Map<String, dynamic> map) {
    final errors = <String>[];
    _checkAllowedKeys(map, _allowedRootKeys, 'root', errors);

    var schemaVersion = 1;
    if (map.containsKey('schemaVersion')) {
      final rawSchemaVersion = map['schemaVersion'];
      if (rawSchemaVersion is! int ||
          (rawSchemaVersion != 1 && rawSchemaVersion != 2)) {
        errors.add('root.schemaVersion harus integer 1 atau 2');
      } else {
        schemaVersion = rawSchemaVersion;
      }
    }

    final episodeId = _readRequiredId(map, 'episodeId', 'root', errors);
    final gradeTrack = GradeTrack.tryParse(map['gradeTrack']);
    if (gradeTrack == null) {
      errors.add('root.gradeTrack tidak valid: ${map['gradeTrack']}');
    }

    final title = _readRequiredText(map, 'title', 'root', errors);
    final summary = _readRequiredText(map, 'summary', 'root', errors);

    final rawVersion = map['contentVersion'];
    final int? contentVersion = rawVersion is int && rawVersion >= 1
        ? rawVersion
        : null;
    if (contentVersion == null) {
      errors.add('root.contentVersion harus integer >= 1');
    }

    final approvalStatus = ApprovalStatus.tryParse(map['approvalStatus']);
    if (approvalStatus == null) {
      errors.add('root.approvalStatus tidak valid: ${map['approvalStatus']}');
    }

    final startNodeId = _readRequiredId(map, 'startNodeId', 'root', errors);
    final learningObjectives = _readRequiredLearningObjectives(
      map,
      'learningObjectives',
      'root',
      errors,
    );

    final rawNodes = map['nodes'];
    final nodes = <StoryNode>[];
    if (rawNodes is! List || rawNodes.isEmpty) {
      errors.add('root.nodes harus berupa array non-kosong');
    } else {
      for (var i = 0; i < rawNodes.length; i++) {
        final item = rawNodes[i];
        if (item is! Map<String, dynamic>) {
          errors.add('root.nodes[$i] harus berupa objek JSON');
          continue;
        }
        final node = _parseNode(
          item,
          'nodes[$i]',
          gradeTrack,
          schemaVersion,
          errors,
        );
        if (node != null) {
          nodes.add(node);
        }
      }
    }

    if (errors.isNotEmpty) {
      throw EpisodeParseException(List<String>.unmodifiable(errors));
    }

    return EpisodeDefinition(
      schemaVersion: schemaVersion,
      episodeId: episodeId!,
      gradeTrack: gradeTrack!,
      title: title!,
      summary: summary!,
      contentVersion: contentVersion!,
      approvalStatus: approvalStatus!,
      startNodeId: startNodeId!,
      learningObjectives: learningObjectives,
      nodes: nodes,
    );
  }

  /// Mem-parsing satu objek node JSON pada [path] sesuai tipe `StoryNodeType` dan [schemaVersion], lalu mencatat seluruh pelanggaran skema ke [errors].
  StoryNode? _parseNode(
    Map<String, dynamic> map,
    String path,
    GradeTrack? gradeTrack,
    int schemaVersion,
    List<String> errors,
  ) {
    final nodeId = _readRequiredId(map, 'nodeId', path, errors);
    final nodePath = nodeId != null ? '$path ($nodeId)' : path;
    final type = StoryNodeType.tryParse(map['type']);
    if (type == null) {
      errors.add('$nodePath.type tidak valid: ${map['type']}');
      return null;
    }

    final allowCycle =
        _readOptionalBool(map, 'allowCycle', nodePath, errors) ?? false;
    final assetId = _readOptionalId(map, 'assetId', nodePath, errors);
    final heartWeather = _readOptionalHeartWeather(map, nodePath, errors);
    final activeSpeaker = _readOptionalActiveSpeaker(map, nodePath, errors);
    final setFlags = schemaVersion == 2
        ? _readOptionalSetFlags(map, nodePath, errors)
        : const <String>[];

    switch (type) {
      case StoryNodeType.intro:
        _checkVersionedAllowedKeys(
          map,
          _allowedIntroKeys,
          _v2ShortAndFlagKeys,
          schemaVersion,
          nodePath,
          errors,
        );
        final title = _readRequiredText(map, 'title', nodePath, errors);
        final objectiveSummary = _readRequiredText(
          map,
          'objectiveSummary',
          nodePath,
          errors,
        );
        final text = _readRequiredText(map, 'text', nodePath, errors);
        final shortText = schemaVersion == 2
            ? _readOptionalShortText(map, nodePath, errors)
            : null;
        final nextNodeId = _readRequiredId(map, 'nextNodeId', nodePath, errors);
        final speaker = _readOptionalText(map, 'speaker', nodePath, errors);
        if (nodeId == null ||
            title == null ||
            objectiveSummary == null ||
            text == null ||
            nextNodeId == null) {
          return null;
        }
        return IntroNode(
          nodeId: nodeId,
          title: title,
          objectiveSummary: objectiveSummary,
          text: text,
          shortText: shortText,
          nextNodeId: nextNodeId,
          speaker: speaker,
          assetId: assetId,
          allowCycle: allowCycle,
          heartWeather: heartWeather,
          activeSpeaker: activeSpeaker,
          setFlags: setFlags,
        );

      case StoryNodeType.story:
        _checkVersionedAllowedKeys(
          map,
          _allowedStoryKeys,
          _v2VariantNodeKeys,
          schemaVersion,
          nodePath,
          errors,
        );
        final speaker = _readRequiredText(map, 'speaker', nodePath, errors);
        final text = _readRequiredText(map, 'text', nodePath, errors);
        final shortText = schemaVersion == 2
            ? _readOptionalShortText(map, nodePath, errors)
            : null;
        final variants = schemaVersion == 2
            ? _readOptionalVariants(map, nodePath, errors)
            : const <StoryTextVariant>[];
        final nextNodeId = _readRequiredId(map, 'nextNodeId', nodePath, errors);
        final characters = _readOptionalIdList(
          map,
          'characters',
          nodePath,
          errors,
        );
        if (nodeId == null ||
            speaker == null ||
            text == null ||
            nextNodeId == null) {
          return null;
        }
        return StorySceneNode(
          nodeId: nodeId,
          speaker: speaker,
          text: text,
          shortText: shortText,
          variants: variants,
          nextNodeId: nextNodeId,
          characters: characters,
          assetId: assetId,
          allowCycle: allowCycle,
          heartWeather: heartWeather,
          activeSpeaker: activeSpeaker,
          setFlags: setFlags,
        );

      case StoryNodeType.choice:
        _checkVersionedAllowedKeys(
          map,
          _allowedChoiceKeys,
          _v2ShortAndFlagKeys,
          schemaVersion,
          nodePath,
          errors,
        );
        final prompt = _readRequiredText(map, 'prompt', nodePath, errors);
        final shortText = schemaVersion == 2
            ? _readOptionalShortText(map, nodePath, errors)
            : null;
        final speaker = _readOptionalText(map, 'speaker', nodePath, errors);
        final choices = _readChoices(
          map,
          nodePath,
          gradeTrack,
          schemaVersion,
          errors,
        );
        if (nodeId == null || prompt == null || choices.isEmpty) {
          return null;
        }
        return ChoiceNode(
          nodeId: nodeId,
          prompt: prompt,
          shortText: shortText,
          choices: choices,
          speaker: speaker,
          assetId: assetId,
          allowCycle: allowCycle,
          heartWeather: heartWeather,
          activeSpeaker: activeSpeaker,
          setFlags: setFlags,
        );

      case StoryNodeType.consequence:
        _checkVersionedAllowedKeys(
          map,
          _allowedConsequenceKeys,
          _v2VariantNodeKeys,
          schemaVersion,
          nodePath,
          errors,
        );
        final speaker = _readRequiredText(map, 'speaker', nodePath, errors);
        final text = _readRequiredText(map, 'text', nodePath, errors);
        final shortText = schemaVersion == 2
            ? _readOptionalShortText(map, nodePath, errors)
            : null;
        final variants = schemaVersion == 2
            ? _readOptionalVariants(map, nodePath, errors)
            : const <StoryTextVariant>[];
        final feedbackNodeId = _readRequiredId(
          map,
          'feedbackNodeId',
          nodePath,
          errors,
        );
        if (nodeId == null ||
            speaker == null ||
            text == null ||
            feedbackNodeId == null) {
          return null;
        }
        return ConsequenceNode(
          nodeId: nodeId,
          speaker: speaker,
          text: text,
          shortText: shortText,
          variants: variants,
          feedbackNodeId: feedbackNodeId,
          assetId: assetId,
          allowCycle: allowCycle,
          heartWeather: heartWeather,
          activeSpeaker: activeSpeaker,
          setFlags: setFlags,
        );

      case StoryNodeType.feedback:
        _checkVersionedAllowedKeys(
          map,
          _allowedFeedbackKeys,
          _v2VariantNodeKeys,
          schemaVersion,
          nodePath,
          errors,
        );
        final title = _readRequiredText(map, 'title', nodePath, errors);
        final message = _readRequiredText(map, 'message', nodePath, errors);
        final shortText = schemaVersion == 2
            ? _readOptionalShortText(map, nodePath, errors)
            : null;
        final variants = schemaVersion == 2
            ? _readOptionalVariants(map, nodePath, errors)
            : const <StoryTextVariant>[];
        final safeAction = _readRequiredText(
          map,
          'safeAction',
          nodePath,
          errors,
        );
        final nextNodeId = _readRequiredId(map, 'nextNodeId', nodePath, errors);
        final isIntentionalRewind =
            _readOptionalBool(map, 'isIntentionalRewind', nodePath, errors) ??
            false;
        final los = _readRequiredLearningObjectives(
          map,
          'learningObjectives',
          nodePath,
          errors,
        );
        FeedbackTone? tone;
        if (map.containsKey('tone') && map['tone'] != null) {
          tone = FeedbackTone.tryParse(map['tone']);
          if (tone == null) {
            errors.add('$nodePath.tone tidak valid: ${map['tone']}');
          }
        }
        if (nodeId == null ||
            title == null ||
            message == null ||
            safeAction == null ||
            nextNodeId == null ||
            los.isEmpty) {
          return null;
        }
        return FeedbackNode(
          nodeId: nodeId,
          title: title,
          message: message,
          shortText: shortText,
          variants: variants,
          safeAction: safeAction,
          learningObjectives: los,
          nextNodeId: nextNodeId,
          tone: tone,
          isIntentionalRewind: isIntentionalRewind,
          assetId: assetId,
          allowCycle: allowCycle,
          heartWeather: heartWeather,
          activeSpeaker: activeSpeaker,
          setFlags: setFlags,
        );

      case StoryNodeType.emotionSticker:
        _checkVersionedAllowedKeys(
          map,
          _allowedEmotionStickerKeys,
          _v2EmotionStickerKeys,
          schemaVersion,
          nodePath,
          errors,
        );
        final prompt = _readRequiredText(map, 'prompt', nodePath, errors);
        final shortText = schemaVersion == 2
            ? _readOptionalShortText(map, nodePath, errors)
            : null;
        final targetCharacterId = _readRequiredId(
          map,
          'targetCharacterId',
          nodePath,
          errors,
        );
        final stickers = _readEmotionStickers(map, nodePath, errors);
        final maxSelect = schemaVersion == 2
            ? _readOptionalMaxSelect(map, nodePath, errors)
            : 1;
        final notSure = schemaVersion == 2
            ? _readOptionalNotSure(map, nodePath, errors)
            : null;
        final responses = schemaVersion == 2
            ? _readOptionalResponses(map, nodePath, errors)
            : null;
        final nextNodeId = _readRequiredId(map, 'nextNodeId', nodePath, errors);
        final los = _readRequiredLearningObjectives(
          map,
          'learningObjectives',
          nodePath,
          errors,
        );
        if (nodeId == null ||
            prompt == null ||
            targetCharacterId == null ||
            stickers.isEmpty ||
            nextNodeId == null ||
            los.isEmpty) {
          return null;
        }
        return EmotionStickerNode(
          nodeId: nodeId,
          prompt: prompt,
          shortText: shortText,
          targetCharacterId: targetCharacterId,
          stickers: stickers,
          maxSelect: maxSelect,
          notSure: notSure,
          responses: responses,
          nextNodeId: nextNodeId,
          learningObjectives: los,
          assetId: assetId,
          allowCycle: allowCycle,
          heartWeather: heartWeather,
          activeSpeaker: activeSpeaker,
          setFlags: setFlags,
        );

      case StoryNodeType.clueHunt:
        _checkVersionedAllowedKeys(
          map,
          _allowedClueHuntKeys,
          _v2ShortAndFlagKeys,
          schemaVersion,
          nodePath,
          errors,
        );
        final prompt = _readRequiredText(map, 'prompt', nodePath, errors);
        final shortText = schemaVersion == 2
            ? _readOptionalShortText(map, nodePath, errors)
            : null;
        final clues = _readClues(map, nodePath, errors);
        final rawReq = map['requiredCluesCount'];
        int? requiredCluesCount;
        if (rawReq is! int || rawReq < 1 || rawReq > clues.length) {
          errors.add(
            '$nodePath.requiredCluesCount harus integer antara 1..${clues.length}',
          );
        } else {
          requiredCluesCount = rawReq;
        }
        final meterResultLabel = _readRequiredText(
          map,
          'meterResultLabel',
          nodePath,
          errors,
        );
        final nextNodeId = _readRequiredId(map, 'nextNodeId', nodePath, errors);
        final los = _readRequiredLearningObjectives(
          map,
          'learningObjectives',
          nodePath,
          errors,
        );
        if (nodeId == null ||
            prompt == null ||
            clues.isEmpty ||
            requiredCluesCount == null ||
            meterResultLabel == null ||
            nextNodeId == null ||
            los.isEmpty) {
          return null;
        }
        return ClueHuntNode(
          nodeId: nodeId,
          prompt: prompt,
          shortText: shortText,
          clues: clues,
          requiredCluesCount: requiredCluesCount,
          meterResultLabel: meterResultLabel,
          nextNodeId: nextNodeId,
          learningObjectives: los,
          assetId: assetId,
          allowCycle: allowCycle,
          heartWeather: heartWeather,
          activeSpeaker: activeSpeaker,
          setFlags: setFlags,
        );

      case StoryNodeType.sentenceBuilder:
        _checkVersionedAllowedKeys(
          map,
          _allowedSentenceBuilderKeys,
          _v2ShortAndFlagKeys,
          schemaVersion,
          nodePath,
          errors,
        );
        final prompt = _readRequiredText(map, 'prompt', nodePath, errors);
        final shortText = schemaVersion == 2
            ? _readOptionalShortText(map, nodePath, errors)
            : null;
        final targetCharacterId = _readRequiredId(
          map,
          'targetCharacterId',
          nodePath,
          errors,
        );
        final blocks = _readSentenceBlocks(map, nodePath, errors);
        final completedSentence = _readRequiredText(
          map,
          'completedSentence',
          nodePath,
          errors,
        );
        final adultReply = _readRequiredText(
          map,
          'adultReply',
          nodePath,
          errors,
        );
        final nextNodeId = _readRequiredId(map, 'nextNodeId', nodePath, errors);
        final los = _readRequiredLearningObjectives(
          map,
          'learningObjectives',
          nodePath,
          errors,
        );
        if (nodeId == null ||
            prompt == null ||
            targetCharacterId == null ||
            blocks.isEmpty ||
            completedSentence == null ||
            adultReply == null ||
            nextNodeId == null ||
            los.isEmpty) {
          return null;
        }
        return SentenceBuilderNode(
          nodeId: nodeId,
          prompt: prompt,
          shortText: shortText,
          targetCharacterId: targetCharacterId,
          blocks: blocks,
          completedSentence: completedSentence,
          adultReply: adultReply,
          nextNodeId: nextNodeId,
          learningObjectives: los,
          assetId: assetId,
          allowCycle: allowCycle,
          heartWeather: heartWeather,
          activeSpeaker: activeSpeaker,
          setFlags: setFlags,
        );

      case StoryNodeType.reflection:
        _checkVersionedAllowedKeys(
          map,
          _allowedReflectionKeys,
          _v2ShortAndFlagKeys,
          schemaVersion,
          nodePath,
          errors,
        );
        final prompt = _readRequiredText(map, 'prompt', nodePath, errors);
        final shortText = schemaVersion == 2
            ? _readOptionalShortText(map, nodePath, errors)
            : null;
        final rawRequired = map['required'];
        if (rawRequired is! bool) {
          errors.add('$nodePath.required harus boolean');
        }
        final acknowledgementMessage = _readRequiredText(
          map,
          'acknowledgementMessage',
          nodePath,
          errors,
        );
        final nextNodeId = _readRequiredId(map, 'nextNodeId', nodePath, errors);
        final options = _readReflectionOptions(map, nodePath, errors);
        final los = _readRequiredLearningObjectives(
          map,
          'learningObjectives',
          nodePath,
          errors,
        );
        if (nodeId == null ||
            prompt == null ||
            rawRequired is! bool ||
            acknowledgementMessage == null ||
            nextNodeId == null ||
            options.isEmpty ||
            los.isEmpty) {
          return null;
        }
        return ReflectionNode(
          nodeId: nodeId,
          prompt: prompt,
          shortText: shortText,
          required: rawRequired,
          options: options,
          acknowledgementMessage: acknowledgementMessage,
          learningObjectives: los,
          nextNodeId: nextNodeId,
          assetId: assetId,
          allowCycle: allowCycle,
          heartWeather: heartWeather,
          activeSpeaker: activeSpeaker,
          setFlags: setFlags,
        );

      case StoryNodeType.ending:
        _checkVersionedAllowedKeys(
          map,
          _allowedEndingKeys,
          _v2FlagOnlyKeys,
          schemaVersion,
          nodePath,
          errors,
        );
        final title = _readRequiredText(map, 'title', nodePath, errors);
        final summaryPoints = _readRequiredTextList(
          map,
          'summaryPoints',
          nodePath,
          errors,
        );
        final helpExampleSentence = _readRequiredText(
          map,
          'helpExampleSentence',
          nodePath,
          errors,
        );
        final rewardId = _readRequiredId(map, 'rewardId', nodePath, errors);
        final rewardTitle = _readRequiredText(
          map,
          'rewardTitle',
          nodePath,
          errors,
        );
        final los = _readRequiredLearningObjectives(
          map,
          'learningObjectives',
          nodePath,
          errors,
        );
        if (nodeId == null ||
            title == null ||
            summaryPoints.isEmpty ||
            helpExampleSentence == null ||
            rewardId == null ||
            rewardTitle == null ||
            los.isEmpty) {
          return null;
        }
        return EndingNode(
          nodeId: nodeId,
          title: title,
          summaryPoints: summaryPoints,
          helpExampleSentence: helpExampleSentence,
          rewardId: rewardId,
          rewardTitle: rewardTitle,
          learningObjectives: los,
          assetId: assetId,
          allowCycle: allowCycle,
          heartWeather: heartWeather,
          activeSpeaker: activeSpeaker,
          setFlags: setFlags,
        );
    }
  }

  /// Membaca field opsional `heartWeather` pada [map] dan mencatat galat ke [errors] bila nilainya di luar enum [HeartWeather].
  HeartWeather? _readOptionalHeartWeather(
    Map<String, dynamic> map,
    String path,
    List<String> errors,
  ) {
    if (!map.containsKey('heartWeather') || map['heartWeather'] == null) {
      return null;
    }
    final parsed = HeartWeather.tryParse(map['heartWeather']);
    if (parsed == null) {
      errors.add('$path.heartWeather tidak valid: ${map['heartWeather']}');
    }
    return parsed;
  }

  /// Membaca field opsional `activeSpeaker` pada [map] dan mencatat galat ke [errors] bila nilainya di luar enum [ActiveSpeaker].
  ActiveSpeaker? _readOptionalActiveSpeaker(
    Map<String, dynamic> map,
    String path,
    List<String> errors,
  ) {
    if (!map.containsKey('activeSpeaker') || map['activeSpeaker'] == null) {
      return null;
    }
    final parsed = ActiveSpeaker.tryParse(map['activeSpeaker']);
    if (parsed == null) {
      errors.add('$path.activeSpeaker tidak valid: ${map['activeSpeaker']}');
    }
    return parsed;
  }

  /// Memvalidasi dan mem-parsing daftar opsi [StoryChoice] sesuai batas jumlah per [gradeTrack] (2+ untuk 1–3 SD; 3–4 untuk 4–6 SD).
  List<StoryChoice> _readChoices(
    Map<String, dynamic> map,
    String path,
    GradeTrack? gradeTrack,
    int schemaVersion,
    List<String> errors,
  ) {
    final raw = map['choices'];
    final minChoices = gradeTrack == GradeTrack.grade46 ? 3 : 2;
    if (raw is! List || raw.length < minChoices) {
      errors.add(
        '$path.choices harus berupa array minimal $minChoices pilihan',
      );
      return const <StoryChoice>[];
    }
    if (gradeTrack == GradeTrack.grade46 && raw.length > 4) {
      errors.add('$path.choices untuk grade_4_6 maksimal 4 pilihan');
      return const <StoryChoice>[];
    }
    final result = <StoryChoice>[];
    for (var i = 0; i < raw.length; i++) {
      final item = raw[i];
      final itemPath = '$path.choices[$i]';
      if (item is! Map<String, dynamic>) {
        errors.add('$itemPath harus berupa objek JSON');
        continue;
      }
      _checkVersionedAllowedKeys(
        item,
        _allowedChoiceItemKeys,
        _v2FlagOnlyKeys,
        schemaVersion,
        itemPath,
        errors,
      );
      final choiceId = item['choiceId'];
      if (choiceId is! String || !_choiceIdPattern.hasMatch(choiceId)) {
        errors.add('$itemPath.choiceId harus 1 huruf kecil (a-z)');
      }
      final label = _readRequiredText(item, 'label', itemPath, errors);
      final consequenceNodeId = _readRequiredId(
        item,
        'consequenceNodeId',
        itemPath,
        errors,
      );
      final setFlags = schemaVersion == 2
          ? _readOptionalSetFlags(item, itemPath, errors)
          : const <String>[];
      if (choiceId is String &&
          _choiceIdPattern.hasMatch(choiceId) &&
          label != null &&
          consequenceNodeId != null) {
        result.add(
          StoryChoice(
            choiceId: choiceId,
            label: label,
            consequenceNodeId: consequenceNodeId,
            setFlags: setFlags,
          ),
        );
      }
    }
    return result;
  }

  /// Memvalidasi dan mem-parsing minimal 2 opsi [EmotionStickerOption] dengan keunikan `id` serta minimal 1 stiker `isExpected = true`.
  List<EmotionStickerOption> _readEmotionStickers(
    Map<String, dynamic> map,
    String path,
    List<String> errors,
  ) {
    final raw = map['stickers'];
    if (raw is! List || raw.length < 2) {
      errors.add('$path.stickers harus berupa array minimal 2 stiker');
      return const <EmotionStickerOption>[];
    }
    final result = <EmotionStickerOption>[];
    final seenIds = <String>{};
    var expectedCount = 0;
    for (var i = 0; i < raw.length; i++) {
      final item = raw[i];
      final itemPath = '$path.stickers[$i]';
      if (item is! Map<String, dynamic>) {
        errors.add('$itemPath harus berupa objek JSON');
        continue;
      }
      _checkAllowedKeys(item, _allowedEmotionStickerItemKeys, itemPath, errors);
      final id = _readRequiredId(item, 'id', itemPath, errors);
      final label = _readRequiredText(item, 'label', itemPath, errors);
      final emojiKey = _readRequiredId(item, 'emojiKey', itemPath, errors);
      final isExpected = item['isExpected'];
      if (isExpected is! bool) {
        errors.add('$itemPath.isExpected harus boolean');
      }
      final reactionText = _readRequiredText(
        item,
        'reactionText',
        itemPath,
        errors,
      );
      if (id != null && !seenIds.add(id)) {
        errors.add('$itemPath.id duplikat: "$id"');
      }
      if (id != null &&
          label != null &&
          emojiKey != null &&
          isExpected is bool &&
          reactionText != null) {
        if (isExpected) expectedCount++;
        result.add(
          EmotionStickerOption(
            id: id,
            label: label,
            emojiKey: emojiKey,
            isExpected: isExpected,
            reactionText: reactionText,
          ),
        );
      }
    }
    if (result.isNotEmpty && expectedCount == 0) {
      errors.add(
        '$path.stickers wajib memiliki minimal 1 stiker isExpected=true',
      );
    }
    return result;
  }

  /// Memvalidasi dan mem-parsing daftar non-kosong [ClueHuntItem] beserta keunikan `id` setiap petunjuk.
  List<ClueHuntItem> _readClues(
    Map<String, dynamic> map,
    String path,
    List<String> errors,
  ) {
    final raw = map['clues'];
    if (raw is! List || raw.isEmpty) {
      errors.add('$path.clues harus berupa array non-kosong');
      return const <ClueHuntItem>[];
    }
    final result = <ClueHuntItem>[];
    final seenIds = <String>{};
    for (var i = 0; i < raw.length; i++) {
      final item = raw[i];
      final itemPath = '$path.clues[$i]';
      if (item is! Map<String, dynamic>) {
        errors.add('$itemPath harus berupa objek JSON');
        continue;
      }
      _checkAllowedKeys(item, _allowedClueItemKeys, itemPath, errors);
      final id = _readRequiredId(item, 'id', itemPath, errors);
      final label = _readRequiredText(item, 'label', itemPath, errors);
      final zoneKey = _readRequiredId(item, 'zoneKey', itemPath, errors);
      final detailText = _readRequiredText(
        item,
        'detailText',
        itemPath,
        errors,
      );
      if (id != null && !seenIds.add(id)) {
        errors.add('$itemPath.id duplikat: "$id"');
      }
      if (id != null &&
          label != null &&
          zoneKey != null &&
          detailText != null) {
        result.add(
          ClueHuntItem(
            id: id,
            label: label,
            zoneKey: zoneKey,
            detailText: detailText,
          ),
        );
      }
    }
    return result;
  }

  /// Memvalidasi dan mem-parsing minimal 2 [SentenceBlockItem] dengan `id` unik serta `orderIndex` berurutan mulai `0..n-1`.
  List<SentenceBlockItem> _readSentenceBlocks(
    Map<String, dynamic> map,
    String path,
    List<String> errors,
  ) {
    final raw = map['blocks'];
    if (raw is! List || raw.length < 2) {
      errors.add('$path.blocks harus berupa array minimal 2 balok kata');
      return const <SentenceBlockItem>[];
    }
    final result = <SentenceBlockItem>[];
    final seenIds = <String>{};
    final seenOrder = <int>{};
    for (var i = 0; i < raw.length; i++) {
      final item = raw[i];
      final itemPath = '$path.blocks[$i]';
      if (item is! Map<String, dynamic>) {
        errors.add('$itemPath harus berupa objek JSON');
        continue;
      }
      _checkAllowedKeys(item, _allowedSentenceBlockKeys, itemPath, errors);
      final id = _readRequiredId(item, 'id', itemPath, errors);
      final text = _readRequiredText(item, 'text', itemPath, errors);
      final orderIndex = item['orderIndex'];
      if (orderIndex is! int || orderIndex < 0) {
        errors.add('$itemPath.orderIndex harus integer >= 0');
      } else if (!seenOrder.add(orderIndex)) {
        errors.add('$itemPath.orderIndex duplikat: $orderIndex');
      }
      if (id != null && !seenIds.add(id)) {
        errors.add('$itemPath.id duplikat: "$id"');
      }
      if (id != null && text != null && orderIndex is int && orderIndex >= 0) {
        result.add(
          SentenceBlockItem(id: id, text: text, orderIndex: orderIndex),
        );
      }
    }
    if (result.isNotEmpty) {
      for (var expected = 0; expected < result.length; expected++) {
        if (!seenOrder.contains(expected)) {
          errors.add(
            '$path.blocks.orderIndex wajib berurutan mulai 0..${result.length - 1}',
          );
          break;
        }
      }
    }
    return result;
  }

  /// Memvalidasi dan mem-parsing daftar non-kosong [ReflectionOption] dengan keunikan `optionId`.
  List<ReflectionOption> _readReflectionOptions(
    Map<String, dynamic> map,
    String path,
    List<String> errors,
  ) {
    final raw = map['options'];
    if (raw is! List || raw.isEmpty) {
      errors.add('$path.options harus berupa array non-kosong');
      return const <ReflectionOption>[];
    }
    final result = <ReflectionOption>[];
    final seenOptionIds = <String>{};
    for (var i = 0; i < raw.length; i++) {
      final item = raw[i];
      final itemPath = '$path.options[$i]';
      if (item is! Map<String, dynamic>) {
        errors.add('$itemPath harus berupa objek JSON');
        continue;
      }
      _checkAllowedKeys(item, _allowedReflectionOptionKeys, itemPath, errors);
      final optionId = _readRequiredId(item, 'optionId', itemPath, errors);
      final label = _readRequiredText(item, 'label', itemPath, errors);
      if (optionId != null && !seenOptionIds.add(optionId)) {
        errors.add('$itemPath.optionId duplikat: "$optionId"');
      } else if (optionId != null && label != null) {
        result.add(ReflectionOption(optionId: optionId, label: label));
      }
    }
    return result;
  }

  /// Memeriksa seluruh key pada [map] terhadap himpunan [allowed] dan mencatat field tak dikenal pada [path] ke [errors].
  void _checkAllowedKeys(
    Map<String, dynamic> map,
    Set<String> allowed,
    String path,
    List<String> errors,
  ) {
    for (final key in map.keys) {
      if (!allowed.contains(key)) {
        errors.add('$path memiliki field di luar allowlist: "$key"');
      }
    }
  }

  /// Memeriksa key pada [map] dengan pembedaan ketat antara [v1Allowed] dan [v2Extra] sesuai [schemaVersion].
  void _checkVersionedAllowedKeys(
    Map<String, dynamic> map,
    Set<String> v1Allowed,
    Set<String> v2Extra,
    int schemaVersion,
    String path,
    List<String> errors,
  ) {
    for (final key in map.keys) {
      if (v1Allowed.contains(key)) continue;
      if (v2Extra.contains(key)) {
        if (schemaVersion < 2) {
          errors.add(
            '$path: field "$key" hanya diizinkan pada schemaVersion 2',
          );
        }
        continue;
      }
      errors.add('$path memiliki field di luar allowlist: "$key"');
    }
  }

  /// Membaca field opsional `shortText` (non-kosong, maks. [maxShortTextLength] karakter) pada Schema v2.
  String? _readOptionalShortText(
    Map<String, dynamic> map,
    String path,
    List<String> errors,
  ) {
    if (!map.containsKey('shortText') || map['shortText'] == null) return null;
    final value = map['shortText'];
    if (value is! String || value.trim().isEmpty) {
      errors.add('$path.shortText harus string non-kosong jika diisi');
      return null;
    }
    if (value.length > maxShortTextLength) {
      errors.add(
        '$path.shortText maksimal $maxShortTextLength karakter (saat ini ${value.length})',
      );
      return null;
    }
    return value;
  }

  /// Membaca field opsional `setFlags` pada Schema v2 (array string `snake_case`, maks. [maxFlagsPerTarget] item, maks. [maxFlagLength] karakter).
  List<String> _readOptionalSetFlags(
    Map<String, dynamic> map,
    String path,
    List<String> errors,
  ) {
    if (!map.containsKey('setFlags') || map['setFlags'] == null) {
      return const <String>[];
    }
    final raw = map['setFlags'];
    if (raw is! List) {
      errors.add('$path.setFlags harus berupa array string');
      return const <String>[];
    }
    if (raw.length > maxFlagsPerTarget) {
      errors.add(
        '$path.setFlags maksimal $maxFlagsPerTarget flag (saat ini ${raw.length})',
      );
    }
    final result = <String>[];
    for (var i = 0; i < raw.length; i++) {
      final item = raw[i];
      if (item is! String ||
          item.length > maxFlagLength ||
          !_snakeIdPattern.hasMatch(item)) {
        errors.add(
          '$path.setFlags[$i] harus snake_case (^[a-z0-9_]+\$) maksimal $maxFlagLength karakter',
        );
      } else {
        result.add(item);
      }
    }
    return List<String>.unmodifiable(result);
  }

  /// Membaca field opsional `maxSelect` (integer `1` atau `2`, bawaan `1`) untuk node stiker emosi pada Schema v2.
  int _readOptionalMaxSelect(
    Map<String, dynamic> map,
    String path,
    List<String> errors,
  ) {
    if (!map.containsKey('maxSelect') || map['maxSelect'] == null) return 1;
    final value = map['maxSelect'];
    if (value is! int || value < 1 || value > 2) {
      errors.add('$path.maxSelect harus integer 1 atau 2');
      return 1;
    }
    return value;
  }

  /// Membaca objek opsional `notSure` pada node stiker emosi Schema v2.
  EmotionNotSureOption? _readOptionalNotSure(
    Map<String, dynamic> map,
    String path,
    List<String> errors,
  ) {
    if (!map.containsKey('notSure') || map['notSure'] == null) return null;
    final raw = map['notSure'];
    final subPath = '$path.notSure';
    if (raw is! Map<String, dynamic>) {
      errors.add('$subPath harus berupa objek JSON');
      return null;
    }
    _checkAllowedKeys(raw, _allowedNotSureKeys, subPath, errors);
    final id = _readRequiredId(raw, 'id', subPath, errors);
    final label = _readRequiredText(raw, 'label', subPath, errors);
    final shortLabel = _readOptionalText(raw, 'shortLabel', subPath, errors);
    if (shortLabel != null && shortLabel.length > maxShortTextLength) {
      errors.add('$subPath.shortLabel maksimal $maxShortTextLength karakter');
    }
    if (id == null || label == null) return null;
    return EmotionNotSureOption(id: id, label: label, shortLabel: shortLabel);
  }

  /// Membaca objek opsional `responses` pada node stiker emosi Schema v2.
  EmotionResponsesConfig? _readOptionalResponses(
    Map<String, dynamic> map,
    String path,
    List<String> errors,
  ) {
    if (!map.containsKey('responses') || map['responses'] == null) return null;
    final raw = map['responses'];
    final subPath = '$path.responses';
    if (raw is! Map<String, dynamic>) {
      errors.add('$subPath harus berupa objek JSON');
      return null;
    }
    _checkAllowedKeys(raw, _allowedResponsesKeys, subPath, errors);
    final single = _readOptionalStringMap(raw, 'single', subPath, errors);
    final pair = _readOptionalStringMap(raw, 'pair', subPath, errors);
    final otherPair = _readOptionalText(raw, 'otherPair', subPath, errors);
    final notSure = _readOptionalText(raw, 'notSure', subPath, errors);
    return EmotionResponsesConfig(
      single: single,
      pair: pair,
      otherPair: otherPair,
      notSure: notSure,
    );
  }

  /// Membaca peta opsional berisi nilai string non-kosong pada [key] di [map].
  Map<String, String> _readOptionalStringMap(
    Map<String, dynamic> map,
    String key,
    String path,
    List<String> errors,
  ) {
    if (!map.containsKey(key) || map[key] == null) {
      return const <String, String>{};
    }
    final raw = map[key];
    final subPath = '$path.$key';
    if (raw is! Map<String, dynamic>) {
      errors.add('$subPath harus berupa objek JSON');
      return const <String, String>{};
    }
    final result = <String, String>{};
    for (final entry in raw.entries) {
      final value = entry.value;
      if (value is! String || value.trim().isEmpty) {
        errors.add('$subPath["${entry.key}"] harus string non-kosong');
      } else {
        result[entry.key] = value;
      }
    }
    return Map<String, String>.unmodifiable(result);
  }

  /// Membaca array opsional `variants` pada node `story`, `consequence`, atau `feedback` (Schema v2).
  List<StoryTextVariant> _readOptionalVariants(
    Map<String, dynamic> map,
    String path,
    List<String> errors,
  ) {
    if (!map.containsKey('variants') || map['variants'] == null) {
      return const <StoryTextVariant>[];
    }
    final raw = map['variants'];
    if (raw is! List) {
      errors.add('$path.variants harus berupa array objek');
      return const <StoryTextVariant>[];
    }
    final result = <StoryTextVariant>[];
    for (var i = 0; i < raw.length; i++) {
      final item = raw[i];
      final itemPath = '$path.variants[$i]';
      if (item is! Map<String, dynamic>) {
        errors.add('$itemPath harus berupa objek JSON');
        continue;
      }
      _checkAllowedKeys(item, _allowedVariantKeys, itemPath, errors);
      final showIfRaw = item['showIf'];
      StoryFlagCondition? condition;
      final showIfPath = '$itemPath.showIf';
      if (showIfRaw is! Map<String, dynamic>) {
        errors.add('$showIfPath harus berupa objek JSON');
      } else {
        _checkAllowedKeys(showIfRaw, _allowedShowIfKeys, showIfPath, errors);
        final flag = showIfRaw['flag'];
        if (flag is! String ||
            flag.length > maxFlagLength ||
            !_snakeIdPattern.hasMatch(flag)) {
          errors.add(
            '$showIfPath.flag harus snake_case (^[a-z0-9_]+\$) maksimal $maxFlagLength karakter',
          );
        } else {
          final value =
              _readOptionalBool(showIfRaw, 'value', showIfPath, errors) ?? true;
          condition = StoryFlagCondition(flag: flag, value: value);
        }
      }
      final text = _readRequiredText(item, 'text', itemPath, errors);
      final shortText = _readOptionalShortText(item, itemPath, errors);
      if (condition != null && text != null) {
        result.add(
          StoryTextVariant(showIf: condition, text: text, shortText: shortText),
        );
      }
    }
    return List<StoryTextVariant>.unmodifiable(result);
  }

  /// Membaca field wajib berformat `snake_case` pada [key] dan mencatat galat ke [errors] bila kosong atau format tidak sesuai.
  String? _readRequiredId(
    Map<String, dynamic> map,
    String key,
    String path,
    List<String> errors,
  ) {
    final value = map[key];
    if (value is! String || !_snakeIdPattern.hasMatch(value)) {
      errors.add('$path.$key harus string snake_case valid');
      return null;
    }
    return value;
  }

  /// Membaca field opsional berformat `snake_case` pada [key]; mengembalikan `null` jika tidak ada, atau mencatat galat bila diisi tidak valid.
  String? _readOptionalId(
    Map<String, dynamic> map,
    String key,
    String path,
    List<String> errors,
  ) {
    if (!map.containsKey(key) || map[key] == null) return null;
    final value = map[key];
    if (value is! String || !_snakeIdPattern.hasMatch(value)) {
      errors.add('$path.$key harus string snake_case valid jika diisi');
      return null;
    }
    return value;
  }

  /// Membaca field teks wajib non-kosong pada [key] dan mencatat galat ke [errors] bila bukan string atau hanya spasi.
  String? _readRequiredText(
    Map<String, dynamic> map,
    String key,
    String path,
    List<String> errors,
  ) {
    final value = map[key];
    if (value is! String || value.trim().isEmpty) {
      errors.add('$path.$key harus string non-kosong');
      return null;
    }
    return value;
  }

  /// Membaca field teks opsional pada [key]; mengembalikan `null` bila absen atau mencatat galat jika diisi string kosong.
  String? _readOptionalText(
    Map<String, dynamic> map,
    String key,
    String path,
    List<String> errors,
  ) {
    if (!map.containsKey(key) || map[key] == null) return null;
    final value = map[key];
    if (value is! String || value.trim().isEmpty) {
      errors.add('$path.$key harus string non-kosong jika diisi');
      return null;
    }
    return value;
  }

  /// Membaca field boolean opsional pada [key] dan mencatat galat ke [errors] bila nilai yang diisi bukan `bool`.
  bool? _readOptionalBool(
    Map<String, dynamic> map,
    String key,
    String path,
    List<String> errors,
  ) {
    if (!map.containsKey(key) || map[key] == null) return null;
    final value = map[key];
    if (value is! bool) {
      errors.add('$path.$key harus boolean');
      return null;
    }
    return value;
  }

  /// Membaca array opsional berisi identifier `snake_case` pada [key] dengan fallback list kosong bila tidak tersedia.
  List<String> _readOptionalIdList(
    Map<String, dynamic> map,
    String key,
    String path,
    List<String> errors,
  ) {
    if (!map.containsKey(key) || map[key] == null) return const <String>[];
    final raw = map[key];
    if (raw is! List) {
      errors.add('$path.$key harus berupa array string');
      return const <String>[];
    }
    final result = <String>[];
    for (var i = 0; i < raw.length; i++) {
      final item = raw[i];
      if (item is! String || !_snakeIdPattern.hasMatch(item)) {
        errors.add('$path.$key[$i] harus snake_case valid');
      } else {
        result.add(item);
      }
    }
    return result;
  }

  /// Membaca array wajib non-kosong berisi string teks pada [key] dan mencatat galat untuk elemen kosong/non-string.
  List<String> _readRequiredTextList(
    Map<String, dynamic> map,
    String key,
    String path,
    List<String> errors,
  ) {
    final raw = map[key];
    if (raw is! List || raw.isEmpty) {
      errors.add('$path.$key harus berupa array string non-kosong');
      return const <String>[];
    }
    final result = <String>[];
    for (var i = 0; i < raw.length; i++) {
      final item = raw[i];
      if (item is! String || item.trim().isEmpty) {
        errors.add('$path.$key[$i] harus string non-kosong');
      } else {
        result.add(item);
      }
    }
    return result;
  }

  /// Membaca array wajib non-kosong berisi kode Learning Objective (`LO-01`..`LO-08`) pada [key].
  List<String> _readRequiredLearningObjectives(
    Map<String, dynamic> map,
    String key,
    String path,
    List<String> errors,
  ) {
    final raw = map[key];
    if (raw is! List || raw.isEmpty) {
      errors.add('$path.$key harus berupa array LO non-kosong');
      return const <String>[];
    }
    final result = <String>[];
    for (var i = 0; i < raw.length; i++) {
      final item = raw[i];
      if (item is! String || !_loPattern.hasMatch(item)) {
        errors.add('$path.$key[$i] bukan kode LO valid (LO-01..LO-08): $item');
      } else {
        result.add(item);
      }
    }
    return result;
  }
}
