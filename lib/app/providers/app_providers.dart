import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/audio/audio_service.dart';
import '../../data/local_storage/local_storage_models.dart';
import '../../data/repositories/content_repository.dart';
import '../../data/repositories/local_storage_repository.dart';
import '../../game_engine/models/episode_definition.dart';
import '../../game_engine/models/grade_track.dart';
import '../../game_engine/models/story_node.dart';

/// Provider kendali animasi atmosfer berkelanjutan (awan berjalan, hujan rintik,
/// bintang berkelip, gerakan *idle* karakter).
/// Default `true` pada runtime nyata (Chrome & Android), dan dapat di-override ke
/// `false` pada *widget/integration test* agar `tester.pumpAndSettle()` tidak *timeout*.
final ambientAnimationsEnabledProvider = Provider<bool>((ref) => true);

/// Provider [SharedPreferences] yang di-override saat bootstrap di `main.dart` dan widget test.
final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError(
    'sharedPreferencesProvider harus di-override pada ProviderScope.',
  );
});

/// Provider *Repository Interface* penyimpanan lokal (ADR-003).
final localStorageRepositoryProvider = Provider<LocalStorageRepository>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  return SharedPreferencesStorageRepository.fromPrefs(prefs);
});

/// Provider *Repository Interface* konten episode lokal (ADR-002).
final contentRepositoryProvider = Provider<ContentRepository>((ref) {
  return LocalAssetContentRepository(requireApproved: false);
});

/// Provider layanan audio lokal (*offline*).
/// Default menggunakan [NoOpAudioService] agar *widget/integration test* headless
/// bebas `MissingPluginException`; pada runtime nyata (`main.dart`) di-override
/// dengan [AudioPlayersAudioService].
final audioServiceProvider = Provider<AudioService>((ref) {
  final service = NoOpAudioService();
  ref.onDispose(service.dispose);
  return service;
});

/// State terpusat profil, sesi aktif, progres, reward, Taman Sahabatku, dan pengaturan lokal.
@immutable
final class AppState {
  /// Membuat snapshot state aplikasi terpusat dengan nilai awal kosong untuk profil, daftar progres, reward, taman, dan pengaturan default.
  const AppState({
    this.profile,
    this.activeSession,
    this.progressList = const <EpisodeProgress>[],
    this.rewardLedger = const <RewardLedgerEntry>[],
    this.gardenState = GardenState.empty,
    this.settings = AppSettings.defaults,
    this.storageNotice,
  });

  final LocalProfile? profile;
  final StorySession? activeSession;
  final List<EpisodeProgress> progressList;
  final List<RewardLedgerEntry> rewardLedger;
  final GardenState gardenState;
  final AppSettings settings;
  final String? storageNotice;

  /// Mengembalikan `true` jika pengguna sudah memiliki profil lokal aktif pada perangkat ini.
  bool get hasProfile => profile != null;

  /// Mengembalikan `true` bila terdapat sesi cerita yang belum selesai dan cocok dengan `profileId` serta `gradeTrack` aktif.
  bool get hasUnfinishedSessionForCurrentTrack {
    final p = profile;
    final s = activeSession;
    if (p == null || s == null) return false;
    return s.profileId == p.profileId && s.gradeTrack == p.gradeTrack;
  }

  /// Menentukan [EpisodeStatus] untuk kombinasi [episodeId] dan [track] berdasarkan daftar progres tersimpan serta sesi aktif.
  EpisodeStatus statusForEpisode(String episodeId, GradeTrack track) {
    final p = profile;
    if (p == null) return EpisodeStatus.available;
    final key = '${p.profileId}::${track.wireValue}::$episodeId';
    for (final item in progressList) {
      if (item.compositeKey == key) {
        return item.status;
      }
    }
    if (activeSession != null &&
        activeSession!.episodeId == episodeId &&
        activeSession!.gradeTrack == track) {
      return EpisodeStatus.inProgress;
    }
    return EpisodeStatus.available;
  }

