import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers/app_providers.dart';
import '../../theme/stage_tokens.dart';
import '../game_ui.dart';

/// Panggung utama (`.stage`) berlebar maksimal `1100 dp`, berbingkai putih
/// `6 dp`, sudut `36 dp`, latar `BoxFit.cover` dengan *parallax* horizontal
/// `±13 px` (`MouseRegion` di desktop/web + drag sentuh ringan di mobile),
/// serta lapisan kabut `.veil` (`BackdropFilter` blur `3 px`) opsional.
///
/// Seluruh gerak *parallax* otomatis dimatikan (`0 px`) ketika
/// `MediaQuery.disableAnimations`, `reducedMotion`, atau
/// `ambientAnimationsEnabledProvider == false`.
class StageShell extends ConsumerStatefulWidget {
  /// Membuat panggung [StageShell] dengan latar lokal [backgroundAsset],
  /// lapisan konten [child], opsi lapisan kabut [showVeil], dan preferensi
  /// [reducedMotion].
  const StageShell({
    super.key,
    required this.backgroundAsset,
    required this.child,
    this.showVeil = false,
    this.veilOpacity = 0.62,
    this.reducedMotion = false,
  });

  final String backgroundAsset;
  final Widget child;
  final bool showVeil;
  final double veilOpacity;
  final bool reducedMotion;

  /// Membuat state pengelola offset *parallax* horizontal `±13 px`.
  @override
  ConsumerState<StageShell> createState() => _StageShellState();
}

/// State internal [StageShell] yang menghitung pergeseran *parallax* dari
/// posisi kursor atau geseran jari halus.
class _StageShellState extends ConsumerState<StageShell> {
  double _parallaxX = 0.0;

  /// Menghitung offset *parallax* horizontal dalam rentang `[-13.0, 13.0]`.
  void _updateParallax(double localDx, double width) {
    if (width <= 0) return;
    final next = (-((localDx / width) - 0.5) * 26.0).clamp(-13.0, 13.0);
    if ((next - _parallaxX).abs() > 0.6) {
      setState(() => _parallaxX = next);
    }
  }

