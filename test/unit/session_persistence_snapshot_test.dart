import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:sahabat_cilik/data/local_storage/local_storage_models.dart';
import 'package:sahabat_cilik/data/repositories/local_storage_repository.dart';
import 'package:sahabat_cilik/game_engine/models/grade_track.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('Persistence Snapshot — bentuk JSON & kunci sc_v1_* tidak berubah', () {
    test(
      'toJson() setiap model persisten identik byte-per-byte dengan pra-M1',
      () {
        final ts = DateTime.utc(2026, 5, 1, 10, 30, 0);

        final session = StorySession(
          profileId: 'child_abc123',
          episodeId: 'ep01',
          gradeTrack: GradeTrack.grade13,
          currentNodeId: 'ep01_g13_ch01',
          contentVersion: 2,
          updatedAt: ts,
        );
        final sessionJson = jsonEncode(session.toJson());
        expect(
          sessionJson,
          '{"profileId":"child_abc123","episodeId":"ep01","gradeTrack":"grade_1_3","currentNodeId":"ep01_g13_ch01","contentVersion":2,"updatedAt":"2026-05-01T10:30:00.000Z"}',
        );

        final progress = EpisodeProgress(
          profileId: 'child_abc123',
          episodeId: 'ep01',
          gradeTrack: GradeTrack.grade13,
          status: EpisodeStatus.completed,
          completedAt: ts,
        );
        final progressJson = jsonEncode(progress.toJson());
        expect(
          progressJson,
          '{"profileId":"child_abc123","episodeId":"ep01","gradeTrack":"grade_1_3","status":"completed","completedAt":"2026-05-01T10:30:00.000Z"}',
        );

        final reward = RewardLedgerEntry(
          profileId: 'child_abc123',
          gradeTrack: GradeTrack.grade13,
          sourceEpisodeId: 'ep01',
          contentVersion: 2,
          rewardId: 'badge_ep01_sahabat_peduli',
          awardedAt: ts,
        );
        final rewardJson = jsonEncode(reward.toJson());
        expect(
          rewardJson,
          '{"profileId":"child_abc123","gradeTrack":"grade_1_3","sourceEpisodeId":"ep01","contentVersion":2,"rewardId":"badge_ep01_sahabat_peduli","awardedAt":"2026-05-01T10:30:00.000Z"}',
        );

        final garden = GardenState(
          unlockedStickerIds: const <String>{
            GardenStickerCatalog.kucingSekolahId,
          },
          placedStickers: <PlacedSticker>[
            PlacedSticker(
              stickerId: GardenStickerCatalog.kucingSekolahId,
              x: 0.25,
              y: 0.75,
            ),
          ],
        );
        final gardenJson = jsonEncode(garden.toJson());
        expect(
          gardenJson,
          '{"unlockedStickerIds":["sticker_kucing_sekolah"],"placedStickers":[{"stickerId":"sticker_kucing_sekolah","x":0.25,"y":0.75}]}',
        );

        const settings = AppSettings(
          narrationEnabled: true,
          sfxEnabled: false,
          textScale: 1.2,
          reducedMotion: true,
        );
        final settingsJson = jsonEncode(settings.toJson());
        expect(
          settingsJson,
          '{"audioEnabled":true,"narrationEnabled":true,"sfxEnabled":false,"textScale":1.2,"reducedMotion":true}',
        );

        final profile = LocalProfile(
          profileId: 'child_abc123',
          nickname: 'Bintang',
          avatarId: 'avatar_01',
          gradeTrack: GradeTrack.grade13,
          createdAt: ts,
          interests: const <String>['menggambar'],
          grade: '2',
          dream: 'Guru',
        );
        final profileJson = jsonEncode(profile.toJson());
        expect(
          profileJson,
          '{"profileId":"child_abc123","nickname":"Bintang","avatarId":"avatar_01","gradeTrack":"grade_1_3","createdAt":"2026-05-01T10:30:00.000Z","interests":["menggambar"],"grade":"2","dream":"Guru"}',
        );

        // Pastikan tidak ada kebocoran flag sesi, pilihan emosi, maupun gender.
        for (final payload in <String>[
          sessionJson,
          progressJson,
          rewardJson,
          gardenJson,
          settingsJson,
          profileJson,
        ]) {
          final lower = payload.toLowerCase();
          expect(lower, isNot(contains('flag')));
          expect(lower, isNot(contains('emotion')));
          expect(lower, isNot(contains('gender')));
        }
      },
    );

    test('seluruh key penyimpanan tetap memakai namespace sc_v1_*', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final prefs = await SharedPreferences.getInstance();
      final repo = SharedPreferencesStorageRepository.fromPrefs(prefs);
      final ts = DateTime.utc(2026, 5, 1, 10, 30, 0);

      await repo.saveProfile(
        LocalProfile(
          profileId: 'child_abc123',
          avatarId: 'avatar_01',
          gradeTrack: GradeTrack.grade13,
          createdAt: ts,
        ),
      );
      await repo.saveCheckpoint(
        StorySession(
          profileId: 'child_abc123',
          episodeId: 'ep01',
          gradeTrack: GradeTrack.grade13,
          currentNodeId: 'ep01_g13_intro',
          contentVersion: 2,
          updatedAt: ts,
        ),
      );
      await repo.saveSettings(AppSettings.defaults);
      await repo.saveGardenState(GardenState.welcome());

      expect(prefs.getKeys(), everyElement(startsWith('sc_v1_')));
      expect(
        prefs.getKeys(),
        containsAll(<String>[
          'sc_v1_local_profile',
          'sc_v1_story_session',
          'sc_v1_app_settings',
          'sc_v1_garden_state',
        ]),
      );
    });
  });
}
