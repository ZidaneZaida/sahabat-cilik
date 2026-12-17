import 'package:flutter/material.dart';

import '../../../../../app/theme/app_theme.dart';
import '../../../../../core/widgets/game_ui.dart';
import 'mechanic_shared_widgets.dart';

/// Kartu hasil penyelesaian mekanik **Rakit Kalimat Berani** yang merangkum
/// konten tray selesai, kalimat berani utuh, balasan hangat orang dewasa
/// tepercaya, strip pembukaan stiker opsional, serta tombol lanjut ke refleksi.
class SentenceCompletionCard extends StatelessWidget {
  /// Membuat tampilan selesai mekanik rakit kalimat lengkap dengan [trayChildren], [completedSentence], balasan [adultReply] dari [adultDisplayName], serta tombol lanjut [onContinue].
  const SentenceCompletionCard({
    super.key,
    required this.trayChildren,
    required this.completedSentence,
    required this.adultDisplayName,
    required this.adultReply,
    required this.isTransitioning,
    required this.reducedMotion,
    required this.onContinue,
    this.unlockedStickerHint,
  });

  final List<Widget> trayChildren;
  final String completedSentence;
  final String adultDisplayName;
  final String adultReply;
  final bool isTransitioning;
  final bool reducedMotion;
  final VoidCallback onContinue;
  final String? unlockedStickerHint;

  /// Membangun kartu keemasan berisi [trayChildren], ringkasan kalimat utuh dan balasan dewasa dalam `Semantics(liveRegion: true)`, strip stiker opsional, serta tombol lanjut.
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GameCard(
          borderColor: AppColors.goldText,
          backgroundColor: AppColors.goldSoft,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ...trayChildren,
              const SizedBox(height: 14),
              Semantics(
                liveRegion: true,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: AppColors.goldText,
                          width: 1.5,
                        ),
                      ),
                      child: Text(
                        'Kalimat Beranimu: "$completedSentence"',
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.supportiveBg,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: AppColors.secondary,
                          width: 1.8,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.auto_awesome_rounded,
                                color: AppColors.secondary,
                                size: 20,
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  '$adultDisplayName Mendengarkanmu:',
                                  style: const TextStyle(
                                    color: AppColors.secondary,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 14,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '"$adultReply"',
                            style: Theme.of(context)
                                .textTheme
                                .bodyLarge
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (unlockedStickerHint != null) ...[
          const SizedBox(height: 12),
          StickerUnlockNoticeStrip(message: unlockedStickerHint!),
        ],
        const SizedBox(height: 16),
        GameButton(
          key: const Key('sentence_builder_next_button'),
          label: 'Lanjut ke Refleksi',
          icon: Icons.arrow_forward_rounded,
          variant: GameButtonVariant.secondary,
          reducedMotion: reducedMotion,
          onPressed: isTransitioning ? null : onContinue,
        ),
      ],
    );
  }
}
