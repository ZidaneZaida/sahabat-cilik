import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/providers/app_providers.dart';
import '../../../core/assets/app_assets.dart';
import '../../../core/audio/app_audio_assets.dart';
import '../../../core/theme/stage_tokens.dart';
import '../../../core/widgets/game_ui.dart';
import '../../../core/widgets/safe_back_button.dart';
import '../../../core/widgets/stage/character_stage.dart';
import '../../../core/widgets/stage/chunky_button.dart';
import '../../../core/widgets/stage/stage_shell.dart';
import '../../../data/local_storage/local_storage_models.dart';
import '../../../game_engine/models/grade_track.dart';

/// Data satu titik pemberhentian pada Peta Petualangan Sekolah.
@immutable
class _MapStopSpec {
  /// Membuat titik peta dengan koordinat relatif [xFrac], [yFrac], judul
  /// [title], status terbuka [unlocked], status selesai [completed], dan ikon
  /// vektor [icon].
  const _MapStopSpec({
    required this.id,
    required this.xFrac,
    required this.yFrac,
    required this.title,
    required this.unlocked,
    required this.completed,
    required this.icon,
  });

  final String id;
  final double xFrac;
  final double yFrac;
  final String title;
  final bool unlocked;
  final bool completed;
  final IconData icon;
}

/// Halaman **Peta Petualangan Sekolah** (`#map`) persis referensi HTML:
/// - Panggung [StageShell] berlatar halaman sekolah dengan kabut lembut `0.30`,
/// - Baris atas `.mtop`: chip sapaan `'Halo, [Nama]!'`, chip bintang/stiker,
///   pil `'Peta Petualangan Sekolah'`, tombol `'Album'`, dan tautan `'Beranda'`,
/// - Kanvas peta `.mp` dengan jalur kurva Bezier putus-putus putih, 5 node
///   bulat (`88 dp` desktop / `64 dp` mobile) dengan node aktif kuning
///   berdenyut + sprite **Lala** berdiri di atasnya,
/// - Kartu aksi bawah dengan [ChunkyButton] `'Mulai Episode 01'` (atau
///   `'Lanjutkan Episode 01'`), 100% offline & bebas emoji Unicode.
class EpisodeMapPage extends ConsumerStatefulWidget {
  /// Membuat halaman Peta Petualangan Sekolah.
  const EpisodeMapPage({super.key});

  /// Membuat state pengelola *precaching* aset latar & Lala pada peta.
  @override
  ConsumerState<EpisodeMapPage> createState() => _EpisodeMapPageState();
}