  /// Menghasilkan salinan [AppState] dengan pembaruan selektif serta flag eksplisit untuk mengosongkan profil, sesi, atau notifikasi penyimpanan.
  AppState copyWith({
    LocalProfile? profile,
    bool clearProfile = false,
    StorySession? activeSession,
    bool clearSession = false,
    List<EpisodeProgress>? progressList,
    List<RewardLedgerEntry>? rewardLedger,
    GardenState? gardenState,
    AppSettings? settings,
    String? storageNotice,
    bool clearNotice = false,
  }) {
    return AppState(
      profile: clearProfile ? null : (profile ?? this.profile),
      activeSession: clearSession
          ? null
          : (activeSession ?? this.activeSession),
      progressList: progressList ?? this.progressList,
      rewardLedger: rewardLedger ?? this.rewardLedger,
      gardenState: gardenState ?? this.gardenState,
      settings: settings ?? this.settings,
      storageNotice: clearNotice ? null : (storageNotice ?? this.storageNotice),
    );
  }
}

/// Controller state aplikasi berbasis `AsyncNotifier` (`flutter_riverpod` tanpa code-gen).
class AppStateController extends AsyncNotifier<AppState> {
  Future<void> _gardenWriteQueue = Future<void>.value();

  /// Memuat state awal aplikasi dari penyimpanan lokal saat [AppStateController] pertama kali diinisialisasi oleh Riverpod.
  @override
  Future<AppState> build() async {
    return _loadFromStorage();
  }

  /// Membaca seluruh entitas lokal dari [LocalStorageRepository], merekonsiliasi state Taman Sahabatku, dan menyelaraskan pengaturan ke [AudioService].
  Future<AppState> _loadFromStorage() async {
    final repo = ref.read(localStorageRepositoryProvider);
    final profileRes = await repo.readProfile();
    final sessionRes = await repo.readSession();
    final progressRes = await repo.readAllProgress();
    final ledgerRes = await repo.readRewardLedger();
    final gardenRes = await repo.readGardenState();
    final settingsRes = await repo.readSettings();

    String? notice;
    if (profileRes.isCorrupted ||
        sessionRes.isCorrupted ||
        progressRes.isCorrupted ||
        ledgerRes.isCorrupted ||
        gardenRes.isCorrupted) {
      notice =
          profileRes.userFriendlyMessage ??
          sessionRes.userFriendlyMessage ??
          gardenRes.userFriendlyMessage ??
          'Data permainan perlu dimulai ulang dengan aman.';
    }

    final progressList = progressRes.data ?? const <EpisodeProgress>[];
    final rewardLedger = ledgerRes.data ?? const <RewardLedgerEntry>[];
    final rawGarden = gardenRes.data ?? GardenState.empty;
    final reconciledGarden = rawGarden.reconciledWith(
      hasProfile: profileRes.data != null,
      profileId: profileRes.data?.profileId,
      progressList: progressList,
      rewardLedger: rewardLedger,
    );

    // Backfill otomatis & aman untuk profil lama atau progres Episode 01 yang sudah ada.
    if (profileRes.data != null &&
        (gardenRes.isEmpty ||
            gardenRes.isCorrupted ||
            reconciledGarden != rawGarden)) {
      await repo.saveGardenState(reconciledGarden);
    }

    final settings = settingsRes.data ?? AppSettings.defaults;
    ref
        .read(audioServiceProvider)
        .syncSettings(
          narrationEnabled: settings.narrationEnabled,
          sfxEnabled: settings.sfxEnabled,
        );

    return AppState(
      profile: profileRes.data,
      activeSession: sessionRes.data,
      progressList: progressList,
      rewardLedger: rewardLedger,
      gardenState: reconciledGarden,
      settings: settings,
      storageNotice: notice,
    );
  }

