import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/providers/app_providers.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/assets/app_assets.dart';
import '../../../core/audio/app_audio_assets.dart';
import '../../../core/theme/stage_tokens.dart';
import '../../../core/widgets/game_ui.dart';
import '../../../core/widgets/responsive_container.dart';
import '../../../core/widgets/safe_back_button.dart';
import '../../../data/local_storage/local_storage_models.dart';
import '../../../game_engine/models/story_node.dart';

/// Halaman Kanvas Interaktif **Taman Sahabatku** (`/child/garden`).
///
/// - *Full-bleed* `AtmosphericStageLayer` berlatar `bg_halaman_sekolah.jpg`
///   dengan langit berubah ke `HeartWeather.rainbow` saat 4/4 stiker terpasang.
/// - Mendukung **Seret (*Drag*)**, **Ketuk (*Tap*)**, dan **Navigasi Keyboard**
///   (cincin fokus WCAG 2.2 AA `AppColors.goldBright` + kontrol geser/simpan `>= 48dp`).
/// - Animasi pantul & kilau bintang bersifat *one-shot/bounded* dan patuh
///   `shouldReduceMotion` serta `ambientAnimationsEnabledProvider`.
/// - Tahan direct URL refresh (`/#/child/garden`) tanpa profil dan memiliki
///   *fallback* `errorBuilder` (`EC-013`) untuk setiap stiker.
class GardenPage extends ConsumerStatefulWidget {
  const GardenPage({
    super.key,
    @visibleForTesting this.overrideStickerAssetPaths,
  });

  /// Khusus pengujian `EC-013` untuk mensimulasikan path aset stiker rusak.
  @visibleForTesting
  final Map<String, String>? overrideStickerAssetPaths;

  @override
  ConsumerState<GardenPage> createState() => _GardenPageState();
}

class _GardenPageState extends ConsumerState<GardenPage> {
  final GlobalKey _canvasKey = GlobalKey();
  bool _precached = false;
  String? _selectedStickerId;
  String? _bannerMessage;
  Color _bannerBorderColor = AppColors.primary;
  int _bounceNonce = 0;
  String? _bouncingStickerId;

