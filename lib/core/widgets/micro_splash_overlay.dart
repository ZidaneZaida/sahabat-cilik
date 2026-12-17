import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers/app_providers.dart';
import '../../app/theme/app_theme.dart';
import 'child_illustrations.dart';
import 'game_ui.dart';

/// Overlay **Living Micro-Splash** bergaya *"Awan Cuaca Hati Membuka"* yang
/// tampil singkat di atas rute aktif (bukan rute baru sehingga *deep-link*
/// seperti `/child/play/ep01` atau `/parent` tetap langsung terbuka di
/// belakang layar).
///
/// - Mode normal: tampil maksimal `1500 ms` dengan awan kertas perlahan
///   menyingkir, matahari terbit, karakter Bima & Lala melambai lembut, lalu
///   *fade-out* `300 ms` (`IgnorePointer`) dan otomatis dilepas dari pohon.
/// - Mode aksesibilitas (`reducedMotion = true` atau
///   `ambientAnimationsEnabledProvider = false`): menampilkan komposisi kertas
///   *pop-up* statis tanpa animasi geser/lambai lalu hilang setelah `500 ms`.
class MicroSplashOverlay extends ConsumerStatefulWidget {
  /// Membuat overlay Living Micro-Splash di atas konten utama aplikasi.
  const MicroSplashOverlay({super.key});

  /// Durasi tampil penuh pada mode normal sebelum *fade-out*.
  static const Duration displayDuration = Duration(milliseconds: 1500);

  /// Durasi transisi *fade-out* setelah [displayDuration] berakhir.
  static const Duration fadeOutDuration = Duration(milliseconds: 300);

  /// Total durasi siklus hidup mode normal (`1500 ms` + `300 ms`).
  static const Duration totalNormalDuration = Duration(milliseconds: 1800);

  /// Durasi tampil statis ketika `reducedMotion` aktif atau animasi ambien
  /// dimatikan pada pengujian.
  static const Duration staticModeDuration = Duration(milliseconds: 500);

  /// Membuat state pengelola siklus hidup satu kali (*one-shot*) untuk
  /// [MicroSplashOverlay].
  @override
  ConsumerState<MicroSplashOverlay> createState() => _MicroSplashOverlayState();
}

