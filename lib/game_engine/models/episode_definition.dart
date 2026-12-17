import 'package:flutter/foundation.dart';

import 'approval_status.dart';
import 'grade_track.dart';
import 'story_node.dart';

/// Definisi lengkap satu episode cerita untuk satu jalur kelas (`EpisodeDefinition`).
@immutable
final class EpisodeDefinition {
  /// Membuat definisi episode beserta metadata [schemaVersion] (bawaan `1`),
  /// indeks node cepat, serta daftar [learningObjectives] dan [nodes] tak dapat diubah.
  EpisodeDefinition({
    required this.episodeId,
    required this.gradeTrack,
    required this.title,
    required this.summary,
    required this.contentVersion,
    required this.approvalStatus,
    required this.startNodeId,
    required List<String> learningObjectives,
    required List<StoryNode> nodes,
    this.schemaVersion = 1,
  }) : learningObjectives = List<String>.unmodifiable(learningObjectives),
       nodes = List<StoryNode>.unmodifiable(nodes),
       _nodeIndex = Map<String, StoryNode>.unmodifiable({
         for (final node in nodes) node.nodeId: node,
       });

  /// Versi skema dokumen JSON episode (`1` untuk format lama, `2` untuk Schema v2).
  final int schemaVersion;
  final String episodeId;
  final GradeTrack gradeTrack;
  final String title;
  final String summary;
  final int contentVersion;
  final ApprovalStatus approvalStatus;
  final String startNodeId;
  final List<String> learningObjectives;
  final List<StoryNode> nodes;
  final Map<String, StoryNode> _nodeIndex;

  /// Mengambil node berdasarkan [nodeId], atau `null` jika tidak ditemukan.
  StoryNode? nodeById(String nodeId) => _nodeIndex[nodeId];
}