  /// Membangun bingkai panggung `.stage` responsif yang adaptif antara desktop
  /// (`maxWidth: 1100`, tinggi `clamp(580, h-28, 700)`) dan layar ponsel.
  @override
  Widget build(BuildContext context) {
    final ambientEnabled = ref.watch(ambientAnimationsEnabledProvider);
    final disableAnim = shouldReduceMotion(
      context,
      reducedMotion: widget.reducedMotion || !ambientEnabled,
    );
    final effectivePx = disableAnim ? 0.0 : _parallaxX;

    return ColoredBox(
      color: StageColors.pageCream,
      child: SafeArea(
        child: LayoutBuilder(
          builder: (context, viewport) {
            final isCompact = viewport.maxWidth < 700;
            final outerPad = isCompact ? 8.0 : 14.0;
            final availH = math.max(320.0, viewport.maxHeight - outerPad * 2);
            final stageHeight = isCompact
                ? availH
                : availH.clamp(540.0, 700.0).toDouble();
            final radius = isCompact ? StageRadii.r24 : StageRadii.r36;

            return Padding(
              padding: EdgeInsets.all(outerPad),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1100),
                  child: SizedBox(
                    width: double.infinity,
                    height: stageHeight,
                    child: LayoutBuilder(
                      builder: (context, stageBox) {
                        return MouseRegion(
                          onHover: disableAnim
                              ? null
                              : (e) => _updateParallax(
                                    e.localPosition.dx,
                                    stageBox.maxWidth,
                                  ),
                          child: Listener(
                            onPointerMove: disableAnim
                                ? null
                                : (e) => _updateParallax(
                                      e.localPosition.dx,
                                      stageBox.maxWidth,
                                    ),
                            child: Container(
                              decoration: BoxDecoration(
                                color: StageColors.stageBackdrop,
                                borderRadius: BorderRadius.circular(radius),
                                boxShadow: StageShadows.stageFrame,
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(radius),
                                child: Stack(
                                  fit: StackFit.expand,
                                  children: [
                                    // Latar .bg cover dengan scale 1.06 & parallax ±13px.
                                    Positioned.fill(
                                      child: AnimatedContainer(
                                        duration: disableAnim
                                            ? Duration.zero
                                            : const Duration(milliseconds: 250),
                                        curve: Curves.easeOut,
                                        transformAlignment: Alignment.center,
                                        transform: Matrix4.identity()
                                          ..translateByDouble(
                                            effectivePx,
                                            0.0,
                                            0.0,
                                            1.0,
                                          )
                                          ..scaleByDouble(1.06, 1.06, 1.0, 1.0),
                                        child: Image(
                                          image: ResizeImage(
                                            AssetImage(widget.backgroundAsset),
                                            width: 1280,
                                          ),
                                          fit: BoxFit.cover,
                                          alignment: Alignment.center,
                                          filterQuality: FilterQuality.medium,
                                          excludeFromSemantics: true,
                                          errorBuilder: (_, _, _) =>
                                              const ColoredBox(
                                            color: StageColors.stageBackdrop,
                                          ),
                                        ),
                                      ),
                                    ),
                                    if (widget.showVeil)
                                      Positioned.fill(
                                        child: ClipRect(
                                          child: BackdropFilter(
                                            filter: ImageFilter.blur(
                                              sigmaX: 3,
                                              sigmaY: 3,
                                            ),
                                            child: ColoredBox(
                                              color: const Color(0xFFFFFAEB)
                                                  .withValues(
                                                alpha: widget.veilOpacity,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    widget.child,
                                  ],
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Efek konfeti ringan buatan sendiri (`.cf`, tepat **24 partikel** `10×14 dp`)
/// yang meledak selama `900 ms` setiap kali [burstCount] bertambah, dan
/// otomatis nonaktif bila `reducedMotion` / `MediaQuery.disableAnimations` aktif.
class ConfettiOverlay extends StatefulWidget {
  /// Membuat lapisan konfeti non-interaktif yang meledak saat [burstCount]
  /// bertambah.
  const ConfettiOverlay({
    super.key,
    required this.burstCount,
    this.reducedMotion = false,
  });

  final int burstCount;
  final bool reducedMotion;

  /// Membuat state pengendali satu siklus ledakan konfeti `900 ms`.
  @override
  State<ConfettiOverlay> createState() => _ConfettiOverlayState();
}

/// State internal [ConfettiOverlay] dengan 24 partikel deterministik ringan.
class _ConfettiOverlayState extends State<ConfettiOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  /// Menginisialisasi controller animasi konfeti `900 ms`.
  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
  }

  /// Memicu ledakan konfeti saat [ConfettiOverlay.burstCount] meningkat.
  @override
  void didUpdateWidget(covariant ConfettiOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.burstCount > oldWidget.burstCount) {
      final disableAnim = shouldReduceMotion(
        context,
        reducedMotion: widget.reducedMotion,
      );
      if (!disableAnim) {
        _controller.forward(from: 0);
      }
    }
  }

  /// Melepaskan controller animasi konfeti saat widget dihapus.
  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Membangun 24 potongan konfeti warna-warni yang terpencar lalu menghilang.
  @override
  Widget build(BuildContext context) {
    final disableAnim = shouldReduceMotion(
      context,
      reducedMotion: widget.reducedMotion,
    );
    if (disableAnim) return const SizedBox.shrink();

    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          if (!_controller.isAnimating || _controller.value >= 1.0) {
            return const SizedBox.shrink();
          }
          final t = Curves.easeOut.transform(_controller.value);
          final opacity = (1.0 - _controller.value).clamp(0.0, 1.0);
          return CustomPaint(
            painter: _Confetti24Painter(
              progress: t,
              opacity: opacity,
              seed: widget.burstCount,
            ),
          );
        },
      ),
    );
  }
}

/// Pelukis tepat 24 partikel persegi panjang `10×14 dp` berputar untuk
/// [ConfettiOverlay].
class _Confetti24Painter extends CustomPainter {
  /// Membuat pelukis konfeti pada progres [progress] dan opasitas [opacity].
  const _Confetti24Painter({
    required this.progress,
    required this.opacity,
    required this.seed,
  });

  final double progress;
  final double opacity;
  final int seed;

  /// Melukis 24 potongan konfeti berwarna `StageColors.titleAndConfettiPalette`.
  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width * 0.5;
    final cy = size.height * 0.35;
    const palette = StageColors.titleAndConfettiPalette;
    for (var i = 0; i < 24; i++) {
      final angle = ((i / 24.0) * math.pi * 2) + ((seed % 7) * 0.21);
      final dist = (60.0 + ((i * 19) % 100)) * progress;
      final dx = math.cos(angle) * dist;
      final dy = math.sin(angle) * dist + (30.0 * progress);
      final rot = ((i * 23) % 540) * (math.pi / 180.0) * progress;

      canvas.save();
      canvas.translate(cx + dx, cy + dy);
      canvas.rotate(rot);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(-5, -7, 10, 14),
          const Radius.circular(3),
        ),
        Paint()..color = palette[i % palette.length].withValues(alpha: opacity),
      );
      canvas.restore();
    }
  }

  /// Melukis ulang konfeti saat progres atau seed berubah.
  @override
  bool shouldRepaint(covariant _Confetti24Painter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.opacity != opacity ||
      oldDelegate.seed != seed;
}