/// State internal [EpisodeMapPage].
class _EpisodeMapPageState extends ConsumerState<EpisodeMapPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;
  bool _precached = false;

  /// Menginisialisasi animasi denyut node aktif & loncat halus Lala (`1.6 s`).
  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    );
  }

  /// Melakukan *precaching* latar halaman sekolah dan karakter Lala.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_precached) {
      _precached = true;
      precacheImage(const AssetImage(AppAssets.bgHalamanSekolah), context);
      precacheImage(const AssetImage(AppAssets.charLalaSenang), context);
    }
    _syncPulse();
  }

  /// Menyalakan atau menghentikan loop animasi sesuai preferensi gerak.
  void _syncPulse() {
    final settingsReduced =
        ref.read(appStateProvider).value?.settings.reducedMotion ?? false;
    final ambientEnabled = ref.read(ambientAnimationsEnabledProvider);
    final disableAnim = shouldReduceMotion(
      context,
      reducedMotion: settingsReduced || !ambientEnabled,
    );
    if (disableAnim) {
      if (_pulseController.isAnimating) _pulseController.stop();
      _pulseController.value = 0.0;
    } else if (!_pulseController.isAnimating) {
      _pulseController.repeat(reverse: true);
    }
  }

  /// Melepaskan controller animasi saat halaman ditutup.
  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  /// Memutar efek ketuk offline.
  void _playTapSfx() {
    ref.read(audioServiceProvider).playSfx(SoundEffect.buttonTap);
  }

  /// Menampilkan pesan hangat ketika anak mengetuk episode yang masih terkunci.
  void _showLockedNotice(BuildContext context, String title) {
    _playTapSfx();
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: StageColors.ink,
          content: Text(
            '$title belum terbuka. Yuk selesaikan cerita sebelumnya dulu!',
            style: StageTypography.body(fontSize: 15, color: Colors.white),
          ),
        ),
      );
  }

  /// Membangun layar Peta Petualangan responsif (`>= 700 dp` melengkung penuh
  /// dan `< 700 dp` rapi tanpa overflow).
  @override
  Widget build(BuildContext context) {
    final appState = ref.watch(appStateProvider).value ?? const AppState();
    final track = appState.profile?.gradeTrack ?? GradeTrack.grade13;
    final ep01Status = appState.statusForEpisode('ep01', track);
    final isCompleted = ep01Status == EpisodeStatus.completed;
    final ep02Status = appState.statusForEpisode('ep02', track);
    final isEp02Unlocked = isCompleted;
    final isEp02Completed = ep02Status == EpisodeStatus.completed;
    final ep03Status = appState.statusForEpisode('ep03', track);
    final isEp03Unlocked = isEp02Completed;
    final isEp03Completed = ep03Status == EpisodeStatus.completed;
    final hasUnfinished = appState.hasUnfinishedSessionForCurrentTrack;
    final unfinishedEpisodeId = hasUnfinished
        ? appState.activeSession?.episodeId
        : null;
    final nickname = appState.profile?.nickname?.trim();
    final displayName = (nickname == null || nickname.isEmpty)
        ? 'Teman'
        : nickname;
    final stickerCount = appState.gardenState.unlockedStickerIds.length;
    final settingsReduced = appState.settings.reducedMotion;
    final ambientEnabled = ref.watch(ambientAnimationsEnabledProvider);
    final reducedMotion = shouldReduceMotion(
      context,
      reducedMotion: settingsReduced || !ambientEnabled,
    );
    if (reducedMotion && _pulseController.isAnimating) {
      _pulseController.stop();
      _pulseController.value = 0.0;
    }

    final stops = <_MapStopSpec>[
      _MapStopSpec(
        id: 'ep01',
        xFrac: 0.14,
        yFrac: 0.70,
        title: 'Episode 01',
        unlocked: true,
        completed: isCompleted,
        icon: isCompleted ? Icons.check_rounded : Icons.play_arrow_rounded,
      ),
      _MapStopSpec(
        id: 'ep02',
        xFrac: 0.34,
        yFrac: 0.34,
        title: 'Taman Bermain',
        unlocked: isEp02Unlocked,
        completed: isEp02Completed,
        icon: isEp02Completed
            ? Icons.check_rounded
            : (isEp02Unlocked ? Icons.play_arrow_rounded : Icons.lock_rounded),
      ),
      _MapStopSpec(
        id: 'ep03',
        xFrac: 0.54,
        yFrac: 0.66,
        title: 'Perpustakaan Sekolah',
        unlocked: isEp03Unlocked,
        completed: isEp03Completed,
        icon: isEp03Completed
            ? Icons.check_rounded
            : (isEp03Unlocked ? Icons.play_arrow_rounded : Icons.lock_rounded),
      ),
      const _MapStopSpec(
        id: 'ep04',
        xFrac: 0.74,
        yFrac: 0.32,
        title: 'Segera hadir',
        unlocked: false,
        completed: false,
        icon: Icons.lock_rounded,
      ),
      const _MapStopSpec(
        id: 'ep05',
        xFrac: 0.89,
        yFrac: 0.58,
        title: 'Segera hadir',
        unlocked: false,
        completed: false,
        icon: Icons.lock_rounded,
      ),
    ];

    final String primaryEpisodeId;
    final String primaryEpisodeTitle;
    final String primaryCtaLabel;
    if (unfinishedEpisodeId == 'ep03' && isEp03Unlocked) {
      primaryEpisodeId = 'ep03';
      primaryEpisodeTitle = 'Episode 03 · Perpustakaan Sekolah';
      primaryCtaLabel = 'Lanjutkan Episode 03';
    } else if (unfinishedEpisodeId == 'ep02' && isEp02Unlocked) {
      primaryEpisodeId = 'ep02';
      primaryEpisodeTitle = 'Episode 02 · Taman Bermain';
      primaryCtaLabel = 'Lanjutkan Episode 02';
    } else if (isEp03Unlocked &&
        !isEp03Completed &&
        unfinishedEpisodeId != 'ep01' &&
        unfinishedEpisodeId != 'ep02') {
      primaryEpisodeId = 'ep03';
      primaryEpisodeTitle = 'Episode 03 · Perpustakaan Sekolah';
      primaryCtaLabel = 'Mulai Episode 03';
    } else if (isEp02Unlocked &&
        !isEp02Completed &&
        unfinishedEpisodeId != 'ep01') {
      primaryEpisodeId = 'ep02';
      primaryEpisodeTitle = 'Episode 02 · Taman Bermain';
      primaryCtaLabel = 'Mulai Episode 02';
    } else {
      primaryEpisodeId = 'ep01';
      primaryEpisodeTitle = 'Episode 01 · Gambar Lala';
      primaryCtaLabel = unfinishedEpisodeId == 'ep01'
          ? 'Lanjutkan Episode 01'
          : 'Mulai Episode 01';
    }

    return Scaffold(
      key: const Key('episode_map_scaffold'),
      backgroundColor: StageColors.pageCream,
      body: StageShell(
        backgroundAsset: AppAssets.bgHalamanSekolah,
        showVeil: true,
        veilOpacity: 0.30,
        reducedMotion: reducedMotion,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth >= 700;
            final isShort = constraints.maxHeight < 480;
            final topBar = _buildTopBar(
              context,
              displayName: displayName,
              stickerCount: stickerCount,
              isWide: isWide,
              reducedMotion: reducedMotion,
            );
            final footerBar = _buildFooterBar(
              context,
              track: track,
              primaryEpisodeId: primaryEpisodeId,
              primaryEpisodeTitle: primaryEpisodeTitle,
              primaryCtaLabel: primaryCtaLabel,
              hasUnfinished: unfinishedEpisodeId == primaryEpisodeId,
              isWide: isWide,
              reducedMotion: reducedMotion,
            );

            Widget buildCanvasBox(double height) {
              return SizedBox(
                height: height,
                child: LayoutBuilder(
                  builder: (context, mapBox) {
                    return _buildMapCanvas(
                      context,
                      box: mapBox,
                      stops: stops,
                      isWide: isWide,
                      reducedMotion: reducedMotion,
                    );
                  },
                ),
              );
            }

            if (isShort) {
              return SingleChildScrollView(
                padding: EdgeInsets.all(isWide ? 18 : 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    topBar,
                    const SizedBox(height: 8),
                    buildCanvasBox(260),
                    const SizedBox(height: 8),
                    footerBar,
                  ],
                ),
              );
            }

            if (!isWide) {
              return Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            topBar,
                            const SizedBox(height: 8),
                            buildCanvasBox(440),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    footerBar,
                  ],
                ),
              );
            }

            return Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  topBar,
                  const SizedBox(height: 8),
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, mapBox) {
                        return _buildMapCanvas(
                          context,
                          box: mapBox,
                          stops: stops,
                          isWide: isWide,
                          reducedMotion: reducedMotion,
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 8),
                  footerBar,
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  /// Membangun baris atas `.mtop` berisi chip sapaan, chip bintang, judul
  /// `'Peta Petualangan Sekolah'`, tombol `'Album'`, dan tautan `'Beranda'`.
  Widget _buildTopBar(
    BuildContext context, {
    required String displayName,
    required int stickerCount,
    required bool isWide,
    required bool reducedMotion,
  }) {
    return Wrap(
      spacing: 10,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      alignment: WrapAlignment.spaceBetween,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            _MapChip(
              label: 'Halo, $displayName!',
              icon: Icons.waving_hand_rounded,
              iconColor: StageColors.coral,
            ),
            _MapChip(
              label: '$stickerCount',
              icon: Icons.star_rounded,
              iconColor: StageColors.sunYellowD,
            ),
            const _MapChip(
              label: 'Peta Petualangan Sekolah',
              icon: Icons.explore_rounded,
              iconColor: StageColors.primaryBlue,
            ),
          ],
        ),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            ChunkyButton(
              key: const Key('episode_map_album_button'),
              label: 'Album',
              leadingIcon: Icons.auto_stories_rounded,
              color: StageColors.teal,
              darkColor: StageColors.tealD,
              minHeight: StageRadii.minTouchTarget,
              fontSize: 18,
              reducedMotion: reducedMotion,
              onPressed: () {
                context.push('/child/garden');
              },
            ),
            Tooltip(
              message: 'Kembali',
              child: TextButton.icon(
                key: const Key('episode_map_back_button'),
                onPressed: () {
                  _playTapSfx();
                  popOrGo(context, '/child');
                },
                style: TextButton.styleFrom(
                  minimumSize: const Size(104, StageRadii.minTouchTarget),
                  backgroundColor: StageColors.cardWhite.withValues(
                    alpha: 0.92,
                  ),
                  foregroundColor: StageColors.primaryBlueD,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(StageRadii.pill),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                ),
                icon: const Icon(Icons.chevron_left_rounded, size: 24),
                label: Text(
                  'Beranda',
                  style: StageTypography.body(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: StageColors.primaryBlueD,
                    decoration: TextDecoration.underline,
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  /// Membangun kanvas kurva Bezier putus-putus putih lengkap dengan 5 node
  /// bulat dan sprite Lala berdiri di atas node Episode 01.
  Widget _buildMapCanvas(
    BuildContext context, {
    required BoxConstraints box,
    required List<_MapStopSpec> stops,
    required bool isWide,
    required bool reducedMotion,
  }) {
    final w = box.maxWidth;
    final h = box.maxHeight;
    final nodeSize = isWide ? 84.0 : StageRadii.minTouchTarget;

    // Posisi titik-titik peta adaptif antara desktop lebar dan mobile sempit.
    final points = <Offset>[
      for (var i = 0; i < stops.length; i++)
        isWide
            ? Offset(w * stops[i].xFrac, h * stops[i].yFrac)
            : Offset(
                w * (i.isEven ? 0.28 : 0.72),
                (h * (0.18 + i * 0.17)).clamp(46.0, math.max(46.0, h - 54.0)),
              ),
    ];

    final activeStopIndex = stops.indexWhere((s) => s.unlocked && !s.completed);
    final lalaStopIndex = activeStopIndex >= 0 ? activeStopIndex : 0;
    final lalaPoint = points[lalaStopIndex];
    final lalaHeight = isWide ? 104.0 : 68.0;
    final lalaWidth = lalaHeight * 0.68;
    final labelSlotWidth = isWide ? 184.0 : 148.0;

    // Pada mobile (!isWide), geser Lala ke sisi horizontal kosong di samping
    // node aktif agar tidak menutupi pil label node di baris atasnya.
    final lalaLeft =
        (isWide
                ? (lalaPoint.dx - lalaWidth / 2).clamp(
                    0.0,
                    math.max(0.0, w - lalaWidth),
                  )
                : (lalaStopIndex.isEven
                          ? lalaPoint.dx + nodeSize / 2 + 8.0
                          : lalaPoint.dx - nodeSize / 2 - lalaWidth - 8.0)
                      .clamp(0.0, math.max(0.0, w - lalaWidth)))
            .toDouble();
    final lalaTop =
        (isWide
                ? (lalaPoint.dy - nodeSize / 2 - lalaHeight * 0.88).clamp(
                    -8.0,
                    math.max(0.0, h - lalaHeight),
                  )
                : (lalaPoint.dy - lalaHeight * 0.54).clamp(
                    0.0,
                    math.max(0.0, h - lalaHeight),
                  ))
            .toDouble();

    return Stack(
      clipBehavior: Clip.none,
      children: [
        // Garis jalur kurva Bezier putus-putus putih.
        Positioned.fill(
          child: CustomPaint(painter: _DashedMapPathPainter(points: points)),
        ),
        // Node bulat tiap episode dengan slot label lega (bebas elipsis).
        for (var i = 0; i < stops.length; i++)
          Positioned(
            left: (points[i].dx - labelSlotWidth / 2).clamp(
              0.0,
              math.max(0.0, w - labelSlotWidth),
            ),
            top: (points[i].dy - nodeSize / 2).clamp(
              0.0,
              math.max(0.0, h - nodeSize - 34),
            ),
            width: labelSlotWidth,
            child: _MapNodeButton(
              key: Key('map_node_${stops[i].id}'),
              spec: stops[i],
              nodeSize: nodeSize,
              pulseAnimation: _pulseController,
              reducedMotion: reducedMotion,
              onTap: () {
                if (stops[i].unlocked) {
                  _playTapSfx();
                  context.push('/child/play/${stops[i].id}');
                } else {
                  _showLockedNotice(context, stops[i].title);
                }
              },
            ),
          ),
        // Sprite Lala mini di dekat node aktif (di atas pada desktop, di sisi kosong pada mobile).
        Positioned(
          left: lalaLeft,
          top: lalaTop,
          child: IgnorePointer(
            child: AnimatedBuilder(
              animation: _pulseController,
              builder: (context, child) {
                final dy = reducedMotion ? 0.0 : -8.0 * _pulseController.value;
                return Transform.translate(offset: Offset(0, dy), child: child);
              },
              child: CharacterStage(
                key: const Key('map_lala_mascot'),
                role: CharacterRole.lala,
                semanticsLabel: 'Lala di Peta Petualangan',
                height: lalaHeight,
                animateBreath: false,
                reducedMotion: true,
              ),
            ),
          ),
        ),
      ],
    );
  }

  /// Membangun kaki peta dengan info jalur aktif & tombol CTA utama episode aktif.
  Widget _buildFooterBar(
    BuildContext context, {
    required GradeTrack track,
    required String primaryEpisodeId,
    required String primaryEpisodeTitle,
    required String primaryCtaLabel,
    required bool hasUnfinished,
    required bool isWide,
    required bool reducedMotion,
  }) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: isWide ? 18 : 12, vertical: 10),
      decoration: BoxDecoration(
        color: StageColors.cardWhite.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(StageRadii.r24),
        boxShadow: StageShadows.soft,
      ),
      child: Wrap(
        spacing: 12,
        runSpacing: 8,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                track == GradeTrack.grade13
                    ? 'Jalur Kelas 1–3 SD'
                    : 'Jalur Kelas 4–6 SD',
                style: StageTypography.body(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: StageColors.tealD,
                ),
              ),
              Text(
                primaryEpisodeTitle,
                style: StageTypography.headline(fontSize: isWide ? 20 : 17),
              ),
            ],
          ),
          Wrap(
            spacing: 10,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              ChunkyButton(
                key: Key('episode_map_start_${primaryEpisodeId}_button'),
                label: primaryCtaLabel,
                leadingIcon: Icons.play_arrow_rounded,
                color: StageColors.primaryBlue,
                darkColor: StageColors.primaryBlueD,
                minHeight: StageRadii.minTouchTarget,
                fontSize: isWide ? 20 : 17,
                reducedMotion: reducedMotion,
                onPressed: () {
                  context.push('/child/play/$primaryEpisodeId');
                },
              ),
              if (hasUnfinished)
                TextButton(
                  key: Key('episode_map_restart_${primaryEpisodeId}_button'),
                  onPressed: () {
                    _playTapSfx();
                    context.push('/child/play/$primaryEpisodeId?restart=true');
                  },
                  style: TextButton.styleFrom(
                    minimumSize: const Size(88, StageRadii.minTouchTarget),
                    foregroundColor: StageColors.primaryBlueD,
                  ),
                  child: Text(
                    'Mulai Ulang',
                    style: StageTypography.body(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: StageColors.primaryBlueD,
                      decoration: TextDecoration.underline,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Chip putih berbayangan lembut (`.chip`) untuk baris atas Peta Petualangan.
class _MapChip extends StatelessWidget {
  /// Membuat chip informasi dengan ikon vektor [icon] dan label [label].
  const _MapChip({
    required this.label,
    required this.icon,
    required this.iconColor,
  });

  final String label;
  final IconData icon;
  final Color iconColor;

  /// Membangun pil putih berbayangan berlapis.
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: StageColors.cardWhite,
        borderRadius: BorderRadius.circular(StageRadii.pill),
        boxShadow: StageShadows.pill(StageColors.cardShadowTint),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: iconColor, size: 20),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: StageTypography.headline(fontSize: 15),
            ),
          ),
        ],
      ),
    );
  }
}

