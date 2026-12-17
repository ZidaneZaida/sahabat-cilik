import 'package:flutter/material.dart';

import '../../../../../app/theme/app_theme.dart';
import '../../../../../core/widgets/child_illustrations.dart';
import '../../../../../core/widgets/game_ui.dart';
import '../../../../../game_engine/models/story_node.dart';
import 'clue_pin_button.dart';
import 'mechanic_shared_widgets.dart';

/// 2. Mekanik Interaktif **Cari 3 Petunjuk Detektif Sosial** (Kelas 4–6).
/// Menampilkan pin kaca pembesar di panggung, daftar seluruh petunjuk yang
/// ditemukan (tidak saling menimpa), dan Meteran Candaan vs Menyakiti.
class ClueHuntStageOverlay extends StatefulWidget {
  /// Membuat papan misi cari petunjuk untuk [node] dengan daftar aktor [actors],
  /// preferensi teks singkat [preferShortText], serta callback penemuan petunjuk
  /// dan penyelesaian misi.
  const ClueHuntStageOverlay({
    super.key,
    required this.node,
    required this.actors,
    required this.isTransitioning,
    required this.reducedMotion,
    required this.onContinue,
    this.preferShortText = false,
    this.onClueFound,
    this.onCompleted,
    this.unlockedStickerHint,
  });

  final ClueHuntNode node;
  final List<StageActor> actors;
  final bool isTransitioning;
  final bool reducedMotion;
  final VoidCallback onContinue;
  final bool preferShortText;
  final VoidCallback? onClueFound;
  final VoidCallback? onCompleted;
  final String? unlockedStickerHint;

  /// Membuat state internal [_ClueHuntStageOverlayState] untuk melacak daftar petunjuk yang sudah ditemukan.
  @override
  State<ClueHuntStageOverlay> createState() => _ClueHuntStageOverlayState();
}

class _ClueHuntStageOverlayState extends State<ClueHuntStageOverlay> {
  final List<ClueHuntItem> _discoveredClues = <ClueHuntItem>[];

  /// Mengembalikan `true` jika jumlah petunjuk ditemukan sudah mencapai `requiredCluesCount`.
  bool get _completed =>
      _discoveredClues.length >= widget.node.requiredCluesCount;

  /// Memeriksa apakah petunjuk dengan [clueId] sudah tercatat dalam daftar temuan.
  bool _isFound(String clueId) => _discoveredClues.any((c) => c.id == clueId);

  /// Menambahkan [clue] baru ke daftar temuan lalu memicu [ClueHuntStageOverlay.onCompleted] tepat saat target tercapai atau [ClueHuntStageOverlay.onClueFound] untuk temuan sebelumnya.
  void _discoverClue(ClueHuntItem clue) {
    if (_isFound(clue.id)) return;
    final wasCompleted = _completed;
    setState(() {
      _discoveredClues.add(clue);
    });
    if (!wasCompleted && _completed) {
      widget.onCompleted?.call();
    } else {
      widget.onClueFound?.call();
    }
  }

  /// Membangun panggung pin petunjuk, kartu Meteran Candaan vs Menyakiti, daftar temuan *live-region*, hasil kesimpulan, dan tombol lanjut.
  @override
  Widget build(BuildContext context) {
    final progress = (_discoveredClues.length / widget.node.requiredCluesCount)
        .clamp(0.0, 1.0);
    final displayedPrompt = widget.node.textFor(widget.preferShortText);

    final cluePinsWrap = Wrap(
      spacing: 10,
      runSpacing: 10,
      alignment: WrapAlignment.center,
      children: widget.node.clues
          .map((clue) {
            final found = _isFound(clue.id);
            return ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 70),
              child: CluePinButton(
                clue: clue,
                found: found,
                reducedMotion: widget.reducedMotion,
                onTap: () => _discoverClue(clue),
              ),
            );
          })
          .toList(growable: false),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final isNarrowStage = constraints.maxWidth < 480;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SceneIllustrationCard(
              assetId: widget.node.assetId,
              actors: widget.actors,
              heartWeather: resolveHeartWeatherForNode(widget.node),
              reducedMotion: widget.reducedMotion,
              compact: isNarrowStage,
              overlay: isNarrowStage ? null : cluePinsWrap,
            ),
            if (isNarrowStage) ...[
              const SizedBox(height: 12),
              GameCard(
                padding: const EdgeInsets.all(12),
                borderColor: AppColors.goldText.withValues(alpha: 0.45),
                child: cluePinsWrap,
              ),
            ],
            const SizedBox(height: 14),
            GameCard(
              borderColor: _completed
                  ? AppColors.helpAccent
                  : AppColors.primary,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        displayedPrompt,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      VoiceOverListenButton(
                        key: const Key('story_listen_button'),
                        nodeId: widget.node.nodeId,
                        reducedMotion: widget.reducedMotion,
                        fallbackText: displayedPrompt,
                        forceTtsFallback: displayedPrompt != widget.node.prompt,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      const Icon(
                        Icons.speed_rounded,
                        color: AppColors.helpAccent,
                        size: 22,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Meteran Candaan vs Menyakiti: ${_discoveredClues.length} dari ${widget.node.requiredCluesCount}',
                          style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w800,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 12,
                      backgroundColor: AppColors.surfaceSoft,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        _completed ? AppColors.helpAccent : AppColors.primary,
                      ),
                    ),
                  ),
                  if (_discoveredClues.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Semantics(
                      liveRegion: true,
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.primarySoft,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.primary),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: _discoveredClues
                              .map((clue) {
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 6),
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Icon(
                                        Icons.check_circle_rounded,
                                        size: 17,
                                        color: AppColors.primary,
                                      ),
                                      const SizedBox(width: 6),
                                      Expanded(
                                        child: Text(
                                          '${clue.label}: ${clue.detailText}',
                                          style: const TextStyle(
                                            color: AppColors.textPrimary,
                                            fontWeight: FontWeight.w600,
                                            fontSize: 14,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              })
                              .toList(growable: false),
                        ),
                      ),
                    ),
                  ],
                  if (_completed) ...[
                    const SizedBox(height: 12),
                    Semantics(
                      liveRegion: true,
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppColors.helpSoft,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: AppColors.helpAccent,
                            width: 1.6,
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              Icons.fact_check_rounded,
                              color: AppColors.helpAccent,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                widget.node.meterResultLabel,
                                style: const TextStyle(
                                  color: AppColors.textPrimary,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 15,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (_completed) ...[
              if (widget.unlockedStickerHint != null) ...[
                const SizedBox(height: 12),
                StickerUnlockNoticeStrip(message: widget.unlockedStickerHint!),
              ],
              const SizedBox(height: 16),
              GameButton(
                key: const Key('clue_hunt_next_button'),
                label: 'Lanjut Misi',
                icon: Icons.arrow_forward_rounded,
                variant: GameButtonVariant.primary,
                reducedMotion: widget.reducedMotion,
                onPressed: widget.isTransitioning ? null : widget.onContinue,
              ),
            ],
          ],
        );
      },
    );
  }
}
