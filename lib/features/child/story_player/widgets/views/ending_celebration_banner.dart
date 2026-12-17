import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../../app/theme/app_theme.dart';
import '../../../../../core/widgets/child_illustrations.dart';
import '../../../../../core/widgets/game_ui.dart';

/// Perayaan akhir episode bergaya lencana bersinar dengan animasi konfeti
/// terikat, tombol narasi suara, dan potret perayaan para karakter.
class EndingCelebrationBanner extends StatefulWidget {
  /// Membuat spanduk perayaan akhir episode berdasarkan ID node, judul,
  /// lencana penghargaan, daftar aktor panggung, preferensi `reducedMotion`,
  /// serta teks fallback TTS opsional [fallbackText].
  const EndingCelebrationBanner({
    super.key,
    required this.nodeId,
    required this.title,
    required this.rewardId,
    required this.rewardLabel,
    required this.actors,
    required this.reducedMotion,
    this.fallbackText,
  });

  final String nodeId;
  final String title;
  final String rewardId;
  final String rewardLabel;
  final List<StageActor> actors;
  final bool reducedMotion;
  final String? fallbackText;

  /// Membuat state pengelola animasi perayaan satu kali untuk
  /// `EndingCelebrationBanner`.
  @override
  State<EndingCelebrationBanner> createState() =>
      _EndingCelebrationBannerState();
}

/// State internal `EndingCelebrationBanner` yang mengelola `AnimationController`
/// berdurasi 850 ms untuk animasi kemunculan lencana dan percikan konfeti.
class _EndingCelebrationBannerState extends State<EndingCelebrationBanner>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  /// Menginisialisasi `AnimationController` perayaan berdurasi 850 ms.
  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 850),
    );
  }

  /// Menyelaraskan progres animasi perayaan dengan `shouldReduceMotion` saat
  /// dependensi konteks tersedia, lalu memutar animasi bila diizinkan.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final disableAnim = shouldReduceMotion(
      context,
      reducedMotion: widget.reducedMotion,
    );
    if (disableAnim) {
      if (_controller.value < 1.0) _controller.value = 1.0;
    } else if (_controller.status == AnimationStatus.dismissed) {
      _controller.forward();
    }
  }

  /// Langsung menuntaskan progres animasi ketika preferensi `reducedMotion`
  /// berubah menjadi aktif.
  @override
  void didUpdateWidget(covariant EndingCelebrationBanner oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.reducedMotion != widget.reducedMotion) {
      final disableAnim = shouldReduceMotion(
        context,
        reducedMotion: widget.reducedMotion,
      );
      if (disableAnim && _controller.value < 1.0) {
        _controller.value = 1.0;
      }
    }
  }

  /// Melepaskan `AnimationController` perayaan saat widget dibongkar.
  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Menghilangkan duplikasi kata `"Stiker"` ketika [EndingCelebrationBanner.rewardLabel]
  /// diawali `"Stiker Baru: Stiker "` agar tampil alami `"Hadiah Baru: Stiker ..."`.
  String get _displayRewardLabel {
    const duplicatedPrefix = 'Stiker Baru: Stiker ';
    if (widget.rewardLabel.startsWith(duplicatedPrefix)) {
      return 'Hadiah Baru: ${widget.rewardLabel.substring('Stiker Baru: '.length)}';
    }
    return widget.rewardLabel;
  }

  /// Membangun kartu emas perayaan berisi latar konfeti, lencana berskala
  /// `easeOutBack`, judul, pil nama lencana, tombol narasi, dan deretan potret
  /// karakter.
  @override
  Widget build(BuildContext context) {
    final disableAnim = shouldReduceMotion(
      context,
      reducedMotion: widget.reducedMotion,
    );

    return GameCard(
      backgroundColor: AppColors.goldSoft,
      borderColor: AppColors.goldText,
      shadowColor: AppColors.goldText,
      padding: const EdgeInsets.all(22),
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          return CustomPaint(
            painter: _CelebrationConfettiPainter(
              progress: disableAnim ? 1.0 : _controller.value,
            ),
            child: child,
          );
        },
        child: Column(
          children: [
            AnimatedBuilder(
              animation: _controller,
              builder: (context, badgeChild) {
                final t = disableAnim ? 1.0 : _controller.value;
                final scale = disableAnim
                    ? 1.0
                    : (0.72 + 0.28 * Curves.easeOutBack.transform(t));
                return Transform.scale(scale: scale, child: badgeChild);
              },
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: <Color>[
                      AppColors.goldBright.withValues(alpha: 0.55),
                      AppColors.goldBright.withValues(alpha: 0.0),
                    ],
                  ),
                ),
                child: RewardBadgeImage(
                  key: const Key('ending_reward_badge_image'),
                  badgeId: widget.rewardId,
                  size: 112,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              widget.title,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: AppColors.secondary, width: 1.6),
              ),
              child: Text(
                _displayRewardLabel,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.secondary,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(height: 12),
            VoiceOverListenButton(
              key: const Key('story_listen_button'),
              nodeId: widget.nodeId,
              reducedMotion: widget.reducedMotion,
              fallbackText:
                  widget.fallbackText ??
                  '${widget.title}. $_displayRewardLabel',
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: widget.actors
                  .map(
                    (actor) => Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 2),
                        child: CartoonCharacterPortrait(
                          character: actor.character,
                          expression: actor.expression,
                          size: 116,
                          reducedMotion: widget.reducedMotion,
                        ),
                      ),
                    ),
                  )
                  .toList(growable: false),
            ),
          ],
        ),
      ),
    );
  }
}

/// Pelukis partikel konfeti radial terikat di belakang lencana perayaan pada
/// `EndingCelebrationBanner`.
class _CelebrationConfettiPainter extends CustomPainter {
  /// Membuat pelukis konfeti berdasarkan nilai progres animasi `0.0`–`1.0`.
  const _CelebrationConfettiPainter({required this.progress});

  final double progress;

  /// Melukis 12 partikel lingkaran dan persegi membulat yang memancar lembut
  /// dari pusat area lencana mengikuti kurva `Curves.easeOutCubic`.
  @override
  void paint(Canvas canvas, Size size) {
    final eased = Curves.easeOutCubic.transform(progress.clamp(0.0, 1.0));
    final origin = Offset(size.width * 0.5, 44);
    final colors = <Color>[
      AppColors.goldBorder,
      AppColors.primary,
      AppColors.secondary,
      AppColors.helpAccent,
    ];

    for (var i = 0; i < 12; i++) {
      final angle = (i / 12) * math.pi * 2;
      final dist = (38 + (i % 3) * 18) * eased;
      final pos =
          origin +
          Offset(math.cos(angle) * dist * 1.4, math.sin(angle) * dist * 0.75);
      final paint = Paint()
        ..color = colors[i % colors.length].withValues(alpha: 0.75 * eased);
      if (i.isEven) {
        canvas.drawCircle(pos, 4.5, paint);
      } else {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: pos, width: 8, height: 5),
            const Radius.circular(2),
          ),
          paint,
        );
      }
    }
  }

  /// Menentukan apakah kanvas konfeti perlu dilukis ulang saat `progress`
  /// berubah.
  @override
  bool shouldRepaint(covariant _CelebrationConfettiPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
