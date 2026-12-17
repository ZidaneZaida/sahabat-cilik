import 'package:flutter/material.dart';

import '../../../../../app/theme/app_theme.dart';
import '../../../../../core/widgets/child_illustrations.dart';
import '../../../../../core/widgets/game_ui.dart';
import '../../../../../game_engine/models/story_node.dart';
import 'sentence_completion_card.dart';
import 'sentence_word_block.dart';

/// 3. Mekanik Interaktif **Rakit Kalimat Berani** (Kelas 1–3 & 4–6).
/// Balok ditampilkan dalam urutan acak deterministik (bukan sudah urut) agar anak
/// benar-benar berlatih menyusun kalimat, mendukung **seret DAN ketuk**, fokus
/// keyboard terlihat jelas, dan menampilkan `completedSentence` utuh saat selesai.
class SentenceBuilderTray extends StatefulWidget {
  /// Membuat papan rakit kalimat berani untuk [node] beserta daftar aktor [actors] dan callback penyelesaian maupun koreksi urutan.
  const SentenceBuilderTray({
    super.key,
    required this.node,
    required this.actors,
    required this.isTransitioning,
    required this.reducedMotion,
    required this.onContinue,
    required this.onSentenceCompleted,
    this.onWrongOrder,
    this.unlockedStickerHint,
  });

  final SentenceBuilderNode node;
  final List<StageActor> actors;
  final bool isTransitioning;
  final bool reducedMotion;
  final VoidCallback onContinue;
  final VoidCallback onSentenceCompleted;
  final VoidCallback? onWrongOrder;
  final String? unlockedStickerHint;

  /// Membuat state internal [_SentenceBuilderTrayState] untuk mengelola urutan balok terpasang, petunjuk ramah, dan status selesai.
  @override
  State<SentenceBuilderTray> createState() => _SentenceBuilderTrayState();
}

class _SentenceBuilderTrayState extends State<SentenceBuilderTray> {
  final List<SentenceBlockItem> _placed = <SentenceBlockItem>[];
  late List<SentenceBlockItem> _displayOrder;
  String? _gentleHint;
  bool _completed = false;

  /// Menyiapkan urutan tampilan awal balok yang diacak secara deterministik saat widget pertama kali dibuat.
  @override
  void initState() {
    super.initState();
    _displayOrder = _buildScrambledOrder(widget.node.blocks);
  }

  /// Mengacak urutan secara deterministik agar menantang namun 100% stabil di test.
  List<SentenceBlockItem> _buildScrambledOrder(List<SentenceBlockItem> blocks) {
    if (blocks.length <= 1) return blocks;
    // Putar urutan sehingga balok pertama (orderIndex: 0) tidak berada di posisi paling awal.
    return <SentenceBlockItem>[
      ...blocks.sublist(1),
      blocks.first,
    ];
  }

  /// Mengambil nama tampilan orang dewasa sasaran dari `targetCharacterId` dengan fallback `'Orang Dewasa Tepercaya'`.
  String get _adultDisplayName =>
      StoryCharacterId.tryFromKey(widget.node.targetCharacterId)?.displayName ??
      'Orang Dewasa Tepercaya';

  /// Menambahkan [block] ke slot kalimat lalu memeriksa ketepatan urutan saat seluruh balok terpasang (memicu `onSentenceCompleted` atau memberi petunjuk ramah *no-shame*).
  void _addBlock(SentenceBlockItem block) {
    if (_completed) return;
    if (_placed.any((b) => b.id == block.id)) return;
    setState(() {
      _gentleHint = null;
      _placed.add(block);
      if (_placed.length == widget.node.blocks.length) {
        final isCorrectOrder = List<int>.generate(_placed.length, (i) => i)
            .every((i) => _placed[i].orderIndex == i);
        if (isCorrectOrder) {
          _completed = true;
          widget.onSentenceCompleted();
        } else if (_placed.first.orderIndex != 0) {
          _gentleHint =
              'Hampir pas! Yuk mulai dari sapaan ke $_adultDisplayName dulu, ya. Ketuk balok di kotak kalimat untuk melepasnya.';
          widget.onWrongOrder?.call();
        } else {
          _gentleHint =
              'Sapaannya sudah pas! Ceritakan dulu kejadiannya sebelum meminta bantuan. Ketuk balok di kotak kalimat untuk melepasnya.';
          widget.onWrongOrder?.call();
        }
      }
    });
  }

  /// Melepas [block] dari slot kalimat saat anak memperbaiki susunan sebelum kalimat tuntas.
  void _removeBlock(SentenceBlockItem block) {
    if (_completed) return;
    setState(() {
      _placed.removeWhere((b) => b.id == block.id);
      _gentleHint = null;
    });
  }

