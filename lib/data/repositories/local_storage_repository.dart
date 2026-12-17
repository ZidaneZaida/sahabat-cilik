import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../game_engine/models/episode_definition.dart';
import '../../game_engine/models/grade_track.dart';
import '../local_storage/local_storage_models.dart';

/// Konstanta key penyimpanan lokal dan versi skema (`STORY_GRAPH_AND_DATA_SCHEMA.md`).
abstract final class LocalStorageKeys {
  static const int schemaVersion = 1;

  static const String localProfile = 'sc_v1_local_profile';
  static const String storySession = 'sc_v1_story_session';
  static const String episodeProgress = 'sc_v1_episode_progress';
  static const String rewardLedger = 'sc_v1_reward_ledger';
  static const String gardenState = 'sc_v1_garden_state';
  static const String appSettings = 'sc_v1_app_settings';

  /// 5 entitas progres/profil/taman yang wajib dihapus pada reset penuh (*full local wipe*, `EC-032`).
  static const List<String> resettableKeys = <String>[
    localProfile,
    storySession,
    episodeProgress,
    rewardLedger,
    gardenState,
  ];
}

/// Status pembacaan dari penyimpanan lokal (`EC-001`, `EC-003`, `EC-004`).
enum StorageReadStatus {
  found,
  empty,
  corrupted,
}

@immutable
final class StorageReadResult<T> {
  /// Konstruktor internal yang membungkus [status] pembacaan beserta [data] atau pesan ramah pengguna.
  const StorageReadResult._({
    required this.status,
    this.data,
    this.userFriendlyMessage,
  });

  /// Membuat hasil pembacaan sukses berisi [value] yang valid dari penyimpanan lokal.
  const StorageReadResult.found(T value)
      : this._(status: StorageReadStatus.found, data: value);

  /// Membuat hasil pembacaan ketika key penyimpanan lokal belum memiliki data.
  const StorageReadResult.empty() : this._(status: StorageReadStatus.empty);

  /// Membuat hasil pembacaan gagal akibat data korup atau versi skema tak cocok disertai pesan ramah [message].
  const StorageReadResult.corrupted(String message)
      : this._(
          status: StorageReadStatus.corrupted,
          userFriendlyMessage: message,
        );

  final StorageReadStatus status;
  final T? data;
  final String? userFriendlyMessage;

  /// Mengembalikan `true` jika data valid berhasil dibaca.
  bool get isFound => status == StorageReadStatus.found;

  /// Mengembalikan `true` jika belum ada data tersimpan pada key terkait.
  bool get isEmpty => status == StorageReadStatus.empty;

  /// Mengembalikan `true` jika payload tersimpan rusak, tidak sesuai skema, atau gagal dideserialisasi.
  bool get isCorrupted => status == StorageReadStatus.corrupted;
}

@immutable
final class StorageWriteResult {
  /// Membuat hasil penulisan penyimpanan lokal yang berhasil tanpa galat.
  const StorageWriteResult.ok()
      : success = true,
        userFriendlyMessage = null,
        technicalError = null;

  /// Membuat hasil penulisan gagal disertai [userFriendlyMessage] untuk pengguna dan [technicalError] untuk diagnostik.
  const StorageWriteResult.failed({
    required this.userFriendlyMessage,
    required this.technicalError,
  }) : success = false;

  final bool success;
  final String? userFriendlyMessage;
  final String? technicalError;
}

/// Hasil resolusi checkpoint saat melanjutkan episode (`EC-027`).
@immutable
sealed class ResumeResolution {
  /// Konstruktor dasar *sealed* untuk seluruh variasi hasil resolusi sesi lanjut cerita.
  const ResumeResolution();
}

@immutable
final class ResumeFromCheckpoint extends ResumeResolution {
  /// Membuat hasil resolusi untuk melanjutkan permainan tepat dari [nodeId] pada checkpoint valid.
  const ResumeFromCheckpoint(this.nodeId);

  final String nodeId;
}