/// Node bulat peta (`.nd`) dengan status aktif kuning berdenyut, selesai teal,
/// atau terkunci abu-abu, lengkap dengan label pil putih di bawahnya.
class _MapNodeButton extends StatelessWidget {
  /// Membuat tombol node peta untuk [spec] dengan diameter [nodeSize].
  const _MapNodeButton({
    super.key,
    required this.spec,
    required this.nodeSize,
    required this.pulseAnimation,
    required this.reducedMotion,
    required this.onTap,
  });

  final _MapStopSpec spec;
  final double nodeSize;
  final Animation<double> pulseAnimation;
  final bool reducedMotion;
  final VoidCallback onTap;

  /// Membangun node lingkaran berbingkai putih `6 dp` + label pil.
  @override
  Widget build(BuildContext context) {
    final Color fillColor;
    final Color darkColor;
    if (spec.completed) {
      fillColor = StageColors.teal;
      darkColor = StageColors.tealD;
    } else if (spec.unlocked) {
      fillColor = StageColors.sunYellow;
      darkColor = StageColors.sunYellowD;
    } else {
      fillColor = const Color(0xFFB8C2D6);
      darkColor = const Color(0xFF8E9AB3);
    }

    final isCurrent = spec.unlocked && !spec.completed;

    final circle = Container(
      width: nodeSize,
      height: nodeSize,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: fillColor,
        border: Border.all(color: Colors.white, width: 6),
        boxShadow: [
          BoxShadow(
            color: darkColor,
            offset: const Offset(0, 8),
            blurRadius: 0,
          ),
          const BoxShadow(
            color: Color(0x40000000),
            offset: Offset(0, 14),
            blurRadius: 20,
          ),
        ],
      ),
      child: Icon(
        spec.icon,
        size: nodeSize * 0.44,
        color: spec.unlocked && !spec.completed
            ? StageColors.ink
            : Colors.white,
      ),
    );

