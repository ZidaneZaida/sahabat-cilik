import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/providers/app_providers.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/assets/app_assets.dart';
import '../../../core/audio/app_audio_assets.dart';
import '../../../core/audio/audio_service.dart';
import '../../../core/widgets/child_illustrations.dart';
import '../../../core/widgets/game_ui.dart';
import '../../../core/widgets/responsive_container.dart';
import '../../../core/widgets/safe_back_button.dart';
import '../../../data/local_storage/local_storage_models.dart';
import '../../../game_engine/models/grade_track.dart';
import '../../../game_engine/models/story_node.dart';
import 'widgets/grade_ui_config.dart';
import 'widgets/interactive_mechanics.dart';
import 'widgets/views/story_choice_view.dart';
import 'widgets/views/story_ending_view.dart';
import 'widgets/views/story_exit_dialog.dart';
import 'widgets/views/story_feedback_view.dart';
import 'widgets/views/story_intro_view.dart';
import 'widgets/views/story_player_hud.dart';
import 'widgets/views/story_progress_and_info.dart';
import 'widgets/views/story_reflection_view.dart';
import 'widgets/views/story_scene_consequence_views.dart';
import 'widgets/views/story_status_views.dart';

/// Halaman *Story Player* bergaya **Full-Bleed Layered Visual Novel Game**
/// tanpa `AppBar` kotak kaku, mendukung seluruh 10 tipe node (`contentVersion: 2`),
/// Floating Tactile HUD (Keluar dengan *exit guard*, **Cuaca Hati**, Bantuan),
/// atmosfer dinamis (`AtmosphericStageLayer`), 4 mekanik interaktif
/// (`EmotionStickerBoard`, `ClueHuntStageOverlay`, `SentenceBuilderTray`, `RewindBannerButton`),
/// dan dukungan penuh `reducedMotion` serta `ambientAnimationsEnabledProvider`.
class StoryPlayerPage extends ConsumerStatefulWidget {
  /// Membuat halaman orkestrator Story Player untuk [episodeId] tertentu,
  /// dengan opsi [forceRestart] untuk memulai ulang episode dari awal tanpa
  /// memulihkan checkpoint tersimpan.
  const StoryPlayerPage({
    super.key,
    required this.episodeId,
    this.forceRestart = false,
  });

  final String episodeId;
  final bool forceRestart;

  /// Membuat state orkestrator [_StoryPlayerPageState] untuk mengelola siklus
  /// hidup episode, audio narasi/SFX, *exit guard*, dan perutean tampilan node.
  @override
  ConsumerState<StoryPlayerPage> createState() => _StoryPlayerPageState();
}

/// State orkestrator [StoryPlayerPage] yang memegang kepemilikan interaksi
/// Riverpod, siklus hidup `AudioService`, *exit guard* (`PopScope`), pemuatan
/// episode aman terhadap *deep-link race*, serta state visual lintas-node
/// (`_weatherOverride` dan `_triedChoiceKeys`).
class _StoryPlayerPageState extends ConsumerState<StoryPlayerPage> {
  late final AudioService _audioService;
  bool _loadRequested = false;
  bool _precached = false;
  String? _lastAutoPlayedNodeId;
  HeartWeather? _weatherOverride;
  bool _showBalloonBreathOverlay = false;

  /// Daftar ID node konflik yang memunculkan tombol **Kacamata Empati**
  /// (*"Lihat Perasaan Teman"*) di `StorySceneView` dan `StoryConsequenceView`.
  ///
  /// Catatan *technical debt*: daftar ID eksplisit ini akan digantikan oleh
  /// penanda generik pada modul peta/engine berikutnya.
  static const Set<String> _empathyConflictNodeIds = <String>{
    'ep01_g13_sc01',
    'ep01_g13_sc02',
    'ep01_g13_con01_a',
    'ep01_g46_sc01',
    'ep01_g46_sc02',
    'ep01_g46_con01_a',
    'ep01_g46_con01_b',
    'ep02_g13_story_conflict',
    'ep02_g13_consequence',
    'ep02_g46_story_conflict',
    'ep02_g46_consequence',
    'ep03_g13_story_conflict',
    'ep03_g13_consequence',
    'ep03_g46_story_conflict',
    'ep03_g46_consequence',
  };

  /// Daftar ID node konflik perundungan yang memunculkan pemicu **Jurus
  /// Upstander** (*"Apa yang Bisa Kamu Lakukan?"*).
  ///
  /// Catatan *technical debt*: ID konflik Episode 02 dan Episode 03
  /// (`ep03_g13_story_conflict`, `ep03_g46_story_conflict`, `ep03_g46_choice`)
  /// masih didaftarkan secara eksplisit; deteksi generik berbasis metadata node
  /// dijadwalkan pada modul peta/engine berikutnya.
  static const Set<String> _upstanderConflictNodeIds = <String>{
    'ep01_g13_sc02',
    'ep01_g46_sc02',
    'ep02_g46_story_conflict',
    'ep02_g46_choice',
    'ep03_g13_story_conflict',
    'ep03_g46_story_conflict',
    'ep03_g46_choice',
  };