@immutable
final class RestartDueToContentUpdate extends ResumeResolution {
  /// Membuat hasil resolusi untuk memulai ulang dari [startNodeId] dengan pemberitahuan [noticeMessage] akibat perubahan versi/node konten.
  const RestartDueToContentUpdate({
    required this.startNodeId,
    required this.noticeMessage,
  });

  final String startNodeId;
  final String noticeMessage;
}

@immutable
final class StartFreshEpisode extends ResumeResolution {
  /// Membuat hasil resolusi untuk memulai episode baru dari [startNodeId] karena belum ada checkpoint cocok.
  const StartFreshEpisode(this.startNodeId);

  final String startNodeId;
}

@immutable
final class CompletionRecordResult {
  /// Membuat hasil pencatatan tamat episode meliputi status tulis [writeResult], penanda reward baru [rewardNewlyAwarded], progres, dan entri reward.
  const CompletionRecordResult({
    required this.writeResult,
    required this.rewardNewlyAwarded,
    this.progress,
    this.rewardEntry,
  });

  final StorageWriteResult writeResult;
  final bool rewardNewlyAwarded;
  final EpisodeProgress? progress;
  final RewardLedgerEntry? rewardEntry;
}

/// Adaptor tipis key-value agar `SharedPreferences` mudah diuji pada skenario galat (`EC-004`/`EC-005`).
abstract interface class KeyValueStore {
  /// Membaca nilai string mentah untuk [key], atau `null` bila key tidak ditemukan.
  String? getString(String key);

  /// Menyimpan [value] string pada [key] dan mengembalikan status keberhasilan penulisan.
  Future<bool> setString(String key, String value);

  /// Menghapus entri penyimpanan pada [key] dan mengembalikan status keberhasilan penghapusan.
  Future<bool> remove(String key);
}

final class SharedPreferencesKeyValueStore implements KeyValueStore {
  /// Membungkus instansi `SharedPreferences` ([_prefs]) agar memenuhi kontrak [KeyValueStore].
  const SharedPreferencesKeyValueStore(this._prefs);

  final SharedPreferences _prefs;

  /// Mengambil string tersimpan dari `SharedPreferences` untuk [key].
  @override
  String? getString(String key) => _prefs.getString(key);

  /// Menuliskan pasangan [key] dan [value] ke `SharedPreferences`.
  @override
  Future<bool> setString(String key, String value) =>
      _prefs.setString(key, value);

  /// Menghapus [key] dari `SharedPreferences`.
  @override
  Future<bool> remove(String key) => _prefs.remove(key);
}

/// Kontrak *Repository Interface* penyimpanan lokal (ADR-003).
abstract interface class LocalStorageRepository {
  /// Membaca profil lokal anak dari penyimpanan perangkat.
  Future<StorageReadResult<LocalProfile>> readProfile();

  /// Menyimpan [profile] lokal anak ke penyimpanan perangkat.
  Future<StorageWriteResult> saveProfile(LocalProfile profile);

  /// Membaca checkpoint sesi cerita aktif yang terakhir tersimpan.
  Future<StorageReadResult<StorySession>> readSession();

  /// Menyimpan checkpoint [session] aktif sekaligus memperbarui status progres episode bila belum tamat.
  Future<StorageWriteResult> saveCheckpoint(StorySession session);

  /// Menghapus checkpoint sesi cerita aktif dari penyimpanan perangkat.
  Future<StorageWriteResult> clearSession();

  /// Membaca seluruh daftar progres episode lintas jalur kelas.
  Future<StorageReadResult<List<EpisodeProgress>>> readAllProgress();

  /// Menyimpan atau memperbarui satu entri [progress] berdasarkan kunci kompositnya.
  Future<StorageWriteResult> saveProgress(EpisodeProgress progress);

  /// Membaca seluruh entri buku besar reward *idempotent* yang tersimpan lokal.
  Future<StorageReadResult<List<RewardLedgerEntry>>> readRewardLedger();