    final animatedCircle = (isCurrent && !reducedMotion)
        ? AnimatedBuilder(
            animation: pulseAnimation,
            builder: (context, child) => Transform.scale(
              scale: 1.0 + 0.08 * pulseAnimation.value,
              child: child,
            ),
            child: circle,
          )
        : circle;

    return Semantics(
      button: true,
      label: spec.title,
      child: GestureDetector(
        onTap: () {
          HapticFeedback.lightImpact();
          onTap();
        },
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            animatedCircle,
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
              decoration: BoxDecoration(
                color: StageColors.cardWhite,
                borderRadius: BorderRadius.circular(12),
                boxShadow: StageShadows.pill(StageColors.cardShadowTint),
              ),
              child: Text(
                spec.title,
                maxLines: 2,
                softWrap: true,
                textAlign: TextAlign.center,
                style: StageTypography.headline(
                  fontSize: nodeSize < 70 ? 12.5 : 14.5,
                  height: 1.15,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Pelukis jalur kurva Bezier kubik putus-putus putih (`strokeWidth: 11`)
/// menghubungkan seluruh titik pada Peta Petualangan Sekolah.
class _DashedMapPathPainter extends CustomPainter {
  /// Membuat pelukis jalur kurva dari daftar koordinat [points].
  const _DashedMapPathPainter({required this.points});

  final List<Offset> points;

  /// Melukis kurva Bezier putus-putus lengkap dengan bayangan lembut di bawah.
  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 2) return;

    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (var i = 1; i < points.length; i++) {
      final prev = points[i - 1];
      final curr = points[i];
      final midX = (prev.dx + curr.dx) / 2;
      path.cubicTo(midX, prev.dy, midX, curr.dy, curr.dx, curr.dy);
    }

    final shadowPaint = Paint()
      ..color = const Color(0x4D000000)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 11
      ..strokeCap = StrokeCap.round;

    final linePaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 11
      ..strokeCap = StrokeCap.round;

    const dashLength = 2.0;
    const gapLength = 20.0;

    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final next = math.min(distance + dashLength, metric.length);
        final segment = metric.extractPath(distance, next);
        canvas.save();
        canvas.translate(0, 3);
        canvas.drawPath(segment, shadowPaint);
        canvas.restore();
        canvas.drawPath(segment, linePaint);
        distance += dashLength + gapLength;
      }
    }
  }

  /// Melukis ulang hanya ketika daftar titik [points] berubah.
  @override
  bool shouldRepaint(covariant _DashedMapPathPainter oldDelegate) {
    if (oldDelegate.points.length != points.length) return true;
    for (var i = 0; i < points.length; i++) {
      if (oldDelegate.points[i] != points[i]) return true;
    }
    return false;
  }
}
