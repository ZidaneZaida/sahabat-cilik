import 'package:flutter/material.dart';

import '../../../../../core/widgets/game_ui.dart';

/// 4. Mekanik Interaktif **Tombol Putar Ulang Momen** untuk feedback reflektif.
class RewindBannerButton extends StatelessWidget {
  /// Membuat tombol putar ulang momen non-hukuman dengan callback [onRewind] dan preferensi [reducedMotion].
  const RewindBannerButton({
    super.key,
    required this.onRewind,
    required this.reducedMotion,
  });

  final VoidCallback? onRewind;
  final bool reducedMotion;

  /// Membangun [GameButton] varian `rewind` dengan `playTapSfx: false` agar hanya efek suara rewind dari pemanggil yang diputar.
  @override
  Widget build(BuildContext context) {
    return GameButton(
      key: const Key('story_rewind_button'),
      label: 'Putar Ulang Momen',
      icon: Icons.replay_rounded,
      variant: GameButtonVariant.rewind,
      reducedMotion: reducedMotion,
      playTapSfx: false,
      onPressed: onRewind,
    );
  }
}