  /// Membaca state koleksi dan penataan stiker **Taman Sahabatku**.
  Future<StorageReadResult<GardenState>> readGardenState();

  /// Menyimpan [gardenState] terbaru ke penyimpanan lokal.
  Future<StorageWriteResult> saveGardenState(GardenState gardenState);

  /// Membaca preferensi lokal aplikasi (`AppSettings`), dengan fallback default bila belum tersimpan.
  Future<StorageReadResult<AppSettings>> readSettings();

  /// Menyimpan preferensi lokal [settings] ke penyimpanan perangkat.
  Future<StorageWriteResult> saveSettings(AppSettings settings);

  /// Mengganti jalur kelas pada profil aktif tanpa menghapus progres jalur lama (`EC-016`).
  Future<StorageWriteResult> switchGradeTrack(GradeTrack newTrack);

  /// Menentukan node awal atau checkpoint valid untuk [episode] (`EC-027`).
  Future<ResumeResolution> resolveResumeSession(EpisodeDefinition episode);

  /// Mencatat penyelesaian episode dan reward secara *idempotent* (`EC-017`–`EC-019`).
  Future<CompletionRecordResult> recordEpisodeCompletion({
    required String profileId,
    required EpisodeDefinition episode,
    required String rewardId,
    DateTime? completedAt,
  });

  /// Menghapus total 5 entitas progres/profil/taman (`EC-032`) sambil mempertahankan `AppSettings`.
  Future<StorageWriteResult> resetAllProgress();
}

