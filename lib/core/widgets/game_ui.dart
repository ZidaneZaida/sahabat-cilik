import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers/app_providers.dart';
import '../../app/theme/app_theme.dart';
import '../../game_engine/models/story_node.dart';
import '../assets/app_assets.dart';
import '../audio/app_audio_assets.dart';

/// Mengecek apakah animasi harus dimatikan sesuai preferensi aksesibilitas
/// aplikasi (`reducedMotion`) maupun sistem operasi (`MediaQuery.disableAnimationsOf`).
bool shouldReduceMotion(BuildContext context, {bool reducedMotion = false}) {
  return reducedMotion || MediaQuery.disableAnimationsOf(context);
}

/// Lapisan atmosfer dinamis *full-bleed* yang mengikuti [heartWeather]
/// (`rainy`, `cloudy`, `partly_sunny`, `rainbow`):
/// - Awan bergerak perlahan, rintik hujan lembut saat `rainy`,
///   sinar matahari hangat saat `partly_sunny`, serta busur pelangi & bintang
///   berkelip saat `rainbow`.
/// - Otomatis berhenti pada frame statis ketika `reducedMotion`,
///   `MediaQuery.disableAnimations`, atau `ambientAnimationsEnabledProvider == false`
///   agar `tester.pumpAndSettle()` tidak pernah *timeout*.
class AtmosphericStageLayer extends ConsumerStatefulWidget {
  const AtmosphericStageLayer({
    super.key,
    required this.child,
    this.heartWeather = HeartWeather.partlySunny,
    this.backgroundAssetId,
    @visibleForTesting this.overrideBackgroundAssetPath,
    this.showSchoolSilhouette = true,
    this.reducedMotion = false,
  });

  final Widget child;
  final HeartWeather heartWeather;
  final String? backgroundAssetId;
  @visibleForTesting
  final String? overrideBackgroundAssetPath;
  final bool showSchoolSilhouette;
  final bool reducedMotion;

  @override
  ConsumerState<AtmosphericStageLayer> createState() =>
      _AtmosphericStageLayerState();
}

class _AtmosphericStageLayerState extends ConsumerState<AtmosphericStageLayer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ambientController;

  @override
  void initState() {
    super.initState();
    _ambientController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 12),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncAmbientFromContext();
  }

  @override
  void didUpdateWidget(covariant AtmosphericStageLayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.reducedMotion != widget.reducedMotion) {
      _syncAmbientFromContext();
    }
  }

  @override
  void dispose() {
    _ambientController.dispose();
    super.dispose();
  }

  void _syncAmbientFromContext() {
    final ambientProviderOn = ref.read(ambientAnimationsEnabledProvider);
    final reduced =
        shouldReduceMotion(context, reducedMotion: widget.reducedMotion);
    _syncAmbient(ambientProviderOn && !reduced);
  }

  void _syncAmbient(bool enableAmbient) {
    if (enableAmbient) {
      if (!_ambientController.isAnimating) {
        _ambientController.repeat();
      }
    } else {
      if (_ambientController.isAnimating) {
        _ambientController.stop();
      }
      if (_ambientController.value != 0.25) {
        _ambientController.value = 0.25;
      }
    }
  }

  List<Color> _skyColorsForWeather(HeartWeather weather) {
    return switch (weather) {
      HeartWeather.rainy => const <Color>[
          Color(0xFF9EB9D4),
          Color(0xFFC8DAE9),
          Color(0xFFE7EFF4),
        ],
      HeartWeather.cloudy => const <Color>[
          Color(0xFFB5CFE8),
          Color(0xFFDCE9F5),
          Color(0xFFF3F6F1),
        ],
      HeartWeather.partlySunny => const <Color>[
          Color(0xFFAAD9FF),
          Color(0xFFE4F4FF),
          Color(0xFFFFF7E0),
        ],
      HeartWeather.rainbow => const <Color>[
          Color(0xFF9ED8FF),
          Color(0xFFE3F7FF),
          Color(0xFFFFF8DC),
        ],
    };
  }

  /// Menentukan lapisan warna suasana Cuaca Hati untuk latar penuh
  /// [AtmosphericStageLayer] agar nuansa latar belakang tetap konsisten dan
  /// berbeda tegas dari panel cerita *papercraft* di depannya.
  Color _weatherTintForImage(HeartWeather weather) {
    return switch (weather) {
      HeartWeather.rainy => const Color(0xFF1A3554).withValues(alpha: 0.36),
      HeartWeather.cloudy => const Color(0xFF2B4666).withValues(alpha: 0.22),
      HeartWeather.partlySunny => const Color(0xFFFFE7AD).withValues(alpha: 0.10),
      HeartWeather.rainbow => const Color(0xFFFFF0B8).withValues(alpha: 0.08),
    };
  }

  /// Membangun lapisan atmosfer layar penuh beserta tirai gradasi, partikel
  /// Cuaca Hati, dan konten utama layar di atasnya.
  @override
  Widget build(BuildContext context) {
    ref.listen<bool>(ambientAnimationsEnabledProvider, (_, _) {
      if (mounted) _syncAmbientFromContext();
    });
    final reduced =
        shouldReduceMotion(context, reducedMotion: widget.reducedMotion);

    final colors = _skyColorsForWeather(widget.heartWeather);
    final resolvedBgPath = widget.overrideBackgroundAssetPath ??
        (widget.backgroundAssetId != null
            ? AppAssets.backgroundForAssetId(widget.backgroundAssetId)
            : null);

    Widget buildTintAndScrim() {
      return AnimatedContainer(
        duration: reduced ? Duration.zero : const Duration(milliseconds: 450),
        curve: Curves.easeInOut,
        color: _weatherTintForImage(widget.heartWeather),
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: <Color>[
                const Color(0xFF0E2036).withValues(alpha: 0.34),
                Colors.transparent,
                Colors.transparent,
                const Color(0xFF0E2036).withValues(alpha: 0.28),
              ],
              stops: const <double>[0.0, 0.18, 0.68, 1.0],
            ),
          ),
        ),
      );
    }

    Widget buildVectorBackdropFallback({Key? key}) {
      return AnimatedContainer(
        key: key,
        duration: reduced ? Duration.zero : const Duration(milliseconds: 500),
        curve: Curves.easeInOut,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: colors,
            stops: const <double>[0.0, 0.48, 1.0],
          ),
        ),
        child: CustomPaint(
          painter: _VectorHillsFallbackPainter(
            weather: widget.heartWeather,
            showSchoolSilhouette: widget.showSchoolSilhouette,
          ),
        ),
      );
    }

    return Stack(
      fit: StackFit.expand,
      children: [
        // 1. Latar ilustrasi penuh + color grading/scrim (hanya saat gambar berhasil dimuat),
        //    atau fallback gradien + bukit vektor EC-013 tanpa double-paint partikel cuaca.
        if (resolvedBgPath != null)
          IgnorePointer(
            child: AnimatedSwitcher(
              duration:
                  reduced ? Duration.zero : const Duration(milliseconds: 420),
              child: Image.asset(
                resolvedBgPath,
                key: ValueKey<String>(resolvedBgPath),
                fit: BoxFit.cover,
                width: double.infinity,
                height: double.infinity,
                filterQuality: FilterQuality.medium,
                gaplessPlayback: true,
                excludeFromSemantics: true,
                frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
                  return Stack(
                    fit: StackFit.expand,
                    children: [
                      child,
                      buildTintAndScrim(),
                    ],
                  );
                },
                errorBuilder: (context, error, stackTrace) =>
                    buildVectorBackdropFallback(
                  key: const Key('atmospheric_background_fallback'),
                ),
              ),
            ),
          )
        else
          IgnorePointer(child: buildVectorBackdropFallback()),

        // 2. Satu lapisan tunggal partikel atmosfer Cuaca Hati (awan, hujan, sinar, pelangi).
        IgnorePointer(
          child: AnimatedBuilder(
            animation: _ambientController,
            builder: (context, _) {
              return CustomPaint(
                painter: _AtmosphericPainter(
                  weather: widget.heartWeather,
                  phase: _ambientController.value,
                ),
              );
            },
          ),
        ),

        // 3. Konten layar utama.
        widget.child,
      ],
    );
  }
}

/// Alias kompatibel ke [AtmosphericStageLayer] untuk halaman beranda/peta.
class GameBackdrop extends StatelessWidget {
  const GameBackdrop({
    super.key,
    required this.child,
    this.backgroundAssetId,
    this.showSchoolSilhouette = true,
    this.heartWeather = HeartWeather.partlySunny,
    this.reducedMotion = false,
  });

  final Widget child;
  final String? backgroundAssetId;
  final bool showSchoolSilhouette;
  final HeartWeather heartWeather;
  final bool reducedMotion;

  @override
  Widget build(BuildContext context) {
    return AtmosphericStageLayer(
      backgroundAssetId: backgroundAssetId,
      heartWeather: heartWeather,
      showSchoolSilhouette: showSchoolSilhouette,
      reducedMotion: reducedMotion,
      child: child,
    );
  }
}

class _VectorHillsFallbackPainter extends CustomPainter {
  const _VectorHillsFallbackPainter({
    required this.weather,
    required this.showSchoolSilhouette,
  });

  final HeartWeather weather;
  final bool showSchoolSilhouette;

  @override
  void paint(Canvas canvas, Size size) {
    final hillAlpha = weather == HeartWeather.rainy ? 0.18 : 0.28;
    final backHill = Path()
      ..moveTo(0, size.height * 0.82)
      ..quadraticBezierTo(
        size.width * 0.28,
        size.height * 0.74,
        size.width * 0.58,
        size.height * 0.82,
      )
      ..quadraticBezierTo(
        size.width * 0.82,
        size.height * 0.88,
        size.width,
        size.height * 0.78,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(
      backHill,
      Paint()..color = AppColors.grassLight.withValues(alpha: hillAlpha),
    );

    final frontHill = Path()
      ..moveTo(0, size.height * 0.89)
      ..quadraticBezierTo(
        size.width * 0.36,
        size.height * 0.83,
        size.width * 0.72,
        size.height * 0.90,
      )
      ..quadraticBezierTo(
        size.width * 0.88,
        size.height * 0.93,
        size.width,
        size.height * 0.87,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(
      frontHill,
      Paint()..color = AppColors.grassMid.withValues(alpha: hillAlpha * 0.8),
    );

    if (showSchoolSilhouette && size.height > 420) {
      final baseLeft = size.width - 126;
      final baseTop = size.height - 76;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(baseLeft, baseTop, 88, 52),
          const Radius.circular(6),
        ),
        Paint()..color = AppColors.primary.withValues(alpha: 0.09),
      );
      final roof = Path()
        ..moveTo(baseLeft - 8, baseTop + 2)
        ..lineTo(baseLeft + 44, baseTop - 22)
        ..lineTo(baseLeft + 96, baseTop + 2)
        ..close();
      canvas.drawPath(
        roof,
        Paint()..color = AppColors.helpAccent.withValues(alpha: 0.11),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _VectorHillsFallbackPainter oldDelegate) =>
      oldDelegate.weather != weather ||
      oldDelegate.showSchoolSilhouette != showSchoolSilhouette;
}

class _AtmosphericPainter extends CustomPainter {
  const _AtmosphericPainter({
    required this.weather,
    required this.phase,
  });

  final HeartWeather weather;
  final double phase;

  @override
  void paint(Canvas canvas, Size size) {
    // 1. Busur pelangi lembut saat `rainbow`.
    if (weather == HeartWeather.rainbow) {
      final rainbowCenter = Offset(size.width * 0.5, size.height * 0.42);
      final baseRadius = math.min(size.width, size.height) * 0.44;
      const rainbowColors = <Color>[
        Color(0x55FF6B6B),
        Color(0x55FFA94D),
        Color(0x55FFD43B),
        Color(0x5569DB7C),
        Color(0x554DABF7),
        Color(0x559775FA),
      ];
      for (var i = 0; i < rainbowColors.length; i++) {
        final r = baseRadius - i * 9;
        if (r <= 12) continue;
        canvas.drawArc(
          Rect.fromCircle(center: rainbowCenter, radius: r),
          math.pi,
          math.pi,
          false,
          Paint()
            ..color = rainbowColors[i]
            ..style = PaintingStyle.stroke
            ..strokeWidth = 9,
        );
      }
    }

    // 2. Matahari & sinar hangat saat `partly_sunny` atau `rainbow`.
    if (weather == HeartWeather.partlySunny ||
        weather == HeartWeather.rainbow) {
      final sunCenter = Offset(size.width - 52, 58);
      final pulse = 1.0 + math.sin(phase * math.pi * 2) * 0.06;
      canvas.drawCircle(
        sunCenter,
        42 * pulse,
        Paint()..color = AppColors.goldBright.withValues(alpha: 0.24),
      );
      canvas.drawCircle(
        sunCenter,
        24,
        Paint()..color = AppColors.goldBright.withValues(alpha: 0.72),
      );
      // Berkas sinar halus.
      final rayPaint = Paint()
        ..color = AppColors.goldBright.withValues(alpha: 0.35)
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round;
      for (var i = 0; i < 8; i++) {
        final angle = (i * math.pi / 4) + (phase * math.pi * 0.5);
        final p1 = sunCenter + Offset(math.cos(angle) * 29, math.sin(angle) * 29);
        final p2 = sunCenter + Offset(math.cos(angle) * 39, math.sin(angle) * 39);
        canvas.drawLine(p1, p2, rayPaint);
      }
    }

    // 3. Awan bergerak perlahan mengikuti phase.
    final cloudColor = switch (weather) {
      HeartWeather.rainy => const Color(0xFF7B95AE).withValues(alpha: 0.55),
      HeartWeather.cloudy => const Color(0xFF9EB4CA).withValues(alpha: 0.52),
      HeartWeather.partlySunny => Colors.white.withValues(alpha: 0.80),
      HeartWeather.rainbow => Colors.white.withValues(alpha: 0.85),
    };
    final cloudPaint = Paint()..color = cloudColor;
    final drift1 = (phase * (size.width + 140)) % (size.width + 140) - 70;
    final drift2 =
        ((phase + 0.52) * (size.width + 140)) % (size.width + 140) - 70;
    _drawCloud(canvas, Offset(drift1, 66), 1.0, cloudPaint);
    _drawCloud(canvas, Offset(drift2, 108), 0.78, cloudPaint);

    // 4. Rintik hujan lembut saat `rainy`.
    if (weather == HeartWeather.rainy) {
      final rainPaint = Paint()
        ..color = const Color(0xFF3E6A96).withValues(alpha: 0.34)
        ..strokeWidth = 2.0
        ..strokeCap = StrokeCap.round;
      for (var i = 0; i < 18; i++) {
        final x = ((i * 53.0) % math.max(120.0, size.width));
        final baseY = ((i * 71.0) + phase * size.height * 1.4) %
            math.max(160.0, size.height);
        canvas.drawLine(
          Offset(x, baseY),
          Offset(x - 4, baseY + 14),
          rainPaint,
        );
      }
    }

    // 5. Bintang berkelip lembut saat `rainbow`.
    if (weather == HeartWeather.rainbow) {
      for (var i = 0; i < 8; i++) {
        final twinkle = 0.45 + 0.55 * math.sin((phase * 2 * math.pi) + i * 1.1).abs();
        final sx = size.width * (0.12 + (i * 0.11));
        final sy = 44.0 + ((i % 3) * 34.0);
        final r = 4.0 + (i % 2) * 2.0;
        canvas.drawCircle(
          Offset(sx, sy),
          r * twinkle,
          Paint()..color = AppColors.goldBright.withValues(alpha: 0.8 * twinkle),
        );
      }
    }
  }

  void _drawCloud(Canvas canvas, Offset center, double scale, Paint paint) {
    canvas.drawCircle(center, 18 * scale, paint);
    canvas.drawCircle(
      center + Offset(-16 * scale, 4 * scale),
      13 * scale,
      paint,
    );
    canvas.drawCircle(
      center + Offset(16 * scale, 4 * scale),
      14 * scale,
      paint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: center + Offset(0, 9 * scale),
          width: 44 * scale,
          height: 16 * scale,
        ),
        Radius.circular(10 * scale),
      ),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _AtmosphericPainter oldDelegate) =>
      oldDelegate.weather != weather || oldDelegate.phase != phase;
}

/// Tombol bundar 3D mengambang untuk Floating HUD (tanpa AppBar kotak kaku).
/// Menggunakan `minWidth/minHeight >= 48dp` dan cincin fokus keyboard WCAG 2.2 AA.
class FloatingHudButton extends StatefulWidget {
  const FloatingHudButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.backgroundColor = AppColors.surface,
    this.foregroundColor = AppColors.textPrimary,
    this.borderColor = AppColors.border,
    this.label,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;
  final Color backgroundColor;
  final Color foregroundColor;
  final Color borderColor;
  final String? label;

