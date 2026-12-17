import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers/app_providers.dart';
import '../../audio/app_audio_assets.dart';
import '../../theme/stage_tokens.dart';
import '../game_ui.dart';
import 'stage_shell.dart';

/// Balon pilihan kelas (`1`..`6`) persis `.balloon` di referensi HTML:
/// - Bentuk oval `3 : 3.7` dilukis via `CustomPaint` dengan gradien radial
///   (highlight putih di `32%, 28%` → warna utama → warna gelap),
/// - Teks angka `Fredoka 700` besar,
/// - Tali vertikal `2 dp` warna `#8A9BB8` + label pil putih `'Kelas X'`,
/// - Gerak melayang `3 s` (`translateY 0 → -12`) dengan jeda fase berbeda,
/// - Saat terpilih: membesar `1.16×` (`kBouncy` `350 ms`) + ring putih `5 dp` +
///   ring kuning `9 dp` + `HapticFeedback.lightImpact()` + [ConfettiOverlay].
class BalloonButton extends ConsumerStatefulWidget {
  /// Membuat balon kelas untuk angka [gradeNumber] (`1`..`6`), status terpilih
  /// [selected], warna utama [color], warna gelap [darkColor], indeks jeda
  /// melayang [index], callback ketuk [onTap], lebar balon [balloonWidth],
  /// tinggi tali [stringHeight], dan preferensi [reducedMotion].
  const BalloonButton({
    super.key,
    required this.gradeNumber,
    required this.selected,
    required this.color,
    required this.darkColor,
    required this.index,
    required this.onTap,
    this.balloonWidth = 72.0,
    this.stringHeight = 14.0,
    this.reducedMotion = false,
  });

  final int gradeNumber;
  final bool selected;
  final Color color;
  final Color darkColor;
  final int index;
  final VoidCallback onTap;
  final double balloonWidth;
  final double stringHeight;
  final bool reducedMotion;

  /// Membuat state pengelola animasi melayang, fokus keyboard, dan konfeti.
  @override
  ConsumerState<BalloonButton> createState() => _BalloonButtonState();
}

