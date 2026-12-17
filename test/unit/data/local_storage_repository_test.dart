import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sahabat_cilik/data/local_storage/local_storage_models.dart';
import 'package:sahabat_cilik/data/repositories/local_storage_repository.dart';
import 'package:sahabat_cilik/game_engine/models/episode_definition.dart';
import 'package:sahabat_cilik/game_engine/models/grade_track.dart';
import 'package:sahabat_cilik/game_engine/parser/episode_json_parser.dart';
import 'package:shared_preferences/shared_preferences.dart';

final class _FailingWriteKeyValueStore implements KeyValueStore {
  const _FailingWriteKeyValueStore();

  @override
  String? getString(String key) => null;

  @override
  Future<bool> setString(String key, String value) async => false;

  @override
  Future<bool> remove(String key) async => false;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late SharedPreferences prefs;
  late SharedPreferencesStorageRepository repo;
  late EpisodeDefinition ep01G13;
  late EpisodeDefinition ep01G46;

  setUpAll(() async {
    const parser = EpisodeJsonParser();
    ep01G13 = parser.parseJsonString(
      await rootBundle.loadString('assets/content/episodes/ep01_grade_1_3.json'),
    );
    ep01G46 = parser.parseJsonString(
      await rootBundle.loadString('assets/content/episodes/ep01_grade_4_6.json'),
    );
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    prefs = await SharedPreferences.getInstance();
    repo = SharedPreferencesStorageRepository.fromPrefs(prefs);
  });

  group('EC-001 / EC-003 / EC-004 / EC-005 — kondisi kosong, rusak, gagal tulis',
      () {
    test('storage kosong mengembalikan empty & default AppSettings', () async {
      expect((await repo.readProfile()).isEmpty, isTrue);
      expect((await repo.readSession()).isEmpty, isTrue);
      expect((await repo.readAllProgress()).isEmpty, isTrue);
      expect((await repo.readRewardLedger()).isEmpty, isTrue);

      final settings = await repo.readSettings();
      expect(settings.isFound, isTrue);
      expect(settings.data!.audioEnabled, isTrue);
      expect(settings.data!.textScale, 1.0);
      expect(settings.data!.reducedMotion, isFalse);
    });

    test('EC-004: data JSON rusak atau schemaVersion salah mengembalikan corrupted tanpa crash',
        () async {
      await prefs.setString(LocalStorageKeys.localProfile, '{corrupted');
      await prefs.setString(
        LocalStorageKeys.storySession,
        jsonEncode({'schemaVersion': 999, 'data': {}}),
      );

      final profile = await repo.readProfile();
      final session = await repo.readSession();

      expect(profile.isCorrupted, isTrue);
      expect(profile.userFriendlyMessage, isNotEmpty);
      expect(session.isCorrupted, isTrue);
    });

    test('EC-005: gagal menulis ke storage tidak mengklaim tersimpan atau reward diberikan',
        () async {
      const failingRepo =
          SharedPreferencesStorageRepository(_FailingWriteKeyValueStore());

      final writeProfile = await failingRepo.saveProfile(
        LocalProfile(
          profileId: 'prof_001',
          avatarId: 'avatar_01',
          gradeTrack: GradeTrack.grade13,
          createdAt: DateTime.utc(2026, 12, 5),
        ),
      );
      expect(writeProfile.success, isFalse);
      expect(writeProfile.userFriendlyMessage, isNotEmpty);

      final completion = await failingRepo.recordEpisodeCompletion(
        profileId: 'prof_001',
        episode: ep01G13,
        rewardId: 'badge_ep01_sahabat_peduli',
      );
      expect(completion.writeResult.success, isFalse);
      expect(completion.rewardNewlyAwarded, isFalse);
    });
  });