/// State internal [MicroSplashOverlay] yang menjalankan satu
/// `AnimationController` berdurasi terikat sehingga bersih tanpa kebocoran
/// `Timer` serta otomatis tuntas saat pengujian widget.
class _MicroSplashOverlayState extends ConsumerState<MicroSplashOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool _started = false;
  bool _isStaticMode = false;
  bool _dismissed = false;

  /// Menginisialisasi controller siklus hidup splash dan mendaftarkan listener
  /// status agar overlay langsung dilepas begitu animasi selesai.
  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: MicroSplashOverlay.totalNormalDuration,
    )..addStatusListener(_handleAnimationStatus);
  }

  /// Menentukan mode statis vs animasi saat dependensi konteks tersedia lalu
  /// memulai siklus hidup overlay tepat satu kali.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;

    final appSettings = ref.read(appStateProvider).value?.settings;
    final reducedPref = appSettings?.reducedMotion ?? false;
    final ambientOn = ref.read(ambientAnimationsEnabledProvider);
    final reduced =
        shouldReduceMotion(context, reducedMotion: reducedPref) || !ambientOn;

    _isStaticMode = reduced;
    _controller.duration = reduced
        ? MicroSplashOverlay.staticModeDuration
        : MicroSplashOverlay.totalNormalDuration;
    _controller.forward();
  }

  /// Menandai overlay selesai ketika animasi mencapai akhir sehingga widget
  /// dilepas penuh dan tidak menghalangi interaksi layar di bawahnya.
  void _handleAnimationStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed && mounted && !_dismissed) {
      setState(() => _dismissed = true);
    }
  }

  /// Melepas listener dan `AnimationController` saat widget dibuang.
  @override
  void dispose() {
    _controller
      ..removeStatusListener(_handleAnimationStatus)
      ..dispose();
    super.dispose();
  }

  /// Menyusun teks sapaan personal menggunakan nama panggilan lokal anak bila
  /// tersimpan, atau fallback ramah *"Halo, Sahabat Cilik!"*.
  String _resolveGreeting(String? nickname) {
    final trimmed = nickname?.trim();
    if (trimmed != null && trimmed.isNotEmpty) {
      return 'Halo, $trimmed!';
    }
    return 'Halo, Sahabat Cilik!';
  }

  /// Membangun tampilan kertas *pop-up* "Awan Cuaca Hati Membuka" dengan
  /// awan bergeser, matahari terbit, potret Bima & Lala melambai, dan sapaan
  /// personal yang ramah skala teks `1,5×` serta `IgnorePointer` saat pudar.
  @override
  Widget build(BuildContext context) {
    if (_dismissed) {
      return const SizedBox.shrink();
    }

    final appState = ref.watch(appStateProvider).value;
    final greeting = _resolveGreeting(appState?.profile?.nickname);
    final liveReduced = shouldReduceMotion(
          context,
          reducedMotion: appState?.settings.reducedMotion ?? false,
        ) ||
        !ref.watch(ambientAnimationsEnabledProvider);
    final staticVisual = _isStaticMode || liveReduced;

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final t = _controller.value;

        // Pada mode normal: 0..1500/1800 (0.8333) tampil penuh, lalu 300 ms fade-out.
        const fadeStart = 1500.0 / 1800.0;
        final isFadingOut = !staticVisual && t >= fadeStart;
        final opacity = staticVisual
            ? 1.0
            : (isFadingOut
                ? (1.0 - ((t - fadeStart) / (1.0 - fadeStart))).clamp(0.0, 1.0)
                : 1.0);

        // Progres gerak elemen papercraft (0 pada mode statis agar benar-benar diam).
        final openProgress = staticVisual
            ? 0.0
            : Curves.easeOutCubic.transform((t / 0.65).clamp(0.0, 1.0));
        final cloudShift = staticVisual ? 0.0 : openProgress * 44.0;
        final sunRiseProgress = staticVisual ? 1.0 : openProgress;
        final waveAngle = staticVisual
            ? 0.0
            : math.sin(t * math.pi * 4.0) * 0.065 * (1.0 - (t * 0.25));
        final waveScale = staticVisual ? 1.0 : 0.96 + (openProgress * 0.04);

        return IgnorePointer(
          ignoring: isFadingOut || opacity < 0.95,
          child: Opacity(
            opacity: opacity,
            child: Semantics(
              label: '$greeting Menyiapkan Sahabat Cilik',
              child: Material(
                key: const Key('micro_splash_overlay'),
                color: AppColors.background,
                child: SafeArea(
                  child: Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 24,
                      ),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 420),
                        child: Container(
                          padding: const EdgeInsets.all(5),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(28),
                            border: Border.all(
                              color: AppColors.border,
                              width: 1.8,
                            ),
                            boxShadow: <BoxShadow>[
                              BoxShadow(
                                color: AppColors.textPrimary
                                    .withValues(alpha: 0.10),
                                offset: const Offset(0, 10),
                                blurRadius: 22,
                                spreadRadius: -4,
                              ),
                              BoxShadow(
                                color: AppColors.goldBorder
                                    .withValues(alpha: 0.16),
                                offset: const Offset(0, 4),
                                blurRadius: 0,
                              ),
                            ],
                          ),
                          child: Container(
                            padding: const EdgeInsets.fromLTRB(20, 22, 20, 22),
                            decoration: BoxDecoration(
                              color: AppColors.background,
                              borderRadius: BorderRadius.circular(22),
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // 1. Panggung mini "Awan Cuaca Hati Membuka" + matahari terbit.
                                SizedBox(
                                  height: 112,
                                  width: double.infinity,
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(18),
                                    child: DecoratedBox(
                                      decoration: const BoxDecoration(
                                        color: AppColors.skyMid,
                                      ),
                                      child: Stack(
                                        alignment: Alignment.center,
                                        children: [
                                          Positioned.fill(
                                            child: CustomPaint(
                                              painter: _PopUpSunArcPainter(
                                                riseProgress: sunRiseProgress,
                                              ),
                                            ),
                                          ),
                                          // Awan kertas kiri menyingkir perlahan.
                                          Positioned(
                                            left: -6,
                                            bottom: 10,
                                            child: Transform.translate(
                                              key: const Key(
                                                'micro_splash_left_cloud',
                                              ),
                                              offset: Offset(-cloudShift, 0),
                                              child: const _PaperCloudCutout(
                                                width: 118,
                                                height: 54,
                                                fillColor: AppColors.surface,
                                              ),
                                            ),
                                          ),
                                          // Awan kertas kanan menyingkir perlahan.
                                          Positioned(
                                            right: -6,
                                            bottom: 14,
                                            child: Transform.translate(
                                              key: const Key(
                                                'micro_splash_right_cloud',
                                              ),
                                              offset: Offset(cloudShift, 0),
                                              child: const _PaperCloudCutout(
                                                width: 124,
                                                height: 56,
                                                fillColor:
                                                    AppColors.surfaceSoft,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 18),

                                // 2. Karakter Bima & Lala melambai hangat + sapaan personal rata kiri.
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [
                                    Transform.scale(
                                      scale: waveScale,
                                      child: Transform.rotate(
                                        angle: waveAngle,
                                        child: ExcludeSemantics(
                                          child: CartoonCharacterPortrait(
                                            character: StoryCharacterId.bima,
                                            expression:
                                                CharacterExpression.senang,
                                            fullBodyStage: false,
                                            size: 56,
                                            showLabel: false,
                                            reducedMotion: staticVisual,
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Transform.scale(
                                      scale: waveScale,
                                      child: Transform.rotate(
                                        angle: -waveAngle,
                                        child: ExcludeSemantics(
                                          child: CartoonCharacterPortrait(
                                            character: StoryCharacterId.lala,
                                            expression:
                                                CharacterExpression.suportif,
                                            fullBodyStage: false,
                                            size: 56,
                                            showLabel: false,
                                            reducedMotion: staticVisual,
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 14),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          const Text(
                                            'SAHABAT CILIK',
                                            style: TextStyle(
                                              color: AppColors.primary,
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w800,
                                              letterSpacing: 0.9,
                                            ),
                                          ),
                                          const SizedBox(height: 3),
                                          Text(
                                            greeting,
                                            key: const Key(
                                              'micro_splash_greeting_text',
                                            ),
                                            style: Theme.of(context)
                                                .textTheme
                                                .headlineSmall
                                                ?.copyWith(
                                                  fontWeight: FontWeight.w800,
                                                  color: AppColors.textPrimary,
                                                ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  'Membuka buku cerita Cuaca Hati untukmu...',
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodyMedium
                                      ?.copyWith(
                                        color: AppColors.textSecondary,
                                        fontWeight: FontWeight.w600,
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
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Pelukis matahari dan busur pelangi kertas *pop-up* yang terbit di balik
/// awan Cuaca Hati pada [MicroSplashOverlay].
class _PopUpSunArcPainter extends CustomPainter {
  /// Membuat pelukis matahari kertas dengan progres terbit [riseProgress]
  /// (`0.0` hingga `1.0`).
  const _PopUpSunArcPainter({required this.riseProgress});

  final double riseProgress;

  /// Melukis busur pelangi tipis dan matahari emas `AppColors.goldBright`
  /// beserta berkas sinarnya di belakang awan kertas.
  @override
  void paint(Canvas canvas, Size size) {
    final centerX = size.width * 0.5;
    final sunY = size.height * (0.82 - (riseProgress * 0.34));

    // Busur pelangi lembut dari palet Sahabat Cilik.
    final arcCenter = Offset(centerX, size.height * 0.92);
    const arcColors = <Color>[
      AppColors.primary,
      AppColors.secondary,
      AppColors.goldBright,
    ];
    for (var i = 0; i < arcColors.length; i++) {
      final radius = 78.0 - (i * 9.0);
      canvas.drawArc(
        Rect.fromCircle(center: arcCenter, radius: radius),
        math.pi,
        math.pi,
        false,
        Paint()
          ..color = arcColors[i].withValues(alpha: 0.24 * riseProgress)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 6.0,
      );
    }

    // Lingkaran cahaya matahari hangat.
    final sunCenter = Offset(centerX, sunY);
    canvas.drawCircle(
      sunCenter,
      34,
      Paint()..color = AppColors.goldSoft,
    );
    canvas.drawCircle(
      sunCenter,
      23,
      Paint()..color = AppColors.goldBright,
    );

    // Berkas sinar kertas yang teratur.
    final rayPaint = Paint()
      ..color = AppColors.goldBorder.withValues(alpha: 0.65)
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 8; i++) {
      final angle = i * (math.pi / 4);
      final p1 = sunCenter + Offset(math.cos(angle) * 27, math.sin(angle) * 27);
      final p2 = sunCenter + Offset(math.cos(angle) * 35, math.sin(angle) * 35);
      canvas.drawLine(p1, p2, rayPaint);
    }
  }

  /// Menentukan apakah matahari kertas perlu dilukis ulang saat
  /// [riseProgress] berubah.
  @override
  bool shouldRepaint(covariant _PopUpSunArcPainter oldDelegate) =>
      oldDelegate.riseProgress != riseProgress;
}

/// Potongan awan kertas (*papercraft cut-out*) berbingkai tipis yang bergeser
/// ke samping untuk menyingkap matahari Cuaca Hati.
class _PaperCloudCutout extends StatelessWidget {
  /// Membuat potongan awan kertas dengan lebar [width], tinggi [height], dan
  /// warna kertas [fillColor].
  const _PaperCloudCutout({
    required this.width,
    required this.height,
    required this.fillColor,
  });

  final double width;
  final double height;
  final Color fillColor;

  /// Membangun lukisan vektor awan kertas berbingkai `AppColors.border`.
  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(width, height),
      painter: _PaperCloudPainter(fillColor: fillColor),
    );
  }
}

/// Pelukis siluet awan kertas berlapis untuk [_PaperCloudCutout].
class _PaperCloudPainter extends CustomPainter {
  /// Membuat pelukis awan kertas dengan warna isi [fillColor].
  const _PaperCloudPainter({required this.fillColor});

  final Color fillColor;

  /// Melukis bentuk awan kertas melengkung beserta garis tepi tipis.
  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(14, size.height - 6)
      ..lineTo(size.width - 14, size.height - 6)
      ..quadraticBezierTo(
        size.width,
        size.height - 6,
        size.width - 4,
        size.height * 0.56,
      )
      ..quadraticBezierTo(
        size.width * 0.88,
        size.height * 0.22,
        size.width * 0.66,
        size.height * 0.30,
      )
      ..quadraticBezierTo(
        size.width * 0.52,
        4,
        size.width * 0.34,
        size.height * 0.28,
      )
      ..quadraticBezierTo(
        size.width * 0.14,
        size.height * 0.24,
        6,
        size.height * 0.58,
      )
      ..quadraticBezierTo(0, size.height - 6, 14, size.height - 6)
      ..close();

    canvas.drawPath(path, Paint()..color = fillColor);
    canvas.drawPath(
      path,
      Paint()
        ..color = AppColors.border
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
  }

  /// Menentukan apakah awan kertas perlu dilukis ulang saat [fillColor]
  /// berubah.
  @override
  bool shouldRepaint(covariant _PaperCloudPainter oldDelegate) =>
      oldDelegate.fillColor != fillColor;
}