  static const double _nudgeStep = 0.06;
  static const double _dragFeedbackSize = 88.0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_precached) {
      _precached = true;
      AppAssets.precacheGardenStickers(context);
    }
  }

  String _resolveAssetPath(GardenStickerInfo info) {
    return widget.overrideStickerAssetPaths?[info.id] ?? info.assetPath;
  }

  void _showBanner(String message, {Color borderColor = AppColors.primary}) {
    setState(() {
      _bannerMessage = message;
      _bannerBorderColor = borderColor;
    });
  }

  void _triggerBounceAndSelect(
    GardenStickerInfo info, {
    String? customMessage,
    bool playPopSfx = true,
  }) {
    if (playPopSfx) {
      unawaited(ref.read(audioServiceProvider).playSfx(SoundEffect.stickerPop));
    }
    setState(() {
      _selectedStickerId = info.id;
      _bouncingStickerId = info.id;
      _bounceNonce += 1;
      _bannerMessage = customMessage ?? info.tapMessage;
      _bannerBorderColor = info.accentColor;
    });
  }

  Future<void> _toggleQuickSfx(AppSettings settings) async {
    await ref.read(appStateProvider.notifier).updateSettings(
          settings.copyWith(sfxEnabled: !settings.sfxEnabled),
        );
  }

  Future<void> _handlePlaceSticker(
    GardenStickerInfo info, {
    double? x,
    double? y,
  }) async {
    final prevGarden = ref.read(appStateProvider).value?.gardenState;
    final wasComplete = prevGarden?.isGardenComplete ?? false;

    final write =
        await ref.read(appStateProvider.notifier).placeOrMoveGardenSticker(
              stickerId: info.id,
              x: x,
              y: y,
            );
    if (!mounted) return;
    if (!write.success) {
      _showBanner(
        write.userFriendlyMessage ??
            'Maaf, posisi stiker belum tersimpan. Kamu tetap bisa menghias taman!',
        borderColor: AppColors.helpAccent,
      );
      return;
    }

    final nextGarden = ref.read(appStateProvider).value?.gardenState;
    final nowComplete = nextGarden?.isGardenComplete ?? false;
    final justCompletedRainbow = !wasComplete && nowComplete;
    final audio = ref.read(audioServiceProvider);
    unawaited(
      audio.playSfx(
        justCompletedRainbow
            ? SoundEffect.rainbowMagic
            : SoundEffect.stickerPop,
      ),
    );
    final message = justCompletedRainbow
        ? 'Hore! Semua 4 stiker terpasang — Pelangi muncul di Taman Sahabatku!'
        : info.tapMessage;

    _triggerBounceAndSelect(info, customMessage: message, playPopSfx: false);
  }

  Future<bool> _handleMoveSticker(
    GardenStickerInfo info, {
    required double x,
    required double y,
  }) async {
    final write =
        await ref.read(appStateProvider.notifier).placeOrMoveGardenSticker(
              stickerId: info.id,
              x: x,
              y: y,
            );
    if (!mounted) return false;
    if (!write.success) {
      _showBanner(
        write.userFriendlyMessage ??
            'Maaf, posisi stiker belum tersimpan saat ini.',
        borderColor: AppColors.helpAccent,
      );
      return false;
    }
    setState(() {
      _selectedStickerId = info.id;
    });
    return true;
  }

  Future<void> _handleNudgeSticker(
    GardenStickerInfo info,
    double dx,
    double dy,
  ) async {
    final garden = ref.read(appStateProvider).value?.gardenState;
    final placed = garden?.placedById(info.id);
    if (placed == null) return;

    final nextX = PlacedSticker.clampX(placed.x + dx);
    final nextY = PlacedSticker.clampY(placed.y + dy);
    final dirLabel = dx < 0
        ? 'kiri'
        : (dx > 0 ? 'kanan' : (dy < 0 ? 'atas' : 'bawah'));
    final hitEdge = nextX == placed.x && nextY == placed.y;

    final saved = await _handleMoveSticker(info, x: nextX, y: nextY);
    if (!mounted || !saved) return;
    _showBanner(
      hitEdge
          ? '${info.title} sudah berada di tepi $dirLabel taman.'
          : '${info.title} digeser ke $dirLabel.',
      borderColor: info.accentColor,
    );
  }

  Future<void> _handleNudgeSelected(double dx, double dy) async {
    final selectedId = _selectedStickerId;
    if (selectedId == null) return;
    final info = GardenStickerCatalog.byId(selectedId);
    if (info == null) return;
    await _handleNudgeSticker(info, dx, dy);
  }

  Future<void> _handleRemoveSelected() async {
    final selectedId = _selectedStickerId;
    if (selectedId == null) return;
    final info = GardenStickerCatalog.byId(selectedId);
    await ref.read(appStateProvider.notifier).removeGardenSticker(selectedId);
    if (!mounted) return;
    setState(() {
      _selectedStickerId = null;
      if (info != null) {
        _bannerMessage =
            '${info.title} disimpan kembali ke laci. Kamu bisa memasangnya lagi kapan saja!';
        _bannerBorderColor = AppColors.secondary;
      }
    });
  }

  Future<void> _handleTidyPressed(GardenState garden) async {
    if (garden.placedStickers.isEmpty) {
      _showBanner(
        'Semua stiker sudah rapi di laci bawah. Ketuk atau seret stiker untuk menghias taman!',
        borderColor: AppColors.primary,
      );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        scrollable: true,
        title: const Text('Rapikan Taman Sahabatku?'),
        content: const Text(
          'Semua stiker di taman akan dikembalikan ke laci bawah. '
          'Koleksi stikermu tetap aman dan bisa dipasang lagi kapan saja.',
        ),
        actions: [
          OutlinedButton(
            key: const Key('garden_tidy_cancel_button'),
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            key: const Key('garden_tidy_confirm_button'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Rapikan ke Laci'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      await ref.read(appStateProvider.notifier).clearPlacedGardenStickers();
      if (!mounted) return;
      setState(() {
        _selectedStickerId = null;
        _bannerMessage = 'Taman sudah rapi! Yuk hias lagi sesukamu.';
        _bannerBorderColor = AppColors.secondary;
      });
    }
  }

  void _handleTrayTap(GardenStickerInfo info, GardenState garden) {
    if (!garden.isUnlocked(info.id)) {
      _showBanner(info.unlockHint, borderColor: AppColors.helpAccent);
      return;
    }
    if (garden.isPlaced(info.id)) {
      _triggerBounceAndSelect(info);
      return;
    }
    _handlePlaceSticker(info);
  }

  @override
  Widget build(BuildContext context) {
    final asyncState = ref.watch(appStateProvider);
    final appState = asyncState.value;
    final reducedMotion = appState?.settings.reducedMotion ?? false;
    final garden = appState?.gardenState ?? GardenState.empty;
    final weather =
        garden.isGardenComplete ? HeartWeather.rainbow : HeartWeather.partlySunny;

    return Scaffold(
      body: AtmosphericStageLayer(
        backgroundAssetId: 'bg_school_yard',
        heartWeather: weather,
        reducedMotion: reducedMotion,
        child: SafeArea(
          child: asyncState.when(
            loading: () => Center(
              child: GameCard(
                backgroundColor: AppColors.surface.withValues(alpha: 0.94),
                borderColor: AppColors.primary,
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
                child: const Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(),
                    SizedBox(height: 14),
                    Text(
                      'Menyiapkan Taman Sahabatku...',
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            error: (_, _) => ResponsiveReadingContainer(
              child: GameCard(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Taman Sahabatku perlu dimuat ulang sebentar.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 14),
                    GameButton(
                      label: 'Muat Ulang',
                      icon: Icons.refresh_rounded,
                      reducedMotion: reducedMotion,
                      onPressed: () => ref.invalidate(appStateProvider),
                    ),
                    const SizedBox(height: 10),
                    GameButton(
                      label: 'Kembali ke Beranda',
                      icon: Icons.home_rounded,
                      variant: GameButtonVariant.surface,
                      minHeight: 50,
                      reducedMotion: reducedMotion,
                      onPressed: () => context.go('/child'),
                    ),
                  ],
                ),
              ),
            ),
            data: (state) {
              if (!state.hasProfile) {
                return _buildNoProfileState(context, reducedMotion);
              }
              return _buildGardenWorkspace(
                context,
                state.gardenState,
                state.settings,
                reducedMotion,
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildNoProfileState(BuildContext context, bool reducedMotion) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 4),
          child: Row(
            children: const [
              FloatingBackHudButton(fallbackRoute: '/'),
            ],
          ),
        ),
        Expanded(
          child: Center(
            child: SingleChildScrollView(
              child: ResponsiveReadingContainer(
                child: GameCard(
                  backgroundColor: AppColors.surface.withValues(alpha: 0.96),
                  borderColor: AppColors.primary,
                  padding: const EdgeInsets.all(22),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Icon(
                        Icons.yard_rounded,
                        size: 52,
                        color: AppColors.secondary,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Yuk Siapkan Profilmu Dulu!',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Begitu profil petualanganmu dibuat, Stiker Kucing Sekolah langsung terbuka dan semua hiasan Taman Sahabatku akan tersimpan rapi di perangkat ini.',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodyLarge,
                      ),
                      const SizedBox(height: 18),
                      GameButton(
                        key: const Key('garden_no_profile_onboarding_cta'),
                        label: 'Buat Profil & Mulai',
                        icon: Icons.rocket_launch_rounded,
                        variant: GameButtonVariant.primary,
                        reducedMotion: reducedMotion,
                        onPressed: () => context.go('/child/onboarding'),
                      ),
                      const SizedBox(height: 10),
                      GameButton(
                        key: const Key('garden_no_profile_home_cta'),
                        label: 'Kembali ke Beranda',
                        icon: Icons.home_rounded,
                        variant: GameButtonVariant.surface,
                        minHeight: 50,
                        reducedMotion: reducedMotion,
                        onPressed: () => context.go('/'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildGardenWorkspace(
    BuildContext context,
    GardenState garden,
    AppSettings settings,
    bool reducedMotion,
  ) {
    final viewportSize = MediaQuery.sizeOf(context);
    final isShortLandscape = viewportSize.height <= 440;
    final isWideHud = viewportSize.width >= 520;
    final sfxActive = settings.sfxEnabled;
    final total = GardenStickerCatalog.all.length;
    final placedCount = garden.placedStickers.length;
    final unlockedCount = garden.unlockedStickerIds.length;

    // Pastikan pilihan aktif tetap sinkron jika stiker sudah dihapus.
    final activeSelectedId =
        (_selectedStickerId != null && garden.isPlaced(_selectedStickerId!))
            ? _selectedStickerId
            : null;
    final selectedInfo = activeSelectedId != null
        ? GardenStickerCatalog.byId(activeSelectedId)
        : null;

    return Column(
      children: [
        // Floating Tactile HUD Atas (tanpa AppBar kotak kaku).
        Padding(
          padding: EdgeInsets.fromLTRB(
            12,
            isShortLandscape ? 6 : 10,
            12,
            isShortLandscape ? 4 : 6,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: AppMetrics.maxDashboardWidth,
              ),
              child: Row(
                children: [
                  const FloatingBackHudButton(fallbackRoute: '/child'),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Semantics(
                      label:
                          'Taman Sahabatku, $placedCount dari $total stiker terpasang, $unlockedCount dari $total stiker terbuka',
                      excludeSemantics: true,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: StageColors.cardWhite.withValues(alpha: 0.96),
                          borderRadius: BorderRadius.circular(StageRadii.pill),
                          border: Border.all(
                            color: garden.isGardenComplete
                                ? StageColors.sunYellowD
                                : StageColors.teal,
                            width: 2.5,
                          ),
                          boxShadow: StageShadows.pill(
                            garden.isGardenComplete
                                ? StageColors.sunYellowD
                                : StageColors.tealD,
                          ),
                        ),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                garden.isGardenComplete
                                    ? Icons.auto_awesome_rounded
                                    : Icons.yard_rounded,
                                size: 18,
                                color: garden.isGardenComplete
                                    ? AppColors.goldText
                                    : AppColors.secondary,
                              ),
                              const SizedBox(width: 6),
                              const Text(
                                'Taman Sahabatku',
                                maxLines: 1,
                                style: TextStyle(
                                  color: AppColors.textPrimary,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 14.5,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: garden.isGardenComplete
                                      ? AppColors.goldSoft
                                      : AppColors.secondarySoft,
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(
                                    color: garden.isGardenComplete
                                        ? AppColors.goldText
                                        : AppColors.secondary,
                                  ),
                                ),
                                child: Text(
                                  '$placedCount/$total',
                                  key: const Key('garden_placed_counter'),
                                  style: TextStyle(
                                    color: garden.isGardenComplete
                                        ? AppColors.goldText
                                        : AppColors.secondary,
                                    fontWeight: FontWeight.w900,
                                    fontSize: 12.5,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  FloatingHudButton(
                    key: const Key('garden_sound_toggle_button'),
                    icon: sfxActive
                        ? Icons.volume_up_rounded
                        : Icons.volume_off_rounded,
                    tooltip: sfxActive
                        ? 'Efek suara aktif, ketuk untuk mematikan efek suara'
                        : 'Efek suara mati, ketuk untuk menyalakan efek suara',
                    backgroundColor: sfxActive
                        ? AppColors.primarySoft
                        : AppColors.surfaceSoft,
                    foregroundColor:
                        sfxActive ? AppColors.primary : AppColors.textSecondary,
                    borderColor:
                        sfxActive ? AppColors.primary : AppColors.border,
                    onPressed: () => _toggleQuickSfx(settings),
                  ),
                  const SizedBox(width: 6),
                  FloatingHudButton(
                    key: const Key('garden_tidy_button'),
                    icon: Icons.cleaning_services_rounded,
                    label: isWideHud ? 'Rapikan' : null,
                    tooltip: 'Rapikan Taman',
                    backgroundColor: AppColors.surface,
                    foregroundColor: AppColors.primary,
                    borderColor: AppColors.primary,
                    onPressed: () => _handleTidyPressed(garden),
                  ),
                ],
              ),
            ),
          ),
        ),

        // Area Kerja Utama: adaptif untuk Portrait/Desktop vs Short Landscape (640x360).
        Expanded(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: AppMetrics.maxDashboardWidth,
              ),
              child: isShortLandscape
                  ? _buildLandscapeLayout(
                      context,
                      garden,
                      selectedInfo,
                      reducedMotion,
                    )
                  : _buildPortraitOrDesktopLayout(
                      context,
                      garden,
                      selectedInfo,
                      reducedMotion,
                    ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPortraitOrDesktopLayout(
    BuildContext context,
    GardenState garden,
    GardenStickerInfo? selectedInfo,
    bool reducedMotion,
  ) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: _buildInteractiveCanvas(
              context,
              garden,
              selectedInfo?.id,
              reducedMotion,
            ),
          ),
          if (selectedInfo != null) ...[
            const SizedBox(height: 8),
            _AccessibleStickerControlBar(
              stickerTitle: selectedInfo.title,
              onMoveLeft: () => _handleNudgeSelected(-_nudgeStep, 0),
              onMoveRight: () => _handleNudgeSelected(_nudgeStep, 0),
              onMoveUp: () => _handleNudgeSelected(0, -_nudgeStep),
              onMoveDown: () => _handleNudgeSelected(0, _nudgeStep),
              onRemove: _handleRemoveSelected,
              onClose: () => setState(() => _selectedStickerId = null),
            ),
          ],
          const SizedBox(height: 8),
          _buildStickerTray(context, garden, selectedInfo?.id, compact: false),
        ],
      ),
    );
  }

  Widget _buildLandscapeLayout(
    BuildContext context,
    GardenState garden,
    GardenStickerInfo? selectedInfo,
    bool reducedMotion,
  ) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 2, 12, 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            flex: 3,
            child: _buildInteractiveCanvas(
              context,
              garden,
              selectedInfo?.id,
              reducedMotion,
            ),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 244,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (selectedInfo != null) ...[
                    _AccessibleStickerControlBar(
                      stickerTitle: selectedInfo.title,
                      compact: true,
                      onMoveLeft: () => _handleNudgeSelected(-_nudgeStep, 0),
                      onMoveRight: () => _handleNudgeSelected(_nudgeStep, 0),
                      onMoveUp: () => _handleNudgeSelected(0, -_nudgeStep),
                      onMoveDown: () => _handleNudgeSelected(0, _nudgeStep),
                      onRemove: _handleRemoveSelected,
                      onClose: () => setState(() => _selectedStickerId = null),
                    ),
                    const SizedBox(height: 8),
                  ],
                  _buildStickerTray(
                    context,
                    garden,
                    selectedInfo?.id,
                    compact: true,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInteractiveCanvas(
    BuildContext context,
    GardenState garden,
    String? selectedStickerId,
    bool reducedMotion,
  ) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final canvasW = constraints.maxWidth;
        final canvasH = constraints.maxHeight;
        final stickerSize =
            (math.min(canvasW, canvasH) * 0.28).clamp(64.0, 114.0);

        return DragTarget<String>(
          onWillAcceptWithDetails: (details) => garden.isUnlocked(details.data),
          onAcceptWithDetails: (details) {
            final info = GardenStickerCatalog.byId(details.data);
            if (info == null) return;
            final renderObject = _canvasKey.currentContext?.findRenderObject();
            if (renderObject is RenderBox && canvasW > 0 && canvasH > 0) {
              final localOffset = renderObject.globalToLocal(details.offset);
              final centerX = localOffset.dx + _dragFeedbackSize * 0.5;
              final centerY = localOffset.dy + _dragFeedbackSize * 0.5;
              _handlePlaceSticker(
                info,
                x: (centerX / canvasW).clamp(
                  PlacedSticker.minX,
                  PlacedSticker.maxX,
                ),
                y: (centerY / canvasH).clamp(
                  PlacedSticker.minY,
                  PlacedSticker.maxY,
                ),
              );
            } else {
              _handlePlaceSticker(info);
            }
          },
          builder: (context, candidateData, _) {
            final isHovering = candidateData.isNotEmpty;
            return Semantics(
              label:
                  'Kanvas Taman Sahabatku dengan ${garden.placedStickers.length} stiker terpasang',
              child: AnimatedContainer(
                key: _canvasKey,
                duration: shouldReduceMotion(
                  context,
                  reducedMotion: reducedMotion,
                )
                    ? Duration.zero
                    : const Duration(milliseconds: 180),
                decoration: BoxDecoration(
                  color: isHovering
                      ? AppColors.goldBright.withValues(alpha: 0.16)
                      : Colors.white.withValues(alpha: 0.06),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: isHovering
                        ? AppColors.goldBright
                        : Colors.white.withValues(alpha: 0.72),
                    width: isHovering ? 3.2 : 2.0,
                  ),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(22),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      // Ketuk area kosong untuk menutup pilihan stiker aktif.
                      Positioned.fill(
                        child: GestureDetector(
                          key: const Key('garden_canvas_drop_area'),
                          behavior: HitTestBehavior.translucent,
                          onTap: () {
                            if (_selectedStickerId != null) {
                              setState(() => _selectedStickerId = null);
                            }
                          },
                        ),
                      ),

                      // Panduan ramah saat taman belum dihias sama sekali.
                      if (garden.placedStickers.isEmpty)
                        Center(
                          child: IgnorePointer(
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: ConstrainedBox(
                                constraints:
                                    const BoxConstraints(maxWidth: 340),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 12,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.surface
                                        .withValues(alpha: 0.94),
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(
                                      color: AppColors.primary,
                                      width: 1.8,
                                    ),
                                  ),
                                  child: const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.touch_app_rounded,
                                        color: AppColors.primary,
                                        size: 24,
                                      ),
                                      SizedBox(width: 10),
                                      Expanded(
                                        child: Text(
                                          'Seret atau ketuk stiker di laci untuk menghias tamanmu!',
                                          style: TextStyle(
                                            color: AppColors.textPrimary,
                                            fontWeight: FontWeight.w800,
                                            fontSize: 14,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),

                      // Stiker yang terpasang di kanvas (koordinat ternormalisasi).
                      ...garden.placedStickers.map((placed) {
                        final info =
                            GardenStickerCatalog.byId(placed.stickerId);
                        if (info == null) return const SizedBox.shrink();
                        return _PlacedGardenSticker(
                          key: Key('garden_placed_${placed.stickerId}'),
                          placed: placed,
                          info: info,
                          assetPath: _resolveAssetPath(info),
                          canvasWidth: canvasW,
                          canvasHeight: canvasH,
                          stickerSize: stickerSize,
                          isSelected: selectedStickerId == placed.stickerId,
                          bounceNonce: _bouncingStickerId == placed.stickerId
                              ? _bounceNonce
                              : 0,
                          reducedMotion: reducedMotion,
                          onTap: () => _triggerBounceAndSelect(info),
                          onMoveEnd: (nx, ny) =>
                              _handleMoveSticker(info, x: nx, y: ny),
                          onKeyboardNudge: (dx, dy) =>
                              _handleNudgeSticker(info, dx, dy),
                          onKeyboardRemove: () async {
                            setState(() => _selectedStickerId = info.id);
                            await _handleRemoveSelected();
                          },
                        );
                      }),

                      // Balon pesan ramah adaptif: otomatis tampil di bawah kanvas
                      // jika stiker terpilih berada di paruh atas (mis. Pelangi Sekolah)
                      // agar tidak pernah menutupi stiker.
                      if (_bannerMessage != null)
                        Builder(
                          builder: (context) {
                            final selectedPlaced = selectedStickerId != null
                                ? garden.placedById(selectedStickerId)
                                : null;
                            final placeAtBottom =
                                selectedPlaced != null && selectedPlaced.y < 0.45;
                            return Positioned(
                              top: placeAtBottom ? null : 10,
                              bottom: placeAtBottom ? 10 : null,
                              left: 10,
                              right: 10,
                              child: Align(
                                alignment: placeAtBottom
                                    ? Alignment.bottomCenter
                                    : Alignment.topCenter,
                                child: ConstrainedBox(
                                  constraints:
                                      const BoxConstraints(maxWidth: 460),
                                  child: Container(
                                    key: const Key('garden_feedback_banner'),
                                    padding: const EdgeInsets.fromLTRB(
                                      14,
                                      8,
                                      8,
                                      8,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.surface
                                          .withValues(alpha: 0.96),
                                      borderRadius: BorderRadius.circular(18),
                                      border: Border.all(
                                        color: _bannerBorderColor,
                                        width: 2.0,
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black
                                              .withValues(alpha: 0.16),
                                          offset: const Offset(0, 3),
                                          blurRadius: 6,
                                        ),
                                      ],
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.auto_awesome_rounded,
                                          color: _bannerBorderColor,
                                          size: 20,
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Semantics(
                                            liveRegion: true,
                                            child: Text(
                                              _bannerMessage!,
                                              style: const TextStyle(
                                                color: AppColors.textPrimary,
                                                fontWeight: FontWeight.w800,
                                                fontSize: 13.5,
                                              ),
                                            ),
                                          ),
                                        ),
                                        IconButton(
                                          tooltip: 'Tutup pesan',
                                          constraints: const BoxConstraints(
                                            minWidth: AppMetrics.minTouchTarget,
                                            minHeight:
                                                AppMetrics.minTouchTarget,
                                          ),
                                          onPressed: () => setState(
                                            () => _bannerMessage = null,
                                          ),
                                          icon: const Icon(
                                            Icons.close_rounded,
                                            size: 20,
                                            color: AppColors.textSecondary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildStickerTray(
    BuildContext context,
    GardenState garden,
    String? selectedStickerId, {
    required bool compact,
  }) {
    final unlockedCount = garden.unlockedStickerIds.length;
    final total = GardenStickerCatalog.all.length;

    final items = GardenStickerCatalog.all.map((info) {
      final isUnlocked = garden.isUnlocked(info.id);
      final isPlaced = garden.isPlaced(info.id);
      final isSelected = selectedStickerId == info.id;
      final card = _StickerTrayCard(
        key: Key('garden_tray_${info.id}'),
        info: info,
        assetPath: _resolveAssetPath(info),
        isUnlocked: isUnlocked,
        isPlaced: isPlaced,
        isSelected: isSelected,
        compact: compact,
        onTap: () => _handleTrayTap(info, garden),
      );

      if (!isUnlocked || isPlaced) {
        return card;
      }

      return Draggable<String>(
        data: info.id,
        // Pada laci horizontal portrait, arah seret vertikal agar tidak berebut
        // gesture dengan gulir horizontal laci pada layar 360dp Android.
        affinity: compact ? null : Axis.vertical,
        feedback: Material(
          color: Colors.transparent,
          child: SizedBox(
            width: _dragFeedbackSize,
            height: _dragFeedbackSize,
            child: _StickerImageView(
              info: info,
              assetPath: _resolveAssetPath(info),
              size: _dragFeedbackSize,
            ),
          ),
        ),
        childWhenDragging: Opacity(opacity: 0.4, child: card),
        child: card,
      );
    }).toList(growable: false);

    return GameCard(
      backgroundColor: AppColors.surface.withValues(alpha: 0.96),
      borderColor: AppColors.primary,
      padding: EdgeInsets.all(compact ? 10 : 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              const Icon(
                Icons.collections_bookmark_rounded,
                size: 18,
                color: AppColors.primary,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Laci Stiker ($unlockedCount/$total Terbuka)',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w800,
                    fontSize: 13.5,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (compact)
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: items,
            )
          else
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.all(5),
              child: Row(
                children: [
                  for (var i = 0; i < items.length; i++) ...[
                    if (i > 0) const SizedBox(width: 8),
                    items[i],
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Satu stiker yang sudah terpasang di kanvas dengan dukungan:
/// - *Drag* bebas 1:1 di dalam kanvas,
/// - *Tap* memicu animasi pantul + kilau bintang *one-shot/bounded*,
/// - *Keyboard Focus* + panah geser + Enter/Space + Delete/Backspace.
class _PlacedGardenSticker extends StatefulWidget {
  const _PlacedGardenSticker({
    super.key,
    required this.placed,
    required this.info,
    required this.assetPath,
    required this.canvasWidth,
    required this.canvasHeight,
    required this.stickerSize,
    required this.isSelected,
    required this.bounceNonce,
    required this.reducedMotion,
    required this.onTap,
    required this.onMoveEnd,
    required this.onKeyboardNudge,
    required this.onKeyboardRemove,
  });

  final PlacedSticker placed;
  final GardenStickerInfo info;
  final String assetPath;
  final double canvasWidth;
  final double canvasHeight;
  final double stickerSize;
  final bool isSelected;
  final int bounceNonce;
  final bool reducedMotion;
  final VoidCallback onTap;
  final void Function(double x, double y) onMoveEnd;
  final void Function(double dx, double dy) onKeyboardNudge;
  final VoidCallback onKeyboardRemove;

  @override
  State<_PlacedGardenSticker> createState() => _PlacedGardenStickerState();
}

class _PlacedGardenStickerState extends State<_PlacedGardenSticker>
    with SingleTickerProviderStateMixin {
  late final AnimationController _bounceController;
  late final FocusNode _focusNode;
  double? _dragNormX;
  double? _dragNormY;
  bool _isFocused = false;
  bool _initialBounceChecked = false;

  @override
  void initState() {
    super.initState();
    _bounceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 440),
    );
    _focusNode = FocusNode(debugLabel: 'sticker_${widget.info.id}');
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialBounceChecked) {
      _initialBounceChecked = true;
      if (widget.bounceNonce > 0) {
        final disableAnim =
            shouldReduceMotion(context, reducedMotion: widget.reducedMotion);
        if (!disableAnim) {
          _bounceController.forward(from: 0.0);
        }
      }
    }
  }

  @override
  void didUpdateWidget(covariant _PlacedGardenSticker oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.bounceNonce != oldWidget.bounceNonce && widget.bounceNonce > 0) {
      final disableAnim =
          shouldReduceMotion(context, reducedMotion: widget.reducedMotion);
      if (disableAnim) {
        _bounceController.value = 0.0;
      } else {
        _bounceController.forward(from: 0.0);
      }
    }
  }

  @override
  void dispose() {
    _focusNode.dispose();
    _bounceController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final disableAnim =
        shouldReduceMotion(context, reducedMotion: widget.reducedMotion);
    final effectiveX = _dragNormX ?? widget.placed.x;
    final effectiveY = _dragNormY ?? widget.placed.y;

    final maxLeft = math.max(0.0, widget.canvasWidth - widget.stickerSize);
    final maxTop = math.max(0.0, widget.canvasHeight - widget.stickerSize);
    final left =
        (effectiveX * widget.canvasWidth - widget.stickerSize * 0.5)
            .clamp(0.0, maxLeft);
    final top =
        (effectiveY * widget.canvasHeight - widget.stickerSize * 0.5)
            .clamp(0.0, maxTop);

    final showHighlight = widget.isSelected || _isFocused;

    return Positioned(
      left: left,
      top: top,
      width: widget.stickerSize,
      height: widget.stickerSize,
      child: CallbackShortcuts(
        bindings: <ShortcutActivator, VoidCallback>{
          const SingleActivator(LogicalKeyboardKey.arrowLeft): () =>
              widget.onKeyboardNudge(-0.06, 0),
          const SingleActivator(LogicalKeyboardKey.arrowRight): () =>
              widget.onKeyboardNudge(0.06, 0),
          const SingleActivator(LogicalKeyboardKey.arrowUp): () =>
              widget.onKeyboardNudge(0, -0.06),
          const SingleActivator(LogicalKeyboardKey.arrowDown): () =>
              widget.onKeyboardNudge(0, 0.06),
          const SingleActivator(LogicalKeyboardKey.delete):
              widget.onKeyboardRemove,
          const SingleActivator(LogicalKeyboardKey.backspace):
              widget.onKeyboardRemove,
        },
        child: Semantics(
          button: true,
          selected: widget.isSelected,
          label:
              'Stiker ${widget.info.title} di taman. Ketuk untuk bermain, seret atau gunakan tombol panah untuk memindahkan.',
          child: GestureDetector(
            onPanStart: (_) {
              setState(() {
                _dragNormX = widget.placed.x;
                _dragNormY = widget.placed.y;
              });
            },
            onPanUpdate: (details) {
              if (widget.canvasWidth <= 0 || widget.canvasHeight <= 0) return;
              setState(() {
                final curX = _dragNormX ?? widget.placed.x;
                final curY = _dragNormY ?? widget.placed.y;
                _dragNormX = PlacedSticker.clampX(
                  curX + details.delta.dx / widget.canvasWidth,
                );
                _dragNormY = PlacedSticker.clampY(
                  curY + details.delta.dy / widget.canvasHeight,
                );
              });
            },
            onPanEnd: (_) {
              final finalX = _dragNormX ?? widget.placed.x;
              final finalY = _dragNormY ?? widget.placed.y;
              setState(() {
                _dragNormX = null;
                _dragNormY = null;
              });
              widget.onMoveEnd(finalX, finalY);
            },
            onPanCancel: () {
              setState(() {
                _dragNormX = null;
                _dragNormY = null;
              });
            },
            child: AnimatedBuilder(
              animation: _bounceController,
              builder: (context, child) {
                final t = disableAnim ? 0.0 : _bounceController.value;
                // Pantul kenyal terikat: 1.0 -> 1.16 -> 0.96 -> 1.0.
                final scale = (t > 0.0 && t < 1.0)
                    ? 1.0 + math.sin(t * math.pi * 2) * (1.0 - t) * 0.22
                    : 1.0;
                return Stack(
                  clipBehavior: Clip.none,
                  alignment: Alignment.center,
                  children: [
                    if (t > 0.0 && t < 1.0)
                      IgnorePointer(
                        child: CustomPaint(
                          size: Size(
                            widget.stickerSize * 1.4,
                            widget.stickerSize * 1.4,
                          ),
                          painter: _SparkleBurstPainter(progress: t),
                        ),
                      ),
                    Transform.scale(scale: scale, child: child),
                  ],
                );
              },
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  border: showHighlight
                      ? Border.all(color: AppColors.textPrimary, width: 2.6)
                      : null,
                  boxShadow: showHighlight
                      ? const [
                          BoxShadow(
                            color: AppColors.textPrimary,
                            blurRadius: 0,
                            spreadRadius: 4.8,
                          ),
                          BoxShadow(
                            color: AppColors.goldBright,
                            blurRadius: 0,
                            spreadRadius: 2.8,
                          ),
                        ]
                      : null,
                ),
                child: Material(
                  color: Colors.transparent,
                  borderRadius: BorderRadius.circular(18),
                  child: InkWell(
                    focusNode: _focusNode,
                    borderRadius: BorderRadius.circular(18),
                    onTap: () {
                      _focusNode.requestFocus();
                      widget.onTap();
                    },
                    onFocusChange: (focused) {
                      if (_isFocused != focused) {
                        setState(() => _isFocused = focused);
                      }
                    },
                    child: Padding(
                      padding: const EdgeInsets.all(4),
                      child: _StickerImageView(
                        info: widget.info,
                        assetPath: widget.assetPath,
                        size: widget.stickerSize - 8,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Efek kilau bintang *one-shot* saat stiker disentuh di kanvas.
class _SparkleBurstPainter extends CustomPainter {
  const _SparkleBurstPainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width * 0.5, size.height * 0.5);
    final maxRadius = math.min(size.width, size.height) * 0.48;
    final opacity = (1.0 - progress).clamp(0.0, 1.0);
    const colors = <Color>[
      AppColors.goldBright,
      AppColors.primary,
      AppColors.secondary,
      AppColors.helpAccent,
    ];

    for (var i = 0; i < 8; i++) {
      final angle = (i / 8) * math.pi * 2;
      final dist = maxRadius * (0.35 + 0.65 * Curves.easeOut.transform(progress));
      final pos = center + Offset(math.cos(angle) * dist, math.sin(angle) * dist);
      final r = (4.5 - progress * 2.0).clamp(1.5, 4.5);
      canvas.drawCircle(
        pos,
        r,
        Paint()..color = colors[i % colors.length].withValues(alpha: opacity),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _SparkleBurstPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

/// Bilah kontrol aksesibel kontras tinggi (`>= 48×48 dp`) untuk menggeser atau
/// menyimpan stiker terpilih ke laci (mendukung pengguna keyboard & non-drag).
class _AccessibleStickerControlBar extends StatelessWidget {
  const _AccessibleStickerControlBar({
    required this.stickerTitle,
    required this.onMoveLeft,
    required this.onMoveRight,
    required this.onMoveUp,
    required this.onMoveDown,
    required this.onRemove,
    required this.onClose,
    this.compact = false,
  });

  final String stickerTitle;
  final VoidCallback onMoveLeft;
  final VoidCallback onMoveRight;
  final VoidCallback onMoveUp;
  final VoidCallback onMoveDown;
  final VoidCallback onRemove;
  final VoidCallback onClose;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final buttons = <Widget>[
      FloatingHudButton(
        key: const Key('garden_move_left_button'),
        icon: Icons.arrow_back_rounded,
        tooltip: 'Geser $stickerTitle ke kiri',
        foregroundColor: AppColors.primary,
        borderColor: AppColors.primary,
        onPressed: onMoveLeft,
      ),
      FloatingHudButton(
        key: const Key('garden_move_up_button'),
        icon: Icons.arrow_upward_rounded,
        tooltip: 'Geser $stickerTitle ke atas',
        foregroundColor: AppColors.primary,
        borderColor: AppColors.primary,
        onPressed: onMoveUp,
      ),
      FloatingHudButton(
        key: const Key('garden_move_down_button'),
        icon: Icons.arrow_downward_rounded,
        tooltip: 'Geser $stickerTitle ke bawah',
        foregroundColor: AppColors.primary,
        borderColor: AppColors.primary,
        onPressed: onMoveDown,
      ),
      FloatingHudButton(
        key: const Key('garden_move_right_button'),
        icon: Icons.arrow_forward_rounded,
        tooltip: 'Geser $stickerTitle ke kanan',
        foregroundColor: AppColors.primary,
        borderColor: AppColors.primary,
        onPressed: onMoveRight,
      ),
      FloatingHudButton(
        key: const Key('garden_remove_sticker_button'),
        icon: Icons.inventory_2_outlined,
        label: compact ? null : 'Simpan ke Laci',
        tooltip: 'Simpan $stickerTitle ke laci',
        backgroundColor: AppColors.helpSoft,
        foregroundColor: AppColors.helpAccent,
        borderColor: AppColors.helpAccent,
        onPressed: onRemove,
      ),
      FloatingHudButton(
        key: const Key('garden_close_control_button'),
        icon: Icons.check_rounded,
        label: compact ? null : 'Selesai',
        tooltip: 'Selesai mengatur $stickerTitle',
        backgroundColor: AppColors.secondarySoft,
        foregroundColor: AppColors.secondary,
        borderColor: AppColors.secondary,
        onPressed: onClose,
      ),
    ];

    return GameCard(
      key: const Key('garden_accessible_control_bar'),
      backgroundColor: AppColors.surface.withValues(alpha: 0.96),
      borderColor: AppColors.goldText,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Atur Posisi: $stickerTitle',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.goldText,
              fontWeight: FontWeight.w800,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 6),
          if (compact)
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: buttons,
            )
          else
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.all(5),
              child: Row(
                children: [
                  for (var i = 0; i < buttons.length; i++) ...[
                    if (i > 0) const SizedBox(width: 6),
                    buttons[i],
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Kartu satu stiker di dalam **Laci Stiker** dengan indikator jelas
/// (terbuka / terpasang / terkunci + cincin fokus keyboard WCAG 2.2 AA).
class _StickerTrayCard extends StatefulWidget {
  const _StickerTrayCard({
    super.key,
    required this.info,
    required this.assetPath,
    required this.isUnlocked,
    required this.isPlaced,
    required this.isSelected,
    required this.compact,
    required this.onTap,
  });

  final GardenStickerInfo info;
  final String assetPath;
  final bool isUnlocked;
  final bool isPlaced;
  final bool isSelected;
  final bool compact;
  final VoidCallback onTap;

  @override
  State<_StickerTrayCard> createState() => _StickerTrayCardState();
}

class _StickerTrayCardState extends State<_StickerTrayCard> {
  bool _isFocused = false;

  @override
  Widget build(BuildContext context) {
    final bg = !widget.isUnlocked
        ? AppColors.surfaceSoft
        : (widget.isPlaced ? AppColors.secondarySoft : AppColors.surface);
    final border = _isFocused
        ? AppColors.textPrimary
        : (!widget.isUnlocked
            ? AppColors.border
            : (widget.isSelected
                ? AppColors.goldText
                : (widget.isPlaced
                    ? AppColors.secondary
                    : widget.info.accentColor)));

    final statusLabel = !widget.isUnlocked
        ? 'Terkunci'
        : (widget.isPlaced ? 'Terpasang' : 'Pasang');
    final statusIcon = !widget.isUnlocked
        ? Icons.lock_rounded
        : (widget.isPlaced
            ? Icons.check_circle_rounded
            : Icons.add_circle_outline_rounded);
    final statusColor = !widget.isUnlocked
        ? AppColors.textSecondary
        : (widget.isPlaced ? AppColors.secondary : widget.info.accentColor);

    final semanticStatus = !widget.isUnlocked
        ? 'masih terkunci. Ketuk untuk melihat cara membukanya'
        : (widget.isPlaced
            ? 'sudah terpasang di taman. Ketuk untuk memilih'
            : 'terbuka. Ketuk atau seret ke taman');

    return Semantics(
      button: true,
      selected: widget.isSelected,
      label: 'Stiker ${widget.info.title}, $semanticStatus',
      child: Opacity(
        opacity: widget.isUnlocked ? 1.0 : 0.68,
        child: Container(
          width: widget.compact ? 104 : 128,
          constraints: const BoxConstraints(
            minHeight: StageRadii.minTouchTarget,
            minWidth: StageRadii.minTouchTarget,
          ),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(StageRadii.r24),
            border: Border.all(
              color: border,
              width: (_isFocused || widget.isSelected) ? 3.0 : 2.2,
            ),
            boxShadow: [
              if (_isFocused) ...const [
                BoxShadow(
                  color: AppColors.textPrimary,
                  spreadRadius: 4.2,
                  blurRadius: 0,
                ),
                BoxShadow(
                  color: AppColors.goldBright,
                  spreadRadius: 2.4,
                  blurRadius: 0,
                ),
              ] else ...StageShadows.pill(StageColors.cardShadowTint),
            ],
          ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: widget.onTap,
            onFocusChange: (focused) {
              if (_isFocused != focused) setState(() => _isFocused = focused);
            },
            child: ExcludeSemantics(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: widget.compact ? 40 : 48,
                      height: widget.compact ? 40 : 48,
                      child: widget.isUnlocked
                          ? _StickerImageView(
                              info: widget.info,
                              assetPath: widget.assetPath,
                              size: widget.compact ? 40 : 48,
                            )
                          : Container(
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: AppColors.surface,
                                border: Border.all(
                                  color: AppColors.border,
                                  width: 1.6,
                                ),
                              ),
                              child: const Icon(
                                Icons.lock_rounded,
                                color: AppColors.textSecondary,
                                size: 24,
                              ),
                            ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      widget.info.title,
                      maxLines: 2,
                      softWrap: true,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w800,
                        fontSize: 12.5,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 3),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(statusIcon, size: 13, color: statusColor),
                          const SizedBox(width: 3),
                          Text(
                            statusLabel,
                            maxLines: 1,
                            style: TextStyle(
                              color: statusColor,
                              fontWeight: FontWeight.w800,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
      ),
    );
  }
}

/// Renderer aset gambar stiker dengan *fallback* ikon vektor aman (`EC-013`).
class _StickerImageView extends StatelessWidget {
  const _StickerImageView({
    required this.info,
    required this.assetPath,
    required this.size,
  });

  final GardenStickerInfo info;
  final String assetPath;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      assetPath,
      width: size,
      height: size,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.medium,
      gaplessPlayback: true,
      excludeFromSemantics: true,
      errorBuilder: (context, error, stackTrace) => Container(
        key: Key('garden_sticker_fallback_${info.id}'),
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: AppColors.surface,
          border: Border.all(color: info.accentColor, width: 2.2),
        ),
        child: Icon(
          info.fallbackIcon,
          size: size * 0.54,
          color: info.accentColor,
        ),
      ),
    );
  }
}