  /// Membuat profil lokal baru dengan prinsip minimalisasi data lokal (nama panggilan opsional tersimpan hanya di perangkat ini tanpa akun/server) dan langsung membuka Stiker Sambutan (**Kucing Sekolah**).
  Future<StorageWriteResult> createProfile({
    required GradeTrack gradeTrack,
    required String avatarId,
    String? nickname,
  }) async {
    final repo = ref.read(localStorageRepositoryProvider);
    final profile = LocalProfile(
      profileId: _generateRandomProfileId(),
      avatarId: avatarId,
      gradeTrack: gradeTrack,
      nickname: nickname,
      createdAt: DateTime.now().toUtc(),
    );
    final write = await repo.saveProfile(profile);
    if (!write.success) {
      _setNotice(write.userFriendlyMessage);
      return write;
    }
    // Pastikan Stiker Sambutan (Kucing Sekolah) langsung terbuka saat profil dibuat.
    final existingGarden =
        (await repo.readGardenState()).data ?? GardenState.empty;
    await repo.saveGardenState(
      existingGarden.unlockStickers(const <String>[
        GardenStickerCatalog.kucingSekolahId,
      ]),
    );
    final refreshed = await _loadFromStorage();
    state = AsyncData(refreshed);
    return write;
  }

  /// Mengganti jalur kelas tanpa menghapus progres jalur lama (`EC-016`).
  Future<StorageWriteResult> switchGradeTrack(GradeTrack newTrack) async {
    final repo = ref.read(localStorageRepositoryProvider);
    final write = await repo.switchGradeTrack(newTrack);
    if (!write.success) {
      _setNotice(write.userFriendlyMessage);
      return write;
    }
    state = AsyncData(await _loadFromStorage());
    return write;
  }

  /// Memperbarui pengaturan aksesibilitas & audio (`AppSettings`).
  Future<StorageWriteResult> updateSettings(AppSettings next) async {
    final repo = ref.read(localStorageRepositoryProvider);
    final write = await repo.saveSettings(next);
    if (!write.success) {
      _setNotice(write.userFriendlyMessage);
      return write;
    }
    ref
        .read(audioServiceProvider)
        .syncSettings(
          narrationEnabled: next.narrationEnabled,
          sfxEnabled: next.sfxEnabled,
        );
    final current = state.value ?? const AppState();
    state = AsyncData(current.copyWith(settings: next, clearNotice: true));
    return write;
  }

  /// Menyimpan checkpoint sesi aktif.
  Future<StorageWriteResult> saveCheckpoint(StorySession session) async {
    final repo = ref.read(localStorageRepositoryProvider);
    final write = await repo.saveCheckpoint(session);
    if (!write.success) {
      _setNotice(write.userFriendlyMessage);
      return write;
    }
    state = AsyncData(await _loadFromStorage());
    return write;
  }

  /// Mencatat penyelesaian episode dan reward *idempotent* (`EC-017`–`EC-019`).
  Future<CompletionRecordResult> recordEpisodeCompletion({
    required EpisodeDefinition episode,
    required String rewardId,
  }) async {
    final profile = state.value?.profile;
    if (profile == null) {
      return const CompletionRecordResult(
        writeResult: StorageWriteResult.failed(
          userFriendlyMessage: 'Profil belum siap untuk menyimpan kemajuan.',
          technicalError: 'Missing LocalProfile during recordEpisodeCompletion',
        ),
        rewardNewlyAwarded: false,
      );
    }

    final repo = ref.read(localStorageRepositoryProvider);
    final result = await repo.recordEpisodeCompletion(
      profileId: profile.profileId,
      episode: episode,
      rewardId: rewardId,
    );
    if (!result.writeResult.success) {
      _setNotice(result.writeResult.userFriendlyMessage);
      return result;
    }
    if (episode.episodeId == 'ep01') {
      final currentGarden = state.value?.gardenState ?? GardenState.welcome();
      final nextGarden = currentGarden.unlockStickers(
        GardenStickerCatalog.ep01AllStickerIds,
      );
      if (nextGarden != currentGarden) {
        await repo.saveGardenState(nextGarden);
      }
    } else if (GardenStickerCatalog.isValidId(rewardId)) {
      final currentGarden = state.value?.gardenState ?? GardenState.welcome();
      final nextGarden = currentGarden.unlockStickers(<String>[rewardId]);
      if (nextGarden != currentGarden) {
        await repo.saveGardenState(nextGarden);
      }
    }
    state = AsyncData(await _loadFromStorage());
    return result;
  }