  group('EC-030 — sanitasi nama panggilan aman (kustom maks 15 karakter & preset)',
      () {
    test(
        'menerima preset & nama panggilan kustom aman, menyaring simbol, dan menolak input > 15 karakter',
        () async {
      final presetProfile = LocalProfile(
        profileId: 'prof_1234',
        nickname: 'Sahabat Bintang',
        avatarId: 'avatar_02',
        gradeTrack: GradeTrack.grade13,
        createdAt: DateTime.utc(2026, 12, 5),
      );
      expect(presetProfile.nickname, 'Sahabat Bintang');

      // Nama panggilan kustom aman + pembersihan simbol aneh & spasi berlebih.
      final customProfile = LocalProfile(
        profileId: 'prof_1234',
        nickname: '  Bima!@#   5  ',
        avatarId: 'avatar_02',
        gradeTrack: GradeTrack.grade13,
        createdAt: DateTime.utc(2026, 12, 5),
      );
      expect(customProfile.nickname, 'Bima 5');

      // Simbol saja -> null.
      final symbolsOnly = LocalProfile(
        profileId: 'prof_1234',
        nickname: '!!!@@@###',
        avatarId: 'avatar_02',
        gradeTrack: GradeTrack.grade13,
        createdAt: DateTime.utc(2026, 12, 5),
      );
      expect(symbolsOnly.nickname, isNull);

      // Input terlalu panjang (> 15 karakter, misal nama lengkap + sekolah) -> null.
      final piiAttempt = LocalProfile(
        profileId: 'prof_1234',
        nickname: 'Budi Santoso SDN 01 Jakarta',
        avatarId: 'avatar_02',
        gradeTrack: GradeTrack.grade13,
        createdAt: DateTime.utc(2026, 12, 5),
      );
      expect(piiAttempt.nickname, isNull);

      // Simpan & baca kembali nama panggilan kustom valid melalui repository.
      expect((await repo.saveProfile(customProfile)).success, isTrue);
      final readValid = await repo.readProfile();
      expect(readValid.isFound, isTrue);
      expect(readValid.data!.nickname, 'Bima 5');

      // Simulasi nilai terlalu panjang langsung pada raw storage -> disanitasi jadi null.
      await prefs.setString(
        LocalStorageKeys.localProfile,
        jsonEncode({
          'schemaVersion': 1,
          'data': {
            'profileId': 'prof_1234',
            'nickname': 'Nama Lengkap Anak SDN 01',
            'avatarId': 'avatar_02',
            'gradeTrack': 'grade_1_3',
            'createdAt': '2026-12-05T00:00:00.000Z',
          },
        }),
      );
      final read = await repo.readProfile();
      expect(read.isFound, isTrue);
      expect(read.data!.nickname, isNull);
    });
  });

