import 'package:flutter/material.dart';

import '../../../../../app/theme/app_theme.dart';
import '../../../../../core/theme/stage_tokens.dart';
import '../../../../../core/widgets/child_illustrations.dart';
import '../../../../../core/widgets/game_ui.dart';
import '../../../../../game_engine/models/story_node.dart';

/// Tampilan refleksi singkat menjelang akhir episode yang menyajikan opsi
/// refleksi ramah anak, pesan apresiasi *live region*, dan tombol lanjut hasil.
class StoryReflectionView extends StatelessWidget {
  /// Membuat tampilan refleksi untuk `ReflectionNode` beserta aktor panggung,
  /// ID opsi yang sedang dipilih, preferensi teks singkat [preferShortText],
  /// opsi penonjolan kartu refleksi [promoteReflection] (bawaan `false`), dan
  /// callback pemilihan opsi serta lanjut.
  const StoryReflectionView({
    super.key,
    required this.node,
    required this.actors,
    required this.heartWeather,
    required this.selectedOptionId,
    required this.isTransitioning,
    required this.reducedMotion,
    required this.onSelectOption,
    required this.onContinue,
    this.preferShortText = false,
    this.promoteReflection = false,
  });

  final ReflectionNode node;
  final List<StageActor> actors;
  final HeartWeather heartWeather;
  final String? selectedOptionId;
  final bool isTransitioning;
  final bool reducedMotion;
  final ValueChanged<String> onSelectOption;
  final VoidCallback onContinue;
  final bool preferShortText;
  final bool promoteReflection;

  /// Membangun kartu ilustrasi ringkas, kartu pertanyaan refleksi, daftar
  /// tombol opsi bersemantik `selected`, pesan apresiasi `liveRegion`, pengingat
  /// bila wajib memilih, dan tombol `Lihat Hasil Cerita`.
  @override
  Widget build(BuildContext context) {
    final canContinue = !node.required || selectedOptionId != null;
    final displayedPrompt = node.textFor(preferShortText);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SceneIllustrationCard(
          assetId: node.assetId ?? 'bg_teacher_room',
          actors: actors,
          heartWeather: heartWeather,
          compact: true,
          reducedMotion: reducedMotion,
        ),
        const SizedBox(height: 14),
        DecoratedBox(
          decoration: promoteReflection
              ? BoxDecoration(
                  borderRadius: BorderRadius.circular(StageRadii.r24),
                  boxShadow: StageShadows.soft,
                )
              : const BoxDecoration(),
          child: GameCard(
            backgroundColor: AppColors.secondarySoft,
            borderColor: promoteReflection
                ? StageColors.tealD
                : AppColors.secondary,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (promoteReflection) ...[
                  Container(
                    key: const Key('reflection_promoted_badge'),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: StageColors.tealD,
                      borderRadius: BorderRadius.circular(StageRadii.pill),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.auto_awesome_rounded,
                          size: 16,
                          color: StageColors.cardWhite,
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            'Refleksi Penting',
                            style: StageTypography.body(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: StageColors.cardWhite,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
                Row(
                  children: [
                    const Icon(
                      Icons.psychology_rounded,
                      color: AppColors.secondary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Refleksi Singkat',
                        style: promoteReflection
                            ? StageTypography.headline(
                                fontSize: 16,
                                color: StageColors.tealD,
                              )
                            : const TextStyle(
                                color: AppColors.secondary,
                                fontWeight: FontWeight.w800,
                                fontSize: 15,
                              ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  displayedPrompt,
                  style: promoteReflection
                      ? StageTypography.headline(
                          fontSize: 20,
                          color: StageColors.ink,
                          height: 1.3,
                        )
                      : Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 10),
                Align(
                  alignment: Alignment.centerLeft,
                  child: VoiceOverListenButton(
                    key: const Key('story_listen_button'),
                    nodeId: node.nodeId,
                    reducedMotion: reducedMotion,
                    fallbackText: displayedPrompt,
                    forceTtsFallback: displayedPrompt != node.prompt,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        ...node.options.map((opt) {
          final isSelected = selectedOptionId == opt.optionId;
          final optionMinHeight = promoteReflection
              ? StageRadii.minTouchTarget
              : 56.0;
          final optionRadius = promoteReflection ? StageRadii.r20 : 16.0;
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Semantics(
              selected: isSelected,
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: optionMinHeight),
                child: OutlinedButton(
                  key: Key('reflection_option_${opt.optionId}'),
                  onPressed: isTransitioning
                      ? null
                      : () => onSelectOption(opt.optionId),
                  style: OutlinedButton.styleFrom(
                    backgroundColor: isSelected
                        ? AppColors.secondary
                        : AppColors.surface,
                    foregroundColor: isSelected
                        ? Colors.white
                        : AppColors.textPrimary,
                    padding: promoteReflection
                        ? const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 14,
                          )
                        : null,
                    side: BorderSide(
                      color: isSelected
                          ? AppColors.secondaryDark
                          : (promoteReflection
                                ? StageColors.tealD
                                : AppColors.border),
                      width: isSelected ? 2 : (promoteReflection ? 1.8 : 1.5),
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(optionRadius),
                    ),
                    alignment: Alignment.centerLeft,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        isSelected
                            ? Icons.check_circle_rounded
                            : Icons.radio_button_unchecked_rounded,
                        color: isSelected ? Colors.white : AppColors.secondary,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          opt.label,
                          style: promoteReflection
                              ? StageTypography.body(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  color: isSelected
                                      ? StageColors.cardWhite
                                      : StageColors.ink,
                                )
                              : null,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }),
        if (selectedOptionId != null) ...[
          const SizedBox(height: 8),
          Semantics(
            liveRegion: true,
            child: GameCard(
              backgroundColor: AppColors.supportiveBg,
              borderColor: AppColors.supportiveBorder,
              padding: const EdgeInsets.all(14),
              child: Text(
                node.acknowledgementMessage,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
        const SizedBox(height: 18),
        if (!canContinue) ...[
          Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.surface.withValues(alpha: 0.94),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: AppColors.border),
              ),
              child: const Text(
                'Pilih satu jawaban dulu, ya!',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
        ],
        Container(
          decoration: BoxDecoration(
            color: (canContinue && !isTransitioning)
                ? AppColors.primary
                : AppColors.surfaceSoft,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: (canContinue && !isTransitioning)
                    ? AppColors.primaryDark
                    : AppColors.border,
                offset: const Offset(0, 4),
                blurRadius: 0,
              ),
            ],
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: promoteReflection ? StageRadii.minTouchTarget : 56,
              minWidth: double.infinity,
            ),
            child: FilledButton.icon(
              key: const Key('reflection_continue_button'),
              onPressed: (canContinue && !isTransitioning) ? onContinue : null,
              style: FilledButton.styleFrom(
                disabledBackgroundColor: AppColors.surfaceSoft,
                disabledForegroundColor: AppColors.textSecondary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
              icon: const Icon(Icons.celebration_rounded),
              label: const Text('Lihat Hasil Cerita'),
            ),
          ),
        ),
      ],
    );
  }
}