  /// Memperbarui `GardenState` secara optimis (tanpa *flicker* pasca-drag dan
  /// tanpa *lost update* saat input cepat/keyboard repeat) sambil menserialisasikan
  /// penulisan ke [LocalStorageRepository].
  Future<StorageWriteResult> _mutateGardenState(
    GardenState Function(GardenState current) transform, {
    bool requireProfileError = false,
  }) async {
    final current = state.value;
    if (current == null || !current.hasProfile) {
      if (requireProfileError) {
        return const StorageWriteResult.failed(
          userFriendlyMessage:
              'Profil belum siap untuk menyimpan Taman Sahabatku.',
          technicalError: 'Missing LocalProfile during garden mutation',
        );
      }
      return const StorageWriteResult.ok();
    }

    final previousGarden = current.gardenState;
    final nextGarden = transform(previousGarden);
    if (nextGarden == previousGarden) {
      return const StorageWriteResult.ok();
    }

    // Perbarui state in-memory seketika agar tidak ada flicker atau lost-update.
    state = AsyncData(current.copyWith(gardenState: nextGarden));

    final repo = ref.read(localStorageRepositoryProvider);
    late StorageWriteResult writeResult;
    final previousQueue = _gardenWriteQueue;
    final writeTask = () async {
      await previousQueue;
      final latestGarden = state.value?.gardenState ?? nextGarden;
      writeResult = await repo.saveGardenState(latestGarden);
    }();
    _gardenWriteQueue = writeTask.catchError((_) {});
    await writeTask;

    if (!writeResult.success) {
      final latest = state.value;
      if (latest != null) {
        state = AsyncData(
          latest.copyWith(
            gardenState: previousGarden,
            storageNotice: writeResult.userFriendlyMessage,
          ),
        );
      }
    }
    return writeResult;
  }

  /// Membuka stiker **Taman Sahabatku** secara *idempotent* (mengabaikan ID asing).
  Future<StorageWriteResult> unlockGardenStickers(Iterable<String> stickerIds) {
    return _mutateGardenState((g) => g.unlockStickers(stickerIds));
  }

  /// Memasang atau memindahkan satu stiker di kanvas **Taman Sahabatku**.
  Future<StorageWriteResult> placeOrMoveGardenSticker({
    required String stickerId,
    double? x,
    double? y,
  }) {
    return _mutateGardenState(
      (g) => g.placeOrMoveSticker(stickerId: stickerId, x: x, y: y),
      requireProfileError: true,
    );
  }

  /// Mengembalikan satu stiker dari kanvas ke laci bawah.
  Future<StorageWriteResult> removeGardenSticker(String stickerId) {
    return _mutateGardenState((g) => g.removePlacedSticker(stickerId));
  }

  /// Merapikan taman dengan mengembalikan seluruh stiker terpasang ke laci bawah.
  Future<StorageWriteResult> clearPlacedGardenStickers() {
    return _mutateGardenState((g) => g.clearPlacedStickers());
  }

  /// Melakukan *full local wipe* 5 entitas progres/profil/taman sambil menjaga `AppSettings` (`EC-032`).
  Future<StorageWriteResult> resetAllProgress() async {
    final repo = ref.read(localStorageRepositoryProvider);
    final write = await repo.resetAllProgress();
    if (!write.success) {
      _setNotice(write.userFriendlyMessage);
      return write;
    }
    state = AsyncData(await _loadFromStorage());
    return write;
  }

  /// Menempelkan pesan notifikasi penyimpanan [message] ke state aktif bila state sudah siap dan pesan tidak `null`.
  void _setNotice(String? message) {
    final current = state.value;
    if (current != null && message != null) {
      state = AsyncData(current.copyWith(storageNotice: message));
    }
  }

  /// Menghasilkan ID profil lokal acak berformat `sc_<12 alfanumerik>` menggunakan `Random.secure()`.
  static String _generateRandomProfileId() {
    final rng = Random.secure();
    const chars = 'abcdefghijklmnopqrstuvwxyz0123456789';
    final suffix = List.generate(
      12,
      (_) => chars[rng.nextInt(chars.length)],
    ).join();
    return 'sc_$suffix';
  }
}