  group('Checkpoint, Resume, EC-027, EC-016, Reward Idempotency, & Reset EC-032',
      () {
    test('menyimpan checkpoint dan memulihkan sesi secara akurat', () async {
      final session = StorySession(
        profileId: 'prof_abc1',
        episodeId: 'ep01',
        gradeTrack: GradeTrack.grade13,
        currentNodeId: 'ep01_g13_ch01',
        contentVersion: 2,
        updatedAt: DateTime.utc(2026, 12, 5, 10),
      );

      final write = await repo.saveCheckpoint(session);
      expect(write.success, isTrue);

      final resolution = await repo.resolveResumeSession(ep01G13);
      expect(resolution, isA<ResumeFromCheckpoint>());
      expect((resolution as ResumeFromCheckpoint).nodeId, 'ep01_g13_ch01');

      final progress = await repo.readAllProgress();
      expect(progress.data!.single.status, EpisodeStatus.inProgress);
    });

    test('EC-027: mismatch contentVersion atau nodeId memulai ulang aman tanpa hapus completion',
        () async {
      await repo.recordEpisodeCompletion(
        profileId: 'prof_abc1',
        episode: ep01G13,
        rewardId: 'badge_ep01_sahabat_peduli',
      );
      await repo.saveCheckpoint(
        StorySession(
          profileId: 'prof_abc1',
          episodeId: 'ep01',
          gradeTrack: GradeTrack.grade13,
          currentNodeId: 'ep01_g13_old_removed_node',
          contentVersion: 99,
          updatedAt: DateTime.utc(2026, 12, 5, 11),
        ),
      );

      final resolution = await repo.resolveResumeSession(ep01G13);
      expect(resolution, isA<RestartDueToContentUpdate>());
      expect(
        (resolution as RestartDueToContentUpdate).startNodeId,
        'ep01_g13_intro',
      );
      expect((await repo.readSession()).isEmpty, isTrue);

      // Progres completed & reward sebelumnya tetap utuh.
      final progress = await repo.readAllProgress();
      expect(progress.data!.single.status, EpisodeStatus.completed);
      expect((await repo.readRewardLedger()).data!.length, 1);
    });

    test('EC-016: pindah jalur kelas menjaga progres & reward jalur lama',
        () async {
      await repo.saveProfile(
        LocalProfile(
          profileId: 'prof_abc1',
          nickname: 'Sahabat Pelangi',
          avatarId: 'avatar_01',
          gradeTrack: GradeTrack.grade13,
          createdAt: DateTime.utc(2026, 12, 5),
        ),
      );
      await repo.recordEpisodeCompletion(
        profileId: 'prof_abc1',
        episode: ep01G13,
        rewardId: 'badge_ep01_sahabat_peduli',
      );

      final switched = await repo.switchGradeTrack(GradeTrack.grade46);
      expect(switched.success, isTrue);

      final profile = (await repo.readProfile()).data!;
      expect(profile.gradeTrack, GradeTrack.grade46);

      // Progres grade_1_3 tetap tersimpan.
      final progressList = (await repo.readAllProgress()).data!;
      expect(
        progressList.any(
          (p) =>
              p.gradeTrack == GradeTrack.grade13 &&
              p.status == EpisodeStatus.completed,
        ),
        isTrue,
      );
      expect((await repo.readRewardLedger()).data!.length, 1);
    });

    test('EC-017/018/019 & TC-010: reward 100% idempotent per profileId+gradeTrack+episodeId+contentVersion',
        () async {
      final first = await repo.recordEpisodeCompletion(
        profileId: 'prof_abc1',
        episode: ep01G13,
        rewardId: 'badge_ep01_sahabat_peduli',
      );
      expect(first.writeResult.success, isTrue);
      expect(first.rewardNewlyAwarded, isTrue);

      // Replay pada kombinasi yang sama tidak menggandakan reward.
      final replay = await repo.recordEpisodeCompletion(
        profileId: 'prof_abc1',
        episode: ep01G13,
        rewardId: 'badge_ep01_sahabat_peduli',
      );
      expect(replay.writeResult.success, isTrue);
      expect(replay.rewardNewlyAwarded, isFalse);
      expect((await repo.readRewardLedger()).data!.length, 1);

      // Menyelesaikan jalur grade_4_6 mencatat kunci komposit terpisah.
      final otherTrack = await repo.recordEpisodeCompletion(
        profileId: 'prof_abc1',
        episode: ep01G46,
        rewardId: 'badge_ep01_sahabat_peduli',
      );
      expect(otherTrack.rewardNewlyAwarded, isTrue);
      expect((await repo.readRewardLedger()).data!.length, 2);
    });

    test('EC-032 & TC-012: resetAllProgress menghapus 4 entitas progres tetapi mempertahankan AppSettings',
        () async {
      await repo.saveProfile(
        LocalProfile(
          profileId: 'prof_abc1',
          nickname: 'Sahabat Awan',
          avatarId: 'avatar_03',
          gradeTrack: GradeTrack.grade13,
          createdAt: DateTime.utc(2026, 12, 5),
        ),
      );
      await repo.saveCheckpoint(
        StorySession(
          profileId: 'prof_abc1',
          episodeId: 'ep01',
          gradeTrack: GradeTrack.grade13,
          currentNodeId: 'ep01_g13_sc01',
          contentVersion: 1,
          updatedAt: DateTime.utc(2026, 12, 5),
        ),
      );
      await repo.recordEpisodeCompletion(
        profileId: 'prof_abc1',
        episode: ep01G13,
        rewardId: 'badge_ep01_sahabat_peduli',
      );
      await repo.saveSettings(
        const AppSettings(
          audioEnabled: false,
          textScale: 1.25,
          reducedMotion: true,
        ),
      );

      final resetResult = await repo.resetAllProgress();
      expect(resetResult.success, isTrue);

      // 4 entitas progres terhapus total.
      expect((await repo.readProfile()).isEmpty, isTrue);
      expect((await repo.readSession()).isEmpty, isTrue);
      expect((await repo.readAllProgress()).isEmpty, isTrue);
      expect((await repo.readRewardLedger()).isEmpty, isTrue);

      // AppSettings (aksesibilitas) tetap dipertahankan.
      final settings = (await repo.readSettings()).data!;
      expect(settings.audioEnabled, isFalse);
      expect(settings.textScale, 1.25);
      expect(settings.reducedMotion, isTrue);
    });
  });
}
