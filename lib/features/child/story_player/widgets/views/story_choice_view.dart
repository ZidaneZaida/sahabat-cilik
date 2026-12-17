import 'package:flutter/material.dart';

import '../../../../../app/theme/app_theme.dart';
import '../../../../../core/widgets/child_illustrations.dart';
import '../../../../../core/widgets/game_ui.dart';
import '../../../../../game_engine/models/story_node.dart';
import 'story_choice_card_button.dart';

/// Tampilan percabangan pilihan cerita yang menyajikan ilustrasi dilema,
/// kartu pertanyaan dengan tombol narasi, dan daftar kartu opsi yang dapat
/// dipilih anak.
class StoryChoiceView extends StatelessWidget {
  /// Membuat tampilan pilihan untuk `ChoiceNode` beserta aktor panggung,
  /// Cuaca Hati, himpunan ID pilihan yang pernah dicoba, dimensi kartu opsional
  /// per tier ([choiceCardMinHeight], [choiceCardFontSize]), callback tombol
  /// bantuan `"Aku belum berani"` ([onNotBraveYet]), dan callback seleksi.
  const StoryChoiceView({
    super.key,
    required this.node,
    required this.actors,
    required this.heartWeather,
    required this.isTransitioning,
    required this.reducedMotion,
    required this.triedChoiceIds,
    required this.onSelect,
    this.preferShortText = false,
    this.choiceCardMinHeight = AppMetrics.minTouchTarget,
    this.choiceCardFontSize = 17.5,
    this.onNotBraveYet,
  });

  final ChoiceNode node;
  final List<StageActor> actors;
  final HeartWeather heartWeather;
  final bool isTransitioning;
  final bool reducedMotion;
  final Set<String> triedChoiceIds;
  final ValueChanged<StoryChoice> onSelect;
  final bool preferShortText;
  final double choiceCardMinHeight;
  final double choiceCardFontSize;
  final VoidCallback? onNotBraveYet;

  /// Membangun kartu ilustrasi dilema, kartu prompt `Waktunya Memilih!` dengan
  /// tombol narasi, serta deretan `StoryChoiceCardButton` berkunci unik.
  @override
  Widget build(BuildContext context) {
    final resolvedPrompt = resolveVariantText(
      baseText: node.prompt,
      baseShortText: node.shortText,
      variants: const <StoryTextVariant>[],
      sessionFlags: const <String>{},
      preferShort: preferShortText,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SceneIllustrationCard(
          assetId: node.assetId,
          speaker: node.speaker,
          actors: actors,
          heartWeather: heartWeather,
          reducedMotion: reducedMotion,
        ),
        const SizedBox(height: 14),
        GameCard(
          backgroundColor: AppColors.primarySoft,
          borderColor: AppColors.primary,
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const CircleAvatar(
                radius: 18,
                backgroundColor: AppColors.primary,
                child: Icon(
                  Icons.help_outline_rounded,
                  color: Colors.white,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Waktunya Memilih!',
                      style: TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      resolvedPrompt,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 10),
                    VoiceOverListenButton(
                      key: const Key('story_listen_button'),
                      nodeId: node.nodeId,
                      reducedMotion: reducedMotion,
                      fallbackText: resolvedPrompt,
                      forceTtsFallback: resolvedPrompt != node.prompt,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        ...node.choices.map(
          (choice) => Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: StoryChoiceCardButton(
              key: Key('choice_button_${choice.choiceId}'),
              choice: choice,
              wasTried: triedChoiceIds.contains(choice.choiceId),
              reducedMotion: reducedMotion,
              minHeight: choiceCardMinHeight,
              labelFontSize: choiceCardFontSize,
              onPressed: isTransitioning ? null : () => onSelect(choice),
            ),
          ),
        ),
        if (onNotBraveYet != null) ...[
          const SizedBox(height: 4),
          OutlinedButton(
            key: const Key('story_not_brave_yet_button'),
            onPressed: isTransitioning ? null : onNotBraveYet,
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.helpAccent,
              backgroundColor: AppColors.helpSoft,
              side: const BorderSide(color: AppColors.helpAccent, width: 1.8),
              minimumSize: const Size(
                AppMetrics.minTouchTarget,
                AppMetrics.minTouchTarget,
              ),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
            ),
            child: Semantics(
              label: 'Aku belum berani, buka halaman bantuan sekarang',
              excludeSemantics: true,
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.favorite_outline_rounded, size: 22),
                  SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      'Aku belum berani',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}