final appStateProvider = AsyncNotifierProvider<AppStateController, AppState>(
  AppStateController.new,
);

/// State aktif untuk *Story Player*.
@immutable
final class StoryPlayerState {
  /// Membuat snapshot state *Story Player* untuk memuat episode, melacak node aktif, refleksi terpilih, flag sesi in-memory, serta status transisi dan peringatan penyimpanan.
  const StoryPlayerState({
    this.isLoading = false,
    this.episode,
    this.currentNodeId,
    this.errorMessage,
    this.updateNotice,
    this.selectedReflectionOptionId,
    this.isTransitioning = false,
    this.rewardNewlyAwarded,
    this.storageWriteWarning,
    this.sessionFlags = const <String>{},
  });

  final bool isLoading;
  final EpisodeDefinition? episode;
  final String? currentNodeId;
  final String? errorMessage;
  final String? updateNotice;
  final String? selectedReflectionOptionId;

  /// Mengunci input pilihan saat transisi untuk mencegah *double-tap* (`EC-023`/`EC-024`).
  final bool isTransitioning;
  final bool? rewardNewlyAwarded;
  final String? storageWriteWarning;

  /// Himpunan flag sesi *in-memory* (Schema v2) yang hanya hidup selama sesi
  /// cerita aktif dan tidak pernah diserialisasi, disimpan ke perangkat, maupun dicatat ke log.
  final Set<String> sessionFlags;

  /// Mengambil objek [StoryNode] aktif berdasarkan [currentNodeId] pada [episode], atau `null` bila belum dimuat.
  StoryNode? get currentNode => (episode != null && currentNodeId != null)
      ? episode!.nodeById(currentNodeId!)
      : null;

  /// Mengembalikan `true` jika episode sedang dimainkan dan belum mencapai [EndingNode].
  bool get isSessionInProgress {
    final node = currentNode;
    return episode != null && node != null && node is! EndingNode;
  }

  /// Menghasilkan salinan [StoryPlayerState] dengan pembaruan selektif serta flag eksplisit untuk membersihkan galat, notifikasi, pilihan refleksi, status reward, atau [sessionFlags].
  StoryPlayerState copyWith({
    bool? isLoading,
    EpisodeDefinition? episode,
    String? currentNodeId,
    String? errorMessage,
    bool clearError = false,
    String? updateNotice,
    bool clearUpdateNotice = false,
    String? selectedReflectionOptionId,
    bool clearReflectionSelection = false,
    bool? isTransitioning,
    bool? rewardNewlyAwarded,
    bool clearRewardFlag = false,
    String? storageWriteWarning,
    bool clearStorageWarning = false,
    Set<String>? sessionFlags,
    bool clearSessionFlags = false,
  }) {
    return StoryPlayerState(
      isLoading: isLoading ?? this.isLoading,
      episode: episode ?? this.episode,
      currentNodeId: currentNodeId ?? this.currentNodeId,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      updateNotice: clearUpdateNotice
          ? null
          : (updateNotice ?? this.updateNotice),
      selectedReflectionOptionId: clearReflectionSelection
          ? null
          : (selectedReflectionOptionId ?? this.selectedReflectionOptionId),
      isTransitioning: isTransitioning ?? this.isTransitioning,
      rewardNewlyAwarded: clearRewardFlag
          ? null
          : (rewardNewlyAwarded ?? this.rewardNewlyAwarded),
      storageWriteWarning: clearStorageWarning
          ? null
          : (storageWriteWarning ?? this.storageWriteWarning),
      sessionFlags: clearSessionFlags
          ? const <String>{}
          : (sessionFlags ?? this.sessionFlags),
    );
  }
}

/// Controller *Story Player* dengan checkpoint otomatis, *debounce* pilihan, dan reward *idempotent*.
class StoryPlayerController extends Notifier<StoryPlayerState> {
  /// Mengembalikan state awal kosong [StoryPlayerState] saat [StoryPlayerController] diinisialisasi oleh Riverpod.
  @override
  StoryPlayerState build() => const StoryPlayerState();

