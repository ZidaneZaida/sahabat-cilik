import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sahabat_cilik/data/repositories/content_repository.dart';
import 'package:sahabat_cilik/game_engine/models/grade_track.dart';

final class _FakeAssetBundle extends CachingAssetBundle {
  _FakeAssetBundle(this._assets);

  final Map<String, String> _assets;

  @override
  Future<ByteData> load(String key) async {
    final value = _assets[key];
    if (value == null) {
      throw Exception('Asset not found: $key');
    }
    final bytes = Uint8List.fromList(utf8.encode(value));
    return ByteData.sublistView(bytes);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('LocalAssetContentRepository', () {
    test('memuat ep01 jalur grade_1_3 dan grade_4_6 dari aset lokal aktual',
        () async {
      final repo = LocalAssetContentRepository();

      final g13 = await repo.loadEpisode(
        episodeId: 'ep01',
        gradeTrack: GradeTrack.grade13,
      );
      final g46 = await repo.loadEpisode(
        episodeId: 'ep01',
        gradeTrack: GradeTrack.grade46,
      );

      expect(g13, isA<ContentLoadSuccess>());
      expect((g13 as ContentLoadSuccess).episode.nodes.length, 14);
      expect(g13.totalPaths, 2);

      expect(g46, isA<ContentLoadSuccess>());
      expect((g46 as ContentLoadSuccess).episode.nodes.length, 16);
      expect(g46.totalPaths, 2);
    });

    test('menolak ep01 saat requireApproved=true karena status masih review (EC-034)',
        () async {
      final repo = LocalAssetContentRepository(requireApproved: true);

      final result = await repo.loadEpisode(
        episodeId: 'ep01',
        gradeTrack: GradeTrack.grade13,
      );

      expect(result, isA<ContentLoadFailure>());
      final failure = result as ContentLoadFailure;
      expect(failure.errorCode, ContentLoadErrorCode.invalidStoryGraph);
      expect(failure.userFriendlyMessage, isNotEmpty);
    });

    test('mengembalikan fallback aman jika aset tidak ditemukan', () async {
      final repo = LocalAssetContentRepository();

      final result = await repo.loadEpisode(
        episodeId: 'ep99',
        gradeTrack: GradeTrack.grade13,
      );

      expect(result, isA<ContentLoadFailure>());
      final failure = result as ContentLoadFailure;
      expect(failure.errorCode, ContentLoadErrorCode.assetNotFound);
      expect(failure.userFriendlyMessage, isNotEmpty);
    });

    test('mengembalikan fallback aman tanpa crash jika JSON aset rusak',
        () async {
      final fakeBundle = _FakeAssetBundle({
        'assets/content/episodes/ep01_grade_1_3.json': '{invalid_json',
      });
      final repo = LocalAssetContentRepository(assetBundle: fakeBundle);

      final result = await repo.loadEpisode(
        episodeId: 'ep01',
        gradeTrack: GradeTrack.grade13,
      );

      expect(result, isA<ContentLoadFailure>());
      final failure = result as ContentLoadFailure;
      expect(failure.errorCode, ContentLoadErrorCode.invalidJsonSchema);
      expect(failure.userFriendlyMessage, isNotEmpty);
    });
  });
}
