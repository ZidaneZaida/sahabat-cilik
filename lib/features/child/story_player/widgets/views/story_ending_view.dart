import 'package:flutter/material.dart';

import '../../../../../app/theme/app_theme.dart';
import '../../../../../core/widgets/child_illustrations.dart';
import '../../../../../core/widgets/game_ui.dart';
import '../../../../../data/local_storage/local_storage_models.dart';
import '../../../../../game_engine/models/story_node.dart';
import 'ending_celebration_banner.dart';

/// Tampilan akhir episode yang merangkum perayaan lencana, daftar stiker Taman
/// Sahabatku yang terbuka, poin pembelajaran utama, serta aksi navigasi akhir.
class StoryEndingView extends StatelessWidget {
  /// Membuat tampilan akhir untuk `EndingNode` beserta aktor panggung, status
  /// stiker Taman Sahabatku, status penghargaan baru, label tombol ulang
  /// opsional [replayLabel], dan seluruh callback aksi.
  const StoryEndingView({
    super.key,
    required this.node,
    required this.actors,
    required this.gardenState,
    required this.rewardNewlyAwarded,
    required this.reducedMotion,
    required this.onOpenGarden,
    required this.onReplay,
    required this.onBackToMap,
    required this.onBackToHome,
    this.replayLabel = 'Ulangi Episode 01',
  });

  final EndingNode node;
  final List<StageActor> actors;
  final GardenState gardenState;
  final bool rewardNewlyAwarded;
  final bool reducedMotion;
  final VoidCallback onOpenGarden;
  final VoidCallback onReplay;
  final VoidCallback onBackToMap;
  final VoidCallback onBackToHome;
  final String replayLabel;

  /// Membangun spanduk perayaan akhir, kartu stiker terbuka dengan fallback
  /// ikon `EC-013`, kartu ringkasan pelajaran, serta tombol menuju Taman
  /// Sahabatku, Beranda Anak, ulang episode, dan Peta Episode.
  @override
  Widget build(BuildContext context) {
    final unlockedStickers = GardenStickerCatalog.all
        .where((s) => gardenState.isUnlocked(s.id))
        .toList(growable: false);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        EndingCelebrationBanner(
          nodeId: node.nodeId,
          title: node.title,
          rewardId: node.rewardId,
          rewardLabel: rewardNewlyAwarded
              ? (node.rewardId.startsWith('sticker_')
                    ? 'Stiker Baru: ${node.rewardTitle}'
                    : 'Lencana Baru: ${node.rewardTitle}')
              : '${node.rewardTitle} sudah kamu miliki!',
          actors: actors,
          reducedMotion: reducedMotion,
          fallbackText: '${node.title}. ${node.summaryPoints.join(' ')}',
        ),
        if (unlockedStickers.isNotEmpty) ...[
          const SizedBox(height: 14),
          GameCard(
            backgroundColor: AppColors.secondarySoft,
            borderColor: AppColors.secondary,
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.yard_rounded,
                      color: AppColors.secondary,
                      size: 22,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Stiker Terbuka untuk Taman Sahabatku (${unlockedStickers.length}/${GardenStickerCatalog.all.length})',
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  alignment: WrapAlignment.center,
                  children: unlockedStickers.map((sticker) {
                    return Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: sticker.accentColor,
                          width: 1.4,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Image.asset(
                            sticker.assetPath,
                            width: 30,
                            height: 30,
                            fit: BoxFit.contain,
                            filterQuality: FilterQuality.medium,
                            excludeFromSemantics: true,
                            errorBuilder: (context, error, stackTrace) => Icon(
                              sticker.fallbackIcon,
                              size: 24,
                              color: sticker.accentColor,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              sticker.title,
                              style: const TextStyle(
                                color: AppColors.textPrimary,
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(growable: false),
                ),
                const SizedBox(height: 14),
                GameButton(
                  key: const Key('ending_open_garden_button'),
                  label: 'Pasang di Taman Sahabatku!',
                  icon: Icons.yard_rounded,
                  variant: GameButtonVariant.secondary,
                  reducedMotion: reducedMotion,
                  onPressed: onOpenGarden,
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 18),
        GameCard(
          borderColor: AppColors.secondary,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Hal yang Sudah Kamu Pelajari',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 12),
              ...node.summaryPoints.map(
                (point) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.check_circle_rounded,
                        size: 20,
                        color: AppColors.secondary,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          point,
                          style: Theme.of(context).textTheme.bodyLarge,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        GameButton(
          key: const Key('ending_back_to_home_button'),
          label: 'Kembali ke Beranda Anak',
          icon: Icons.home_rounded,
          variant: GameButtonVariant.primary,
          reducedMotion: reducedMotion,
          onPressed: onBackToHome,
        ),
        const SizedBox(height: 10),
        GameButton(
          key: const Key('ending_replay_button'),
          label: replayLabel,
          icon: Icons.replay_rounded,
          variant: GameButtonVariant.surface,
          reducedMotion: reducedMotion,
          onPressed: onReplay,
        ),
        const SizedBox(height: 10),
        TextButton.icon(
          key: const Key('ending_back_to_map_button'),
          style: TextButton.styleFrom(
            backgroundColor: AppColors.surface.withValues(alpha: 0.95),
            foregroundColor: AppColors.primary,
            minimumSize: const Size(double.infinity, 50),
            side: const BorderSide(color: AppColors.primary, width: 1.5),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
          ),
          onPressed: onBackToMap,
          icon: const Icon(Icons.map_rounded),
          label: const Text('Kembali ke Peta Episode'),
        ),
      ],
    );
  }
}