  /// Memuat episode dan memulihkan checkpoint (kecuali [forceRestart] = `true`).
  Future<void> loadEpisode({
    required String episodeId,
    required GradeTrack gradeTrack,
    bool forceRestart = false,
  }) async {
    state = const StoryPlayerState(isLoading: true);

    final contentRepo = ref.read(contentRepositoryProvider);
    final loadResult = await contentRepo.loadEpisode(
      episodeId: episodeId,
      gradeTrack: gradeTrack,
    );

    if (loadResult is ContentLoadFailure) {
      state = StoryPlayerState(
        isLoading: false,
        errorMessage: loadResult.userFriendlyMessage,
      );
      return;
    }

    final episode = (loadResult as ContentLoadSuccess).episode;
    String startNode = episode.startNodeId;
    String? notice;
    var resumedFromCheckpoint = false;

    if (!forceRestart) {
      final storageRepo = ref.read(localStorageRepositoryProvider);
      final resolution = await storageRepo.resolveResumeSession(episode);
      switch (resolution) {
        case ResumeFromCheckpoint(:final nodeId):
          startNode = nodeId;
          resumedFromCheckpoint = true;
        case RestartDueToContentUpdate(
          :final startNodeId,
          :final noticeMessage,
        ):
          startNode = startNodeId;
          notice = noticeMessage;
        case StartFreshEpisode(:final startNodeId):
          startNode = startNodeId;
      }
    }

    // Saat melanjutkan dari checkpoint, sessionFlags sengaja dimulai kosong
    // karena StorySession hanya menyimpan currentNodeId; seluruh varian teks
    // akan turun secara aman ke teks dasar. Saat mulai baru/restart, setFlags
    // pada node awal langsung diterapkan di memori.
    final initialFlags = resumedFromCheckpoint
        ? const <String>{}
        : applySessionFlags(
            const <String>{},
            episode.nodeById(startNode)?.setFlags ?? const <String>[],
          );

    state = StoryPlayerState(
      isLoading: false,
      episode: episode,
      currentNodeId: startNode,
      updateNotice: notice,
      sessionFlags: initialFlags,
    );

    await _persistNodeState(episode, startNode);
  }

  /// Melanjutkan dari node linear maupun setelah mini-game interaktif tuntas
  /// (`intro`, `story`, `consequence`, `feedback`, `emotion_sticker`, `clue_hunt`, `sentence_builder`).
  Future<void> advanceLinear() async {
    if (state.isTransitioning) return;
    final episode = state.episode;
    final node = state.currentNode;
    if (episode == null || node == null) return;

    final String? nextId = switch (node) {
      IntroNode(:final nextNodeId) => nextNodeId,
      StorySceneNode(:final nextNodeId) => nextNodeId,
      ConsequenceNode(:final feedbackNodeId) => feedbackNodeId,
      FeedbackNode(:final nextNodeId) => nextNodeId,
      EmotionStickerNode(:final nextNodeId) => nextNodeId,
      ClueHuntNode(:final nextNodeId) => nextNodeId,
      SentenceBuilderNode(:final nextNodeId) => nextNodeId,
      _ => null,
    };

    if (nextId == null) return;

    // Buka stiker tantangan interaktif Episode 01 secara idempotent saat tuntas.
    if (episode.episodeId == 'ep01') {
      final appController = ref.read(appStateProvider.notifier);
      if (node is EmotionStickerNode || node is ClueHuntNode) {
        await appController.unlockGardenStickers(const <String>[
          GardenStickerCatalog.bukuBimaId,
        ]);
      } else if (node is SentenceBuilderNode) {
        await appController.unlockGardenStickers(const <String>[
          GardenStickerCatalog.pelangiSekolahId,
        ]);
      }
    }

    await _transitionTo(episode, nextId);
  }

