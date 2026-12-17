import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sahabat_cilik/app/providers/app_providers.dart';
import 'package:sahabat_cilik/data/local_storage/local_storage_models.dart';
import 'package:sahabat_cilik/data/repositories/local_storage_repository.dart';
import 'package:sahabat_cilik/game_engine/models/grade_track.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('GardenState & LocalStorage — Model, Sanitasi, Backfill, & Reset', () {
    test('menolak ID stiker asing (allowlist), membuang duplikat, dan meng-clamp koordinat out-of-range/NaN', () {
      final parsed = GardenState.tryFromJson(<String, dynamic>{
        'unlockedStickerIds': <Object?>[
          GardenStickerCatalog.kucingSekolahId,
          GardenStickerCatalog.bukuBimaId,
          'sticker_palsu_injected',
          12345,
          null,
        ],
        'placedStickers': <Object?>[
          <String, dynamic>{
            'stickerId': GardenStickerCatalog.kucingSekolahId,
            'x': -5.0,
            'y': 99.0,
          },
          // Duplikat ID yang sama harus diabaikan (maks. 1 instansi per stiker).
          <String, dynamic>{
            'stickerId': GardenStickerCatalog.kucingSekolahId,
            'x': 0.5,
            'y': 0.5,
          },
          // Koordinat NaN / Infinity aman fallback ke default dan di-clamp.
          <String, dynamic>{
            'stickerId': GardenStickerCatalog.bukuBimaId,
            'x': double.nan,
            'y': double.infinity,
          },
          // Stiker yang belum terbuka tidak boleh muncul di kanvas.
          <String, dynamic>{
            'stickerId': GardenStickerCatalog.ayunanCeriaId,
            'x': 0.5,
            'y': 0.5,
          },
          // ID asing diabaikan.
          <String, dynamic>{
            'stickerId': 'sticker_hacked',
            'x': 0.5,
            'y': 0.5,
          },
        ],
      });

      expect(parsed, isNotNull);
      expect(
        parsed!.unlockedStickerIds,
        equals(<String>{
          GardenStickerCatalog.kucingSekolahId,
          GardenStickerCatalog.bukuBimaId,
        }),
      );
      expect(parsed.placedStickers.length, 2);

      final kucing = parsed.placedById(GardenStickerCatalog.kucingSekolahId)!;
      expect(kucing.x, PlacedSticker.minX);
      expect(kucing.y, PlacedSticker.maxY);

      final buku = parsed.placedById(GardenStickerCatalog.bukuBimaId)!;
      final bukuInfo = GardenStickerCatalog.byId(GardenStickerCatalog.bukuBimaId)!;
      expect(buku.x, bukuInfo.defaultX);
      expect(buku.y, bukuInfo.defaultY);
      expect(parsed.isPlaced(GardenStickerCatalog.ayunanCeriaId), isFalse);
    });

    test('tryFromJson mengembalikan null saat struktur korup tanpa crash', () {
      expect(GardenState.tryFromJson('bukan-map'), isNull);
      expect(GardenState.tryFromJson(<String, dynamic>{'unlockedStickerIds': 'salah'}), isNull);
      expect(
        GardenState.tryFromJson(<String, dynamic>{
          'unlockedStickerIds': <String>[],
          'placedStickers': 'bukan-list',
        }),
        isNull,
      );
    });

    test('unlock stiker bersifat idempotent dan backfill progres lama membuka 4 stiker', () {
      var garden = GardenState.welcome();
      expect(
        garden.unlockedStickerIds,
        equals(<String>{GardenStickerCatalog.kucingSekolahId}),
      );

      // Unlock berulang tidak menggandakan atau mengubah state.
      garden = garden.unlockStickers(const <String>[
        GardenStickerCatalog.bukuBimaId,
        GardenStickerCatalog.bukuBimaId,
        'id_tidak_dikenal',
      ]);
      expect(garden.unlockedStickerIds.length, 2);
      final sameGarden = garden.unlockStickers(const <String>[
        GardenStickerCatalog.bukuBimaId,
      ]);
      expect(identical(sameGarden, garden), isTrue);

      // Backfill dari EpisodeProgress ep01 completed (jalur grade_1_3 saja).
      final backfilledFromProgress = GardenState.empty.reconciledWith(
        hasProfile: true,
        progressList: <EpisodeProgress>[
          EpisodeProgress(
            profileId: 'p1',
            episodeId: 'ep01',
            gradeTrack: GradeTrack.grade13,
            status: EpisodeStatus.completed,
            completedAt: DateTime.utc(2026, 12, 1),
          ),
        ],
        rewardLedger: const <RewardLedgerEntry>[],
      );
      expect(
        backfilledFromProgress.unlockedStickerIds,
        equals(GardenStickerCatalog.ep01AllStickerIds.toSet()),
      );

      // Backfill dari RewardLedger lama (badge_ep01_sahabat_peduli).
      final backfilledFromBadge = GardenState.empty.reconciledWith(
        hasProfile: true,
        progressList: const <EpisodeProgress>[],
        rewardLedger: <RewardLedgerEntry>[
          RewardLedgerEntry(
            profileId: 'p1',
            gradeTrack: GradeTrack.grade46,
            sourceEpisodeId: 'ep01',
            contentVersion: 2,
            rewardId: 'badge_ep01_sahabat_peduli',
            awardedAt: DateTime.utc(2026, 12, 1),
          ),
        ],
      );
      expect(
        backfilledFromBadge.unlockedStickerIds,
        equals(GardenStickerCatalog.ep01AllStickerIds.toSet()),
      );

      // Tanpa profil -> kosong.
      expect(
        backfilledFromBadge.reconciledWith(
          hasProfile: false,
          progressList: const <EpisodeProgress>[],
          rewardLedger: const <RewardLedgerEntry>[],
        ),
        equals(GardenState.empty),
      );
    });

    test('persistensi SharedPreferences tahan JSON korup, awet saat pindah jalur kelas, dan bersih total saat Reset 2 Langkah', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        LocalStorageKeys.gardenState: '{json-rusak-tidak-valid',
      });
      final prefs = await SharedPreferences.getInstance();
      final repo = SharedPreferencesStorageRepository.fromPrefs(prefs);

      // JSON rusak -> status corrupted tanpa crash.
      final corrupted = await repo.readGardenState();
      expect(corrupted.isCorrupted, isTrue);

      // Simpan profil, settings, dan GardenState.
      await repo.saveProfile(
        LocalProfile(
          profileId: 'sc_test_garden',
          avatarId: 'avatar_01',
          gradeTrack: GradeTrack.grade13,
          nickname: 'Ayu',
          createdAt: DateTime.utc(2026, 12, 1),
        ),
      );
      await repo.saveSettings(
        const AppSettings(reducedMotion: true, textScale: 1.2),
      );

      final savedGarden = GardenState.welcome()
          .unlockStickers(const <String>[GardenStickerCatalog.bukuBimaId])
          .placeOrMoveSticker(
            stickerId: GardenStickerCatalog.kucingSekolahId,
            x: 0.32,
            y: 0.64,
          );
      final writeRes = await repo.saveGardenState(savedGarden);
      expect(writeRes.success, isTrue);

      // Pindah jalur kelas (grade_1_3 -> grade_4_6) TIDAK menghapus GardenState!
      final switchRes = await repo.switchGradeTrack(GradeTrack.grade46);
      expect(switchRes.success, isTrue);
      final afterSwitch = await repo.readGardenState();
      expect(afterSwitch.isFound, isTrue);
      expect(afterSwitch.data, equals(savedGarden));

      // Verifikasi envelope schemaVersion: 1 di SharedPreferences.
      final rawEnvelope =
          jsonDecode(prefs.getString(LocalStorageKeys.gardenState)!)
              as Map<String, dynamic>;
      expect(rawEnvelope['schemaVersion'], LocalStorageKeys.schemaVersion);

      // Reset 2 Langkah (resetAllProgress) WAJIB menghapus GardenState, sementara AppSettings tetap utuh.
      final resetRes = await repo.resetAllProgress();
      expect(resetRes.success, isTrue);
      expect(prefs.getString(LocalStorageKeys.gardenState), isNull);
      expect((await repo.readGardenState()).isEmpty, isTrue);
      final settingsAfterReset = await repo.readSettings();
      expect(settingsAfterReset.data?.reducedMotion, isTrue);
      expect(settingsAfterReset.data?.textScale, 1.2);
    });

    test('PlacedSticker menjaga invarian == / hashCode & AppStateController backfill otomatis progres lama dan data korup', () async {
      final a = PlacedSticker(
        stickerId: GardenStickerCatalog.kucingSekolahId,
        x: 0.33334,
        y: 0.66664,
      );
      final b = PlacedSticker(
        stickerId: GardenStickerCatalog.kucingSekolahId,
        x: 0.33331,
        y: 0.66661,
      );
      expect(a == b, equals(a.x == b.x && a.y == b.y));
      final sameA = PlacedSticker(
        stickerId: GardenStickerCatalog.kucingSekolahId,
        x: 0.33334,
        y: 0.66664,
      );
      expect(a, equals(sameA));
      expect(a.hashCode, equals(sameA.hashCode));

      // Backfill otomatis melalui AppStateController saat profil lama punya ep01 selesai
      // tetapi sc_v1_garden_state korup.
      SharedPreferences.setMockInitialValues(<String, Object>{
        LocalStorageKeys.gardenState: '{rusak-total',
      });
      final prefs = await SharedPreferences.getInstance();
      final repo = SharedPreferencesStorageRepository.fromPrefs(prefs);
      await repo.saveProfile(
        LocalProfile(
          profileId: 'sc_legacy_profile',
          avatarId: 'avatar_01',
          gradeTrack: GradeTrack.grade13,
          nickname: 'Lestari',
          createdAt: DateTime.utc(2026, 12, 1),
        ),
      );
      await repo.saveProgress(
        EpisodeProgress(
          profileId: 'sc_legacy_profile',
          episodeId: 'ep01',
          gradeTrack: GradeTrack.grade13,
          status: EpisodeStatus.completed,
          completedAt: DateTime.utc(2026, 12, 1),
        ),
      );

      final container = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      );
      addTearDown(container.dispose);

      final loaded = await container.read(appStateProvider.future);
      expect(
        loaded.gardenState.unlockedStickerIds,
        equals(GardenStickerCatalog.ep01AllStickerIds.toSet()),
      );
      // Storage korup telah disembuhkan & ditulis ulang bersih.
      final persisted = await repo.readGardenState();
      expect(persisted.isFound, isTrue);
      expect(
        persisted.data!.unlockedStickerIds,
        equals(GardenStickerCatalog.ep01AllStickerIds.toSet()),
      );
    });
  });
}