  @override
  State<FloatingHudButton> createState() => _FloatingHudButtonState();
}

class _FloatingHudButtonState extends State<FloatingHudButton> {
  bool _isFocused = false;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: widget.tooltip,
      excludeFromSemantics: true,
      child: Semantics(
        button: true,
        label: widget.tooltip,
        child: Container(
          constraints: const BoxConstraints(
            minHeight: AppMetrics.minTouchTarget,
            minWidth: AppMetrics.minTouchTarget,
          ),
          decoration: BoxDecoration(
            color: widget.backgroundColor,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: _isFocused ? AppColors.textPrimary : widget.borderColor,
              width: _isFocused ? 2.4 : 1.8,
            ),
            boxShadow: [
              if (_isFocused) ...const [
                BoxShadow(
                  color: AppColors.textPrimary,
                  spreadRadius: 4.5,
                  blurRadius: 0,
                ),
                BoxShadow(
                  color: AppColors.goldBright,
                  spreadRadius: 2.5,
                  blurRadius: 0,
                ),
              ],
              BoxShadow(
                color: widget.borderColor.withValues(alpha: 0.45),
                offset: const Offset(0, 3),
                blurRadius: 0,
              ),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(999),
            child: InkWell(
              borderRadius: BorderRadius.circular(999),
              onTap: widget.onPressed,
              onFocusChange: (focused) {
                if (_isFocused != focused) {
                  setState(() => _isFocused = focused);
                }
              },
              child: ExcludeSemantics(
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: widget.label != null ? 14 : 11,
                    vertical: 10,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(widget.icon, color: widget.foregroundColor, size: 22),
                      if (widget.label != null) ...[
                        const SizedBox(width: 6),
                        Text(
                          widget.label!,
                          style: TextStyle(
                            color: widget.foregroundColor,
                            fontWeight: FontWeight.w800,
                            fontSize: 13.5,
                          ),
                        ),
                      ],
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

/// Kapsul indikator **Cuaca Hati** berikon + teks (tidak pernah mengandalkan warna saja).
class HeartWeatherPill extends StatelessWidget {
  const HeartWeatherPill({
    super.key,
    required this.weather,
    this.reducedMotion = false,
  });

  final HeartWeather weather;
  final bool reducedMotion;

  @override
  Widget build(BuildContext context) {
    final (label, icon, bg, fg, border) = switch (weather) {
      HeartWeather.rainy => (
          'Hati Hujan',
          Icons.grain_rounded,
          const Color(0xFFE6EEF6),
          const Color(0xFF1F4B7A),
          const Color(0xFF4E7AA8),
        ),
      HeartWeather.cloudy => (
          'Hati Mendung',
          Icons.cloud_rounded,
          const Color(0xFFEDF2F7),
          const Color(0xFF2D4766),
          const Color(0xFF7B93AD),
        ),
      HeartWeather.partlySunny => (
          'Mulai Cerah',
          Icons.wb_sunny_rounded,
          AppColors.goldSoft,
          AppColors.goldText,
          AppColors.goldBorder,
        ),
      HeartWeather.rainbow => (
          'Hati Pelangi',
          Icons.looks_rounded,
          AppColors.secondarySoft,
          AppColors.secondary,
          AppColors.secondary,
        ),
    };

    return Semantics(
      label: 'Cuaca Hati saat ini: $label',
      child: AnimatedContainer(
        duration: shouldReduceMotion(context, reducedMotion: reducedMotion)
            ? Duration.zero
            : const Duration(milliseconds: 240),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: border, width: 1.6),
          boxShadow: [
            BoxShadow(
              color: border.withValues(alpha: 0.35),
              offset: const Offset(0, 2.5),
              blurRadius: 0,
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 18, color: fg),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                color: fg,
                fontWeight: FontWeight.w800,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Variasi warna [GameButton] yang seluruhnya mematuhi kontras WCAG AA (>= 4.5:1).
enum GameButtonVariant {
  primary,
  secondary,
  help,
  surface,
  rewind,
}

/// Tombol taktil 3D *glossy* bergaya game anak dengan kilau atas (*specular highlight*),
/// kedalaman 3D (*bottom lip*), animasi tekan kenyal (*press-down scale*),
/// dukungan *reduced motion*, keyboard, dan *touch target* minimal `50–60 dp`.
class GameButton extends StatefulWidget {
  const GameButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.variant = GameButtonVariant.primary,
    this.reducedMotion = false,
    this.minHeight = 56,
    this.fontSize = 17,
    this.expand = true,
    this.playTapSfx = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final GameButtonVariant variant;
  final bool reducedMotion;
  final double minHeight;
  final double fontSize;
  final bool expand;

  /// Putar `SoundEffect.buttonTap` ringan saat ditekan. Set `false` pada tombol
  /// yang sudah memiliki SFX khusus (misalnya tombol *Rewind*) agar tidak tumpang-tindih.
  final bool playTapSfx;

  @override
  State<GameButton> createState() => _GameButtonState();
}

class _GameButtonState extends State<GameButton> {
  bool _isPressed = false;
  bool _isFocused = false;

  void _setPressed(bool value) {
    if (_isPressed == value) return;
    setState(() => _isPressed = value);
  }

  void _setFocused(bool value) {
    if (_isFocused == value) return;
    setState(() => _isFocused = value);
  }

  void _handleTap() {
    final onPressed = widget.onPressed;
    if (onPressed == null) return;
    if (widget.playTapSfx) {
      try {
        final container = ProviderScope.containerOf(context, listen: false);
        unawaited(
          container.read(audioServiceProvider).playSfx(SoundEffect.buttonTap),
        );
      } catch (_) {
        // Aman bila widget diuji secara terisolasi tanpa ProviderScope.
      }
    }
    onPressed();
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;
    final disableAnim =
        shouldReduceMotion(context, reducedMotion: widget.reducedMotion);

    final (bg, lip, fg, border) = switch (widget.variant) {
      GameButtonVariant.primary => (
          AppColors.primary,
          AppColors.primaryDark,
          Colors.white,
          AppColors.primaryDark,
        ),
      GameButtonVariant.secondary => (
          AppColors.secondary,
          AppColors.secondaryDark,
          Colors.white,
          AppColors.secondaryDark,
        ),
      GameButtonVariant.help => (
          AppColors.helpAccent,
          AppColors.helpDark,
          Colors.white,
          AppColors.helpDark,
        ),
      GameButtonVariant.rewind => (
          const Color(0xFF6A389A),
          const Color(0xFF47216D),
          Colors.white,
          const Color(0xFF47216D),
        ),
      GameButtonVariant.surface => (
          AppColors.surface,
          AppColors.border,
          AppColors.primary,
          AppColors.primary,
        ),
    };

    final effectiveBg = enabled ? bg : AppColors.surfaceSoft;
    final effectiveLip = enabled ? lip : AppColors.border;
    final effectiveFg = enabled ? fg : AppColors.textSecondary;
    final effectiveBorder = enabled ? border : AppColors.border;

    final pressedOffset = (_isPressed && enabled && !disableAnim) ? 3.0 : 0.0;
    final lipThickness = (_isPressed && enabled && !disableAnim) ? 2.0 : 5.0;

    final buttonContent = AnimatedScale(
      scale: (_isPressed && enabled && !disableAnim) ? 0.975 : 1.0,
      duration: disableAnim ? Duration.zero : const Duration(milliseconds: 110),
      curve: Curves.easeOutBack,
      child: AnimatedContainer(
        duration:
            disableAnim ? Duration.zero : const Duration(milliseconds: 95),
        curve: Curves.easeOut,
        margin: EdgeInsets.only(top: pressedOffset),
        constraints: BoxConstraints(
          minHeight: math.max(widget.minHeight, AppMetrics.minTouchTarget),
          minWidth: AppMetrics.minTouchTarget,
        ),
        decoration: BoxDecoration(
          color: effectiveBg,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: _isFocused ? AppColors.textPrimary : effectiveBorder,
            width: _isFocused
                ? 2.6
                : (widget.variant == GameButtonVariant.surface ? 1.8 : 1.4),
          ),
          boxShadow: [
            if (_isFocused) ...const [
              BoxShadow(
                color: AppColors.textPrimary,
                spreadRadius: 4.5,
                blurRadius: 0,
              ),
              BoxShadow(
                color: AppColors.goldBright,
                spreadRadius: 2.5,
                blurRadius: 0,
              ),
            ],
            BoxShadow(
              color: effectiveLip,
              offset: Offset(0, lipThickness),
              blurRadius: 0,
            ),
            if (enabled)
              BoxShadow(
                color: effectiveLip.withValues(alpha: 0.18),
                offset: const Offset(0, 8),
                blurRadius: 10,
              ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(18.5),
          child: Stack(
            children: [
              // Kilau atas lembut (*top specular highlight*) khas tombol game.
              if (enabled && widget.variant != GameButtonVariant.surface)
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  height: 18,
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: <Color>[
                            Colors.white.withValues(alpha: 0.24),
                            Colors.white.withValues(alpha: 0.0),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: enabled ? _handleTap : null,
                  onFocusChange: _setFocused,
                  onTapDown: enabled ? (_) => _setPressed(true) : null,
                  onTapUp: enabled ? (_) => _setPressed(false) : null,
                  onTapCancel: enabled ? () => _setPressed(false) : null,
                  child: ExcludeSemantics(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 13,
                      ),
                      child: Row(
                        mainAxisSize:
                            widget.expand ? MainAxisSize.max : MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          if (widget.icon != null) ...[
                            Icon(widget.icon, color: effectiveFg, size: 22),
                            const SizedBox(width: 10),
                          ],
                          Flexible(
                            child: Text(
                              widget.label,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: effectiveFg,
                                fontSize: widget.fontSize,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.15,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.label,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 5),
        child: widget.expand
            ? SizedBox(width: double.infinity, child: buttonContent)
            : buttonContent,
      ),
    );
  }
}

/// Kartu bergaya buku cerita/game dengan sudut membulat besar,
/// *border* lembut, kilau atas tipis, dan bayangan berlapis.
class GameCard extends StatelessWidget {
  const GameCard({
    super.key,
    required this.child,
    this.backgroundColor = AppColors.surface,
    this.borderColor = AppColors.border,
    this.shadowColor,
    this.padding = const EdgeInsets.all(20),
    this.borderWidth = 1.8,
  });

  final Widget child;
  final Color backgroundColor;
  final Color borderColor;
  final Color? shadowColor;
  final EdgeInsetsGeometry padding;
  final double borderWidth;

  @override
  Widget build(BuildContext context) {
    final effectiveShadow = shadowColor ?? borderColor;
    return Container(
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: borderColor, width: borderWidth),
        boxShadow: [
          BoxShadow(
            color: effectiveShadow.withValues(alpha: 0.36),
            offset: const Offset(0, 4),
            blurRadius: 0,
          ),
          BoxShadow(
            color: effectiveShadow.withValues(alpha: 0.10),
            offset: const Offset(0, 10),
            blurRadius: 16,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: Padding(
          padding: padding,
          child: child,
        ),
      ),
    );
  }
}

/// Tombol taktil ramah anak **"Dengarkan" / "Stop"** untuk memutar ulang atau
/// menghentikan klip narasi lokal (*voice-over*) pada node aktif.
///
/// - Mematuhi *touch target* minimal `48×48 dp`, kontras WCAG AA (`>= 4.5:1`),
///   cincin fokus *double-ring* (`AppColors.textPrimary` + `AppColors.goldBright`),
///   `Semantics` eksplisit, serta `reducedMotion`.
/// - Menghormati pengaturan `narrationEnabled` sehingga guru/anak di kelas tetap
///   memegang kendali penuh atas suara.
/// Ruang lingkup `InheritedWidget` ringan untuk meneruskan status sorotan
/// diam (*idle highlight*) serta parameter jadwal audio per kelas
/// ([speakDelayMs], [idleHintMs]) dari Story Player tanpa mengubah kontrak
/// widget presentasi perantara.
class VoiceOverHighlightScope extends InheritedWidget {
  /// Membuat ruang lingkup sorotan tombol Dengarkan dengan status [highlighted]
  /// serta parameter opsional [speakDelayMs] dan [idleHintMs].
  const VoiceOverHighlightScope({
    super.key,
    required this.highlighted,
    this.speakDelayMs,
    this.idleHintMs,
    required super.child,
  });

  final bool highlighted;
  final int? speakDelayMs;
  final int? idleHintMs;

  /// Membaca instance [VoiceOverHighlightScope] terdekat dari [context], atau
  /// `null` jika tidak berada di dalam ruang lingkup ini.
  static VoiceOverHighlightScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<VoiceOverHighlightScope>();

  /// Membaca status sorotan tombol Dengarkan dari [context], atau `false` jika
  /// tidak berada di dalam [VoiceOverHighlightScope].
  static bool of(BuildContext context) => maybeOf(context)?.highlighted ?? false;

  /// Memberi tahu widget turunan hanya ketika status sorotan atau jadwal audio
  /// per kelas berubah.
  @override
  bool updateShouldNotify(covariant VoiceOverHighlightScope oldWidget) =>
      oldWidget.highlighted != highlighted ||
      oldWidget.speakDelayMs != speakDelayMs ||
      oldWidget.idleHintMs != idleHintMs;
}

class VoiceOverListenButton extends ConsumerStatefulWidget {
  /// Membuat tombol dengarkan narasi untuk [nodeId] dengan dukungan fallback
  /// TTS [fallbackText], opsi [forceTtsFallback] agar melewati rekaman lokal
  /// saat teks tampilan berbeda dari teks dasar node, serta opsi [highlighted]
  /// untuk sorotan diam satu kali (Tier 1).
  const VoiceOverListenButton({
    super.key,
    required this.nodeId,
    required this.reducedMotion,
    this.fallbackText,
    this.forceTtsFallback = false,
    this.highlighted = false,
  });

  final String nodeId;
  final bool reducedMotion;
  final String? fallbackText;
  final bool forceTtsFallback;
  final bool highlighted;

  /// Membuat state internal [_VoiceOverListenButtonState] untuk mengelola fokus
  /// kibor dan animasi denyut lembut terikat saat sorotan diam aktif.
  @override
  ConsumerState<VoiceOverListenButton> createState() =>
      _VoiceOverListenButtonState();
}

class _VoiceOverListenButtonState extends ConsumerState<VoiceOverListenButton>
    with SingleTickerProviderStateMixin {
  bool _isFocused = false;
  late final AnimationController _pulseController;
  late final Animation<double> _pulseScale;
  bool _wasHighlighted = false;

  /// Menginisialisasi `AnimationController` terikat untuk denyut sorotan diam.
  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _pulseScale = Tween<double>(begin: 1.0, end: 1.06).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  /// Menjalankan satu siklus denyut lembut (`forward` lalu `reverse`) saat
  /// status sorotan baru saja aktif pada mode animasi penuh.
  Future<void> _triggerGentlePulseOnce() async {
    if (!mounted) return;
    try {
      await _pulseController.forward(from: 0.0);
      if (!mounted) return;
      await _pulseController.reverse();
    } catch (_) {
      // Aman saat widget dilepas di tengah animasi.
    }
  }

  /// Melepaskan `AnimationController` sorotan saat tombol dihapus dari pohon.
  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  /// Membangun tombol dengarkan narasi beserta cincin sorotan diam opsional.
  @override
  Widget build(BuildContext context) {
    final hasRecordedVo = !widget.forceTtsFallback &&
        AppAudioAssets.voiceOverForNode(widget.nodeId) != null;
    final hasFallbackTts =
        widget.fallbackText != null && widget.fallbackText!.trim().isNotEmpty;
    if (!hasRecordedVo && !hasFallbackTts) {
      return const SizedBox.shrink();
    }

    final audio = ref.watch(audioServiceProvider);
    final narrationEnabled = ref.watch(
      appStateProvider.select((s) => s.value?.settings.narrationEnabled ?? true),
    );
    final disableAnim =
        shouldReduceMotion(context, reducedMotion: widget.reducedMotion);
    final effectiveHighlight =
        widget.highlighted || VoiceOverHighlightScope.of(context);
    if (effectiveHighlight && !_wasHighlighted) {
      _wasHighlighted = true;
      if (!disableAnim) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          unawaited(_triggerGentlePulseOnce());
        });
      }
    } else if (!effectiveHighlight && _wasHighlighted) {
      _wasHighlighted = false;
      _pulseController.reset();
    }

    return ValueListenableBuilder<bool>(
      valueListenable: audio.isSpeakingListenable,
      builder: (context, isSpeaking, _) {
        return ValueListenableBuilder<String?>(
          valueListenable: audio.activeVoiceOverNodeIdListenable,
          builder: (context, activeNodeId, _) {
            final isSpeakingThisNode =
                narrationEnabled && isSpeaking && activeNodeId == widget.nodeId;

            final Color bg;
            final Color fg;
            final Color border;
            final IconData icon;
            final String label;
            final String semanticLabel;

            if (!narrationEnabled) {
              bg = AppColors.surfaceSoft;
              fg = AppColors.textSecondary;
              border = AppColors.border;
              icon = Icons.volume_off_rounded;
              label = 'Narasi Mati';
              semanticLabel =
                  'Suara narasi sedang dimatikan. Aktifkan Suara Narasi Cerita di menu Pengaturan untuk mendengarkan.';
            } else if (isSpeakingThisNode) {
              bg = AppColors.secondary;
              fg = Colors.white;
              border = AppColors.secondaryDark;
              icon = Icons.stop_circle_rounded;
              label = 'Stop';
              semanticLabel = 'Hentikan suara narasi yang sedang dibacakan';
            } else {
              bg = AppColors.primarySoft;
              fg = AppColors.primary;
              border = AppColors.primary;
              icon = Icons.volume_up_rounded;
              label = 'Dengarkan';
              semanticLabel = 'Dengarkan suara narasi cerita';
            }

            final buttonWidget = Tooltip(
              message: semanticLabel,
              excludeFromSemantics: true,
              child: Semantics(
                button: true,
                enabled: narrationEnabled,
                label: semanticLabel,
                child: AnimatedContainer(
                  duration: disableAnim
                      ? Duration.zero
                      : const Duration(milliseconds: 180),
                  constraints: const BoxConstraints(
                    minHeight: AppMetrics.minTouchTarget,
                    minWidth: AppMetrics.minTouchTarget,
                  ),
                  decoration: BoxDecoration(
                    color: bg,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: _isFocused ? AppColors.textPrimary : border,
                      width: _isFocused ? 2.4 : 1.8,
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
                      ],
                      BoxShadow(
                        color: border.withValues(alpha: 0.32),
                        offset: const Offset(0, 2.5),
                        blurRadius: 0,
                      ),
                    ],
                  ),
                  child: Material(
                    color: Colors.transparent,
                    borderRadius: BorderRadius.circular(999),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(999),
                      onTap: !narrationEnabled
                          ? null
                          : () {
                              if (isSpeakingThisNode) {
                                unawaited(audio.stopVoiceOver());
                              } else if (hasRecordedVo) {
                                unawaited(audio.playVoiceOver(widget.nodeId));
                              } else if (hasFallbackTts) {
                                unawaited(
                                  audio.speakText(widget.fallbackText!).then((ok) {
                                    if (!ok && context.mounted) {
                                      ScaffoldMessenger.maybeOf(context)
                                        ?..hideCurrentSnackBar()
                                        ..showSnackBar(
                                          const SnackBar(
                                            content: Text(
                                              'Suara belum tersedia di HP ini',
                                            ),
                                          ),
                                        );
                                    }
                                  }),
                                );
                              }
                            },
                      onFocusChange: (focused) {
                        if (_isFocused != focused) {
                          setState(() => _isFocused = focused);
                        }
                      },
                      child: ExcludeSemantics(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(icon, size: 20, color: fg),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: fg,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 13.5,
                                  ),
                                ),
                              ),
                              if (isSpeakingThisNode) ...[
                                const SizedBox(width: 6),
                                const Icon(
                                  Icons.graphic_eq_rounded,
                                  size: 16,
                                  color: Colors.white,
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
            if (!effectiveHighlight) {
              return buttonWidget;
            }
            final ringed = DecoratedBox(
              key: const Key('voice_over_idle_highlight_ring'),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: AppColors.goldBright,
                  width: 3.0,
                ),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.goldBright.withValues(alpha: 0.45),
                    spreadRadius: 2.5,
                    blurRadius: 0,
                  ),
                ],
              ),
              child: Padding(
                padding: const EdgeInsets.all(2),
                child: buttonWidget,
              ),
            );
            return disableAnim
                ? ringed
                : ScaleTransition(scale: _pulseScale, child: ringed);
          },
        );
      },
    );
  }
}

/// Bilah aksi lengket (*sticky CTA*) di tepi bawah panggung cerita untuk layar
/// ringkas agar tombol utama selalu terlihat tanpa menggulir, dengan lapisan
/// kertas hangat `AppColors.background`, garis tepi atas `AppColors.border`,
/// dan bayangan lembut dari `AppColors` tanpa efek kaca buram.
class StickyStoryActionBar extends StatelessWidget {
  /// Membuat bilah aksi bawah yang membungkus tombol utama [child] dalam
  /// batas lebar baca `AppMetrics.maxReadingWidth`.
  const StickyStoryActionBar({
    super.key,
    required this.child,
  });

  final Widget child;

  /// Membangun penampung aksi bawah berlatar kertas hangat dengan bayangan
  /// lembut ke atas dan batas lebar responsif.
  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.bottomCenter,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.background.withValues(alpha: 0.96),
          border: const Border(
            top: BorderSide(color: AppColors.border, width: 1.5),
          ),
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: AppColors.textPrimary.withValues(alpha: 0.12),
              offset: const Offset(0, -4),
              blurRadius: 12,
              spreadRadius: -2,
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
          child: Center(
            heightFactor: 1.0,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: AppMetrics.maxReadingWidth,
              ),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

/// Kartu lipat kertas bergaya *papercraft* ("Buku Saku / Kartu Jagoan") dengan
/// bingkai ganda kertas hangat, sudut lipatan kanan atas, bayangan lembut dari
/// `AppColors`, dan umpan balik tekan taktil (`AnimatedScale` + `InkWell`) yang
/// otomatis diam ketika `reducedMotion` aktif.
class PapercraftPocketCard extends StatefulWidget {
  /// Membuat kartu kertas lipat interaktif berisi [child] dengan warna aksen
  /// [accentColor], latar isi [paperColor], status terpilih [selected],
  /// preferensi [reducedMotion], dan aksi ketuk opsional [onTap].
  const PapercraftPocketCard({
    super.key,
    required this.child,
    this.accentColor = AppColors.primary,
    this.paperColor = AppColors.surface,
    this.padding = const EdgeInsets.all(16),
    this.selected = false,
    this.reducedMotion = false,
    this.onTap,
  });

  final Widget child;
  final Color accentColor;
  final Color paperColor;
  final EdgeInsetsGeometry padding;
  final bool selected;
  final bool reducedMotion;
  final VoidCallback? onTap;

  /// Membuat state internal untuk melacak status tekan dan fokus keyboard
  /// pada [PapercraftPocketCard].
  @override
  State<PapercraftPocketCard> createState() => _PapercraftPocketCardState();
}

/// State internal [PapercraftPocketCard] yang mengelola efek tekan halus
/// (`AnimatedScale`) dan cincin fokus aksesibilitas tanpa melanggar
/// `reducedMotion`.
class _PapercraftPocketCardState extends State<PapercraftPocketCard> {
  bool _isPressed = false;
  bool _isFocused = false;

  /// Memperbarui status tekan kartu untuk memicu animasi skala saat diizinkan.
  void _setPressed(bool value) {
    if (_isPressed == value) return;
    setState(() => _isPressed = value);
  }

  /// Memperbarui status fokus keyboard agar cincin fokus kontras tinggi tampil.
  void _setFocused(bool value) {
    if (_isFocused == value) return;
    setState(() => _isFocused = value);
  }

  /// Membangun kartu kertas lipat berbingkai ganda dengan sudut lipatan
  /// dekoratif fungsional dan target sentuh ramah anak minimal `48 dp`.
  @override
  Widget build(BuildContext context) {
    final disableAnim =
        shouldReduceMotion(context, reducedMotion: widget.reducedMotion);
    final isInteractive = widget.onTap != null;
    final outerBorderColor = _isFocused
        ? AppColors.textPrimary
        : (widget.selected ? widget.accentColor : AppColors.border);

    final innerCard = ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: Stack(
        children: [
          Positioned.fill(
            child: ColoredBox(color: widget.paperColor),
          ),
          // Lipatan sudut kertas kanan atas (ciri fisik kartu buku saku).
          Positioned(
            top: 0,
            right: 0,
            child: IgnorePointer(
              child: CustomPaint(
                size: const Size(26, 26),
                painter: _FoldedCornerPainter(
                  foldColor: widget.selected
                      ? widget.accentColor.withValues(alpha: 0.16)
                      : AppColors.background,
                  creaseColor: widget.selected
                      ? widget.accentColor.withValues(alpha: 0.45)
                      : AppColors.border,
                ),
              ),
            ),
          ),
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: widget.onTap,
              onHighlightChanged: isInteractive ? _setPressed : null,
              onFocusChange: isInteractive ? _setFocused : null,
              borderRadius: BorderRadius.circular(20),
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  minHeight: AppMetrics.minTouchTarget,
                ),
                child: Padding(
                  padding: widget.padding,
                  child: widget.child,
                ),
              ),
            ),
          ),
        ],
      ),
    );

    final framedCard = AnimatedContainer(
      duration: disableAnim ? Duration.zero : const Duration(milliseconds: 160),
      curve: Curves.easeOut,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: outerBorderColor,
          width: widget.selected || _isFocused ? 2.2 : 1.6,
        ),
        boxShadow: <BoxShadow>[
          if (_isFocused)
            const BoxShadow(
              color: AppColors.goldBright,
              spreadRadius: 2.5,
              blurRadius: 0,
            ),
          BoxShadow(
            color: (widget.selected ? widget.accentColor : AppColors.textPrimary)
                .withValues(alpha: widget.selected ? 0.18 : 0.10),
            offset: const Offset(0, 6),
            blurRadius: 14,
            spreadRadius: -3,
          ),
          BoxShadow(
            color: widget.accentColor.withValues(
              alpha: widget.selected ? 0.22 : 0.10,
            ),
            offset: const Offset(0, 3),
            blurRadius: 0,
          ),
        ],
      ),
      child: innerCard,
    );

    return AnimatedScale(
      scale: (_isPressed && isInteractive && !disableAnim) ? 0.985 : 1.0,
      duration: disableAnim ? Duration.zero : const Duration(milliseconds: 110),
      curve: Curves.easeOut,
      child: framedCard,
    );
  }
}

/// Pelukis sudut lipatan kertas di pojok kanan atas [PapercraftPocketCard]
/// untuk menghadirkan kesan buku saku kertas lipat yang hangat dan taktil.
class _FoldedCornerPainter extends CustomPainter {
  /// Membuat pelukis lipatan sudut kertas dengan warna lipatan [foldColor]
  /// dan garis lipatan [creaseColor].
  const _FoldedCornerPainter({
    required this.foldColor,
    required this.creaseColor,
  });

  final Color foldColor;
  final Color creaseColor;

  /// Melukis segitiga lipatan kertas dan garis tekukan tipis di sudut kanan atas.
  @override
  void paint(Canvas canvas, Size size) {
    final foldPath = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(foldPath, Paint()..color = foldColor);

    final crease = Path()
      ..moveTo(0, 0)
      ..lineTo(0, size.height)
      ..lineTo(size.width, size.height);
    canvas.drawPath(
      crease,
      Paint()
        ..color = creaseColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
  }

  /// Menentukan apakah lipatan sudut perlu dilukis ulang saat warna berubah.
  @override
  bool shouldRepaint(covariant _FoldedCornerPainter oldDelegate) =>
      oldDelegate.foldColor != foldColor ||
      oldDelegate.creaseColor != creaseColor;
}

/// Tombol gerbang dewasa (*Adult Gate*) yang mengharuskan pengguna menahan
/// tekanan selama [holdDuration] (bawaan `2` detik) sebelum memicu [onUnlocked].
///
/// Ketika `reducedMotion` aktif, animasi sapuan progres diganti dengan
/// indikator perubahan warna statis yang jelas sambil tetap menegakkan durasi
/// tahan 2 detik secara aman.
class HoldToEnterButton extends StatefulWidget {
  /// Membuat tombol tahan-untuk-membuka dengan teks [label], ikon [icon],
  /// warna aksen [accentColor], durasi tahan [holdDuration], preferensi
  /// [reducedMotion], dan callback [onUnlocked].
  const HoldToEnterButton({
    super.key,
    required this.onUnlocked,
    this.label = 'Tahan untuk Orang Tua / Guru',
    this.icon = Icons.lock_clock_rounded,
    this.accentColor = AppColors.primary,
    this.holdDuration = const Duration(seconds: 2),
    this.reducedMotion = false,
  });

  final VoidCallback onUnlocked;
  final String label;
  final IconData icon;
  final Color accentColor;
  final Duration holdDuration;
  final bool reducedMotion;

  /// Membuat state pengelola timer tahan 2 detik dan indikator progres
  /// [HoldToEnterButton].
  @override
  State<HoldToEnterButton> createState() => _HoldToEnterButtonState();
}

/// State internal [HoldToEnterButton] yang melacak status tekan, timer 2 detik,
/// penghentian otomatis bila pointer bergeser (gulir), dan umpan balik singkat
/// bila tombol dilepas sebelum tuntas.
class _HoldToEnterButtonState extends State<HoldToEnterButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _progressController;
  Timer? _holdTimer;
  Offset? _pointerDownPosition;
  bool _isHolding = false;
  bool _unlockedCurrentPress = false;
  bool _showTooShortHint = false;

  /// Menginisialisasi `AnimationController` progres tahan sesuai
  /// `widget.holdDuration`.
  @override
  void initState() {
    super.initState();
    _progressController = AnimationController(
      vsync: this,
      duration: widget.holdDuration,
    );
  }

  /// Memperbarui durasi controller apabila properti `holdDuration` berubah.
  @override
  void didUpdateWidget(covariant HoldToEnterButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.holdDuration != widget.holdDuration) {
      _progressController.duration = widget.holdDuration;
    }
  }

  /// Membatalkan timer aktif dan melepas `AnimationController` saat widget
  /// dihapus dari pohon widget agar tidak meninggalkan timer menggantung.
  @override
  void dispose() {
    _holdTimer?.cancel();
    _progressController.dispose();
    super.dispose();
  }

  /// Memulai hitungan tahan 2 detik ketika pointer ditekan pada tombol.
  void _startHold(PointerDownEvent event) {
    if (_isHolding) return;
    final disableAnim =
        shouldReduceMotion(context, reducedMotion: widget.reducedMotion);
    _holdTimer?.cancel();
    _pointerDownPosition = event.position;
    setState(() {
      _isHolding = true;
      _unlockedCurrentPress = false;
      _showTooShortHint = false;
    });
    if (!disableAnim) {
      _progressController
        ..reset()
        ..forward();
    }
    _holdTimer = Timer(widget.holdDuration, _completeHold);
  }

  /// Membatalkan hitungan tahan bila jari/pointer bergeser terlalu jauh untuk
  /// menggulir layar agar gerbang dewasa tidak terbuka tidak sengaja.
  void _handlePointerMove(PointerMoveEvent event) {
    if (!_isHolding || _pointerDownPosition == null) return;
    if ((event.position - _pointerDownPosition!).distance > 20.0) {
      _cancelHold(showHint: false);
    }
  }

  /// Menyelesaikan gerbang tahan 2 detik dan memanggil `widget.onUnlocked`.
  void _completeHold() {
    if (!mounted || !_isHolding) return;
    _holdTimer = null;
    setState(() {
      _isHolding = false;
      _unlockedCurrentPress = true;
      _showTooShortHint = false;
    });
    _progressController.reset();
    widget.onUnlocked();
  }

  /// Membatalkan proses tahan bila dilepas sebelum 2 detik dan menampilkan
  /// petunjuk singkat ketika [showHint] bernilai `true`.
  void _cancelHold({required bool showHint}) {
    if (!_isHolding) return;
    _holdTimer?.cancel();
    _holdTimer = null;
    _pointerDownPosition = null;
    _progressController.reset();
    if (!mounted) return;
    setState(() {
      _isHolding = false;
      if (showHint && !_unlockedCurrentPress) {
        _showTooShortHint = true;
      }
    });
  }

  /// Membangun tombol tahan-2-detik bertarget sentuh minimal `48 dp` dengan
  /// sapuan progres animasi atau indikator warna statis saat `reducedMotion`.
  @override
  Widget build(BuildContext context) {
    final disableAnim =
        shouldReduceMotion(context, reducedMotion: widget.reducedMotion);
    final borderColor = _isHolding ? widget.accentColor : AppColors.border;
    final staticBg = _isHolding && disableAnim
        ? widget.accentColor.withValues(alpha: 0.16)
        : AppColors.surface;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          button: true,
          label: '${widget.label}, tahan 2 detik untuk membuka',
          child: Listener(
            behavior: HitTestBehavior.opaque,
            onPointerDown: _startHold,
            onPointerMove: _handlePointerMove,
            onPointerUp: (_) => _cancelHold(showHint: true),
            onPointerCancel: (_) => _cancelHold(showHint: false),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppMetrics.radiusMd),
              child: Container(
                constraints: const BoxConstraints(
                  minHeight: 52,
                  minWidth: AppMetrics.minTouchTarget,
                ),
                decoration: BoxDecoration(
                  color: staticBg,
                  borderRadius: BorderRadius.circular(AppMetrics.radiusMd),
                  border: Border.all(
                    color: borderColor,
                    width: _isHolding ? 2.2 : 1.5,
                  ),
                ),
                child: Stack(
                  alignment: Alignment.centerLeft,
                  children: [
                    if (!disableAnim)
                      Positioned.fill(
                        child: AnimatedBuilder(
                          animation: _progressController,
                          builder: (context, _) {
                            return FractionallySizedBox(
                              alignment: Alignment.centerLeft,
                              widthFactor: _progressController.value,
                              child: ColoredBox(
                                color: widget.accentColor.withValues(
                                  alpha: 0.18,
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      child: Row(
                        children: [
                          Icon(
                            _isHolding ? Icons.hourglass_top_rounded : widget.icon,
                            color: widget.accentColor,
                            size: 20,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              _isHolding
                                  ? 'Menahan 2 detik...'
                                  : widget.label,
                              style: TextStyle(
                                color: widget.accentColor,
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: _isHolding
                                  ? widget.accentColor
                                  : widget.accentColor.withValues(alpha: 0.10),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              '2 dtk',
                              style: TextStyle(
                                color: _isHolding
                                    ? Colors.white
                                    : widget.accentColor,
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                              ),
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
        if (_showTooShortHint) ...[
          const SizedBox(height: 6),
          const Text(
            'Tahan tombol selama 2 detik untuk membuka panduan dewasa.',
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ],
    );
  }
}

/// Overlay intervensi regulasi emosi **"Napas Balon 3 Detik"** yang tampil di
/// atas panggung cerita (bukan rute baru) ketika Cuaca Hati sedang negatif.
///
/// Menampilkan balon kertas lipat (*papercraft*) yang mengembang perlahan
/// selama `3` detik (`"Tarik Napas..."`) lalu mengempis `3` detik
/// (`"Hembuskan..."`). Ketika `reducedMotion = true` atau animasi ambien
/// dinonaktifkan, pergerakan skala dimatikan (tetap `1.0`) dan diganti
/// pergantian warna/teks statis yang tenang dengan tombol `"Selesai"`
/// bertarget sentuh `>= 48 dp`.
class BalloonBreathOverlay extends ConsumerStatefulWidget {
  /// Membuat overlay Napas Balon 3 Detik dengan preferensi [reducedMotion]
  /// dan callback penutup [onClose].
  const BalloonBreathOverlay({
    super.key,
    required this.onClose,
    this.reducedMotion = false,
  });

  final VoidCallback onClose;
  final bool reducedMotion;

  /// Membuat state pengelola siklus napas `3` detik tarik dan `3` detik
  /// hembus pada [BalloonBreathOverlay].
  @override
  ConsumerState<BalloonBreathOverlay> createState() =>
      _BalloonBreathOverlayState();
}

/// State internal [BalloonBreathOverlay] yang menjalankan siklus animasi
/// mengembang-mengempis `6` detik pada mode normal dan mode fase statis pada
/// `reducedMotion = true`.
class _BalloonBreathOverlayState extends ConsumerState<BalloonBreathOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _breathController;
  bool _staticIsExhale = false;

  /// Menginisialisasi `AnimationController` berdurasi `6` detik (`3` detik
  /// tarik napas + `3` detik hembuskan napas).
  @override
  void initState() {
    super.initState();
    _breathController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 6),
    );
  }

  /// Menyelaraskan status putar animasi dengan `reducedMotion` dan
  /// `ambientAnimationsEnabledProvider` saat dependensi konteks siap.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncBreathAnimation();
  }

  /// Menyelaraskan ulang animasi apabila properti `reducedMotion` berubah.
  @override
  void didUpdateWidget(covariant BalloonBreathOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.reducedMotion != widget.reducedMotion) {
      _syncBreathAnimation();
    }
  }

  /// Menghentikan animasi skala ketika mode statis aktif, atau memulai siklus
  /// berulang lembut pada mode normal.
  void _syncBreathAnimation() {
    final ambientOn = ref.read(ambientAnimationsEnabledProvider);
    final staticMode =
        shouldReduceMotion(context, reducedMotion: widget.reducedMotion) ||
            !ambientOn;
    if (staticMode) {
      if (_breathController.isAnimating) {
        _breathController.stop();
      }
      _breathController.value = 0.0;
    } else if (!_breathController.isAnimating) {
      _breathController.repeat();
    }
  }

  /// Mengganti fase teks dan warna statis antara tarik napas dan hembuskan
  /// pada mode `reducedMotion = true`.
  void _toggleStaticPhase() {
    setState(() => _staticIsExhale = !_staticIsExhale);
  }

  /// Melepas `AnimationController` saat overlay ditutup.
  @override
  void dispose() {
    _breathController.dispose();
    super.dispose();
  }

  /// Membangun overlay Napas Balon 3 Detik bergaya kertas lipat dengan target
  /// sentuh `>= 48 dp` dan bebas *overflow* pada `360×640 @ 1,5×`.
  @override
  Widget build(BuildContext context) {
    final ambientOn = ref.watch(ambientAnimationsEnabledProvider);
    final isStaticMode =
        shouldReduceMotion(context, reducedMotion: widget.reducedMotion) ||
            !ambientOn;

    return Semantics(
      scopesRoute: true,
      explicitChildNodes: true,
      label: 'Latihan Napas Balon 3 Detik untuk menenangkan hati',
      child: Material(
        key: const Key('balloon_breath_overlay'),
        color: AppColors.textPrimary.withValues(alpha: 0.68),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Container(
                  padding: const EdgeInsets.all(5),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(color: AppColors.border, width: 1.8),
                    boxShadow: <BoxShadow>[
                      BoxShadow(
                        color: AppColors.textPrimary.withValues(alpha: 0.24),
                        offset: const Offset(0, 10),
                        blurRadius: 22,
                        spreadRadius: -4,
                      ),
                    ],
                  ),
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: AnimatedBuilder(
                      animation: _breathController,
                      builder: (context, _) {
                        final t = _breathController.value;
                        final isExhale = isStaticMode ? _staticIsExhale : t >= 0.5;
                        final phaseProgress = isStaticMode
                            ? 0.5
                            : (isExhale ? (t - 0.5) * 2.0 : t * 2.0)
                                .clamp(0.0, 1.0);
                        final eased = Curves.easeInOutSine.transform(
                          phaseProgress,
                        );
                        final scale = isStaticMode
                            ? 1.0
                            : (isExhale
                                ? 1.16 - (eased * 0.36)
                                : 0.80 + (eased * 0.36));

                        final phaseTitle =
                            isExhale ? 'Hembuskan...' : 'Tarik Napas...';
                        final phaseHint = isExhale
                            ? 'Keluarkan napas pelan-pelan lewat mulut (3 detik).'
                            : 'Hirup udara lembut lewat hidung (3 detik).';
                        final accentColor = isExhale
                            ? AppColors.secondary
                            : AppColors.primary;
                        final softBg = isExhale
                            ? AppColors.secondarySoft
                            : AppColors.primarySoft;

                        return Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Text(
                              'TENANGKAN HATI · 3 DETIK',
                              style: TextStyle(
                                color: AppColors.secondary,
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.8,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Napas Balon 3 Detik',
                              style: Theme.of(context)
                                  .textTheme
                                  .headlineSmall
                                  ?.copyWith(fontWeight: FontWeight.w800),
                            ),
                            const SizedBox(height: 16),

                            // Panggung balon kertas lipat (papercraft cut-out).
                            Container(
                              padding: const EdgeInsets.symmetric(
                                vertical: 18,
                                horizontal: 12,
                              ),
                              decoration: BoxDecoration(
                                color: softBg,
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: accentColor.withValues(alpha: 0.45),
                                  width: 1.6,
                                ),
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  SizedBox(
                                    height: 144,
                                    child: Center(
                                      child: Transform.scale(
                                        key: const Key('balloon_breath_scale'),
                                        scale: scale,
                                        child: CustomPaint(
                                          size: const Size(98, 122),
                                          painter: _PapercraftBalloonPainter(
                                            primaryColor: accentColor,
                                            highlightColor: AppColors.goldBright,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  Text(
                                    phaseTitle,
                                    key: const Key('balloon_breath_phase_text'),
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: accentColor,
                                      fontSize: 22,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    phaseHint,
                                    textAlign: TextAlign.center,
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodyMedium
                                        ?.copyWith(
                                          color: AppColors.textPrimary,
                                        ),
                                  ),
                                  if (isStaticMode) ...[
                                    const SizedBox(height: 12),
                                    OutlinedButton(
                                      key: const Key(
                                        'balloon_breath_phase_toggle',
                                      ),
                                      onPressed: _toggleStaticPhase,
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: accentColor,
                                        side: BorderSide(
                                          color: accentColor,
                                          width: 1.5,
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          const Icon(
                                            Icons.swap_horiz_rounded,
                                            size: 18,
                                          ),
                                          const SizedBox(width: 8),
                                          Flexible(
                                            child: Text(
                                              isExhale
                                                  ? 'Ulang: Tarik Napas (3 dtk)'
                                                  : 'Lanjut: Hembuskan (3 dtk)',
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            const SizedBox(height: 18),
                            GameButton(
                              key: const Key('balloon_breath_done_button'),
                              label: 'Selesai',
                              icon: Icons.check_circle_outline_rounded,
                              variant: GameButtonVariant.secondary,
                              reducedMotion: isStaticMode,
                              onPressed: widget.onClose,
                            ),
                          ],
                        );
                      },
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

/// Pelukis balon kertas lipat (*papercraft cut-out*) bersegi lembut dengan
/// lipatan cahaya kertas, simpul bawah, dan tali melengkung untuk
/// [BalloonBreathOverlay].
class _PapercraftBalloonPainter extends CustomPainter {
  /// Membuat pelukis balon kertas dengan warna utama [primaryColor] dan aksen
  /// lipatan [highlightColor].
  const _PapercraftBalloonPainter({
    required this.primaryColor,
    required this.highlightColor,
  });

  final Color primaryColor;
  final Color highlightColor;

  /// Melukis tali, simpul kertas, badan balon lipat dua sisi, dan garis lipatan
  /// tengah yang tegas tanpa gradien berlebih.
  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width * 0.5;
    final balloonHeight = size.height * 0.72;
    final balloonRect = Rect.fromCenter(
      center: Offset(cx, balloonHeight * 0.5),
      width: size.width * 0.84,
      height: balloonHeight,
    );

    // 1. Tali kertas melengkung lembut di bagian bawah.
    final stringPath = Path()
      ..moveTo(cx, balloonRect.bottom + 6)
      ..quadraticBezierTo(
        cx - 10,
        balloonRect.bottom + 18,
        cx + 4,
        size.height - 4,
      );
    canvas.drawPath(
      stringPath,
      Paint()
        ..color = AppColors.textSecondary
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0
        ..strokeCap = StrokeCap.round,
    );

    // 2. Simpul segitiga bawah balon.
    final knot = Path()
      ..moveTo(cx - 7, balloonRect.bottom + 6)
      ..lineTo(cx + 7, balloonRect.bottom + 6)
      ..lineTo(cx, balloonRect.bottom - 2)
      ..close();
    canvas.drawPath(knot, Paint()..color = primaryColor);

    // 3. Badan balon kertas dasar.
    canvas.drawOval(balloonRect, Paint()..color = primaryColor);

    // 4. Lapisan lipatan kertas sisi kanan yang sedikit lebih terang (efek paper cut-out).
    final rightFoldRect = Rect.fromCenter(
      center: Offset(cx + balloonRect.width * 0.14, balloonHeight * 0.5),
      width: balloonRect.width * 0.48,
      height: balloonHeight * 0.94,
    );
    canvas.drawOval(
      rightFoldRect,
      Paint()..color = Colors.white.withValues(alpha: 0.14),
    );

    // 5. Potongan kilau kertas hangat di sisi kiri atas.
    final highlightRect = Rect.fromCenter(
      center: Offset(cx - balloonRect.width * 0.20, balloonHeight * 0.34),
      width: balloonRect.width * 0.14,
      height: balloonHeight * 0.28,
    );
    canvas.drawOval(
      highlightRect,
      Paint()..color = highlightColor.withValues(alpha: 0.55),
    );

    // 6. Garis tepi kertas tegas & garis tekukan tengah halus.
    canvas.drawOval(
      balloonRect,
      Paint()
        ..color = AppColors.surface
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2,
    );
    canvas.drawLine(
      Offset(cx, balloonRect.top + 3),
      Offset(cx, balloonRect.bottom - 3),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.25)
        ..strokeWidth = 1.4,
    );
  }

  /// Menentukan apakah balon kertas perlu dilukis ulang saat warnanya berubah.
  @override
  bool shouldRepaint(covariant _PapercraftBalloonPainter oldDelegate) =>
      oldDelegate.primaryColor != primaryColor ||
      oldDelegate.highlightColor != highlightColor;
}

/// Peran sudut pandang perasaan di dalam fitur **"Kacamata Empati"**.
enum EmpathyPerspectiveRole {
  victimBima,
  bystanderLala,
  actorRiko,
}

/// Membuka lembar bawah **"Kacamata Empati"** ([EmpathyLensBottomSheet])
/// bergaya halaman jurnal kertas dengan tepi sobek yang aman anak.
Future<void> showEmpathyLensBottomSheet(
  BuildContext context, {
  required bool reducedMotion,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => EmpathyLensBottomSheet(reducedMotion: reducedMotion),
  );
}

/// Lembar bawah **"Kacamata Empati"** (*perspective-taking*) bergaya halaman
/// buku harian/jurnal dengan tepi kertas sobek di bagian atas dan 3 tab peran
/// horizontal: **Korban (Bima)**, **Penonton (Lala)**, serta **Pelaku (Riko)**.
///
/// Seluruh teks berfokus pada perasaan dan tanggung jawab tanpa membenarkan
/// perundungan, bebas `TextField`, serta mematuhi `reducedMotion`.
class EmpathyLensBottomSheet extends StatefulWidget {
  /// Membuat lembar bawah Kacamata Empati dengan preferensi [reducedMotion].
  const EmpathyLensBottomSheet({
    super.key,
    this.reducedMotion = false,
  });

  final bool reducedMotion;

  /// Membuat state pengelola tab peran aktif pada [EmpathyLensBottomSheet].
  @override
  State<EmpathyLensBottomSheet> createState() => _EmpathyLensBottomSheetState();
}

/// Data satu perspektif karakter pada halaman jurnal Kacamata Empati.
@immutable
class _EmpathyRoleContent {
  /// Membuat data perspektif [role] mencakup nama tampilan [name], peran
  /// singkat [roleLabel], teks perasaan [feelingText], warna aksen
  /// [accentColor], latar kertas lembut [tintColor], serta [character] dan
  /// [expression] untuk potret aset lokal.
  const _EmpathyRoleContent({
    required this.role,
    required this.tabKey,
    required this.name,
    required this.roleLabel,
    required this.feelingText,
    required this.accentColor,
    required this.tintColor,
    required this.character,
    required this.expression,
  });

  final EmpathyPerspectiveRole role;
  final String tabKey;
  final String name;
  final String roleLabel;
  final String feelingText;
  final Color accentColor;
  final Color tintColor;
  final StoryCharacterId character;
  final CharacterExpression expression;
}

/// State internal [EmpathyLensBottomSheet] yang mengelola perpindahan antar
/// 3 peran (Bima, Lala, Riko) menggunakan `AnimatedSwitcher`.
class _EmpathyLensBottomSheetState extends State<EmpathyLensBottomSheet> {
  EmpathyPerspectiveRole _selectedRole = EmpathyPerspectiveRole.victimBima;

  /// Daftar 3 perspektif perasaan terkurasi tanpa membenarkan perundungan.
  static const List<_EmpathyRoleContent> _roles = <_EmpathyRoleContent>[
    _EmpathyRoleContent(
      role: EmpathyPerspectiveRole.victimBima,
      tabKey: 'empathy_tab_bima',
      name: 'Bima',
      roleLabel: 'Korban',
      feelingText:
          '"Aku merasa sedih dan malu. Aku hanya ingin bermain bersama."',
      accentColor: AppColors.primary,
      tintColor: AppColors.primarySoft,
      character: StoryCharacterId.bima,
      expression: CharacterExpression.sedih,
    ),
    _EmpathyRoleContent(
      role: EmpathyPerspectiveRole.bystanderLala,
      tabKey: 'empathy_tab_lala',
      name: 'Lala',
      roleLabel: 'Penonton',
      feelingText:
          '"Aku takut ikut diejek. Tapi aku ingin menolong Bima."',
      accentColor: AppColors.secondary,
      tintColor: AppColors.secondarySoft,
      character: StoryCharacterId.lala,
      expression: CharacterExpression.khawatir,
    ),
    _EmpathyRoleContent(
      role: EmpathyPerspectiveRole.actorRiko,
      tabKey: 'empathy_tab_riko',
      name: 'Riko',
      roleLabel: 'Pelaku',
      feelingText:
          '"Aku ingin terlihat keren di depan teman-teman. Tapi caraku menyakiti Bima. Ini salah."',
      accentColor: AppColors.helpAccent,
      tintColor: AppColors.helpSoft,
      character: StoryCharacterId.riko,
      expression: CharacterExpression.terkejut,
    ),
  ];

  /// Mengambil konten perasaan sesuai [_selectedRole] yang sedang dipilih.
  _EmpathyRoleContent get _activeContent =>
      _roles.firstWhere((item) => item.role == _selectedRole);

  /// Membangun halaman jurnal bertopi tepi sobek kertas dengan 3 kartu peran
  /// horizontal, panel isi perasaan ber-`AnimatedSwitcher`, dan tombol tutup
  /// `>= 48 dp`.
  @override
  Widget build(BuildContext context) {
    final disableAnim =
        shouldReduceMotion(context, reducedMotion: widget.reducedMotion);
    final active = _activeContent;

    return DraggableScrollableSheet(
      key: const Key('empathy_lens_bottom_sheet'),
      initialChildSize: 0.78,
      minChildSize: 0.52,
      maxChildSize: 0.94,
      expand: false,
      builder: (sheetContext, scrollController) {
        return Column(
          children: [
            // Tepi sobek kertas buku harian di puncak lembar jurnal.
            SizedBox(
              height: 16,
              width: double.infinity,
              child: CustomPaint(
                painter: const _TornJournalEdgePainter(),
              ),
            ),
            Expanded(
              child: DecoratedBox(
                decoration: const BoxDecoration(
                  color: AppColors.background,
                ),
                child: SafeArea(
                  top: false,
                  child: SingleChildScrollView(
                    controller: scrollController,
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: AppColors.primarySoft,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: AppColors.primary.withValues(alpha: 0.4),
                                ),
                              ),
                              child: const Icon(
                                Icons.visibility_rounded,
                                color: AppColors.primary,
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 10),
                            const Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'HALAMAN JURNAL · KACAMATA EMPATI',
                                    style: TextStyle(
                                      color: AppColors.primary,
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 0.7,
                                    ),
                                  ),
                                  SizedBox(height: 2),
                                  Text(
                                    'Lihat Perasaan Teman',
                                    style: TextStyle(
                                      color: AppColors.textPrimary,
                                      fontSize: 20,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Pilih setiap teman untuk memahami isi hatinya dalam kejadian ini.',
                          style: Theme.of(sheetContext).textTheme.bodyMedium,
                        ),
                        const SizedBox(height: 14),

                        // 3 Tab/Kartu Peran Horizontal (Korban, Penonton, Pelaku).
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            for (var i = 0; i < _roles.length; i++) ...[
                              Expanded(
                                child: _EmpathyRoleTabCard(
                                  content: _roles[i],
                                  selected: _roles[i].role == _selectedRole,
                                  reducedMotion: disableAnim,
                                  onTap: () {
                                    setState(
                                      () => _selectedRole = _roles[i].role,
                                    );
                                  },
                                ),
                              ),
                              if (i < _roles.length - 1)
                                const SizedBox(width: 8),
                            ],
                          ],
                        ),
                        const SizedBox(height: 16),

                        // Kartu Isi Jurnal Perasaan dengan transisi AnimatedSwitcher.
                        AnimatedSwitcher(
                          duration: disableAnim
                              ? Duration.zero
                              : const Duration(milliseconds: 200),
                          child: _JournalFeelingCard(
                            key: ValueKey<EmpathyPerspectiveRole>(active.role),
                            content: active,
                          ),
                        ),
                        const SizedBox(height: 14),

                        // Penegasan edukatif anti-bullying.
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceSoft,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: AppColors.border,
                              width: 1.3,
                            ),
                          ),
                          child: const Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(
                                Icons.favorite_outline_rounded,
                                color: AppColors.secondary,
                                size: 20,
                              ),
                              SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'Setiap perasaan itu nyata, tetapi mengejek atau menyakiti teman tidak pernah dibenarkan.',
                                  style: TextStyle(
                                    color: AppColors.textPrimary,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    height: 1.45,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        GameButton(
                          key: const Key('empathy_lens_close_button'),
                          label: 'Tutup Jurnal',
                          icon: Icons.check_rounded,
                          variant: GameButtonVariant.primary,
                          reducedMotion: disableAnim,
                          onPressed: () => Navigator.of(sheetContext).pop(),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Satu kartu tab peran horizontal pada [EmpathyLensBottomSheet] bertarget
/// sentuh `>= 48 dp` yang aman terhadap `TextScaler 1,5×`.
class _EmpathyRoleTabCard extends StatelessWidget {
  /// Membuat tab peran empati dari [content], status terpilih [selected],
  /// preferensi [reducedMotion], dan aksi ketuk [onTap].
  const _EmpathyRoleTabCard({
    required this.content,
    required this.selected,
    required this.reducedMotion,
    required this.onTap,
  });

  final _EmpathyRoleContent content;
  final bool selected;
  final bool reducedMotion;
  final VoidCallback onTap;

  /// Membangun kartu pilihan peran dengan bingkai kontras tinggi.
  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: '${content.roleLabel} ${content.name}',
      child: Material(
        color: selected ? content.tintColor : AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          key: Key(content.tabKey),
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: AnimatedContainer(
            duration:
                reducedMotion ? Duration.zero : const Duration(milliseconds: 150),
            constraints: const BoxConstraints(
              minHeight: AppMetrics.minTouchTarget,
            ),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: selected ? content.accentColor : AppColors.border,
                width: selected ? 2.0 : 1.3,
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  content.roleLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: selected
                        ? content.accentColor
                        : AppColors.textSecondary,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  content.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Kartu isi jurnal perasaan untuk peran aktif di dalam
/// [EmpathyLensBottomSheet] lengkap dengan potret karakter lokal dan garis
/// catatan tipis ala buku harian.
class _JournalFeelingCard extends StatelessWidget {
  /// Membuat kartu isi jurnal untuk [content].
  const _JournalFeelingCard({
    super.key,
    required this.content,
  });

  final _EmpathyRoleContent content;

  /// Membangun kartu catatan jurnal berbingkai ganda dengan potret karakter
  /// dan teks perasaan kontras tinggi.
  @override
  Widget build(BuildContext context) {
    final portraitPath = AppAssets.characterSprite(
      content.character,
      content.expression,
    );

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: content.accentColor, width: 1.8),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: content.accentColor.withValues(alpha: 0.14),
            offset: const Offset(0, 5),
            blurRadius: 12,
            spreadRadius: -3,
          ),
        ],
      ),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: content.tintColor,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.surface,
                    border: Border.all(color: content.accentColor, width: 2.0),
                  ),
                  child: ClipOval(
                    child: Image.asset(
                      portraitPath,
                      fit: BoxFit.cover,
                      alignment: Alignment.topCenter,
                      excludeFromSemantics: true,
                      errorBuilder: (_, _, _) => Icon(
                        Icons.face_rounded,
                        color: content.accentColor,
                        size: 30,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${content.roleLabel} · ${content.name}',
                        style: TextStyle(
                          color: content.accentColor,
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      const Text(
                        'Catatan Isi Hati',
                        style: TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 16.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: content.accentColor.withValues(alpha: 0.35),
                ),
              ),
              child: Text(
                content.feelingText,
                key: const Key('empathy_active_feeling_text'),
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                      height: 1.5,
                    ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Pelukis tepi kertas sobek di puncak lembar jurnal [EmpathyLensBottomSheet]
/// untuk menghadirkan kesan halaman buku harian *papercraft* yang hangat.
class _TornJournalEdgePainter extends CustomPainter {
  /// Membuat pelukis tepi sobekan kertas jurnal.
  const _TornJournalEdgePainter();

  /// Melukis pola gerigi sobekan kertas organik di tepi atas berwarna krem
  /// `AppColors.background` dengan garis tepi `AppColors.border`.
  @override
  void paint(Canvas canvas, Size size) {
    final fillPath = Path()..moveTo(0, size.height);
    const toothWidth = 18.0;
    final count = math.max(8, (size.width / toothWidth).ceil());
    final step = size.width / count;

    for (var i = 0; i <= count; i++) {
      final x = i * step;
      final y = (i.isEven ? 3.0 : 10.0) + ((i % 3) * 1.2);
      fillPath.lineTo(x, y);
    }
    fillPath
      ..lineTo(size.width, size.height)
      ..close();

    canvas.drawPath(fillPath, Paint()..color = AppColors.background);

    final edgeLine = Path();
    for (var i = 0; i <= count; i++) {
      final x = i * step;
      final y = (i.isEven ? 3.0 : 10.0) + ((i % 3) * 1.2);
      if (i == 0) {
        edgeLine.moveTo(x, y);
      } else {
        edgeLine.lineTo(x, y);
      }
    }
    canvas.drawPath(
      edgeLine,
      Paint()
        ..color = AppColors.border
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );
  }

  /// Tepi sobekan bersifat statis sehingga tidak perlu dilukis ulang.
  @override
  bool shouldRepaint(covariant _TornJournalEdgePainter oldDelegate) => false;
}

/// Kartu pilihan minat/hobi bergaya **"Stiker Kertas Tempel"** dengan bingkai
/// potongan stiker putih, selotip kertas atas, ikon vektor Material (bukan
/// emoji), dan rotasi miring ringan seperti tempelan buku harian anak.
class InterestStickerCard extends StatelessWidget {
  /// Membuat stiker kertas minat/hobi dengan pengenal [id], teks [label],
  /// ikon vektor [icon], warna aksen [accentColor], latar kertas lembut
  /// [paperTint], status terpilih [selected], kemiringan [tiltRadians],
  /// status melayang saat diseret [isLifted], preferensi [reducedMotion],
  /// dan callback ketuk [onTap].
  const InterestStickerCard({
    super.key,
    required this.id,
    required this.label,
    required this.icon,
    required this.accentColor,
    required this.paperTint,
    required this.selected,
    required this.onTap,
    this.tiltRadians = 0.0,
    this.isLifted = false,
    this.reducedMotion = false,
  });

  final String id;
  final String label;
  final IconData icon;
  final Color accentColor;
  final Color paperTint;
  final bool selected;
  final VoidCallback onTap;
  final double tiltRadians;
  final bool isLifted;
  final bool reducedMotion;

  /// Membangun stiker kertas tempel bertarget sentuh `>= 48 dp` dengan
  /// bayangan kertas ganda hangat yang aman pada skala teks `1,5×`.
  @override
  Widget build(BuildContext context) {
    final disableAnim = shouldReduceMotion(
      context,
      reducedMotion: reducedMotion,
    );
    final effectiveAngle = disableAnim ? 0.0 : tiltRadians;

    return Semantics(
      button: true,
      selected: selected,
      label: selected ? '$label, dipilih' : label,
      child: Transform.rotate(
        angle: effectiveAngle,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(18),
            child: AnimatedContainer(
              duration: disableAnim
                  ? Duration.zero
                  : const Duration(milliseconds: 160),
              curve: Curves.easeOutCubic,
              constraints: const BoxConstraints(
                minWidth: 118,
                minHeight: AppMetrics.minTouchTarget,
              ),
              padding: const EdgeInsets.all(3.5),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: (selected || isLifted)
                      ? accentColor
                      : AppColors.border,
                  width: (selected || isLifted) ? 2.4 : 1.5,
                ),
                boxShadow: <BoxShadow>[
                  BoxShadow(
                    color: (selected || isLifted
                            ? accentColor
                            : AppColors.textPrimary)
                        .withValues(
                      alpha: isLifted
                          ? 0.28
                          : (selected ? 0.26 : 0.14),
                    ),
                    offset: Offset(
                      0,
                      isLifted ? 10 : (selected ? 6 : 4),
                    ),
                    blurRadius: isLifted ? 16 : 0,
                  ),
                  BoxShadow(
                    color: AppColors.goldBright.withValues(
                      alpha: isLifted ? 0.22 : (selected ? 0.18 : 0.10),
                    ),
                    offset: Offset(0, isLifted ? 4 : 2),
                    blurRadius: 0,
                  ),
                ],
              ),
              child: Container(
                padding: const EdgeInsets.fromLTRB(10, 6, 10, 10),
                decoration: BoxDecoration(
                  color: selected ? paperTint : AppColors.surfaceSoft,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Potongan selotip kertas tipis di puncak stiker + lencana centang.
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 24,
                          height: 6,
                          decoration: BoxDecoration(
                            color: AppColors.goldBright.withValues(alpha: 0.55),
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                        const SizedBox(width: 14),
                        if (selected)
                          Icon(
                            Icons.check_circle_rounded,
                            size: 18,
                            color: accentColor,
                          )
                        else
                          const SizedBox(width: 18, height: 18),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: AppColors.surface,
                            border: Border.all(
                              color: selected
                                  ? accentColor
                                  : accentColor.withValues(alpha: 0.45),
                              width: 1.5,
                            ),
                          ),
                          child: Icon(
                            icon,
                            size: 19,
                            color: accentColor,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            label,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w800,
                              height: 1.2,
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
        ),
      ),
    );
  }
}

/// Model satu kartu aksi **"Jurus Upstander"** untuk menolong teman yang
/// dirundung secara berani dan aman.
@immutable
class UpstanderActionOption {
  /// Membuat opsi Jurus Upstander mencakup [id], judul [title], contoh
  /// kalimat aksi [dialogueQuote], label kekuatan [powerBadge], ikon vektor
  /// [icon], warna aksen [accentColor], dan latar kertas lembut [tintColor].
  const UpstanderActionOption({
    required this.id,
    required this.title,
    required this.dialogueQuote,
    required this.powerBadge,
    required this.icon,
    required this.accentColor,
    required this.tintColor,
  });

  final String id;
  final String title;
  final String dialogueQuote;
  final String powerBadge;
  final IconData icon;
  final Color accentColor;
  final Color tintColor;

  /// Tiga kartu Jurus Upstander terkurasi untuk anak SD.
  static const List<UpstanderActionOption> defaults = <UpstanderActionOption>[
    UpstanderActionOption(
      id: 'bilang_stop',
      title: 'Bilang Stop',
      dialogueQuote: '"Stop, itu tidak lucu!"',
      powerBadge: 'JURUS 1 · TEGAS & AMAN',
      icon: Icons.pan_tool_rounded,
      accentColor: AppColors.primary,
      tintColor: AppColors.primarySoft,
    ),
    UpstanderActionOption(
      id: 'temani_korban',
      title: 'Temani Korban',
      dialogueQuote: '"Ayo main sama aku."',
      powerBadge: 'JURUS 2 · TEMAN SETIA',
      icon: Icons.people_rounded,
      accentColor: AppColors.secondary,
      tintColor: AppColors.secondarySoft,
    ),
    UpstanderActionOption(
      id: 'lapor_guru',
      title: 'Lapor Guru',
      dialogueQuote: '"Bu, tolong ada yang diejek."',
      powerBadge: 'JURUS 3 · CARI BANTUAN',
      icon: Icons.flag_rounded,
      accentColor: AppColors.helpAccent,
      tintColor: AppColors.helpSoft,
    ),
  ];
}

/// Kartu aksi **"Jurus Upstander"** bergaya **"Kartu Jagoan / Kartu Kekuatan"**
/// dengan bingkai tebal, bayangan kertas bertumpuk, ikon medali vektor, dan
/// kalimat teladan ramah anak yang mematuhi `reducedMotion`.
class UpstanderActionCard extends StatefulWidget {
  /// Membuat kartu Jurus Upstander dari [option], preferensi [reducedMotion],
  /// dan aksi ketuk [onTap].
  const UpstanderActionCard({
    super.key,
    required this.option,
    required this.onTap,
    this.reducedMotion = false,
  });

  final UpstanderActionOption option;
  final VoidCallback onTap;
  final bool reducedMotion;

  /// Membuat state pengelola umpan balik tekan singkat untuk
  /// [UpstanderActionCard].
  @override
  State<UpstanderActionCard> createState() => _UpstanderActionCardState();
}

/// State internal [UpstanderActionCard] untuk animasi skala tekan lembut yang
/// nonaktif sepenuhnya saat `reducedMotion` aktif.
class _UpstanderActionCardState extends State<UpstanderActionCard> {
  bool _pressed = false;

  /// Membangun Kartu Kekuatan bertarget sentuh `>= 48 dp` dengan teks rata
  /// kiri ber kontras tinggi.
  @override
  Widget build(BuildContext context) {
    final disableAnim = shouldReduceMotion(
      context,
      reducedMotion: widget.reducedMotion,
    );
    final opt = widget.option;

    return Semantics(
      button: true,
      label: '${opt.title}. ${opt.dialogueQuote}',
      child: AnimatedScale(
        scale: (!disableAnim && _pressed) ? 0.98 : 1.0,
        duration:
            disableAnim ? Duration.zero : const Duration(milliseconds: 120),
        curve: Curves.easeOutCubic,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            key: Key('upstander_card_${opt.id}'),
            borderRadius: BorderRadius.circular(20),
            onHighlightChanged: (active) {
              if (!disableAnim && mounted) {
                setState(() => _pressed = active);
              }
            },
            onTap: widget.onTap,
            child: Container(
              constraints: const BoxConstraints(
                minHeight: 76,
              ),
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: opt.accentColor, width: 2.4),
                boxShadow: <BoxShadow>[
                  BoxShadow(
                    color: opt.accentColor.withValues(alpha: 0.24),
                    offset: const Offset(0, 5),
                    blurRadius: 0,
                  ),
                ],
              ),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: opt.tintColor,
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: opt.accentColor, width: 2.0),
                      ),
                      child: Icon(
                        opt.icon,
                        color: opt.accentColor,
                        size: 26,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            opt.powerBadge,
                            style: TextStyle(
                              color: opt.accentColor,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.6,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            opt.title,
                            style: const TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            opt.dialogueQuote,
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 14.5,
                              fontWeight: FontWeight.w700,
                              height: 1.3,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Icon(
                      Icons.arrow_forward_ios_rounded,
                      size: 16,
                      color: opt.accentColor,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Membuka lembar bawah **"Jurus Upstander"** berisi 3 [UpstanderActionCard]
/// (*Bilang Stop*, *Temani Korban*, *Lapor Guru*) dan mengembalikan kartu yang
/// dipilih anak atau `null` bila ditutup tanpa memilih.
Future<UpstanderActionOption?> showUpstanderActionBottomSheet(
  BuildContext context, {
  required bool reducedMotion,
}) {
  return showModalBottomSheet<UpstanderActionOption>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) => _UpstanderActionBottomSheet(
      reducedMotion: reducedMotion,
    ),
  );
}

/// Lembar bawah **"Jurus Upstander"** bergaya buku kartu kekuatan papercraft
/// yang aman terhadap `TextScaler 1,5×` dan bebas `TextField`.
class _UpstanderActionBottomSheet extends StatelessWidget {
  /// Membuat lembar bawah Jurus Upstander dengan preferensi [reducedMotion].
  const _UpstanderActionBottomSheet({required this.reducedMotion});

  final bool reducedMotion;

  /// Membangun susunan 3 Kartu Jagoan Upstander dan tombol tutup `>= 48 dp`.
  @override
  Widget build(BuildContext context) {
    final disableAnim = shouldReduceMotion(
      context,
      reducedMotion: reducedMotion,
    );

    return DraggableScrollableSheet(
      key: const Key('upstander_action_bottom_sheet'),
      initialChildSize: 0.78,
      minChildSize: 0.54,
      maxChildSize: 0.94,
      expand: false,
      builder: (sheetContext, scrollController) {
        return Container(
          decoration: BoxDecoration(
            color: AppColors.background,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            border: Border.all(color: AppColors.helpAccent, width: 2.2),
          ),
          child: SafeArea(
            top: false,
            child: SingleChildScrollView(
              controller: scrollController,
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 44,
                      height: 5,
                      decoration: BoxDecoration(
                        color: AppColors.border,
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(9),
                        decoration: BoxDecoration(
                          color: AppColors.helpSoft,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: AppColors.helpAccent,
                            width: 1.6,
                          ),
                        ),
                        child: const Icon(
                          Icons.shield_rounded,
                          color: AppColors.helpAccent,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'JURUS UPSTANDER · KARTU KEKUATAN',
                              style: TextStyle(
                                color: AppColors.helpAccent,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.7,
                              ),
                            ),
                            SizedBox(height: 2),
                            Text(
                              'Apa yang Bisa Kamu Lakukan?',
                              style: TextStyle(
                                color: AppColors.textPrimary,
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Pilih satu kartu aksi berani dan aman untuk menolong temanmu sekarang.',
                    style: Theme.of(sheetContext).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 16),
                  for (var i = 0;
                      i < UpstanderActionOption.defaults.length;
                      i++) ...[
                    UpstanderActionCard(
                      option: UpstanderActionOption.defaults[i],
                      reducedMotion: disableAnim,
                      onTap: () => Navigator.of(sheetContext)
                          .pop(UpstanderActionOption.defaults[i]),
                    ),
                    if (i < UpstanderActionOption.defaults.length - 1)
                      const SizedBox(height: 14),
                  ],
                  const SizedBox(height: 18),
                  OutlinedButton(
                    key: const Key('upstander_close_button'),
                    onPressed: () => Navigator.of(sheetContext).pop(),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.textPrimary,
                      backgroundColor: AppColors.surface,
                      side: const BorderSide(
                        color: AppColors.border,
                        width: 1.5,
                      ),
                      minimumSize: const Size(
                        AppMetrics.minTouchTarget,
                        AppMetrics.minTouchTarget,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: const Text(
                      'Nanti Dulu',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Penggeser kustom bergaya **"Penggaris Kertas / Pita Tarik"** (*Papercraft
/// Control Book*) dengan tanda garis ukur, pita warna tarik, dan pegangan
/// lipatan kertas taktil tanpa memakai `Slider` korporat bawaan Flutter.
///
/// Mendukung geser horizontal maupun ketuk langsung (termasuk ketuk tengah
/// intuitif untuk mode 2 posisi seperti Mati/Nyala), bertarget sentuh minimal
/// `48 dp`, serta menghormati `reducedMotion`.
class PapercraftSlider extends StatelessWidget {
  /// Membuat penggeser pita kertas dari [min] hingga [max] dengan nilai aktif
  /// [value], pembagian langkah opsional [divisions], label langkah opsional
  /// [stepLabels], warna pita [activeColor], label aksesibilitas
  /// [semanticLabel], preferensi [reducedMotion], dan callback [onChanged].
  const PapercraftSlider({
    super.key,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
    this.divisions,
    this.activeColor = AppColors.primary,
    this.semanticLabel,
    this.stepLabels = const <String>[],
    this.reducedMotion = false,
  }) : assert(max > min, 'Nilai max harus lebih besar dari min.');

  final double value;
  final double min;
  final double max;
  final ValueChanged<double> onChanged;
  final int? divisions;
  final Color activeColor;
  final String? semanticLabel;
  final List<String> stepLabels;
  final bool reducedMotion;

  /// Mengonversi nilai aktif menjadi rasio terklamp `0.0..1.0`.
  double get _normalized => ((value - min) / (max - min)).clamp(0.0, 1.0);

  /// Menyelaraskan rasio [ratio] ke langkah terdekat apabila [divisions] diatur.
  double _snapRatio(double ratio) {
    final clamped = ratio.clamp(0.0, 1.0);
    if (divisions == null || divisions! <= 0) {
      return min + clamped * (max - min);
    }
    final step = (clamped * divisions!).round();
    return min + (step / divisions!) * (max - min);
  }

  /// Memproses ketukan pada lebar lintasan [trackWidth] di posisi [localDx];
  /// pada mode biner (`divisions == 1`), ketukan di area tengah langsung
  /// membalik status agar nyaman diketuk anak maupun pengujian aksesibilitas.
  void _handleTap(double localDx, double trackWidth) {
    if (trackWidth <= 0) return;
    final ratio = (localDx / trackWidth).clamp(0.0, 1.0);
    if (divisions == 1 && ratio >= 0.32 && ratio <= 0.68) {
      onChanged(_normalized >= 0.5 ? min : max);
      return;
    }
    onChanged(_snapRatio(ratio));
  }

  /// Memproses geseran horizontal pada lebar lintasan [trackWidth].
  void _handleDrag(double localDx, double trackWidth) {
    if (trackWidth <= 0) return;
    final next = _snapRatio(localDx / trackWidth);
    if ((next - value).abs() > 0.0001) {
      onChanged(next);
    }
  }

  /// Membangun trek penggaris kertas bergaris ukur, pegangan lipatan kertas,
  /// serta label langkah interaktif di bawah trek.
  @override
  Widget build(BuildContext context) {
    final disableAnim = shouldReduceMotion(
      context,
      reducedMotion: reducedMotion,
    );
    final fraction = _normalized;
    const thumbWidth = 30.0;

    return Semantics(
      slider: true,
      label: semanticLabel,
      value: stepLabels.isNotEmpty && divisions != null && divisions! > 0
          ? stepLabels[(fraction * divisions!).round().clamp(
                0,
                stepLabels.length - 1,
              )]
          : '${(fraction * 100).round()}%',
      increasedValue: max.toString(),
      decreasedValue: min.toString(),
      onIncrease: () {
        final step = divisions != null && divisions! > 0
            ? (max - min) / divisions!
            : (max - min) * 0.1;
        onChanged((value + step).clamp(min, max));
      },
      onDecrease: () {
        final step = divisions != null && divisions! > 0
            ? (max - min) / divisions!
            : (max - min) * 0.1;
        onChanged((value - step).clamp(min, max));
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth.isFinite
                  ? constraints.maxWidth
                  : 240.0;
              final usableTravel = math.max(1.0, width - thumbWidth);
              final thumbLeft = fraction * usableTravel;

              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapUp: (details) =>
                    _handleTap(details.localPosition.dx, width),
                onHorizontalDragStart: (details) =>
                    _handleDrag(details.localPosition.dx, width),
                onHorizontalDragUpdate: (details) =>
                    _handleDrag(details.localPosition.dx, width),
                child: SizedBox(
                  height: AppMetrics.minTouchTarget,
                  width: width,
                  child: Stack(
                    alignment: Alignment.centerLeft,
                    children: [
                      // Lintasan penggaris kertas dengan garis-garis ukur.
                      SizedBox(
                        width: width,
                        height: 22,
                        child: CustomPaint(
                          painter: _PapercraftRulerTrackPainter(
                            fraction: fraction,
                            activeColor: activeColor,
                            divisions: divisions ?? 4,
                          ),
                        ),
                      ),
                      // Pegangan berbentuk lipatan kertas penanda buku.
                      AnimatedPositioned(
                        duration: disableAnim
                            ? Duration.zero
                            : const Duration(milliseconds: 150),
                        curve: Curves.easeOutCubic,
                        left: thumbLeft,
                        top: 6,
                        child: _PapercraftSliderThumb(
                          activeColor: activeColor,
                          width: thumbWidth,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          if (stepLabels.isNotEmpty) ...[
            const SizedBox(height: 2),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                for (var i = 0; i < stepLabels.length; i++)
                  Flexible(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(8),
                      onTap: () {
                        final target = stepLabels.length == 1
                            ? min
                            : min +
                                (i / (stepLabels.length - 1)) * (max - min);
                        onChanged(target);
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 4,
                        ),
                        child: Text(
                          stepLabels[i],
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: _isStepSelected(i)
                                ? activeColor
                                : AppColors.textSecondary,
                            fontSize: 12.5,
                            fontWeight: _isStepSelected(i)
                                ? FontWeight.w800
                                : FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  /// Mengecek apakah indeks label langkah [index] sedang aktif.
  bool _isStepSelected(int index) {
    if (stepLabels.length <= 1) return true;
    final targetRatio = index / (stepLabels.length - 1);
    return (_normalized - targetRatio).abs() < 0.15;
  }
}

/// Pelukis lintasan penggaris kertas bergaris ukur untuk [PapercraftSlider].
class _PapercraftRulerTrackPainter extends CustomPainter {
  /// Membuat pelukis trek penggaris dengan rasio terisi [fraction], warna
  /// pita aktif [activeColor], dan jumlah pembagian [divisions].
  const _PapercraftRulerTrackPainter({
    required this.fraction,
    required this.activeColor,
    required this.divisions,
  });

  final double fraction;
  final Color activeColor;
  final int divisions;

  /// Melukis dasar pita kertas krem, isian pita warna aktif, garis ukur
  /// penggaris, serta garis tepi tegas.
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(8));

    // 1. Dasar penggaris kertas.
    canvas.drawRRect(rrect, Paint()..color = AppColors.surfaceSoft);

    // 2. Pita kertas warna aktif yang ditarik.
    final fillWidth = (size.width * fraction).clamp(0.0, size.width);
    if (fillWidth > 2) {
      canvas.save();
      canvas.clipRRect(rrect);
      canvas.drawRect(
        Rect.fromLTWH(0, 0, fillWidth, size.height),
        Paint()..color = activeColor.withValues(alpha: 0.28),
      );
      // Garis lipatan pita tengah.
      canvas.drawLine(
        Offset(0, size.height * 0.52),
        Offset(fillWidth, size.height * 0.52),
        Paint()
          ..color = activeColor.withValues(alpha: 0.55)
          ..strokeWidth = 2.0,
      );
      canvas.restore();
    }

    // 3. Garis-garis ukur penggaris kertas sepanjang tepi atas.
    final tickCount = math.max(8, divisions * 4);
    final tickPaint = Paint()
      ..color = AppColors.textSecondary.withValues(alpha: 0.45)
      ..strokeWidth = 1.2
      ..strokeCap = StrokeCap.round;
    for (var i = 1; i < tickCount; i++) {
      final x = (size.width / tickCount) * i;
      final isMajor = i % 2 == 0;
      final tickLen = isMajor ? 7.0 : 4.2;
      canvas.drawLine(Offset(x, 2), Offset(x, 2 + tickLen), tickPaint);
    }

    // 4. Garis tepi penggaris kertas.
    canvas.drawRRect(
      rrect,
      Paint()
        ..color = AppColors.border
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );
  }

  /// Menentukan apakah lintasan penggaris perlu dilukis ulang saat nilai atau
  /// warna berubah.
  @override
  bool shouldRepaint(covariant _PapercraftRulerTrackPainter oldDelegate) =>
      oldDelegate.fraction != fraction ||
      oldDelegate.activeColor != activeColor ||
      oldDelegate.divisions != divisions;
}

/// Pegangan lipatan kertas penanda buku (*folded paper tab*) pada
/// [PapercraftSlider].
class _PapercraftSliderThumb extends StatelessWidget {
  /// Membuat pegangan lipatan kertas dengan warna aksen [activeColor] dan
  /// lebar [width].
  const _PapercraftSliderThumb({
    required this.activeColor,
    required this.width,
  });

  final Color activeColor;
  final double width;

  /// Membangun potongan pegangan kertas lipat berbingkai putih tegas.
  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: 36,
      padding: const EdgeInsets.all(2.5),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: activeColor, width: 2.0),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: activeColor.withValues(alpha: 0.28),
            offset: const Offset(0, 3),
            blurRadius: 0,
          ),
        ],
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: activeColor,
          borderRadius: BorderRadius.circular(6),
        ),
        child: const Center(
          child: Icon(
            Icons.drag_indicator_rounded,
            size: 16,
            color: Colors.white,
          ),
        ),
      ),
    );
  }
}

/// Sakelar kustom bergaya **"Lipatan Kertas"** (*paper flap*) yang terbuka ke
/// atas dengan warna `AppColors.primary` serta ikon centang saat menyala, dan
/// terlipat datar dengan warna `AppColors.border` saat mati.
class PapercraftSwitch extends StatelessWidget {
  /// Membuat sakelar lipatan kertas dengan status [value], callback
  /// [onChanged], warna aktif [activeColor], label aksesibilitas
  /// [semanticLabel], dan preferensi [reducedMotion].
  const PapercraftSwitch({
    super.key,
    required this.value,
    required this.onChanged,
    this.activeColor = AppColors.primary,
    this.semanticLabel,
    this.reducedMotion = false,
  });

  final bool value;
  final ValueChanged<bool> onChanged;
  final Color activeColor;
  final String? semanticLabel;
  final bool reducedMotion;

  /// Membangun kantong kertas dan daun lipatan (*paper flap*) bertarget sentuh
  /// minimal `48 dp` yang mematuhi `reducedMotion`.
  @override
  Widget build(BuildContext context) {
    final disableAnim = shouldReduceMotion(
      context,
      reducedMotion: reducedMotion,
    );
    final duration =
        disableAnim ? Duration.zero : const Duration(milliseconds: 180);

    return Semantics(
      button: true,
      toggled: value,
      label: semanticLabel,
      child: InkWell(
        onTap: () => onChanged(!value),
        borderRadius: BorderRadius.circular(16),
        child: Container(
          constraints: const BoxConstraints(
            minWidth: 74,
            minHeight: AppMetrics.minTouchTarget,
          ),
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 5),
          child: AnimatedContainer(
            duration: duration,
            curve: Curves.easeOutCubic,
            width: 68,
            height: 38,
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: value ? AppColors.primarySoft : AppColors.surfaceSoft,
              borderRadius: BorderRadius.circular(13),
              border: Border.all(
                color: value ? activeColor : AppColors.border,
                width: 1.8,
              ),
            ),
            child: AnimatedAlign(
              duration: duration,
              curve: Curves.easeOutCubic,
              alignment: value ? Alignment.centerRight : Alignment.centerLeft,
              child: AnimatedContainer(
                duration: duration,
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: value ? activeColor : AppColors.border,
                  borderRadius: BorderRadius.circular(9),
                  border: Border.all(color: AppColors.surface, width: 1.5),
                  boxShadow: value
                      ? <BoxShadow>[
                          BoxShadow(
                            color: activeColor.withValues(alpha: 0.30),
                            offset: const Offset(0, 3),
                            blurRadius: 0,
                          ),
                        ]
                      : const <BoxShadow>[],
                ),
                child: Icon(
                  value ? Icons.check_rounded : Icons.remove_rounded,
                  size: 17,
                  color: value ? Colors.white : AppColors.textSecondary,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Tombol reset bergaya **"Stempel Merah di Atas Kertas"** dengan garis tepi
/// putus-putus tebal (`AppColors.danger`), lencana stempel miring ringan, dan
/// teks tegas **"Mulai Ulang Petualangan"**.
class StempelResetButton extends StatefulWidget {
  /// Membuat tombol stempel reset dengan teks [label], aksi ketuk
  /// [onPressed], dan preferensi [reducedMotion].
  const StempelResetButton({
    super.key,
    required this.onPressed,
    this.label = 'Mulai Ulang Petualangan',
    this.reducedMotion = false,
  });

  final VoidCallback onPressed;
  final String label;
  final bool reducedMotion;

  /// Membuat state pengelola umpan balik tekan singkat untuk
  /// [StempelResetButton].
  @override
  State<StempelResetButton> createState() => _StempelResetButtonState();
}

/// State internal [StempelResetButton] untuk animasi skala tekan lembut yang
/// nonaktif sepenuhnya saat `reducedMotion` aktif.
class _StempelResetButtonState extends State<StempelResetButton> {
  bool _pressed = false;

  /// Membangun tombol stempel tinta merah bergaris putus-putus bertarget
  /// sentuh `>= 54 dp` dan bebas overflow pada `TextScaler 1,5×`.
  @override
  Widget build(BuildContext context) {
    final disableAnim = shouldReduceMotion(
      context,
      reducedMotion: widget.reducedMotion,
    );

    return Semantics(
      button: true,
      label: widget.label,
      child: AnimatedScale(
        scale: (!disableAnim && _pressed) ? 0.98 : 1.0,
        duration:
            disableAnim ? Duration.zero : const Duration(milliseconds: 110),
        curve: Curves.easeOutCubic,
        child: Material(
          color: AppColors.dangerSoft,
          borderRadius: BorderRadius.circular(18),
          child: InkWell(
            onTap: widget.onPressed,
            onHighlightChanged: (active) {
              if (!disableAnim && mounted) {
                setState(() => _pressed = active);
              }
            },
            borderRadius: BorderRadius.circular(18),
            child: CustomPaint(
              painter: const _DashedStampBorderPainter(
                color: AppColors.danger,
                radius: 18,
              ),
              child: Container(
                constraints: const BoxConstraints(minHeight: 58),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Transform.rotate(
                      angle: disableAnim ? 0.0 : -0.08,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: AppColors.danger,
                            width: 1.8,
                          ),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.restart_alt_rounded,
                              size: 16,
                              color: AppColors.danger,
                            ),
                            SizedBox(width: 3),
                            Text(
                              'HAPUS',
                              style: TextStyle(
                                color: AppColors.danger,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 0.7,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Flexible(
                      child: Text(
                        widget.label,
                        textAlign: TextAlign.left,
                        style: const TextStyle(
                          color: AppColors.danger,
                          fontSize: 15.5,
                          fontWeight: FontWeight.w800,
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
    );
  }
}

/// Pelukis bingkai putus-putus tebal ala tinta stempel untuk
/// [StempelResetButton].
class _DashedStampBorderPainter extends CustomPainter {
  /// Membuat pelukis bingkai putus-putus berwarna [color] dengan sudut
  /// membulat [radius].
  const _DashedStampBorderPainter({
    required this.color,
    required this.radius,
  });

  final Color color;
  final double radius;

  /// Melukis garis tepi putus-putus membulat mengikuti kontur kotak tombol.
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(
      rect.deflate(1.4),
      Radius.circular(radius),
    );
    final path = Path()..addRRect(rrect);
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round;

    const dashLength = 9.0;
    const gapLength = 6.0;
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final next = math.min(distance + dashLength, metric.length);
        canvas.drawPath(metric.extractPath(distance, next), paint);
        distance += dashLength + gapLength;
      }
    }
  }

  /// Menentukan apakah garis putus-putus stempel perlu dilukis ulang.
  @override
  bool shouldRepaint(covariant _DashedStampBorderPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.radius != radius;
}

/// Indikator langkah halaman buku cerita (*paper dots*) untuk alur Onboarding
/// 4 langkah yang menyala/terisi seiring majunya anak membalik halaman.
class OnboardingStepIndicator extends StatelessWidget {
  /// Membuat indikator langkah untuk halaman aktif [currentStep] (berbasis 0)
  /// dari [totalSteps] halaman dengan preferensi [reducedMotion].
  const OnboardingStepIndicator({
    super.key,
    required this.currentStep,
    required this.totalSteps,
    this.reducedMotion = false,
  }) : assert(totalSteps > 0, 'totalSteps harus lebih dari 0.');

  final int currentStep;
  final int totalSteps;
  final bool reducedMotion;

  /// Membangun deretan titik kertas aktif, selesai, dan mendatang yang aman
  /// terhadap `TextScaler 1,5×` dan `reducedMotion`.
  @override
  Widget build(BuildContext context) {
    final disableAnim = shouldReduceMotion(
      context,
      reducedMotion: reducedMotion,
    );
    final duration =
        disableAnim ? Duration.zero : const Duration(milliseconds: 200);

    return Semantics(
      label: 'Halaman ${currentStep + 1} dari $totalSteps',
      child: Row(
        children: [
          for (var i = 0; i < totalSteps; i++) ...[
            AnimatedContainer(
              duration: duration,
              curve: Curves.easeOutCubic,
              width: i == currentStep ? 34 : 24,
              height: 24,
              decoration: BoxDecoration(
                color: i == currentStep
                    ? AppColors.primary
                    : (i < currentStep
                        ? AppColors.secondary
                        : AppColors.surface),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: i == currentStep
                      ? AppColors.primary
                      : (i < currentStep
                          ? AppColors.secondary
                          : AppColors.border),
                  width: 1.6,
                ),
              ),
              child: Center(
                child: i < currentStep
                    ? const Icon(
                        Icons.check_rounded,
                        size: 14,
                        color: Colors.white,
                      )
                    : Text(
                        '${i + 1}',
                        style: TextStyle(
                          color: i == currentStep
                              ? Colors.white
                              : AppColors.textSecondary,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
              ),
            ),
            if (i < totalSteps - 1)
              Container(
                width: 12,
                height: 2,
                margin: const EdgeInsets.symmetric(horizontal: 4),
                color: i < currentStep ? AppColors.secondary : AppColors.border,
              ),
          ],
          const Spacer(),
          Flexible(
            child: Text(
              'Halaman ${currentStep + 1}/$totalSteps',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 12.5,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Tombol pilihan kelas SD (`1`–`6`) bergaya **Balon Kertas Lipat**
/// (*Papercraft Class Balloon*) berbentuk oval dengan angka besar di tengah,
/// simpul dan tali lengkung kertas di bawah, bayangan kertas ganda, serta opsi
/// animasi melayang naik-turun lembut (*floating bob*) untuk mini-game tangkap
/// balon yang otomatis berhenti saat `reducedMotion` aktif.
class PapercraftClassBalloon extends StatefulWidget {
  /// Membuat balon kertas pilihan kelas untuk [gradeLabel] (`'1'`..`'6'`),
  /// status terpilih [selected], warna aksen [accentColor], preferensi
  /// [reducedMotion], opsi animasi melayang [animateFloat], fase awal gerak
  /// [floatPhase] (`0.0`–`1.0`), dan callback ketuk [onTap].
  const PapercraftClassBalloon({
    super.key,
    required this.gradeLabel,
    required this.selected,
    required this.accentColor,
    required this.onTap,
    this.reducedMotion = false,
    this.animateFloat = false,
    this.floatPhase = 0.0,
  });

  final String gradeLabel;
  final bool selected;
  final Color accentColor;
  final VoidCallback onTap;
  final bool reducedMotion;
  final bool animateFloat;
  final double floatPhase;

  /// Membuat state pengendali animasi melayang balon kertas.
  @override
  State<PapercraftClassBalloon> createState() => _PapercraftClassBalloonState();
}

/// State internal [PapercraftClassBalloon] yang menjalankan gerak melayang
/// sinus halus hanya ketika `animateFloat` aktif dan `reducedMotion` mati.
class _PapercraftClassBalloonState extends State<PapercraftClassBalloon>
    with SingleTickerProviderStateMixin {
  late final AnimationController _floatController;

  /// Menginisialisasi controller melayang berdurasi 2,8 detik tanpa otomatis
  /// berputar sebelum diperiksa terhadap `reducedMotion`.
  @override
  void initState() {
    super.initState();
    _floatController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2800),
    );
  }

  /// Menyelaraskan status animasi melayang terhadap preferensi aksesibilitas
  /// sistem saat dependensi berubah.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncFloatAnimation();
  }

  /// Menyelaraskan ulang animasi melayang jika properti widget berubah.
  @override
  void didUpdateWidget(covariant PapercraftClassBalloon oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.animateFloat != widget.animateFloat ||
        oldWidget.reducedMotion != widget.reducedMotion) {
      _syncFloatAnimation();
    }
  }

  /// Menyalakan atau menghentikan animasi melayang balon sesuai [shouldReduceMotion].
  void _syncFloatAnimation() {
    final disableAnim = shouldReduceMotion(
      context,
      reducedMotion: widget.reducedMotion,
    );
    if (widget.animateFloat && !disableAnim) {
      if (!_floatController.isAnimating) {
        _floatController.repeat();
      }
    } else {
      if (_floatController.isAnimating) {
        _floatController.stop();
      }
      _floatController.value = 0.0;
    }
  }

  /// Melepaskan controller melayang saat balon keluar dari pohon widget.
  @override
  void dispose() {
    _floatController.dispose();
    super.dispose();
  }

  /// Membangun balon kertas bertarget sentuh `>= 66×82 dp` berbayangan ganda
  /// yang melayang perlahan saat mini-game aktif dan tetap ramah `TextScaler 1,5×`.
  @override
  Widget build(BuildContext context) {
    final disableAnim = shouldReduceMotion(
      context,
      reducedMotion: widget.reducedMotion,
    );
    final duration =
        disableAnim ? Duration.zero : const Duration(milliseconds: 160);

    final balloonBody = Semantics(
      button: true,
      selected: widget.selected,
      label: 'Kelas ${widget.gradeLabel} SD',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: widget.onTap,
          borderRadius: BorderRadius.circular(24),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedContainer(
                  duration: duration,
                  curve: Curves.easeOutCubic,
                  width: 68,
                  height: 78,
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(36),
                    border: Border.all(
                      color: widget.selected
                          ? widget.accentColor
                          : AppColors.border,
                      width: widget.selected ? 2.5 : 1.6,
                    ),
                    boxShadow: <BoxShadow>[
                      BoxShadow(
                        color: (widget.selected
                                ? widget.accentColor
                                : AppColors.textPrimary)
                            .withValues(alpha: widget.selected ? 0.30 : 0.14),
                        offset: Offset(0, widget.selected ? 6 : 4),
                        blurRadius: 0,
                      ),
                      BoxShadow(
                        color: AppColors.goldBright
                            .withValues(alpha: widget.selected ? 0.24 : 0.10),
                        offset: const Offset(0, 2),
                        blurRadius: 0,
                      ),
                    ],
                  ),
                  child: Container(
                    decoration: BoxDecoration(
                      color: widget.selected
                          ? widget.accentColor
                          : widget.accentColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(32),
                    ),
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        // Kilau lipatan kertas halus di sisi kiri atas balon.
                        Positioned(
                          top: 10,
                          left: 11,
                          child: Container(
                            width: 8,
                            height: 16,
                            decoration: BoxDecoration(
                              color: widget.selected
                                  ? Colors.white.withValues(alpha: 0.30)
                                  : Colors.white.withValues(alpha: 0.65),
                              borderRadius: BorderRadius.circular(999),
                            ),
                          ),
                        ),
                        Text(
                          widget.gradeLabel,
                          style: TextStyle(
                            color: widget.selected
                                ? Colors.white
                                : widget.accentColor,
                            fontSize: 24,
                            fontWeight: FontWeight.w900,
                            height: 1.0,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                // Simpul & tali lengkung balon kertas.
                SizedBox(
                  width: 22,
                  height: 16,
                  child: CustomPaint(
                    painter: _ClassBalloonStringPainter(
                      knotColor: widget.selected
                          ? widget.accentColor
                          : AppColors.border,
                    ),
                  ),
                ),
                Text(
                  'Kelas ${widget.gradeLabel}',
                  style: TextStyle(
                    color: widget.selected
                        ? widget.accentColor
                        : AppColors.textSecondary,
                    fontSize: 12.5,
                    fontWeight:
                        widget.selected ? FontWeight.w800 : FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    if (!widget.animateFloat || disableAnim) {
      return balloonBody;
    }

    return AnimatedBuilder(
      animation: _floatController,
      builder: (context, child) {
        final angle = (_floatController.value + widget.floatPhase) * math.pi * 2;
        final dy = math.sin(angle) * (widget.selected ? 2.0 : 4.5);
        return Transform.translate(offset: Offset(0, dy), child: child);
      },
      child: balloonBody,
    );
  }
}

/// Pelukis simpul segitiga kecil dan tali lengkung balon kertas untuk
/// [PapercraftClassBalloon].
class _ClassBalloonStringPainter extends CustomPainter {
  /// Membuat pelukis simpul & tali balon dengan warna simpul [knotColor].
  const _ClassBalloonStringPainter({required this.knotColor});

  final Color knotColor;

  /// Melukis simpul kertas kecil di puncak dan garis tali lengkung lembut.
  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width * 0.5;
    final knot = Path()
      ..moveTo(cx - 4.5, 4.5)
      ..lineTo(cx + 4.5, 4.5)
      ..lineTo(cx, 0)
      ..close();
    canvas.drawPath(knot, Paint()..color = knotColor);

    final stringPath = Path()
      ..moveTo(cx, 4.5)
      ..quadraticBezierTo(cx - 5, 10, cx + 2.5, size.height - 1);
    canvas.drawPath(
      stringPath,
      Paint()
        ..color = AppColors.textSecondary.withValues(alpha: 0.65)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..strokeCap = StrokeCap.round,
    );
  }

  /// Menentukan apakah simpul/tali balon perlu dilukis ulang saat warna berubah.
  @override
  bool shouldRepaint(covariant _ClassBalloonStringPainter oldDelegate) =>
      oldDelegate.knotColor != knotColor;
}

/// Kartu pilihan cita-cita bergaya **"Tiket Bioskop Kertas yang Bisa Disobek"**
/// dengan garis perforasi vertikal, lekukan tiket, bayangan kertas ganda, dan
/// potongan *stub* yang bergeser seperti sobekan tiket saat anak mengetuknya.
class DreamStickerCard extends StatelessWidget {
  /// Membuat kartu tiket cita-cita dengan teks [label], ikon vektor [icon],
  /// warna aksen [accentColor], latar kertas lembut [paperTint], status
  /// terpilih/tersobek [selected], preferensi [reducedMotion], dan aksi [onTap].
  const DreamStickerCard({
    super.key,
    required this.label,
    required this.icon,
    required this.accentColor,
    required this.paperTint,
    required this.selected,
    required this.onTap,
    this.reducedMotion = false,
  });

  final String label;
  final IconData icon;
  final Color accentColor;
  final Color paperTint;
  final bool selected;
  final VoidCallback onTap;
  final bool reducedMotion;

  /// Membangun tiket bioskop kertas bertarget sentuh minimal `48 dp` dengan
  /// efek potongan *stub* tersobek saat dipilih dan bebas overflow pada `1,5×`.
  @override
  Widget build(BuildContext context) {
    final disableAnim = shouldReduceMotion(
      context,
      reducedMotion: reducedMotion,
    );
    final duration =
        disableAnim ? Duration.zero : const Duration(milliseconds: 200);

    return Semantics(
      button: true,
      selected: selected,
      label: selected
          ? 'Tiket cita-cita $label, sudah disobek dan dipilih'
          : 'Tiket cita-cita $label, ketuk untuk merobek',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: AnimatedContainer(
            duration: duration,
            curve: Curves.easeOutCubic,
            constraints: const BoxConstraints(
              minWidth: 142,
              minHeight: AppMetrics.minTouchTarget,
            ),
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: selected ? accentColor : AppColors.border,
                width: selected ? 2.4 : 1.5,
              ),
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: (selected ? accentColor : AppColors.textPrimary)
                      .withValues(alpha: selected ? 0.28 : 0.14),
                  offset: Offset(0, selected ? 6 : 4),
                  blurRadius: 0,
                ),
                BoxShadow(
                  color: AppColors.goldBright
                      .withValues(alpha: selected ? 0.22 : 0.10),
                  offset: const Offset(0, 2),
                  blurRadius: 0,
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: IntrinsicHeight(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Potongan stub tiket bioskop di sisi kiri yang bergeser saat disobek.
                    AnimatedContainer(
                      duration: duration,
                      curve: Curves.easeOutBack,
                      transform: Matrix4.translationValues(
                        selected ? -2.0 : 0.0,
                        selected ? 1.5 : 0.0,
                        0.0,
                      )..rotateZ(selected && !disableAnim ? -0.06 : 0.0),
                      width: 24,
                      color: selected
                          ? accentColor
                          : accentColor.withValues(alpha: 0.20),
                      child: Center(
                        child: Icon(
                          selected
                              ? Icons.check_rounded
                              : Icons.content_cut_rounded,
                          size: 14,
                          color: selected ? Colors.white : accentColor,
                        ),
                      ),
                    ),
                    // Garis sobekan perforasi tiket bioskop.
                    SizedBox(
                      width: 6,
                      child: CustomPaint(
                        painter: _TicketPerforationPainter(
                          color: selected ? accentColor : AppColors.border,
                          notchColor: AppColors.surface,
                        ),
                      ),
                    ),
                    Flexible(
                      child: Container(
                        color: selected ? paperTint : AppColors.surfaceSoft,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 10,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 32,
                              height: 32,
                              decoration: BoxDecoration(
                                color: AppColors.surface,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: selected
                                      ? accentColor
                                      : accentColor.withValues(alpha: 0.45),
                                  width: 1.5,
                                ),
                              ),
                              child: Icon(icon, size: 18, color: accentColor),
                            ),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    label,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: AppColors.textPrimary,
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  if (selected)
                                    Text(
                                      'Tiket disobek!',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: accentColor,
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ],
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
    );
  }
}

/// Pelukis garis perforasi putus-putus dan lekukan setengah lingkaran khas
/// tiket bioskop kertas pada [DreamStickerCard].
class _TicketPerforationPainter extends CustomPainter {
  /// Membuat pelukis perforasi tiket dengan warna garis [color] dan warna
  /// lubang lekukan [notchColor].
  const _TicketPerforationPainter({
    required this.color,
    required this.notchColor,
  });

  final Color color;
  final Color notchColor;

  /// Melukis garis titik sobekan vertikal beserta setengah lingkaran di tepi
  /// atas dan bawah tiket.
  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width * 0.5;
    final dashPaint = Paint()
      ..color = color
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;

    var y = 6.0;
    while (y < size.height - 6.0) {
      canvas.drawLine(Offset(cx, y), Offset(cx, math.min(y + 4, size.height - 6)), dashPaint);
      y += 8.0;
    }

    final notchPaint = Paint()..color = notchColor;
    canvas.drawCircle(Offset(cx, 0), 4, notchPaint);
    canvas.drawCircle(Offset(cx, size.height), 4, notchPaint);
  }

  /// Menentukan apakah garis perforasi perlu dilukis ulang saat warna berubah.
  @override
  bool shouldRepaint(covariant _TicketPerforationPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.notchColor != notchColor;
}

/// Kartu global bergaya **"Layered Papercraft Adventure"** dengan bayangan
/// kertas ganda hangat (lapisan bawah gelap + lapisan atas lembut), tepi
/// potongan kertas tangan (*irregular hand-cut border*) melalui `CustomPainter`,
/// serta hiasan opsional selotip kertas (*washi tape*) di puncak kartu.
class PapercraftCard extends StatelessWidget {
  /// Membuat kartu kertas bertumpuk 3D dengan isi [child], warna permukaan
  /// [surfaceColor], warna aksen tepi & bayangan [accentColor], padding dalam
  /// [padding], radius sudut [borderRadius], opsi selotip kertas atas
  /// [showWashiTape], dan warna selotip [tapeColor].
  const PapercraftCard({
    super.key,
    required this.child,
    this.surfaceColor = AppColors.surface,
    this.accentColor = AppColors.primary,
    this.borderColor,
    this.padding = const EdgeInsets.all(16),
    this.borderRadius = 22,
    this.showWashiTape = false,
    this.tapeColor = AppColors.goldBright,
  });

  final Widget child;
  final Color surfaceColor;
  final Color accentColor;
  final Color? borderColor;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final bool showWashiTape;
  final Color tapeColor;

  /// Membangun kartu bertumpuk 3D dengan dua lapisan bayangan hangat, garis
  /// tepi kertas organik, dan hiasan selotip kertas opsional.
  @override
  Widget build(BuildContext context) {
    final effectiveBorder = borderColor ?? accentColor.withValues(alpha: 0.45);

    return Stack(
      clipBehavior: Clip.none,
      children: [
        // Lapisan alas kertas sekunder di belakang agar terlihat bertumpuk.
        Positioned.fill(
          top: 5,
          left: 3,
          right: -2,
          bottom: -5,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(borderRadius),
              border: Border.all(
                color: accentColor.withValues(alpha: 0.22),
                width: 1.2,
              ),
            ),
          ),
        ),
        // Permukaan kartu utama dengan bayangan ganda hangat & tepi tangan.
        Container(
          decoration: BoxDecoration(
            color: surfaceColor,
            borderRadius: BorderRadius.circular(borderRadius),
            border: Border.all(color: effectiveBorder, width: 1.6),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: AppColors.textPrimary.withValues(alpha: 0.16),
                offset: const Offset(0, 7),
                blurRadius: 0,
              ),
              BoxShadow(
                color: accentColor.withValues(alpha: 0.16),
                offset: const Offset(0, 3),
                blurRadius: 0,
              ),
            ],
          ),
          child: CustomPaint(
            foregroundPainter: _IrregularPapercraftBorderPainter(
              color: effectiveBorder.withValues(alpha: 0.65),
              radius: borderRadius,
            ),
            child: Padding(
              padding: padding,
              child: child,
            ),
          ),
        ),
        if (showWashiTape)
          Positioned(
            top: -8,
            left: 24,
            child: Transform.rotate(
              angle: -0.06,
              child: Container(
                width: 58,
                height: 15,
                decoration: BoxDecoration(
                  color: tapeColor.withValues(alpha: 0.72),
                  borderRadius: BorderRadius.circular(3),
                  border: Border.all(
                    color: AppColors.textPrimary.withValues(alpha: 0.14),
                    width: 1,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Pelukis garis tepi kertas potongan tangan (*hand-cut irregular edge*)
/// bergaya buku cerita untuk [PapercraftCard].
class _IrregularPapercraftBorderPainter extends CustomPainter {
  /// Membuat pelukis tepi kertas organik dengan warna garis [color] dan
  /// perkiraan sudut lengkung [radius].
  const _IrregularPapercraftBorderPainter({
    required this.color,
    required this.radius,
  });

  final Color color;
  final double radius;

  /// Melukis kontur dalam bergelombang sangat halus yang memberi kesan potongan
  /// gunting kertas manual tanpa mengganggu keterbacaan teks.
  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 16 || size.height <= 16) return;
    final inset = 4.5;
    final r = math.max(8.0, radius - inset);
    final rect = RRect.fromRectAndRadius(
      Rect.fromLTWH(
        inset,
        inset,
        size.width - inset * 2,
        size.height - inset * 2,
      ),
      Radius.circular(r),
    );
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    // Lukis aksen jahitan/potongan kertas putus lembut di sisi dalam kartu.
    final path = Path()..addRRect(rect);
    for (final metric in path.computeMetrics()) {
      var dist = 4.0;
      while (dist < metric.length) {
        final segEnd = math.min(dist + 9.0, metric.length);
        canvas.drawPath(metric.extractPath(dist, segEnd), paint);
        dist += 15.0;
      }
    }
  }

  /// Menentukan apakah tepi potongan kertas perlu dilukis ulang.
  @override
  bool shouldRepaint(covariant _IrregularPapercraftBorderPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.radius != radius;
}

/// Tombol taktil 3D bergaya **"Layered Papercraft Adventure"** yang seolah
/// turun saat ditekan (bayangan bawah mengecil) dan naik kembali saat dilepas,
/// bertarget sentuh minimal `52 dp` dan patuh `reducedMotion`.
class PapercraftButton extends StatefulWidget {
  /// Membuat tombol 3D *papercraft* dengan teks [label], aksi [onPressed],
  /// warna latar [backgroundColor], warna teks/ikon [foregroundColor], warna
  /// garis tepi [borderColor], ikon kiri [leadingIcon], ikon kanan
  /// [trailingIcon], lebar penuh opsional [expand], serta [reducedMotion].
  const PapercraftButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.backgroundColor = AppColors.primary,
    this.foregroundColor = Colors.white,
    this.borderColor,
    this.leadingIcon,
    this.trailingIcon,
    this.expand = false,
    this.minHeight = AppMetrics.minTouchTarget,
    this.reducedMotion = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final Color backgroundColor;
  final Color foregroundColor;
  final Color? borderColor;
  final IconData? leadingIcon;
  final IconData? trailingIcon;
  final bool expand;
  final double minHeight;
  final bool reducedMotion;

  /// Membuat state pengelola status tekan 3D pada [PapercraftButton].
  @override
  State<PapercraftButton> createState() => _PapercraftButtonState();
}

/// State internal [PapercraftButton] yang melacak status tekan jari/mouse
/// untuk memindahkan tombol turun dan mengecilkan ketebalan bayangan.
class _PapercraftButtonState extends State<PapercraftButton> {
  bool _isPressed = false;

  /// Mengubah status tekan tombol bila tombol dalam keadaan aktif.
  void _setPressed(bool pressed) {
    if (widget.onPressed == null || _isPressed == pressed) return;
    setState(() => _isPressed = pressed);
  }

  /// Membangun tombol kertas 3D dengan efek turun-naik taktil dan bayangan
  /// ganda hangat yang aman pada skala teks `1,5×`.
  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;
    final disableAnim = shouldReduceMotion(
      context,
      reducedMotion: widget.reducedMotion,
    );
    final duration =
        disableAnim ? Duration.zero : const Duration(milliseconds: 90);
    final pressOffset = (_isPressed && enabled) ? 3.5 : 0.0;
    final bottomDepth = (_isPressed && enabled) ? 1.5 : 5.0;
    final effectiveBg = enabled
        ? widget.backgroundColor
        : AppColors.border.withValues(alpha: 0.65);
    final effectiveFg = enabled
        ? widget.foregroundColor
        : AppColors.textSecondary;
    final effectiveBorder = widget.borderColor ??
        (widget.backgroundColor == AppColors.surface
            ? AppColors.border
            : AppColors.textPrimary.withValues(alpha: 0.22));
    final shadowTone = widget.backgroundColor == AppColors.surface
        ? AppColors.textPrimary.withValues(alpha: 0.18)
        : AppColors.textPrimary.withValues(alpha: 0.28);

    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => _setPressed(true),
        onTapUp: (_) => _setPressed(false),
        onTapCancel: () => _setPressed(false),
        onTap: widget.onPressed,
        child: Padding(
          padding: const EdgeInsets.only(bottom: 5),
          child: AnimatedContainer(
            duration: duration,
            curve: Curves.easeOutCubic,
            transform: Matrix4.translationValues(0, pressOffset, 0),
            width: widget.expand ? double.infinity : null,
            constraints: BoxConstraints(
              minWidth: AppMetrics.minTouchTarget,
              minHeight: math.max(widget.minHeight, AppMetrics.minTouchTarget),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
            decoration: BoxDecoration(
              color: effectiveBg,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: effectiveBorder, width: 1.8),
              boxShadow: enabled
                  ? <BoxShadow>[
                      BoxShadow(
                        color: shadowTone,
                        offset: Offset(0, bottomDepth),
                        blurRadius: 0,
                      ),
                      BoxShadow(
                        color: AppColors.goldBright.withValues(
                          alpha: _isPressed ? 0.08 : 0.16,
                        ),
                        offset: Offset(0, math.max(1.0, bottomDepth - 2.5)),
                        blurRadius: 0,
                      ),
                    ]
                  : const <BoxShadow>[],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: widget.expand ? MainAxisSize.max : MainAxisSize.min,
              children: [
                if (widget.leadingIcon != null) ...[
                  Icon(widget.leadingIcon, size: 19, color: effectiveFg),
                  const SizedBox(width: 7),
                ],
                Flexible(
                  child: Text(
                    widget.label,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: effectiveFg,
                      fontSize: 15.5,
                      fontWeight: FontWeight.w800,
                      height: 1.2,
                    ),
                  ),
                ),
                if (widget.trailingIcon != null) ...[
                  const SizedBox(width: 8),
                  Icon(widget.trailingIcon, size: 20, color: effectiveFg),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Arah ujung ekor kertas potong pada [GuidedSpeechBubble] agar selalu
/// menunjuk ke arah karakter pemandu (kiri pada layar lebar, atas pada layar
/// sempit).
enum GuidedBubbleTailDirection {
  left,
  top,
}

/// Balon percakapan bergaya **Kertas Potong (*Papercraft*)** untuk karakter
/// pemandu (Bima / Lala) pada Dashboard Anak, dilengkapi bayangan ganda
/// hangat, selotip kertas dekoratif, dan ekor penunjuk kertas potong.
class GuidedSpeechBubble extends StatelessWidget {
  /// Membuat balon percakapan pemandu dengan nama [guideName], isi sapaan
  /// personal [message], warna aksen [accentColor], warna latar lembut
  /// [paperTint], serta arah penunjuk [tailDirection].
  const GuidedSpeechBubble({
    super.key,
    required this.guideName,
    required this.message,
    this.accentColor = AppColors.primary,
    this.paperTint = AppColors.surface,
    this.tailDirection = GuidedBubbleTailDirection.left,
  });

  final String guideName;
  final String message;
  final Color accentColor;
  final Color paperTint;
  final GuidedBubbleTailDirection tailDirection;

  /// Membangun balon percakapan *papercraft* berbayangan ganda hangat yang
  /// tetap rapi dan bebas overflow pada skala teks `1,5×`.
  @override
  Widget build(BuildContext context) {
    final bubbleBody = Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
          decoration: BoxDecoration(
            color: paperTint,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: accentColor, width: 2.0),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: AppColors.textPrimary.withValues(alpha: 0.16),
                offset: const Offset(0, 6),
                blurRadius: 0,
              ),
              BoxShadow(
                color: accentColor.withValues(alpha: 0.20),
                offset: const Offset(0, 3),
                blurRadius: 0,
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: accentColor.withValues(alpha: 0.55),
                    width: 1.2,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.record_voice_over_rounded,
                      size: 14,
                      color: accentColor,
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        '$guideName · Pemandu Petualangan',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: accentColor,
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Text(
                message,
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w700,
                      height: 1.45,
                    ),
              ),
            ],
          ),
        ),
        // Potongan selotip kertas dekoratif di sudut kanan atas balon.
        Positioned(
          top: -7,
          right: 22,
          child: Transform.rotate(
            angle: 0.08,
            child: Container(
              width: 44,
              height: 12,
              decoration: BoxDecoration(
                color: AppColors.goldBright.withValues(alpha: 0.78),
                borderRadius: BorderRadius.circular(3),
                border: Border.all(
                  color: AppColors.textPrimary.withValues(alpha: 0.15),
                  width: 1,
                ),
              ),
            ),
          ),
        ),
      ],
    );

    if (tailDirection == GuidedBubbleTailDirection.top) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Center(
            child: SizedBox(
              width: 24,
              height: 12,
              child: CustomPaint(
                painter: _GuidedBubbleTailPainter(
                  fillColor: paperTint,
                  borderColor: accentColor,
                  direction: tailDirection,
                ),
              ),
            ),
          ),
          bubbleBody,
        ],
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 26),
          child: SizedBox(
            width: 13,
            height: 22,
            child: CustomPaint(
              painter: _GuidedBubbleTailPainter(
                fillColor: paperTint,
                borderColor: accentColor,
                direction: tailDirection,
              ),
            ),
          ),
        ),
        Expanded(child: bubbleBody),
      ],
    );
  }
}

/// Pelukis ekor penunjuk segitiga kertas potong untuk [GuidedSpeechBubble].
class _GuidedBubbleTailPainter extends CustomPainter {
  /// Membuat pelukis ekor balon percakapan dengan warna isi [fillColor],
  /// warna garis [borderColor], dan arah [direction].
  const _GuidedBubbleTailPainter({
    required this.fillColor,
    required this.borderColor,
    required this.direction,
  });

  final Color fillColor;
  final Color borderColor;
  final GuidedBubbleTailDirection direction;

  /// Melukis bentuk segitiga kertas potong yang menyatu rapi ke sisi balon.
  @override
  void paint(Canvas canvas, Size size) {
    final fillPath = Path();
    final strokePath = Path();

    if (direction == GuidedBubbleTailDirection.top) {
      fillPath
        ..moveTo(0, size.height)
        ..lineTo(size.width * 0.5, 0)
        ..lineTo(size.width, size.height)
        ..close();
      strokePath
        ..moveTo(0, size.height)
        ..lineTo(size.width * 0.5, 0)
        ..lineTo(size.width, size.height);
    } else {
      fillPath
        ..moveTo(size.width, 0)
        ..lineTo(0, size.height * 0.5)
        ..lineTo(size.width, size.height)
        ..close();
      strokePath
        ..moveTo(size.width, 0)
        ..lineTo(0, size.height * 0.5)
        ..lineTo(size.width, size.height);
    }

    canvas.drawPath(fillPath, Paint()..color = fillColor);
    canvas.drawPath(
      strokePath,
      Paint()
        ..color = borderColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0
        ..strokeJoin = StrokeJoin.round,
    );
  }

  /// Menentukan apakah ekor balon perlu dilukis ulang saat warna atau arah
  /// berubah.
  @override
  bool shouldRepaint(covariant _GuidedBubbleTailPainter oldDelegate) =>
      oldDelegate.fillColor != fillColor ||
      oldDelegate.borderColor != borderColor ||
      oldDelegate.direction != direction;
}

/// Kartu **"Polaroid POV"** bergaya foto Polaroid kertas putih tebal untuk
/// layar konsekuensi cerita (*Point of View*), menampilkan ilustrasi karakter
/// terdampak, narasi `"Dari sudut pandang [Nama]... [teks]"`, dan teks
/// reflektif empatik dengan animasi foto *"dicetak"* perlahan dari bawah.
class PolaroidPovCard extends StatefulWidget {
  /// Membuat kartu foto Polaroid POV dengan nama karakter terdampak
  /// [povCharacterName], teks konsekuensi dari JSON [consequenceText], status
  /// dampak negatif/positif [isNegativeImpact], widget ilustrasi karakter
  /// [illustration], mode ringkas [compact], dan preferensi [reducedMotion].
  const PolaroidPovCard({
    super.key,
    required this.povCharacterName,
    required this.consequenceText,
    required this.isNegativeImpact,
    required this.illustration,
    this.compact = false,
    this.reducedMotion = false,
  });

  /// Teks reflektif standar saat pilihan berdampak negatif pada teman.
  static const String negativeReflectionText =
      'Oh, ternyata perkataan kita bisa membuat teman sedih. '
      'Kita harus lebih berhati-hati ya.';

  /// Teks reflektif standar saat pilihan berdampak positif pada teman.
  static const String positiveReflectionText =
      'Wah, kebaikanmu membuat teman bahagia! Terus lakukan hal baik ya.';

  final String povCharacterName;
  final String consequenceText;
  final bool isNegativeImpact;
  final Widget illustration;
  final bool compact;
  final bool reducedMotion;

  /// Membuat state pengendali animasi cetak foto Polaroid.
  @override
  State<PolaroidPovCard> createState() => _PolaroidPovCardState();
}

/// State internal [PolaroidPovCard] yang menjalankan animasi muncul dari
/// bawah (*print-out*) + *fade-in* satu kali dan langsung statis pada
/// `reducedMotion`.
class _PolaroidPovCardState extends State<PolaroidPovCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _printController;
  late final Animation<double> _fadeAnimation;
  late final Animation<Offset> _slideAnimation;
  bool _hasStarted = false;

  /// Menginisialisasi kurva animasi cetak foto Polaroid berdurasi 500 ms.
  @override
  void initState() {
    super.initState();
    _printController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _printController,
      curve: Curves.easeOutCubic,
    );
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.14),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _printController,
        curve: Curves.easeOutCubic,
      ),
    );
  }

  /// Memulai animasi cetak Polaroid atau langsung menyelesaikan pada frame
  /// akhir ketika `reducedMotion` aktif.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_hasStarted) return;
    _hasStarted = true;
    final disableAnim = shouldReduceMotion(
      context,
      reducedMotion: widget.reducedMotion,
    );
    if (disableAnim) {
      _printController.value = 1.0;
    } else {
      _printController.forward();
    }
  }

  /// Melepaskan controller animasi saat kartu Polaroid dilepas dari pohon.
  @override
  void dispose() {
    _printController.dispose();
    super.dispose();
  }

  /// Membangun bingkai foto Polaroid kertas putih tebal berbayangan ganda,
  /// jendela ilustrasi karakter terdampak, narasi POV, dan kotak reflektif.
  @override
  Widget build(BuildContext context) {
    final disableAnim = shouldReduceMotion(
      context,
      reducedMotion: widget.reducedMotion,
    );
    final accent =
        widget.isNegativeImpact ? AppColors.helpAccent : AppColors.secondary;
    final photoBg =
        widget.isNegativeImpact ? AppColors.primarySoft : AppColors.secondarySoft;
    final reflectionBg =
        widget.isNegativeImpact ? AppColors.helpSoft : AppColors.secondarySoft;
    final reflectionText = widget.isNegativeImpact
        ? PolaroidPovCard.negativeReflectionText
        : PolaroidPovCard.positiveReflectionText;
    final povNarration =
        'Dari sudut pandang ${widget.povCharacterName}... ${widget.consequenceText}';

    final polaroidBody = Semantics(
      container: true,
      label:
          'Foto Sudut Pandang ${widget.povCharacterName}. $povNarration $reflectionText',
      child: Transform.rotate(
        angle: disableAnim ? 0.0 : -0.012,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            // Alas kertas Polaroid tipis di belakang untuk kedalaman 3D.
            Positioned.fill(
              top: 5,
              left: 4,
              right: -3,
              bottom: -5,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: accent.withValues(alpha: 0.25),
                    width: 1.2,
                  ),
                ),
              ),
            ),
            // Bingkai putih tebal khas foto Polaroid.
            Container(
              padding: EdgeInsets.fromLTRB(
                widget.compact ? 12 : 16,
                widget.compact ? 12 : 16,
                widget.compact ? 12 : 16,
                widget.compact ? 16 : 22,
              ),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.border, width: 2.0),
                boxShadow: <BoxShadow>[
                  BoxShadow(
                    color: AppColors.textPrimary.withValues(alpha: 0.18),
                    offset: const Offset(0, 8),
                    blurRadius: 0,
                  ),
                  BoxShadow(
                    color: accent.withValues(alpha: 0.18),
                    offset: const Offset(0, 4),
                    blurRadius: 0,
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Jendela foto Polaroid berisi karakter yang terdampak.
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: widget.compact ? 8 : 12,
                    ),
                    decoration: BoxDecoration(
                      color: photoBg,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: accent.withValues(alpha: 0.55),
                        width: 1.6,
                      ),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Flexible(
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.surface,
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(color: accent, width: 1.3),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.photo_camera_rounded,
                                      size: 14,
                                      color: accent,
                                    ),
                                    const SizedBox(width: 5),
                                    Flexible(
                                      child: Text(
                                        'Sudut Pandang ${widget.povCharacterName}',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: accent,
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Icon(
                              widget.isNegativeImpact
                                  ? Icons.cloud_rounded
                                  : Icons.wb_sunny_rounded,
                              size: 20,
                              color: accent,
                            ),
                          ],
                        ),
                        SizedBox(height: widget.compact ? 4 : 8),
                        Center(child: widget.illustration),
                      ],
                    ),
                  ),
                  SizedBox(height: widget.compact ? 10 : 14),

                  // Narasi sudut pandang (POV) di area caption putih Polaroid.
                  Text(
                    povNarration,
                    key: const Key('polaroid_pov_narration'),
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                          color: AppColors.textPrimary,
                          fontSize: widget.compact ? 14.5 : 15.5,
                          fontWeight: FontWeight.w800,
                          height: 1.4,
                        ),
                  ),
                  SizedBox(height: widget.compact ? 8 : 12),

                  // Teks reflektif empati (positif vs negatif).
                  Container(
                    key: const Key('polaroid_pov_reflection'),
                    padding: EdgeInsets.all(widget.compact ? 10 : 12),
                    decoration: BoxDecoration(
                      color: reflectionBg,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: accent, width: 1.6),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          widget.isNegativeImpact
                              ? Icons.favorite_outline_rounded
                              : Icons.auto_awesome_rounded,
                          size: 20,
                          color: accent,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            reflectionText,
                            style: TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: widget.compact ? 13 : 13.5,
                              fontWeight: FontWeight.w700,
                              height: 1.38,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            // Selotip kertas di puncak tengah bingkai Polaroid.
            Positioned(
              top: -8,
              left: 0,
              right: 0,
              child: Center(
                child: Transform.rotate(
                  angle: 0.03,
                  child: Container(
                    width: 64,
                    height: 15,
                    decoration: BoxDecoration(
                      color: AppColors.goldBright.withValues(alpha: 0.78),
                      borderRadius: BorderRadius.circular(3),
                      border: Border.all(
                        color: AppColors.textPrimary.withValues(alpha: 0.16),
                        width: 1,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );

    if (disableAnim) {
      return polaroidBody;
    }

    return FadeTransition(
      opacity: _fadeAnimation,
      child: SlideTransition(
        position: _slideAnimation,
        child: polaroidBody,
      ),
    );
  }
}