  /// Membangun panggung ilustrasi, area slot kalimat (`DragTarget`), daftar balok seret/ketuk, petunjuk ramah, atau [SentenceCompletionCard] saat tuntas.
  @override
  Widget build(BuildContext context) {
    final remaining = _displayOrder
        .where((b) => !_placed.any((p) => p.id == b.id))
        .toList(growable: false);

    final trayHeaderAndSlot = <Widget>[
      Wrap(
        spacing: 10,
        runSpacing: 8,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(
            widget.node.prompt,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          VoiceOverListenButton(
            key: const Key('story_listen_button'),
            nodeId: widget.node.nodeId,
            reducedMotion: widget.reducedMotion,
          ),
        ],
      ),
      const SizedBox(height: 6),
      const Text(
        'Ketuk atau seret balok kata ke kotak kalimat sesuai urutan yang tepat.',
        style: TextStyle(
          color: AppColors.textSecondary,
          fontSize: 13.5,
          fontWeight: FontWeight.w600,
        ),
      ),
      const SizedBox(height: 12),

      // Area Slot Kalimat (DragTarget).
      DragTarget<String>(
        onWillAcceptWithDetails: (_) => !_completed,
        onAcceptWithDetails: (details) {
          for (final b in widget.node.blocks) {
            if (b.id == details.data) {
              _addBlock(b);
              break;
            }
          }
        },
        builder: (context, candidateData, _) {
          final hovering = candidateData.isNotEmpty;
          return Container(
            key: const Key('sentence_builder_drop_zone'),
            constraints: const BoxConstraints(minHeight: 70),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: _completed
                    ? AppColors.goldText
                    : (hovering ? AppColors.secondary : AppColors.primary),
                width: 2.2,
              ),
            ),
            child: _placed.isEmpty
                ? const Center(
                    child: Text(
                      'Kotak Kalimat Beranimu (ketuk atau seret balok ke sini)',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  )
                : Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _placed.map((b) {
                      return Semantics(
                        button: !_completed,
                        label: _completed
                            ? 'Balok kalimat: ${b.text}'
                            : 'Hapus balok: ${b.text}',
                        child: Container(
                          constraints: const BoxConstraints(
                            minHeight: AppMetrics.minTouchTarget,
                            minWidth: AppMetrics.minTouchTarget,
                          ),
                          decoration: BoxDecoration(
                            color: _completed
                                ? AppColors.secondary
                                : AppColors.primary,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Material(
                            color: Colors.transparent,
                            borderRadius: BorderRadius.circular(14),
                            child: InkWell(
                              key: Key('sentence_placed_${b.id}'),
                              borderRadius: BorderRadius.circular(14),
                              onTap:
                                  _completed ? null : () => _removeBlock(b),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 10,
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Flexible(
                                      child: Text(
                                        b.text,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w800,
                                          fontSize: 15,
                                        ),
                                      ),
                                    ),
                                    if (!_completed) ...[
                                      const SizedBox(width: 6),
                                      const Icon(
                                        Icons.close_rounded,
                                        size: 16,
                                        color: Colors.white,
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(growable: false),
                  ),
          );
        },
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SceneIllustrationCard(
          assetId: widget.node.assetId,
          actors: widget.actors,
          heartWeather: _completed
              ? HeartWeather.rainbow
              : resolveHeartWeatherForNode(widget.node),
          reducedMotion: widget.reducedMotion,
        ),
        const SizedBox(height: 14),
        if (_completed)
          SentenceCompletionCard(
            trayChildren: trayHeaderAndSlot,
            completedSentence: widget.node.completedSentence,
            adultDisplayName: _adultDisplayName,
            adultReply: widget.node.adultReply,
            unlockedStickerHint: widget.unlockedStickerHint,
            isTransitioning: widget.isTransitioning,
            reducedMotion: widget.reducedMotion,
            onContinue: widget.onContinue,
          )
        else
          GameCard(
            borderColor: AppColors.primary,
            backgroundColor: AppColors.surface,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ...trayHeaderAndSlot,
                if (_gentleHint != null) ...[
                  const SizedBox(height: 10),
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      _gentleHint!,
                      style: const TextStyle(
                        color: AppColors.helpAccent,
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ],
                // Balok Puzzle yang Tersedia.
                if (remaining.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: remaining.map((block) {
                      final blockWidget = SentenceWordBlock(
                        key: Key('sentence_block_${block.id}'),
                        text: block.text,
                        onTap: () => _addBlock(block),
                      );
                      return Draggable<String>(
                        data: block.id,
                        feedback: Material(
                          color: Colors.transparent,
                          child: ConstrainedBox(
                            constraints: BoxConstraints(
                              maxWidth: MediaQuery.sizeOf(context).width - 48,
                            ),
                            child: SentenceWordBlock(
                              text: block.text,
                              onTap: null,
                            ),
                          ),
                        ),
                        childWhenDragging:
                            Opacity(opacity: 0.4, child: blockWidget),
                        child: blockWidget,
                      );
                    }).toList(growable: false),
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }
}