  /// Menentukan apakah Cuaca Hati aktif bernuansa negatif (Mendung/Hujan)
  /// sehingga tombol regulasi emosi **Napas Balon 3 Detik** perlu ditampilkan.
  bool _isNegativeWeather(HeartWeather weather) =>
      weather == HeartWeather.rainy || weather == HeartWeather.cloudy;

  /// Menentukan apakah [nodeId] termasuk adegan konflik yang menampilkan
  /// tombol **Kacamata Empati**.
  bool _supportsEmpathyLens(String nodeId) =>
      _empathyConflictNodeIds.contains(nodeId);

  /// Menentukan apakah [nodeId] termasuk adegan perundungan yang menampilkan
  /// pemicu **Jurus Upstander**.
  bool _supportsUpstanderActions(String nodeId) =>
      _upstanderConflictNodeIds.contains(nodeId);

  /// Membuka lembar bawah **Jurus Upstander**, lalu saat anak memilih salah
  /// satu kartu aksi, memutar SFX positif, menampilkan apresiasi SnackBar,
  /// dan memajukan alur cerita.
  Future<void> _openUpstanderActions(
    BuildContext context, {
    required bool reducedMotion,
  }) async {
    final chosen = await showUpstanderActionBottomSheet(
      context,
      reducedMotion: reducedMotion,
    );
    if (!mounted || chosen == null) return;
    unawaited(_audioService.playSfx(SoundEffect.sparkleSuccess));
    ScaffoldMessenger.of(this.context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.secondary,
          content: Text(
            'Kamu hebat! Berani membela teman adalah tindakan keren.',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
          ),
        ),
      );
    _advanceAndResetWeather();
  }

  /// Membuka atau menutup overlay in-page **Napas Balon 3 Detik** tanpa
  /// berpindah rute.
  void _setBalloonBreathVisible(bool visible) {
    if (!mounted || _showBalloonBreathOverlay == visible) return;
    setState(() => _showBalloonBreathOverlay = visible);
  }

  final Set<String> _triedChoiceKeys = <String>{};
  Timer? _idleHighlightTimer;
  String? _idleTimerNodeId;
  bool _idleListenHighlightActive = false;
  Timer? _autoSpeakTimer;
  String? _autoSpeakTimerNodeId;

  /// Mengambil konfigurasi tampilan per nomor kelas ([GradeUiConfig]) untuk
  /// [profile] aktif.
  GradeUiConfig _gradeConfigForProfile(LocalProfile? profile) =>
      GradeUiConfig.fromProfile(profile);

  /// Membatalkan jadwal bicara otomatis TTS tertunda yang belum dijalankan.
  void _cancelAutoSpeakTimer() {
    _autoSpeakTimer?.cancel();
    _autoSpeakTimer = null;
    _autoSpeakTimerNodeId = null;
  }

  /// Membatalkan timer sorotan diam dan memadamkan cincin sorotan aktif.
  void _cancelIdleHighlight({bool updateUi = true}) {
    _idleHighlightTimer?.cancel();
    _idleHighlightTimer = null;
    if (_idleListenHighlightActive) {
      if (updateUi && mounted) {
        setState(() => _idleListenHighlightActive = false);
      } else {
        _idleListenHighlightActive = false;
      }
    }
  }

  /// Menjadwalkan sorotan tombol Dengarkan satu kali setelah durasi diam
  /// ([GradeUiConfig.idleHintMs]) setiap kali memasuki [nextNode] baru.
  void _scheduleIdleHighlight(StoryNode? nextNode, GradeUiConfig gradeConfig) {
    _cancelIdleHighlight();
    if (nextNode == null) {
      _idleTimerNodeId = null;
      return;
    }
    _idleTimerNodeId = nextNode.nodeId;
    _idleHighlightTimer = Timer(
      Duration(milliseconds: gradeConfig.idleHintMs),
      () {
        if (!mounted || _idleTimerNodeId != nextNode.nodeId) return;
        setState(() => _idleListenHighlightActive = true);
      },
    );
  }

  /// Membuka halaman Bantuan Anak (`/child/help`) sambil menghentikan VO aktif
  /// dan membatalkan timer sorotan diam serta jadwal bicara tertunda tanpa
  /// mengubah progres sesi.
  void _openHelpPage() {
    _cancelIdleHighlight();
    _cancelAutoSpeakTimer();
    unawaited(_audioService.stopVoiceOver());
    context.push('/child/help');
  }

  /// Mengambil dan menyimpan referensi `AudioService` lebih awal agar aman
  /// dipakai saat `dispose()`, lalu menjadwalkan pemuatan episode pada akhir
  /// frame pertama agar tidak memodifikasi provider ketika pohon sedang dibangun.
  @override
  void initState() {
    super.initState();
    _audioService = ref.read(audioServiceProvider);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _maybeLoadEpisode();
    });
  }

  /// Menghentikan narasi suara yang mungkin masih diputar dan membatalkan timer
  /// sorotan diam agar tidak terjadi kebocoran audio maupun timer aktif setelah
  /// halaman keluar dari pohon widget.
  @override
  void dispose() {
    _cancelIdleHighlight(updateUi: false);
    _cancelAutoSpeakTimer();
    unawaited(_audioService.stopVoiceOver());
    super.dispose();
  }

  /// Melakukan *precache* aset ilustrasi episode aktif tepat satu kali melalui
  /// penjaga `_precached` segera setelah dependensi `BuildContext` siap.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_precached) {
      _precached = true;
      if (widget.episodeId == 'ep03') {
        AppAssets.precacheEpisode03(context);
      } else if (widget.episodeId == 'ep02') {
        AppAssets.precacheEpisode02(context);
      } else {
        AppAssets.precacheEpisode01(context);
      }
    }
  }

  /// Mereset flag pemuatan, idempoten audio, *override* Cuaca Hati, dan daftar
  /// pilihan yang pernah dicoba serta menghentikan VO lama ketika [episodeId]
  /// atau [forceRestart] berubah pada rute yang sama, lalu memuat ulang episode.
  @override
  void didUpdateWidget(covariant StoryPlayerPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.episodeId != widget.episodeId ||
        oldWidget.forceRestart != widget.forceRestart) {
      _loadRequested = false;
      _lastAutoPlayedNodeId = null;
      _weatherOverride = null;
      _triedChoiceKeys.clear();
      _cancelIdleHighlight(updateUi: false);
      _cancelAutoSpeakTimer();
      unawaited(_audioService.stopVoiceOver());
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _maybeLoadEpisode();
      });
    }
  }

  /// Memuat episode secara aman tepat satu kali dengan menunggu `appStateProvider`
  /// selesai memuat profil lokal agar *deep-link* atau muat ulang Web tidak
  /// keliru memakai jalur kelas default maupun gagal menyimpan checkpoint.
  void _maybeLoadEpisode() {
    if (!mounted || _loadRequested) return;
    final asyncApp = ref.read(appStateProvider);
    if (asyncApp.isLoading) return;
    _loadRequested = true;
    final track = asyncApp.value?.profile?.gradeTrack ?? GradeTrack.grade13;
    ref
        .read(storyPlayerProvider.notifier)
        .loadEpisode(
          episodeId: widget.episodeId,
          gradeTrack: track,
          forceRestart: widget.forceRestart,
        );
  }

  /// Mengambil pasangan teks dasar dan teks teresolusi untuk seluruh node
  /// berteks agar aturan audio TTS dan F2 (*speak once on node entry*) selalu
  /// membacakan teks yang sama persis dengan yang ditampilkan.
  ({String baseText, String displayedText})? _resolveAutoSpeakText(
    StoryNode node, {
    required Set<String> sessionFlags,
    required bool preferShortText,
  }) {
    return switch (node) {
      IntroNode() => (
        baseText: node.text,
        displayedText: resolveVariantText(
          baseText: node.text,
          baseShortText: node.shortText,
          variants: const <StoryTextVariant>[],
          sessionFlags: sessionFlags,
          preferShort: preferShortText,
        ),
      ),
      StorySceneNode() => (
        baseText: node.text,
        displayedText: resolveVariantText(
          baseText: node.text,
          baseShortText: node.shortText,
          variants: node.variants,
          sessionFlags: sessionFlags,
          preferShort: preferShortText,
        ),
      ),
      ConsequenceNode() => (
        baseText: node.text,
        displayedText: resolveVariantText(
          baseText: node.text,
          baseShortText: node.shortText,
          variants: node.variants,
          sessionFlags: sessionFlags,
          preferShort: preferShortText,
        ),
      ),
      FeedbackNode() => (
        baseText: node.message,
        displayedText: resolveVariantText(
          baseText: node.message,
          baseShortText: node.shortText,
          variants: node.variants,
          sessionFlags: sessionFlags,
          preferShort: preferShortText,
        ),
      ),
      ChoiceNode() => (
        baseText: node.prompt,
        displayedText: resolveVariantText(
          baseText: node.prompt,
          baseShortText: node.shortText,
          variants: const <StoryTextVariant>[],
          sessionFlags: sessionFlags,
          preferShort: preferShortText,
        ),
      ),
      EmotionStickerNode() => (
        baseText: node.prompt,
        displayedText: resolveVariantText(
          baseText: node.prompt,
          baseShortText: node.shortText,
          variants: const <StoryTextVariant>[],
          sessionFlags: sessionFlags,
          preferShort: preferShortText,
        ),
      ),
      ClueHuntNode() => (
        baseText: node.prompt,
        displayedText: resolveVariantText(
          baseText: node.prompt,
          baseShortText: node.shortText,
          variants: const <StoryTextVariant>[],
          sessionFlags: sessionFlags,
          preferShort: preferShortText,
        ),
      ),
      SentenceBuilderNode() => (
        baseText: node.prompt,
        displayedText: resolveVariantText(
          baseText: node.prompt,
          baseShortText: node.shortText,
          variants: const <StoryTextVariant>[],
          sessionFlags: sessionFlags,
          preferShort: preferShortText,
        ),
      ),
      ReflectionNode() => (
        baseText: node.prompt,
        displayedText: resolveVariantText(
          baseText: node.prompt,
          baseShortText: node.shortText,
          variants: const <StoryTextVariant>[],
          sessionFlags: sessionFlags,
          preferShort: preferShortText,
        ),
      ),
      EndingNode() => null,
    };
  }

  /// Menangani transisi audio otomatis dan timer sorotan diam setiap kali node
  /// aktif berubah: menghentikan VO saat node menjadi `null`, mencegah putar
  /// ulang ganda lewat `_lastAutoPlayedNodeId`, memutar TTS bila teks tampilan
  /// berbeda dari teks dasar atau sesuai jeda [GradeUiConfig.speakDelayMs]
  /// pada node tanpa aset VO terekam, memutar VO `.mp3` bila cocok (tidak pernah
  /// membacakan ganda), serta memicu SFX perayaan saat mencapai `EndingNode`.
  void _handleNodeAudioTransition(
    String? prevNodeId,
    StoryNode? nextNode, {
    required Set<String> sessionFlags,
    required GradeUiConfig gradeConfig,
  }) {
    if (nextNode == null) {
      if (prevNodeId != null) {
        _lastAutoPlayedNodeId = null;
        _cancelIdleHighlight();
        _cancelAutoSpeakTimer();
        unawaited(_audioService.stopVoiceOver());
      }
      return;
    }

    if (nextNode.nodeId == _lastAutoPlayedNodeId) return;
    _lastAutoPlayedNodeId = nextNode.nodeId;
    _cancelAutoSpeakTimer();
    _scheduleIdleHighlight(nextNode, gradeConfig);

    final settings =
        ref.read(appStateProvider).value?.settings ?? AppSettings.defaults;
    if (settings.narrationEnabled) {
      final resolved = _resolveAutoSpeakText(
        nextNode,
        sessionFlags: sessionFlags,
        preferShortText: gradeConfig.preferShortText,
      );
      final hasRecordedVo =
          AppAudioAssets.voiceOverForNode(nextNode.nodeId) != null;
      final speakDelayMs = gradeConfig.speakDelayMs;
      if (resolved != null && resolved.displayedText != resolved.baseText) {
        unawaited(_audioService.stopVoiceOver());
        unawaited(_audioService.speakText(resolved.displayedText));
      } else if (hasRecordedVo) {
        unawaited(_audioService.playVoiceOver(nextNode.nodeId));
      } else if (speakDelayMs != null &&
          resolved != null &&
          resolved.displayedText.trim().isNotEmpty) {
        unawaited(_audioService.stopVoiceOver());
        if (speakDelayMs <= 0) {
          unawaited(_audioService.speakText(resolved.displayedText));
        } else {
          _autoSpeakTimerNodeId = nextNode.nodeId;
          _autoSpeakTimer = Timer(Duration(milliseconds: speakDelayMs), () {
            if (!mounted || _autoSpeakTimerNodeId != nextNode.nodeId) return;
            final narrationOn =
                ref.read(appStateProvider).value?.settings.narrationEnabled ??
                true;
            if (!narrationOn) return;
            unawaited(_audioService.speakText(resolved.displayedText));
          });
        }
      } else {
        unawaited(_audioService.stopVoiceOver());
      }
    } else {
      unawaited(_audioService.stopVoiceOver());
    }

    if (nextNode is EndingNode) {
      unawaited(_audioService.playSfx(SoundEffect.badgeCelebration));
    }
  }

  /// Menyalakan atau mematikan narasi dan efek suara secara serentak dari
  /// tombol cepat HUD, sambil segera menghentikan VO aktif ketika dimatikan.
  Future<void> _toggleQuickSound(AppSettings settings) async {
    final turnOn = !settings.audioEnabled;
    if (!turnOn) {
      _cancelAutoSpeakTimer();
      unawaited(_audioService.stopVoiceOver());
    }
    await ref
        .read(appStateProvider.notifier)
        .updateSettings(
          settings.copyWith(narrationEnabled: turnOn, sfxEnabled: turnOn),
        );
  }

  /// Menjalankan penjaga keluar (*exit guard*): langsung menghentikan VO dan
  /// kembali ke Beranda Anak bila sesi tidak aktif, atau membuka
  /// `showStoryExitDialog` saat sesi sedang berjalan serta hanya keluar jika
  /// hasilnya tepat `true` dan widget masih `mounted` (membedakan `null`/`false`
  /// dari konfirmasi keluar).
  Future<void> _handleExitAttempt() async {
    final playerState = ref.read(storyPlayerProvider);
    if (!playerState.isSessionInProgress) {
      _cancelAutoSpeakTimer();
      unawaited(_audioService.stopVoiceOver());
      if (mounted) popOrGo(context, '/child');
      return;
    }

    final shouldExit = await showStoryExitDialog(context);

    if (shouldExit == true && mounted) {
      _cancelAutoSpeakTimer();
      unawaited(_audioService.stopVoiceOver());
      popOrGo(context, '/child');
    }
  }

  /// Memetakan 10 tipe [StoryNode] ke nomor langkah `1`–`8` pada
  /// `StarTrailProgressBar` agar progres cerita konsisten di kedua jalur kelas.
  int _computeJourneyStep(StoryNode node) {
    final id = node.nodeId;
    return switch (node) {
      IntroNode() => 1,
      StorySceneNode() =>
        (id.contains('sc02') || id.contains('story_conflict')) ? 4 : 2,
      EmotionStickerNode() => 3,
      ClueHuntNode() => 3,
      ChoiceNode() => 5,
      ConsequenceNode() => 5,
      FeedbackNode() => 5,
      SentenceBuilderNode() => 6,
      ReflectionNode() => 7,
      EndingNode() => 8,
    };
  }

  /// Membangun kerangka layar Story Player lengkap dengan listener Riverpod
  /// untuk pemuatan tertunda dan audio node, perhitungan *breakpoint* HUD
  /// `MediaQuery.sizeOf(context).width >= 440`, resolusi Cuaca Hati efektif,
  /// penjaga `PopScope`, `AtmosphericStageLayer`, `StoryPlayerHud`, dan badan
  /// konten cerita.
  @override
  Widget build(BuildContext context) {
    ref.listen<AsyncValue<AppState>>(appStateProvider, (_, next) {
      if (!next.isLoading && !_loadRequested) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _maybeLoadEpisode();
        });
      }
    });
    ref.listen<StoryPlayerState>(storyPlayerProvider, (prev, next) {
      final profile = ref.read(appStateProvider).value?.profile;
      _handleNodeAudioTransition(
        prev?.currentNodeId,
        next.currentNode,
        sessionFlags: next.sessionFlags,
        gradeConfig: _gradeConfigForProfile(profile),
      );
    });
    final playerState = ref.watch(storyPlayerProvider);
    final appState = ref.watch(appStateProvider).value ?? const AppState();
    final settings = appState.settings;
    final gradeConfig = _gradeConfigForProfile(appState.profile);
    final reducedMotion = shouldReduceMotion(
      context,
      reducedMotion: settings.reducedMotion,
    );
    final isWideHud = MediaQuery.sizeOf(context).width >= 440;
    final soundActive = settings.audioEnabled;

    final node = playerState.currentNode;
    final baseWeather = node != null
        ? resolveHeartWeatherForNode(node)
        : HeartWeather.partlySunny;
    final effectiveWeather =
        ((node is SentenceBuilderNode || node is EmotionStickerNode) &&
            _weatherOverride != null)
        ? _weatherOverride!
        : baseWeather;

    return PopScope(
      canPop: !playerState.isSessionInProgress,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          _handleExitAttempt();
        }
      },
      child: Listener(
        behavior: HitTestBehavior.translucent,
        onPointerDown: (_) => _cancelIdleHighlight(),
        child: Scaffold(
          body: Stack(
            children: [
              AtmosphericStageLayer(
                backgroundAssetId: node?.assetId ?? 'bg_school_yard',
                heartWeather: effectiveWeather,
                showSchoolSilhouette: false,
                reducedMotion: reducedMotion,
                child: SafeArea(
                  child: Column(
                    children: [
                      // Floating Tactile HUD (tanpa AppBar kotak kaku).
                      StoryPlayerHud(
                        effectiveWeather: effectiveWeather,
                        soundActive: soundActive,
                        narrationEnabled: settings.narrationEnabled,
                        sfxEnabled: settings.sfxEnabled,
                        reducedMotion: reducedMotion,
                        isWideHud: isWideHud,
                        onExit: _handleExitAttempt,
                        onToggleSound: () => _toggleQuickSound(settings),
                        onHelp: _openHelpPage,
                      ),
                      Expanded(
                        child: _buildBody(
                          context,
                          playerState,
                          reducedMotion,
                          effectiveWeather,
                          gradeConfig: gradeConfig,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (_showBalloonBreathOverlay)
                Positioned.fill(
                  child: BalloonBreathOverlay(
                    reducedMotion: reducedMotion,
                    onClose: () => _setBalloonBreathVisible(false),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  /// Memilih tampilan status (`StoryLoadingView`, `StoryErrorView`,
  /// `StoryEmptyView`) atau menyusun konten cerita bergulir dengan deteksi
  /// tinggi `LayoutBuilder` (`< 640 dp`) untuk mengaktifkan mode ringkas serta
  /// bilah aksi lengket [StickyStoryActionBar] pada node adegan dan konsekuensi.
  Widget _buildBody(
    BuildContext context,
    StoryPlayerState playerState,
    bool reducedMotion,
    HeartWeather effectiveWeather, {
    required GradeUiConfig gradeConfig,
  }) {
    if (playerState.isLoading) {
      return const StoryLoadingView();
    }

    if (playerState.errorMessage != null) {
      return StoryErrorView(
        message: playerState.errorMessage!,
        reducedMotion: reducedMotion,
        onBackToHome: () => context.go('/child'),
      );
    }

    final node = playerState.currentNode;
    if (node == null) {
      return StoryEmptyView(
        reducedMotion: reducedMotion,
        onBackToHome: () => context.go('/child'),
      );
    }

    final transitionDuration = reducedMotion
        ? Duration.zero
        : const Duration(milliseconds: 220);
    final currentStep = _computeJourneyStep(node);

    return LayoutBuilder(
      builder: (context, constraints) {
        final isCompactHeight = constraints.maxHeight < 640;
        final stickyAction = isCompactHeight
            ? _buildStickyPrimaryAction(
                node: node,
                isTransitioning: playerState.isTransitioning,
                reducedMotion: reducedMotion,
              )
            : null;
        final hasStickyAction = stickyAction != null;
        final textScale = MediaQuery.textScalerOf(context).scale(1.0);
        final scrollBottomPadding = hasStickyAction
            ? (textScale > 1.2 ? 124.0 : 104.0)
            : 28.0;

        final scrollableContent = SingleChildScrollView(
          child: ResponsiveReadingContainer(
            padding: EdgeInsets.fromLTRB(
              16,
              isCompactHeight ? 4 : 6,
              16,
              scrollBottomPadding,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                StarTrailProgressBar(
                  currentStep: currentStep,
                  totalSteps: 8,
                  reducedMotion: reducedMotion,
                ),
                SizedBox(height: isCompactHeight ? 8 : 12),
                if (playerState.updateNotice != null) ...[
                  StoryInfoStrip(
                    message: playerState.updateNotice!,
                    icon: Icons.update_rounded,
                  ),
                  const SizedBox(height: 10),
                ],
                if (playerState.storageWriteWarning != null) ...[
                  StoryInfoStrip(
                    message: playerState.storageWriteWarning!,
                    icon: Icons.info_rounded,
                  ),
                  const SizedBox(height: 10),
                ],
                AnimatedSwitcher(
                  duration: transitionDuration,
                  child: KeyedSubtree(
                    key: ValueKey<String>(node.nodeId),
                    child: VoiceOverHighlightScope(
                      highlighted: _idleListenHighlightActive,
                      speakDelayMs: gradeConfig.speakDelayMs,
                      idleHintMs: gradeConfig.idleHintMs,
                      child: _buildNodeView(
                        context,
                        node,
                        playerState,
                        reducedMotion,
                        effectiveWeather,
                        gradeConfig: gradeConfig,
                        isCompactHeight: isCompactHeight,
                        hasStickyPrimaryAction: hasStickyAction,
                      ),
                    ),
                  ),
                ),
                if (_isNegativeWeather(effectiveWeather)) ...[
                  SizedBox(height: isCompactHeight ? 8 : 12),
                  _buildBalloonBreathTrigger(),
                ],
              ],
            ),
          ),
        );

        if (!hasStickyAction) {
          return scrollableContent;
        }

        return Stack(
          children: [
            Positioned.fill(child: scrollableContent),
            StickyStoryActionBar(child: stickyAction),
          ],
        );
      },
    );
  }

  /// Membangun tombol ajakan interaktif **"Napas Balon 3 Detik"** bertarget
  /// sentuh minimal `48 dp` yang hanya tampil ketika Cuaca Hati sedang negatif
  /// (`rainy` atau `cloudy`).
  Widget _buildBalloonBreathTrigger() {
    return OutlinedButton(
      key: const Key('story_balloon_breath_button'),
      onPressed: () => _setBalloonBreathVisible(true),
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.secondary,
        backgroundColor: AppColors.secondarySoft,
        side: const BorderSide(color: AppColors.secondary, width: 1.6),
        minimumSize: const Size(
          AppMetrics.minTouchTarget,
          AppMetrics.minTouchTarget,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      child: const Row(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.air_rounded, size: 20),
          SizedBox(width: 8),
          Flexible(
            child: Text(
              'Tenangkan Hati: Napas Balon 3 Detik',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }

  /// Menghapus *override* Cuaca Hati sementara bila ada lalu memajukan alur
  /// cerita linear melalui `StoryPlayerController`.
  void _advanceAndResetWeather() {
    if (_weatherOverride != null) {
      setState(() => _weatherOverride = null);
    }
    ref.read(storyPlayerProvider.notifier).advanceLinear();
  }

  /// Membangun tombol aksi utama lengket untuk `StorySceneNode` dan
  /// `ConsequenceNode` ketika tinggi ruang cerita `< 640 dp`, atau `null`
  /// untuk jenis node lainnya agar kontrak `Key` tetap tunggal.
  Widget? _buildStickyPrimaryAction({
    required StoryNode node,
    required bool isTransitioning,
    required bool reducedMotion,
  }) {
    return switch (node) {
      StorySceneNode() => GameButton(
        key: const Key('story_scene_next_button'),
        label: 'Lanjut',
        icon: Icons.arrow_forward_rounded,
        variant: GameButtonVariant.primary,
        reducedMotion: reducedMotion,
        onPressed: isTransitioning ? null : _advanceAndResetWeather,
      ),
      ConsequenceNode() => GameButton(
        key: const Key('story_consequence_next_button'),
        label: 'Lihat Pesan Belajar',
        icon: Icons.lightbulb_outline_rounded,
        variant: GameButtonVariant.secondary,
        reducedMotion: reducedMotion,
        onPressed: isTransitioning ? null : _advanceAndResetWeather,
      ),
      _ => null,
    };
  }

  /// Memetakan [node] aktif secara menyeluruh ke widget presentasi atau mekanik
  /// interaktif yang sesuai sambil menjaga orkestrasi SFX, pembukaan stiker
  /// Taman Sahabatku, *override* Cuaca Hati, penghentian VO, dan navigasi
  /// tetap berada di halaman orkestrator.
  Widget _buildNodeView(
    BuildContext context,
    StoryNode node,
    StoryPlayerState playerState,
    bool reducedMotion,
    HeartWeather effectiveWeather, {
    required GradeUiConfig gradeConfig,
    required bool isCompactHeight,
    required bool hasStickyPrimaryAction,
  }) {
    final controller = ref.read(storyPlayerProvider.notifier);
    final stageActors = resolveStageCastForNode(node);
    final preferShortText = gradeConfig.preferShortText;

    return switch (node) {
      IntroNode() => StoryIntroView(
        node: node,
        actors: stageActors,
        heartWeather: effectiveWeather,
        isTransitioning: playerState.isTransitioning,
        reducedMotion: reducedMotion,
        preferShortText: preferShortText,
        onStart: _advanceAndResetWeather,
      ),
      StorySceneNode() => StorySceneView(
        node: node,
        actors: stageActors,
        heartWeather: effectiveWeather,
        isTransitioning: playerState.isTransitioning,
        reducedMotion: reducedMotion,
        compact: isCompactHeight,
        showPrimaryAction: !hasStickyPrimaryAction,
        preferShortText: preferShortText,
        sessionFlags: playerState.sessionFlags,
        prominentUpstanderTrigger:
            gradeConfig.upstanderProminence == UpstanderProminence.prominent,
        upstanderProminence: gradeConfig.upstanderProminence,
        onOpenEmpathyLens: _supportsEmpathyLens(node.nodeId)
            ? () => showEmpathyLensBottomSheet(
                context,
                reducedMotion: reducedMotion,
              )
            : null,
        onOpenUpstanderActions: _supportsUpstanderActions(node.nodeId)
            ? () => unawaited(
                _openUpstanderActions(context, reducedMotion: reducedMotion),
              )
            : null,
        onNext: _advanceAndResetWeather,
      ),
      EmotionStickerNode() => EmotionStickerBoard(
        key: ValueKey<String>('es_${node.nodeId}'),
        node: node,
        actors: stageActors,
        isTransitioning: playerState.isTransitioning,
        reducedMotion: reducedMotion,
        preferShortText: preferShortText,
        effectiveMaxSelect: gradeConfig.effectiveMaxSelectFor(node.maxSelect),
        sessionFlags: playerState.sessionFlags,
        unlockedStickerHint: widget.episodeId == 'ep01'
            ? 'Stiker Buku Gambar Bima terbuka di Taman Sahabatku!'
            : null,
        onWrongSticker: () {
          unawaited(_audioService.playSfx(SoundEffect.gentleTryAgain));
        },
        onSolved: () {
          setState(() => _weatherOverride = HeartWeather.partlySunny);
          final alreadyUnlocked =
              ref
                  .read(appStateProvider)
                  .value
                  ?.gardenState
                  .isUnlocked(GardenStickerCatalog.bukuBimaId) ??
              false;
          if (widget.episodeId == 'ep01' && !alreadyUnlocked) {
            ref.read(appStateProvider.notifier).unlockGardenStickers(
              const <String>[GardenStickerCatalog.bukuBimaId],
            );
            unawaited(_audioService.playSfx(SoundEffect.stickerUnlock));
          } else {
            unawaited(_audioService.playSfx(SoundEffect.sparkleSuccess));
          }
        },
        onContinue: _advanceAndResetWeather,
      ),
      ClueHuntNode() => ClueHuntStageOverlay(
        key: ValueKey<String>('cl_${node.nodeId}'),
        node: node,
        actors: stageActors,
        isTransitioning: playerState.isTransitioning,
        reducedMotion: reducedMotion,
        preferShortText: preferShortText,
        unlockedStickerHint: widget.episodeId == 'ep01'
            ? 'Stiker Buku Gambar Bima terbuka di Taman Sahabatku!'
            : null,
        onClueFound: () {
          unawaited(_audioService.playSfx(SoundEffect.sparkleSuccess));
        },
        onCompleted: () {
          final alreadyUnlocked =
              ref
                  .read(appStateProvider)
                  .value
                  ?.gardenState
                  .isUnlocked(GardenStickerCatalog.bukuBimaId) ??
              false;
          if (widget.episodeId == 'ep01' && !alreadyUnlocked) {
            ref.read(appStateProvider.notifier).unlockGardenStickers(
              const <String>[GardenStickerCatalog.bukuBimaId],
            );
            unawaited(_audioService.playSfx(SoundEffect.stickerUnlock));
          } else {
            unawaited(_audioService.playSfx(SoundEffect.sparkleSuccess));
          }
        },
        onContinue: _advanceAndResetWeather,
      ),
      ChoiceNode() => StoryChoiceView(
        node: node,
        actors: stageActors,
        heartWeather: effectiveWeather,
        isTransitioning: playerState.isTransitioning,
        reducedMotion: reducedMotion,
        preferShortText: preferShortText,
        choiceCardMinHeight: gradeConfig.choiceMinHeight,
        choiceCardFontSize: gradeConfig.choiceFontSize,
        onNotBraveYet: _openHelpPage,
        triedChoiceIds: _triedChoiceKeys
            .where((k) => k.startsWith('${node.nodeId}::'))
            .map((k) => k.split('::').last)
            .toSet(),
        onSelect: (choice) {
          unawaited(_audioService.playSfx(SoundEffect.buttonTap));
          setState(() {
            _triedChoiceKeys.add('${node.nodeId}::${choice.choiceId}');
          });
          controller.selectChoice(choice);
        },
      ),
      ConsequenceNode() => StoryConsequenceView(
        node: node,
        actors: stageActors,
        heartWeather: effectiveWeather,
        isTransitioning: playerState.isTransitioning,
        reducedMotion: reducedMotion,
        compact: isCompactHeight,
        showPrimaryAction: !hasStickyPrimaryAction,
        preferShortText: preferShortText,
        sessionFlags: playerState.sessionFlags,
        onOpenEmpathyLens: _supportsEmpathyLens(node.nodeId)
            ? () => showEmpathyLensBottomSheet(
                context,
                reducedMotion: reducedMotion,
              )
            : null,
        onNext: _advanceAndResetWeather,
      ),
      FeedbackNode() => StoryFeedbackView(
        node: node,
        actors: stageActors,
        heartWeather: effectiveWeather,
        isTransitioning: playerState.isTransitioning,
        reducedMotion: reducedMotion,
        preferShortText: preferShortText,
        sessionFlags: playerState.sessionFlags,
        onNext: () {
          if (node.isIntentionalRewind) {
            unawaited(_audioService.stopVoiceOver());
            unawaited(_audioService.playSfx(SoundEffect.rewind));
          }
          _advanceAndResetWeather();
        },
      ),
      SentenceBuilderNode() => SentenceBuilderTray(
        key: ValueKey<String>('sb_${node.nodeId}'),
        node: node,
        actors: stageActors,
        isTransitioning: playerState.isTransitioning,
        reducedMotion: reducedMotion,
        unlockedStickerHint: widget.episodeId == 'ep01'
            ? 'Stiker Pelangi Sekolah terbuka di Taman Sahabatku!'
            : null,
        onWrongOrder: () {
          unawaited(_audioService.playSfx(SoundEffect.gentleTryAgain));
        },
        onSentenceCompleted: () {
          setState(() => _weatherOverride = HeartWeather.rainbow);
          final alreadyUnlocked =
              ref
                  .read(appStateProvider)
                  .value
                  ?.gardenState
                  .isUnlocked(GardenStickerCatalog.pelangiSekolahId) ??
              false;
          if (widget.episodeId == 'ep01' && !alreadyUnlocked) {
            ref.read(appStateProvider.notifier).unlockGardenStickers(
              const <String>[GardenStickerCatalog.pelangiSekolahId],
            );
            unawaited(_audioService.playSfx(SoundEffect.stickerUnlock));
          } else {
            unawaited(_audioService.playSfx(SoundEffect.sparkleSuccess));
          }
        },
        onContinue: _advanceAndResetWeather,
      ),
      ReflectionNode() => StoryReflectionView(
        node: node,
        actors: stageActors,
        heartWeather: effectiveWeather,
        selectedOptionId: playerState.selectedReflectionOptionId,
        isTransitioning: playerState.isTransitioning,
        reducedMotion: reducedMotion,
        preferShortText: preferShortText,
        promoteReflection: gradeConfig.promoteReflection,
        onSelectOption: (optionId) {
          unawaited(_audioService.playSfx(SoundEffect.buttonTap));
          controller.selectReflectionOption(optionId);
        },
        onContinue: controller.completeReflection,
      ),
      EndingNode() => StoryEndingView(
        node: node,
        actors: stageActors,
        gardenState:
            ref.watch(appStateProvider).value?.gardenState ?? GardenState.empty,
        rewardNewlyAwarded: playerState.rewardNewlyAwarded ?? true,
        reducedMotion: reducedMotion,
        replayLabel: switch (widget.episodeId) {
          'ep02' => 'Ulangi Episode 02',
          'ep03' => 'Ulangi Episode 03',
          _ => 'Ulangi Episode 01',
        },
        onOpenGarden: () {
          unawaited(_audioService.stopVoiceOver());
          context.push('/child/garden');
        },
        onReplay: () {
          _cancelIdleHighlight();
          _cancelAutoSpeakTimer();
          unawaited(_audioService.stopVoiceOver());
          setState(() {
            _lastAutoPlayedNodeId = null;
            _weatherOverride = null;
            _triedChoiceKeys.clear();
          });
          final track =
              ref.read(appStateProvider).value?.profile?.gradeTrack ??
              GradeTrack.grade13;
          controller.loadEpisode(
            episodeId: widget.episodeId,
            gradeTrack: track,
            forceRestart: true,
          );
        },
        onBackToMap: () {
          unawaited(_audioService.stopVoiceOver());
          context.go('/child/episodes');
        },
        onBackToHome: () {
          unawaited(_audioService.stopVoiceOver());
          context.go('/child');
        },
      ),
    };
  }
}
