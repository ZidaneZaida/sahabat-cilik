import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../../game_engine/models/episode_definition.dart';
import '../../game_engine/models/grade_track.dart';
import '../../game_engine/parser/episode_json_parser.dart';
import '../../game_engine/validator/story_graph_validator.dart';

/// Kode kegagalan teknis non-personal saat memuat konten episode.
enum ContentLoadErrorCode {
  assetNotFound,
  invalidJsonSchema,
  invalidStoryGraph,
}

/// Hasil pemuatan konten episode dengan fallback aman tanpa crash (`FR-ST-011`).
@immutable
sealed class ContentLoadResult {
  const ContentLoadResult();
}

@immutable
final class ContentLoadSuccess extends ContentLoadResult {
  const ContentLoadSuccess({
    required this.episode,
    required this.totalPaths,
  });

  final EpisodeDefinition episode;
  final int totalPaths;
}

@immutable
final class ContentLoadFailure extends ContentLoadResult {
  const ContentLoadFailure({
    required this.errorCode,
    required this.userFriendlyMessage,
    required this.technicalDetails,
  });

  final ContentLoadErrorCode errorCode;

  /// Pesan ramah anak tanpa jargon teknis untuk ditampilkan di UI fallback.
  final String userFriendlyMessage;

  /// Detail error teknis non-personal untuk diagnostik/unit test.
  final List<String> technicalDetails;
}

/// Kontrak repository konten episode (memisahkan sumber data dari UI/engine).
abstract interface class ContentRepository {
  Future<ContentLoadResult> loadEpisode({
    required String episodeId,
    required GradeTrack gradeTrack,
  });
}

/// Implementasi [ContentRepository] yang membaca JSON lokal dari `assets/content/episodes/`.
final class LocalAssetContentRepository implements ContentRepository {
  LocalAssetContentRepository({
    AssetBundle? assetBundle,
    this.parser = const EpisodeJsonParser(),
    this.validator = const StoryGraphValidator(),
    this.requireApproved = false,
  }) : _assetBundle = assetBundle ?? rootBundle;

  final AssetBundle _assetBundle;
  final EpisodeJsonParser parser;
  final StoryGraphValidator validator;
  final bool requireApproved;

  static final RegExp _episodeIdPattern = RegExp(r'^[a-z0-9_]+$');

  /// Membangun path aset lokal yang aman berbasis allowlist `episodeId` & `gradeTrack`.
  String resolveAssetPath({
    required String episodeId,
    required GradeTrack gradeTrack,
  }) =>
      'assets/content/episodes/${episodeId}_${gradeTrack.wireValue}.json';

  @override
  Future<ContentLoadResult> loadEpisode({
    required String episodeId,
    required GradeTrack gradeTrack,
  }) async {
    if (!_episodeIdPattern.hasMatch(episodeId)) {
      return const ContentLoadFailure(
        errorCode: ContentLoadErrorCode.assetNotFound,
        userFriendlyMessage:
            'Cerita belum bisa dibuka sekarang. Ayo kembali ke beranda dulu, ya.',
        technicalDetails: ['Format episodeId tidak valid.'],
      );
    }

    final assetPath = resolveAssetPath(
      episodeId: episodeId,
      gradeTrack: gradeTrack,
    );

    final String rawJson;
    try {
      rawJson = await _assetBundle.loadString(assetPath, cache: false);
    } catch (_) {
      return ContentLoadFailure(
        errorCode: ContentLoadErrorCode.assetNotFound,
        userFriendlyMessage:
            'Cerita belum bisa dibuka sekarang. Ayo kembali ke beranda dulu, ya.',
        technicalDetails: ['Aset episode tidak ditemukan: $assetPath'],
      );
    }

    final EpisodeDefinition episode;
    try {
      episode = parser.parseJsonString(rawJson);
    } on EpisodeParseException catch (e) {
      return ContentLoadFailure(
        errorCode: ContentLoadErrorCode.invalidJsonSchema,
        userFriendlyMessage:
            'Cerita sedang diperbaiki sebentar. Ayo kembali ke beranda dulu, ya.',
        technicalDetails: e.errors,
      );
    }

    if (episode.episodeId != episodeId || episode.gradeTrack != gradeTrack) {
      return ContentLoadFailure(
        errorCode: ContentLoadErrorCode.invalidJsonSchema,
        userFriendlyMessage:
            'Cerita sedang diperbaiki sebentar. Ayo kembali ke beranda dulu, ya.',
        technicalDetails: [
          'Metadata episode (${episode.episodeId}/${episode.gradeTrack.wireValue}) '
              'tidak cocok dengan permintaan ($episodeId/${gradeTrack.wireValue}).',
        ],
      );
    }

    final validation = validator.validate(
      episode,
      requireApproved: requireApproved,
    );
    if (!validation.isValid) {
      return ContentLoadFailure(
        errorCode: ContentLoadErrorCode.invalidStoryGraph,
        userFriendlyMessage:
            'Cerita sedang diperbaiki sebentar. Ayo kembali ke beranda dulu, ya.',
        technicalDetails:
            validation.errors.map((e) => e.toString()).toList(growable: false),
      );
    }

    return ContentLoadSuccess(
      episode: episode,
      totalPaths: validation.totalPaths,
    );
  }
}