/// State internal [BalloonButton] dengan `AnimationController` melayang `3 s`.
class _BalloonButtonState extends ConsumerState<BalloonButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _floatController;
  int _burstCount = 0;
  bool _focused = false;

  /// Menginisialisasi controller melayang berdurasi `3 s`.
  @override
  void initState() {
    super.initState();
    _floatController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3000),
    );
  }

  /// Menyelaraskan animasi melayang terhadap preferensi aksesibilitas & test.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncFloat();
  }

  /// Menyelaraskan ulang animasi melayang bila preferensi berubah.
  @override
  void didUpdateWidget(covariant BalloonButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.reducedMotion != widget.reducedMotion) {
      _syncFloat();
    }
  }

  /// Menyalakan atau menghentikan animasi melayang balon secara aman.
  void _syncFloat() {
    final ambientEnabled = ref.read(ambientAnimationsEnabledProvider);
    final disableAnim = shouldReduceMotion(
      context,
      reducedMotion: widget.reducedMotion || !ambientEnabled,
    );
    if (disableAnim) {
      if (_floatController.isAnimating) {
        _floatController.stop();
      }
      _floatController.value = 0.0;
    } else if (!_floatController.isAnimating) {
      _floatController.repeat();
    }
  }

  /// Melepaskan controller melayang saat balon keluar dari pohon widget.
  @override
  void dispose() {
    _floatController.dispose();
    super.dispose();
  }

  /// Menangani ketukan balon dengan `HapticFeedback.lightImpact` dan konfeti.
  void _handleTap() {
    HapticFeedback.lightImpact();
    setState(() => _burstCount += 1);
    widget.onTap();
  }

  /// Membangun balon kelas oval `3 : 3.7` lengkap dengan tali, label, ring
  /// terpilih putih+kuning, dan letupan konfeti `24` partikel.
  @override
  Widget build(BuildContext context) {
    final ambientEnabled = ref.watch(ambientAnimationsEnabledProvider);
    final disableAnim = shouldReduceMotion(
      context,
      reducedMotion: widget.reducedMotion || !ambientEnabled,
    );
    if (disableAnim && _floatController.isAnimating) {
      _floatController.stop();
      _floatController.value = 0.0;
    }

    final double balloonW = widget.balloonWidth;
    final double balloonH = balloonW * (3.7 / 3.0);
    final double rx = balloonW / 2.0;
    final double ryTop = balloonH * 0.45;
    final double ryBottom = balloonH * 0.55;
    final double numberSize = (balloonW * 0.48).clamp(28.0, 40.0);
    final double labelSize = balloonW < 68 ? 14.5 : 16.0;

    final balloonBody = Semantics(
      button: true,
      selected: widget.selected,
      label: 'Kelas ${widget.gradeNumber}',
      child: FocusableActionDetector(
        onShowFocusHighlight: (f) => setState(() => _focused = f),
        mouseCursor: SystemMouseCursors.click,
        shortcuts: const <ShortcutActivator, Intent>{
          SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
          SingleActivator(LogicalKeyboardKey.space): ActivateIntent(),
        },
        actions: <Type, Action<Intent>>{
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              _handleTap();
              return null;
            },
          ),
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (_) {
            HapticFeedback.lightImpact();
            unawaited(
              ref.read(audioServiceProvider).playSfx(SoundEffect.buttonTap),
            );
          },
          onTap: _handleTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minWidth: StageRadii.minTouchTarget,
              minHeight: StageRadii.minTouchTarget,
            ),
            child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              Positioned.fill(
                child: ConfettiOverlay(
                  burstCount: _burstCount,
                  reducedMotion: disableAnim,
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AnimatedScale(
                    scale: widget.selected ? 1.15 : 1.0,
                    duration: disableAnim
                        ? Duration.zero
                        : const Duration(milliseconds: 350),
                    curve: kBouncy,
                    child: Container(
                      width: balloonW,
                      height: balloonH,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.vertical(
                          top: Radius.elliptical(rx, ryTop),
                          bottom: Radius.elliptical(rx, ryBottom),
                        ),
                        border: _focused
                            ? Border.all(
                                color: StageColors.focusPurple,
                                width: 4,
                              )
                            : null,
                        boxShadow: widget.selected
                            ? const <BoxShadow>[
                                BoxShadow(
                                  color: StageColors.cardWhite,
                                  blurRadius: 0,
                                  spreadRadius: 5,
                                ),
                                BoxShadow(
                                  color: StageColors.sunYellow,
                                  blurRadius: 0,
                                  spreadRadius: 9,
                                ),
                                BoxShadow(
                                  color: Color(0x40000000),
                                  offset: Offset(0, 14),
                                  blurRadius: 22,
                                ),
                              ]
                            : const <BoxShadow>[
                                BoxShadow(
                                  color: Color(0x28000000),
                                  offset: Offset(0, 5),
                                  blurRadius: 0,
                                ),
                                BoxShadow(
                                  color: Color(0x33000000),
                                  offset: Offset(0, 12),
                                  blurRadius: 18,
                                ),
                              ],
                      ),
                      child: CustomPaint(
                        painter: _BalloonOvalPainter(
                          color: widget.color,
                          darkColor: widget.darkColor,
                        ),
                        child: Center(
                          child: Text(
                            '${widget.gradeNumber}',
                            style: StageTypography.headline(
                              fontSize: numberSize,
                              color: Colors.white,
                              height: 1.0,
                              shadows: const <Shadow>[
                                Shadow(
                                  color: Color(0x40000000),
                                  offset: Offset(0, 3),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  // Tali balon (.balloon:after).
                  Container(
                    width: 2,
                    height: widget.stringHeight,
                    color: StageColors.balloonString,
                  ),
                  const SizedBox(height: 3),
                  // Label pil putih (.bl).
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: StageColors.cardWhite,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: StageShadows.pill(StageColors.cardShadowTint),
                    ),
                    child: Text(
                      'Kelas ${widget.gradeNumber}',
                      style: StageTypography.headline(
                        fontSize: labelSize,
                        color: StageColors.ink,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          ),
        ),
      ),
    );

    if (disableAnim) return balloonBody;

    return AnimatedBuilder(
      animation: _floatController,
      builder: (context, child) {
        final phase = (_floatController.value + (widget.index * 0.14)) *
            math.pi *
            2;
        final dy = -((math.sin(phase) + 1.0) * 0.5) * 12.0;
        return Transform.translate(offset: Offset(0, dy), child: child);
      },
      child: balloonBody,
    );
  }
}

/// Pelukis bentuk oval balon `3 : 3.7` dengan gradien radial mengilap persis
/// `.balloon` pada `sahabat-cilik-referensi.html`.
class _BalloonOvalPainter extends CustomPainter {
  /// Membuat pelukis balon gradien radial dari [color] ke [darkColor].
  const _BalloonOvalPainter({
    required this.color,
    required this.darkColor,
  });

  final Color color;
  final Color darkColor;

  /// Melukis bentuk oval balon dengan sorotan putih di posisi `(32%, 28%)`.
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndCorners(
      rect,
      topLeft: Radius.elliptical(size.width * 0.5, size.height * 0.45),
      topRight: Radius.elliptical(size.width * 0.5, size.height * 0.45),
      bottomLeft: Radius.elliptical(size.width * 0.5, size.height * 0.55),
      bottomRight: Radius.elliptical(size.width * 0.5, size.height * 0.55),
    );

    final gradient = RadialGradient(
      center: const Alignment(-0.36, -0.44),
      radius: 0.95,
      colors: <Color>[
        Colors.white.withValues(alpha: 0.72),
        color,
        darkColor,
      ],
      stops: const <double>[0.0, 0.36, 1.0],
    );

    canvas.drawRRect(rrect, Paint()..shader = gradient.createShader(rect));
  }

  /// Melukis ulang hanya jika warna berubah.
  @override
  bool shouldRepaint(covariant _BalloonOvalPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.darkColor != darkColor;
}