  /// Memilih opsi pada [ChoiceNode] dengan pengaman *double-tap* (`EC-023`/`EC-024`).
  Future<void> selectChoice(StoryChoice choice) async {
    if (state.isTransitioning) return;
    final episode = state.episode;
    final node = state.currentNode;
    if (episode == null || node is! ChoiceNode) return;

    await _transitionTo(
      episode,
      choice.consequenceNodeId,
      extraFlags: choice.setFlags,
    );
  }

  /// Memilih opsi refleksi pada [ReflectionNode].
  void selectReflectionOption(String optionId) {
    if (state.currentNode is! ReflectionNode) return;
    state = state.copyWith(selectedReflectionOptionId: optionId);
  }

  /// Menyelesaikan node [ReflectionNode] wajib dan berpindah ke [EndingNode].
  Future<void> completeReflection() async {
    if (state.isTransitioning) return;
    final episode = state.episode;
    final node = state.currentNode;
    if (episode == null || node is! ReflectionNode) return;
    if (node.required && state.selectedReflectionOptionId == null) return;

    await _transitionTo(episode, node.nextNodeId);
  }

  /// Menghapus banner pemberitahuan pembaruan konten dari state *Story Player* saat ini.
  void dismissUpdateNotice() {
    state = state.copyWith(clearUpdateNotice: true);
  }

  /// Mengatur ulang memori *Story Player* ke state awal kosong tanpa menghapus data tersimpan di perangkat.
  void resetPlayerMemory() {
    state = const StoryPlayerState();
  }

  /// Memindahkan *Story Player* secara aman ke [nextId] pada [episode] dengan kunci anti-*double-tap*,
  /// menggabungkan [extraFlags] dan `setFlags` node tujuan di memori, lalu menyimpan checkpoint/progresnya.
  Future<void> _transitionTo(
    EpisodeDefinition episode,
    String nextId, {
    Iterable<String> extraFlags = const <String>[],
  }) async {
    state = state.copyWith(isTransitioning: true);
    try {
      final target = episode.nodeById(nextId);
      if (target == null) {
        state = state.copyWith(
          isTransitioning: false,
          errorMessage: 'Bagian cerita ini belum tersedia. Ayo kembali ke beranda dulu, ya.',
        );
        return;
      }

      final nextFlags = applySessionFlags(
        applySessionFlags(state.sessionFlags, extraFlags),
        target.setFlags,
      );

      state = state.copyWith(
        currentNodeId: target.nodeId,
        clearReflectionSelection: true,
        clearUpdateNotice: true,
        sessionFlags: nextFlags,
      );

      await _persistNodeState(episode, target.nodeId);
    } finally {
      state = state.copyWith(isTransitioning: false);
    }
  }

  /// Menyimpan checkpoint sesi untuk node berjalan atau mencatat penyelesaian episode & reward *idempotent* saat [nodeId] adalah [EndingNode].
  Future<void> _persistNodeState(
    EpisodeDefinition episode,
    String nodeId,
  ) async {
    final appController = ref.read(appStateProvider.notifier);
    final profile = ref.read(appStateProvider).value?.profile;
    final node = episode.nodeById(nodeId);
    if (profile == null || node == null) return;

    if (node is EndingNode) {
      final completion = await appController.recordEpisodeCompletion(
        episode: episode,
        rewardId: node.rewardId,
      );
      if (!completion.writeResult.success) {
        state = state.copyWith(
          rewardNewlyAwarded: false,
          storageWriteWarning: completion.writeResult.userFriendlyMessage,
        );
      } else {
        state = state.copyWith(
          rewardNewlyAwarded: completion.rewardNewlyAwarded,
          clearStorageWarning: true,
        );
      }
      return;
    }

    final write = await appController.saveCheckpoint(
      StorySession(
        profileId: profile.profileId,
        episodeId: episode.episodeId,
        gradeTrack: episode.gradeTrack,
        currentNodeId: nodeId,
        contentVersion: episode.contentVersion,
        updatedAt: DateTime.now().toUtc(),
      ),
    );
    if (!write.success) {
      state = state.copyWith(storageWriteWarning: write.userFriendlyMessage);
    }
  }
}

final storyPlayerProvider =
    NotifierProvider<StoryPlayerController, StoryPlayerState>(
      StoryPlayerController.new,
    );
