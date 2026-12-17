import 'package:flutter/material.dart';

import '../../../../../app/theme/app_theme.dart';
import '../../../../../core/widgets/child_illustrations.dart';
import '../../../../../core/widgets/game_ui.dart';
import '../../../../../game_engine/models/story_node.dart';
import '../interactive_mechanics.dart';

/// Tampilan pesan umpan balik edukatif setelah konsekuensi pilihan, baik dalam
/// nada suportif maupun reflektif dengan dukungan *intentional rewind*.
class StoryFeedbackView extends StatelessWidget {
  /// Membuat tampilan umpan balik untuk `FeedbackNode` beserta aktor panggung,
  /// Cuaca Hati, status transisi, dan callback untuk melanjutkan atau memutar
  /// ulang momen pilihan.
  const StoryFeedbackView({
    super.key,
    required this.node,
    required this.actors,
    required this.heartWeather,
    required this.isTransitioning,
    required this.reducedMotion,
    required this.onNext,
    this.preferShortText = false,
    this.sessionFlags = const <String>{},
  });

  final FeedbackNode node;
  final List<StageActor> actors;
  final HeartWeather heartWeather;
  final bool isTransitioning;
  final bool reducedMotion;
  final VoidCallback onNext;
  final bool preferShortText;
  final Set<String> sessionFlags;

  /// Membangun kartu ilustrasi ringkas, kartu pesan belajar sesuai nada
  /// umpan balik lengkap dengan kotak `Langkah Aman`, serta `RewindBannerButton`
  /// atau tombol `Lanjutkan Cerita`.
  @override
  Widget build(BuildContext context) {
    final resolvedMessage = resolveVariantText(
      baseText: node.message,
      baseShortText: node.shortText,
      variants: node.variants,
      sessionFlags: sessionFlags,
      preferShort: preferShortText,
    );
    final isSupportive = node.tone == FeedbackTone.supportive;
    final bg = isSupportive ? AppColors.supportiveBg : AppColors.reflectiveBg;
    final border = isSupportive
        ? AppColors.supportiveBorder
        : AppColors.reflectiveBorder;
    final icon = isSupportive
        ? Icons.volunteer_activism_rounded
        : Icons.lightbulb_rounded;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SceneIllustrationCard(
          assetId: node.assetId ?? 'bg_school_yard',
          actors: actors,
          heartWeather: heartWeather,
          compact: true,
          reducedMotion: reducedMotion,
        ),
        const SizedBox(height: 14),
        GameCard(
          backgroundColor: bg,
          borderColor: border,
          shadowColor: border,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 20,
                    backgroundColor: border,
                    child: Icon(icon, color: Colors.white, size: 22),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      node.title,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                resolvedMessage,
                style: Theme.of(context).textTheme.bodyLarge,
              ),
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerLeft,
                child: VoiceOverListenButton(
                  key: const Key('story_listen_button'),
                  nodeId: node.nodeId,
                  reducedMotion: reducedMotion,
                  fallbackText: resolvedMessage,
                  forceTtsFallback: resolvedMessage != node.message,
                ),
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: border, width: 1.4),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.shield_rounded, color: border),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Langkah Aman: ${node.safeAction}',
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        if (node.isIntentionalRewind)
          RewindBannerButton(
            reducedMotion: reducedMotion,
            onRewind: isTransitioning ? null : onNext,
          )
        else
          GameButton(
            key: const Key('story_feedback_next_button'),
            label: 'Lanjutkan Cerita',
            icon: Icons.arrow_forward_rounded,
            variant: GameButtonVariant.primary,
            reducedMotion: reducedMotion,
            onPressed: isTransitioning ? null : onNext,
          ),
      ],
    );
  }
}
