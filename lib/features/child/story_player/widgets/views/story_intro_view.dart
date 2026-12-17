import 'package:flutter/material.dart';

import '../../../../../app/theme/app_theme.dart';
import '../../../../../core/widgets/child_illustrations.dart';
import '../../../../../core/widgets/game_ui.dart';
import '../../../../../game_engine/models/story_node.dart';

/// Tampilan pembuka episode yang menampilkan ilustrasi adegan awal, judul,
/// kotak misi belajar, narasi pembuka, dan tombol mulai cerita.
class StoryIntroView extends StatelessWidget {
  /// Membuat tampilan pembuka untuk `IntroNode` beserta daftar aktor panggung,
  /// status Cuaca Hati, status transisi, preferensi teks singkat
  /// [preferShortText], dan callback mulai cerita.
  const StoryIntroView({
    super.key,
    required this.node,
    required this.actors,
    required this.heartWeather,
    required this.isTransitioning,
    required this.reducedMotion,
    required this.onStart,
    this.preferShortText = false,
  });

  final IntroNode node;
  final List<StageActor> actors;
  final HeartWeather heartWeather;
  final bool isTransitioning;
  final bool reducedMotion;
  final VoidCallback onStart;
  final bool preferShortText;

  /// Membangun tata letak pembuka episode yang terdiri atas kartu ilustrasi
  /// adegan, kartu pengantar bermisi belajar dengan tombol narasi, serta
  /// tombol aksi utama `Mulai Cerita`.
  @override
  Widget build(BuildContext context) {
    final displayedText = node.textFor(preferShortText);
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
          borderColor: AppColors.primary,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(node.title, style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.goldSoft,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.goldBorder, width: 1.4),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.flag_rounded, color: AppColors.goldText),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Misi Belajar: ${node.objectiveSummary}',
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Text(
                displayedText,
                style: Theme.of(context).textTheme.bodyLarge,
              ),
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerLeft,
                child: VoiceOverListenButton(
                  key: const Key('story_listen_button'),
                  nodeId: node.nodeId,
                  reducedMotion: reducedMotion,
                  fallbackText: displayedText,
                  forceTtsFallback: displayedText != node.text,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        GameButton(
          key: const Key('story_intro_start_button'),
          label: 'Mulai Cerita',
          icon: Icons.play_arrow_rounded,
          variant: GameButtonVariant.primary,
          reducedMotion: reducedMotion,
          onPressed: isTransitioning ? null : onStart,
        ),
      ],
    );
  }
}
