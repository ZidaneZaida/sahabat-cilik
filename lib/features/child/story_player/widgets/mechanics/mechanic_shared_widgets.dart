import 'package:flutter/material.dart';

import '../../../../../app/theme/app_theme.dart';

/// Bayangan cincin fokus ganda (*double-ring focus*) berkontras tinggi sesuai
/// standar WCAG AA untuk tombol interaktif mekanik cerita saat menerima fokus keyboard.
const List<BoxShadow> doubleRingFocusShadows = <BoxShadow>[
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
];

/// Strip notifikasi ramah non-intrusif saat tantangan membuka stiker Taman Sahabatku.
class StickerUnlockNoticeStrip extends StatelessWidget {
  /// Membuat strip notifikasi pembukaan stiker dengan teks pesan [message].
  const StickerUnlockNoticeStrip({super.key, required this.message});

  final String message;

  /// Membangun banner semantik `liveRegion` yang menampilkan ikon taman dan [message].
  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: Container(
        key: const Key('story_sticker_unlock_notice'),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.secondarySoft,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.secondary, width: 1.6),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.yard_rounded,
              color: AppColors.secondary,
              size: 20,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w800,
                  fontSize: 13.5,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