/// Implementasi [LocalStorageRepository] berbasis `shared_preferences`
/// dengan wrapper `schemaVersion: 1` dan validasi deserialisasi *allowlist*.
final class SharedPreferencesStorageRepository
    implements LocalStorageRepository {
  /// Membuat repository penyimpanan lokal menggunakan adaptor [_store].
  const SharedPreferencesStorageRepository(this._store);

  /// Membuat repository langsung dari instansi [prefs] `SharedPreferences`.
  factory SharedPreferencesStorageRepository.fromPrefs(
    SharedPreferences prefs,
  ) =>
      SharedPreferencesStorageRepository(
        SharedPreferencesKeyValueStore(prefs),
      );

  final KeyValueStore _store;

  static const String _corruptedDataMessage =
      'Data permainan di perangkat ini perlu dimulai ulang. Kamu bisa mulai petualangan baru dengan aman.';
  static const String _writeFailureMessage =
      'Maaf, kemajuan belum berhasil disimpan saat ini. Kamu tetap bisa melanjutkan cerita.';

  /// Membaca dan memvalidasi envelope `sc_v1_local_profile` menjadi [LocalProfile].
  @override
  Future<StorageReadResult<LocalProfile>> readProfile() async {
    return _readEnvelope<LocalProfile>(
      LocalStorageKeys.localProfile,
      LocalProfile.tryFromJson,
    );
  }

  /// Menulis [profile] ke key `sc_v1_local_profile` dalam envelope berversi skema.
  @override
  Future<StorageWriteResult> saveProfile(LocalProfile profile) {
    return _writeEnvelope(LocalStorageKeys.localProfile, profile.toJson());
  }

  /// Membaca dan memvalidasi envelope `sc_v1_story_session` menjadi [StorySession].
  @override
  Future<StorageReadResult<StorySession>> readSession() async {
    return _readEnvelope<StorySession>(
      LocalStorageKeys.storySession,
      StorySession.tryFromJson,
    );
  }

  /// Menyimpan checkpoint [session] dan menandai progres episode sebagai `inProgress` bila status sebelumnya belum `completed`.
  @override
  Future<StorageWriteResult> saveCheckpoint(StorySession session) async {
    final sessionWrite = await _writeEnvelope(
      LocalStorageKeys.storySession,
      session.toJson(),
    );
    if (!sessionWrite.success) return sessionWrite;

    // Perbarui status episode ke `in_progress` hanya jika belum `completed`.
    final progressRead = await readAllProgress();
    final existingList = progressRead.data ?? const <EpisodeProgress>[];
    final key =
        '${session.profileId}::${session.gradeTrack.wireValue}::${session.episodeId}';
    final existing = existingList.where((p) => p.compositeKey == key).firstOrNull;
    if (existing == null || existing.status != EpisodeStatus.completed) {
      await saveProgress(
        EpisodeProgress(
          profileId: session.profileId,
          episodeId: session.episodeId,
          gradeTrack: session.gradeTrack,
          status: EpisodeStatus.inProgress,
        ),
      );
    }
    return const StorageWriteResult.ok();
  }

  /// Menghapus key `sc_v1_story_session` dari penyimpanan lokal.
  @override
  Future<StorageWriteResult> clearSession() =>
      _removeKey(LocalStorageKeys.storySession);

  /// Membaca seluruh daftar [EpisodeProgress] dari envelope `sc_v1_episode_progress`.
  @override
  Future<StorageReadResult<List<EpisodeProgress>>> readAllProgress() async {
    return _readListEnvelope<EpisodeProgress>(
      LocalStorageKeys.episodeProgress,
      EpisodeProgress.tryFromJson,
    );
  }

  /// Melakukan *upsert* satu [progress] ke daftar progres lokal berdasarkan `compositeKey`.
  @override
  Future<StorageWriteResult> saveProgress(EpisodeProgress progress) async {
    final readResult = await readAllProgress();
    final map = <String, EpisodeProgress>{
      for (final item in readResult.data ?? const <EpisodeProgress>[])
        item.compositeKey: item,
    };
    map[progress.compositeKey] = progress;
    return _writeEnvelope(
      LocalStorageKeys.episodeProgress,
      map.values.map((e) => e.toJson()).toList(growable: false),
    );
  }

  /// Membaca seluruh daftar [RewardLedgerEntry] dari envelope `sc_v1_reward_ledger`.
  @override
  Future<StorageReadResult<List<RewardLedgerEntry>>> readRewardLedger() async {
    return _readListEnvelope<RewardLedgerEntry>(
      LocalStorageKeys.rewardLedger,
      RewardLedgerEntry.tryFromJson,
    );
  }

  /// Membaca dan memvalidasi state taman lokal dari envelope `sc_v1_garden_state`.
  @override
  Future<StorageReadResult<GardenState>> readGardenState() async {
    return _readEnvelope<GardenState>(
      LocalStorageKeys.gardenState,
      GardenState.tryFromJson,
    );
  }

  /// Menulis [gardenState] ke key `sc_v1_garden_state` dalam envelope berversi skema.
  @override
  Future<StorageWriteResult> saveGardenState(GardenState gardenState) {
    return _writeEnvelope(LocalStorageKeys.gardenState, gardenState.toJson());
  }

  /// Membaca [AppSettings] dari penyimpanan lokal dan mengembalikan [AppSettings.defaults] bila belum pernah disimpan.
  @override
  Future<StorageReadResult<AppSettings>> readSettings() async {
    final result = _readEnvelope<AppSettings>(
      LocalStorageKeys.appSettings,
      AppSettings.tryFromJson,
    );
    if (result.isEmpty) {
      return const StorageReadResult.found(AppSettings.defaults);
    }
    return result;
  }

  /// Menulis preferensi [settings] ke key `sc_v1_app_settings`.
  @override
  Future<StorageWriteResult> saveSettings(AppSettings settings) {
    return _writeEnvelope(LocalStorageKeys.appSettings, settings.toJson());
  }

  /// Memperbarui jalur kelas pada profil aktif ke [newTrack] dan membersihkan sesi aktif track lama tanpa menghapus riwayat progres maupun reward.
  @override
  Future<StorageWriteResult> switchGradeTrack(GradeTrack newTrack) async {
    final profileResult = await readProfile();
    final current = profileResult.data;
    if (current == null) {
      return const StorageWriteResult.failed(
        userFriendlyMessage:
            'Profil belum ditemukan. Yuk pilih jalur kelas dulu.',
        technicalError: 'Cannot switch gradeTrack without LocalProfile.',
      );
    }

    if (current.gradeTrack == newTrack) {
      return const StorageWriteResult.ok();
    }

    final updated = current.copyWith(gradeTrack: newTrack);
    final writeResult = await saveProfile(updated);
    if (!writeResult.success) return writeResult;

    // Bersihkan checkpoint sesi aktif milik track lama agar tombol "Lanjutkan"
    // tidak membuka node track berbeda, tetapi JANGAN hapus EpisodeProgress/RewardLedger lama (EC-016).
    final sessionResult = await readSession();
    final activeSession = sessionResult.data;
    if (activeSession != null && activeSession.gradeTrack != newTrack) {
      await clearSession();
    }

    return const StorageWriteResult.ok();
  }

  /// Memeriksa kecocokan sesi aktif terhadap [episode] (versi konten & keberadaan node) untuk menentukan apakah lanjut, mulai ulang karena pembaruan, atau mulai baru.
  @override
  Future<ResumeResolution> resolveResumeSession(
    EpisodeDefinition episode,
  ) async {
    final sessionResult = await readSession();
    final session = sessionResult.data;
    if (session == null ||
        session.episodeId != episode.episodeId ||
        session.gradeTrack != episode.gradeTrack) {
      return StartFreshEpisode(episode.startNodeId);
    }

    final versionMatches = session.contentVersion == episode.contentVersion;
    final nodeExists = episode.nodeById(session.currentNodeId) != null;

    if (!versionMatches || !nodeExists) {
      await clearSession();
      return RestartDueToContentUpdate(
        startNodeId: episode.startNodeId,
        noticeMessage:
            'Cerita perlu dimulai kembali karena ada pembaruan. Progres yang sudah selesai tetap aman.',
      );
    }

    return ResumeFromCheckpoint(session.currentNodeId);
  }

  /// Menyimpan status `completed`, mencatat [rewardId] secara *idempotent* ke buku besar reward, dan menghapus checkpoint sesi aktif.
  @override
  Future<CompletionRecordResult> recordEpisodeCompletion({
    required String profileId,
    required EpisodeDefinition episode,
    required String rewardId,
    DateTime? completedAt,
  }) async {
    final now = (completedAt ?? DateTime.now()).toUtc();
    final progress = EpisodeProgress(
      profileId: profileId,
      episodeId: episode.episodeId,
      gradeTrack: episode.gradeTrack,
      status: EpisodeStatus.completed,
      completedAt: now,
    );

    final progressWrite = await saveProgress(progress);
    if (!progressWrite.success) {
      return CompletionRecordResult(
        writeResult: progressWrite,
        rewardNewlyAwarded: false,
      );
    }

    final ledgerRead = await readRewardLedger();
    final entries = <String, RewardLedgerEntry>{
      for (final entry in ledgerRead.data ?? const <RewardLedgerEntry>[])
        entry.compositeKey: entry,
    };

    final candidate = RewardLedgerEntry(
      profileId: profileId,
      gradeTrack: episode.gradeTrack,
      sourceEpisodeId: episode.episodeId,
      contentVersion: episode.contentVersion,
      rewardId: rewardId,
      awardedAt: now,
    );

    final alreadyAwarded = entries.containsKey(candidate.compositeKey);
    if (!alreadyAwarded) {
      entries[candidate.compositeKey] = candidate;
      final ledgerWrite = await _writeEnvelope(
        LocalStorageKeys.rewardLedger,
        entries.values.map((e) => e.toJson()).toList(growable: false),
      );
      if (!ledgerWrite.success) {
        return CompletionRecordResult(
          writeResult: ledgerWrite,
          rewardNewlyAwarded: false,
          progress: progress,
        );
      }
    }

    // Hapus sesi aktif karena episode sudah mencapai ending.
    await clearSession();

    return CompletionRecordResult(
      writeResult: const StorageWriteResult.ok(),
      rewardNewlyAwarded: !alreadyAwarded,
      progress: progress,
      rewardEntry: entries[candidate.compositeKey],
    );
  }

  /// Menghapus seluruh key dalam [LocalStorageKeys.resettableKeys] secara berurutan tanpa menyentuh `sc_v1_app_settings`.
  @override
  Future<StorageWriteResult> resetAllProgress() async {
    for (final key in LocalStorageKeys.resettableKeys) {
      final result = await _removeKey(key);
      if (!result.success) {
        return result;
      }
    }
    return const StorageWriteResult.ok();
  }

  /// Membaca JSON envelope berversi skema pada [key] lalu mendeserialisasikan field `data` dengan [parser], atau mengembalikan status kosong/korup.
  StorageReadResult<T> _readEnvelope<T>(
    String key,
    T? Function(Object? raw) parser,
  ) {
    final String? rawString;
    try {
      rawString = _store.getString(key);
    } catch (_) {
      return const StorageReadResult.corrupted(_corruptedDataMessage);
    }

    if (rawString == null || rawString.trim().isEmpty) {
      return const StorageReadResult.empty();
    }

    final Object? decoded;
    try {
      decoded = jsonDecode(rawString);
    } on FormatException {
      return const StorageReadResult.corrupted(_corruptedDataMessage);
    }

    if (decoded is! Map<String, dynamic> ||
        decoded['schemaVersion'] != LocalStorageKeys.schemaVersion) {
      return const StorageReadResult.corrupted(_corruptedDataMessage);
    }

    final parsed = parser(decoded['data']);
    if (parsed == null) {
      return const StorageReadResult.corrupted(_corruptedDataMessage);
    }
    return StorageReadResult.found(parsed);
  }

  /// Membaca envelope bertipe list pada [key] dan memvalidasi setiap elemennya dengan [itemParser] sehingga seluruh list ditolak bila ada elemen korup.
  StorageReadResult<List<T>> _readListEnvelope<T>(
    String key,
    T? Function(Object? raw) itemParser,
  ) {
    return _readEnvelope<List<T>>(key, (raw) {
      if (raw is! List) return null;
      final items = <T>[];
      for (final element in raw) {
        final parsed = itemParser(element);
        if (parsed == null) return null;
        items.add(parsed);
      }
      return List<T>.unmodifiable(items);
    });
  }

  /// Membungkus [payload] dalam envelope `schemaVersion` lalu menyimpannya ke [key] dengan penanganan galat aman.
  Future<StorageWriteResult> _writeEnvelope(String key, Object payload) async {
    try {
      final encoded = jsonEncode(<String, dynamic>{
        'schemaVersion': LocalStorageKeys.schemaVersion,
        'data': payload,
      });
      final ok = await _store.setString(key, encoded);
      if (!ok) {
        return const StorageWriteResult.failed(
          userFriendlyMessage: _writeFailureMessage,
          technicalError: 'KeyValueStore.setString returned false.',
        );
      }
      return const StorageWriteResult.ok();
    } catch (e) {
      return StorageWriteResult.failed(
        userFriendlyMessage: _writeFailureMessage,
        technicalError: e.toString(),
      );
    }
  }

  /// Menghapus [key] dari [_store] dan mengembalikan [StorageWriteResult.failed] ramah pengguna bila gagal.
  Future<StorageWriteResult> _removeKey(String key) async {
    try {
      final ok = await _store.remove(key);
      if (!ok) {
        return const StorageWriteResult.failed(
          userFriendlyMessage:
              'Maaf, data belum berhasil dihapus. Silakan coba lagi.',
          technicalError: 'KeyValueStore.remove returned false.',
        );
      }
      return const StorageWriteResult.ok();
    } catch (e) {
      return StorageWriteResult.failed(
        userFriendlyMessage:
            'Maaf, data belum berhasil dihapus. Silakan coba lagi.',
        technicalError: e.toString(),
      );
    }
  }
}
