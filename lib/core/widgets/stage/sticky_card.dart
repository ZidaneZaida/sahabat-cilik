import 'package:flutter/material.dart';

import '../../theme/stage_tokens.dart';
import '../game_ui.dart';

/// Kartu kertas tempel putih (`.card` + `.tape`) persis referensi HTML:
/// miring `-0.6°` (`-0.0105 rad`, lurus saat `reducedMotion`), sudut `28 dp`,
/// bayangan berlapis [StageShadows.soft], dan selotip kuning `90×24 dp`
/// miring `3°` yang menonjol keluar di puncak atas kartu (`Clip.none`).
class StickyCard extends StatelessWidget {
  /// Membuat kartu kertas tempel berisi [child] dengan opsi kemiringan
  /// [tiltRadians] (default `-0.0105`), padding [padding], dan preferensi
  /// [reducedMotion].
  const StickyCard({
    super.key,
    required this.child,
    this.tiltRadians = -0.0105,
    this.padding = const EdgeInsets.all(22),
    this.reducedMotion = false,
  });

  final Widget child;
  final double tiltRadians;
  final EdgeInsetsGeometry padding;
  final bool reducedMotion;

  /// Membangun kartu putih berbayangan berlapis dengan selotip kuning di atas.
  @override
  Widget build(BuildContext context) {
    final disableAnim = shouldReduceMotion(
      context,
      reducedMotion: reducedMotion,
    );
    final angle = disableAnim ? 0.0 : tiltRadians;

    return Transform.rotate(
      angle: angle,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            padding: padding,
            decoration: BoxDecoration(
              color: StageColors.cardWhite,
              borderRadius: BorderRadius.circular(StageRadii.r28),
              boxShadow: StageShadows.soft,
            ),
            child: child,
          ),
          // Selotip kuning (.tape) 90x24 dp miring 3° di puncak tengah.
          Positioned(
            top: -12,
            left: 0,
            right: 0,
            child: IgnorePointer(
              child: Center(
                child: Transform.rotate(
                  angle: disableAnim ? 0.0 : 0.052,
                  child: Container(
                    width: 90,
                    height: 24,
                    decoration: BoxDecoration(
                      color: StageColors.sunYellow.withValues(alpha: 0.85),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
