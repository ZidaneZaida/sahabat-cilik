import 'package:flutter/material.dart';

import '../../../../../app/theme/app_theme.dart';
import '../../../../../core/widgets/child_illustrations.dart';
import '../../../../../core/widgets/game_ui.dart';
import '../../../../../game_engine/models/story_node.dart';
import 'emotion_sticker_pill.dart';
import 'mechanic_shared_widgets.dart';

/// 1. Mekanik Interaktif **Tempel Stiker Emosi**.
///
/// Mendukung dua mode secara *backward-compatible*:
/// - **Mode v1 (`maxSelect == 1` tanpa `notSure`/`responses`, mis. Ep01):**
///   mempertahankan alur seret (`Draggable`/`DragTarget`) & ketuk lama beserta
///   `reactionText` dan penanda `isExpected`.
/// - **Mode v2 (`maxSelect == 2` atau memiliki `notSure`/`responses`):**
///   mendukung pilih-ulang bebas tanpa status "salah/benar", maksimal 2 stiker
///   (mengetuk pilihan ke-3 mengganti pilihan terlama diam-diam), kartu eksklusif
///   `notSure`, tombol konfirmasi `Lanjut` (`>= 64 dp`), respons terstruktur
///   (`single`/`pair`/`otherPair`/`notSure`) dengan *fallback* TTS sinkron, dan
///   state pilihan murni di memori widget (tidak pernah disimpan atau dicatat).
class EmotionStickerBoard extends StatefulWidget {
  /// Membuat papan tantangan tempel stiker emosi untuk [node] dengan daftar
  /// aktor [actors], preferensi [preferShortText], batas pilihan efektif
  /// opsional [effectiveMaxSelect], [sessionFlags] in-memory, serta callback
  /// status penyelesaian.
  const EmotionStickerBoard({
    super.key,
    required this.node,
    required this.actors,
    required this.isTransitioning,
    required this.reducedMotion,
    required this.onContinue,
    this.preferShortText = false,
    this.effectiveMaxSelect,
    this.sessionFlags = const <String>{},
    this.onSolved,
    this.onWrongSticker,
    this.unlockedStickerHint,
  });

  final EmotionStickerNode node;
  final List<StageActor> actors;
  final bool isTransitioning;
  final bool reducedMotion;
  final VoidCallback onContinue;
  final bool preferShortText;
  final int? effectiveMaxSelect;
  final Set<String> sessionFlags;
  final VoidCallback? onSolved;
  final VoidCallback? onWrongSticker;
  final String? unlockedStickerHint;

  /// Membuat state internal [_EmotionStickerBoardState] untuk mengelola pilihan
  /// stiker murni di memori widget dan status penyelesaian papan.
  @override
  State<EmotionStickerBoard> createState() => _EmotionStickerBoardState();
}

class _EmotionStickerBoardState extends State<EmotionStickerBoard> {
  // State Mode v1 (Ep01 backward-compatible).
  EmotionStickerOption? _lastPicked;
  bool _solved = false;

  // State Mode v2 (murni in-memory di widget, tidak pernah dipersistensi/dilog).
  final List<String> _selectedIds = <String>[];
  bool _notSureSelected = false;
  bool _confirmed = false;
  String? _confirmedResponseText;
  bool _reportedV2Solved = false;

  /// Menentukan apakah papan berjalan dalam mode Schema v2 (multi-select atau
  /// memiliki `notSure`/`responses`) tanpa status "benar/salah".
  bool get _isV2Mode =>
      widget.node.maxSelect > 1 ||
      widget.node.notSure != null ||
      widget.node.responses != null;

  /// Mengembalikan `true` jika anak sudah memilih minimal 1 emosi atau `notSure`.
  bool get _hasV2Selection => _notSureSelected || _selectedIds.isNotEmpty;

  /// Mengembalikan batas jumlah pilihan emosi efektif (`1` atau `2`) pada mode
  /// v2 dengan menghormati [EmotionStickerBoard.effectiveMaxSelect] bila diisi.
  int get _effectiveMaxSelect {
    final raw = widget.effectiveMaxSelect ?? widget.node.maxSelect;
    if (raw < 1) return 1;
    if (raw > 2) return 2;
    return raw;
  }

  /// Memproses stiker [sticker] pada mode v1 (`isExpected`).
  void _pickStickerV1(EmotionStickerOption sticker) {
    if (_solved) return;
    setState(() {
      _lastPicked = sticker;
      if (sticker.isExpected) {
        _solved = true;
        widget.onSolved?.call();
      } else {
        widget.onWrongSticker?.call();
      }
    });
  }

  /// Mengubah pilihan emosi [sticker] pada mode v2:
  /// - Memilih emosi otomatis membersihkan pilihan eksklusif `notSure`.
  /// - Mengetuk emosi yang sudah terpilih membatalkannya.
  /// - Jika batas `maxSelect` sudah penuh, pilihan terlama diganti diam-diam.
  void _toggleEmotionV2(EmotionStickerOption sticker) {
    setState(() {
      _notSureSelected = false;
      if (_selectedIds.contains(sticker.id)) {
        _selectedIds.remove(sticker.id);
      } else {
        while (_selectedIds.length >= _effectiveMaxSelect &&
            _selectedIds.isNotEmpty) {
          _selectedIds.removeAt(0);
        }
        _selectedIds.add(sticker.id);
      }
    });
  }

  /// Mengubah pilihan eksklusif `notSure` pada mode v2; memilihnya membersihkan
  /// seluruh pilihan emosi aktif.
  void _toggleNotSureV2() {
    setState(() {
      if (_notSureSelected) {
        _notSureSelected = false;
      } else {
        _selectedIds.clear();
        _notSureSelected = true;
      }
    });
  }

  /// Mencari [EmotionStickerOption] berdasarkan [id], atau `null` bila tidak ada.
  EmotionStickerOption? _stickerById(String id) {
    for (final sticker in widget.node.stickers) {
      if (sticker.id == id) return sticker;
    }
    return null;
  }

  /// Menyelesaikan teks respons mode v2 sesuai aturan:
  /// - `notSure` -> `responses.notSure`
  /// - 1 emosi -> `responses.single[id]` -> fallback `sticker.reactionText`
  /// - 2 emosi -> `responses.pair["idA+idB"]` (urutan ordinal ASCII) -> fallback `responses.otherPair`
  String? _resolveV2ResponseText() {
    final responses = widget.node.responses;
    if (_notSureSelected) {
      final text = responses?.notSure?.trim();
      return (text != null && text.isNotEmpty) ? text : null;
    }
    if (_selectedIds.length == 1) {
      final id = _selectedIds.first;
      final singleResp = responses?.single[id]?.trim();
      if (singleResp != null && singleResp.isNotEmpty) {
        return singleResp;
      }
      final fallback = _stickerById(id)?.reactionText.trim();
      return (fallback != null && fallback.isNotEmpty) ? fallback : null;
    }
    if (_selectedIds.length >= 2) {
      final sorted = List<String>.from(_selectedIds.take(2))
        ..sort((a, b) => a.compareTo(b));
      final pairKey = '${sorted[0]}+${sorted[1]}';
      final pairResp = responses?.pair[pairKey]?.trim();
      if (pairResp != null && pairResp.isNotEmpty) {
        return pairResp;
      }
      final other = responses?.otherPair?.trim();
      return (other != null && other.isNotEmpty) ? other : null;
    }
    return null;
  }

  /// Mengonfirmasi pilihan aktif pada mode v2, menampilkan respons edukatif,
  /// memanggil [EmotionStickerBoard.onSolved] tepat sekali, dan tetap mengizinkan
  /// anak memilih ulang serta mengonfirmasi kembali.
  void _confirmV2Selection() {
    if (!_hasV2Selection) return;
    final resolvedResponse = _resolveV2ResponseText();
    setState(() {
      _confirmed = true;
      _confirmedResponseText = resolvedResponse;
    });
    if (!_reportedV2Solved) {
      _reportedV2Solved = true;
      widget.onSolved?.call();
    }
  }

  /// Memetakan kunci emosi [key] dari JSON cerita menjadi ikon ekspresi Material yang sesuai.
  IconData _iconForKey(String key) {
    return switch (key) {
      'happy' => Icons.sentiment_very_satisfied_rounded,
      'sad' => Icons.sentiment_very_dissatisfied_rounded,
      'confused' => Icons.sentiment_neutral_rounded,
      'angry' => Icons.sentiment_dissatisfied_rounded,
      'scared' => Icons.psychology_alt_rounded,
      _ => Icons.emoji_emotions_rounded,
    };
  }

  /// Seluruh warna di sini mematuhi kontras >= 4.5:1 terhadap `#FFFFFF` (WCAG AA)
  /// dan menghindari merah hukuman untuk emosi negatif anak.
  Color _colorForKey(String key) {
    return switch (key) {
      'happy' => AppColors.goldText, // #7A4B00 -> 7.41:1 terhadap putih.
      'sad' => AppColors.primary,
      'confused' => const Color(0xFF5B328A),
      'angry' => AppColors.helpAccent, // #9A4D00 -> hangat non-merah, WCAG AA.
      'scared' => const Color(0xFF3E566E), // abu-biru lembut, kontras >= 7.4:1.
      _ => AppColors.secondary,
    };
  }

  /// Mengambil nama tampilan karakter sasaran dari `targetCharacterId` dengan fallback ramah `'temanmu'`.
  String get _targetDisplayName =>
      StoryCharacterId.tryFromKey(widget.node.targetCharacterId)?.displayName ??
      'temanmu';

  /// Membangun papan stiker emosi dalam mode v1 (Ep01) atau mode v2 (multi-select).
  @override
  Widget build(BuildContext context) {
    final resolvedPrompt = resolveVariantText(
      baseText: widget.node.prompt,
      baseShortText: widget.node.shortText,
      variants: const <StoryTextVariant>[],
      sessionFlags: widget.sessionFlags,
      preferShort: widget.preferShortText,
    );
    if (_isV2Mode) {
      return _buildV2Board(context, resolvedPrompt);
    }
    return _buildV1Board(context, resolvedPrompt);
  }

  /// Membangun tampilan mode v1 yang mempertahankan kontrak Ep01 secara penuh.
  Widget _buildV1Board(BuildContext context, String resolvedPrompt) {
    final weather = _solved
        ? HeartWeather.partlySunny
        : resolveHeartWeatherForNode(widget.node);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SceneIllustrationCard(
          assetId: widget.node.assetId,
          actors: widget.actors,
          heartWeather: weather,
          reducedMotion: widget.reducedMotion,
          overlay: DragTarget<String>(
            onWillAcceptWithDetails: (_) => !_solved,
            onAcceptWithDetails: (details) {
              for (final s in widget.node.stickers) {
                if (s.id == details.data) {
                  _pickStickerV1(s);
                  break;
                }
              }
            },
            builder: (context, candidateData, _) {
              final isHovering = candidateData.isNotEmpty;
              return AnimatedContainer(
                key: const Key('emotion_sticker_drop_zone'),
                duration:
                    shouldReduceMotion(
                      context,
                      reducedMotion: widget.reducedMotion,
                    )
                    ? Duration.zero
                    : const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: _solved
                      ? AppColors.supportiveBg
                      : (isHovering
                            ? AppColors.goldSoft
                            : AppColors.surface.withValues(alpha: 0.94)),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: _solved
                        ? AppColors.secondary
                        : (isHovering ? AppColors.goldText : AppColors.primary),
                    width: 2.2,
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      _solved
                          ? Icons.auto_awesome_rounded
                          : Icons.touch_app_rounded,
                      color: _solved ? AppColors.secondary : AppColors.primary,
                      size: 22,
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        _solved
                            ? 'Stiker "${_lastPicked!.label}" pas sekali!'
                            : 'Seret atau ketuk stiker di bawah untuk hati $_targetDisplayName',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w800,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 14),
        GameCard(
          borderColor: _solved ? AppColors.secondary : AppColors.primary,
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
                    resolvedPrompt,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  VoiceOverListenButton(
                    key: const Key('story_listen_button'),
                    nodeId: widget.node.nodeId,
                    reducedMotion: widget.reducedMotion,
                    fallbackText: resolvedPrompt,
                    forceTtsFallback: resolvedPrompt != widget.node.prompt,
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                alignment: WrapAlignment.center,
                children: widget.node.stickers
                    .map((sticker) {
                      final color = _colorForKey(sticker.emojiKey);
                      final isPicked = _lastPicked?.id == sticker.id;
                      final chipWidget = EmotionStickerPill(
                        key: Key('emotion_sticker_${sticker.id}'),
                        icon: _iconForKey(sticker.emojiKey),
                        label: sticker.label,
                        accentColor: color,
                        selected: isPicked,
                        solved: _solved && sticker.isExpected,
                        onTap: _solved ? null : () => _pickStickerV1(sticker),
                      );

                      if (_solved) return chipWidget;

                      return Draggable<String>(
                        data: sticker.id,
                        feedback: Material(
                          color: Colors.transparent,
                          child: ConstrainedBox(
                            constraints: BoxConstraints(
                              maxWidth: MediaQuery.sizeOf(context).width - 48,
                            ),
                            child: EmotionStickerPill(
                              icon: _iconForKey(sticker.emojiKey),
                              label: sticker.label,
                              accentColor: color,
                              selected: true,
                              solved: false,
                              onTap: null,
                            ),
                          ),
                        ),
                        childWhenDragging: Opacity(
                          opacity: 0.4,
                          child: chipWidget,
                        ),
                        child: chipWidget,
                      );
                    })
                    .toList(growable: false),
              ),
              if (_lastPicked != null) ...[
                const SizedBox(height: 14),
                Semantics(
                  liveRegion: true,
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: _solved
                          ? AppColors.supportiveBg
                          : AppColors.reflectiveBg,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: _solved
                            ? AppColors.supportiveBorder
                            : AppColors.reflectiveBorder,
                        width: 1.5,
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          _solved
                              ? Icons.check_circle_rounded
                              : Icons.lightbulb_outline_rounded,
                          color: _solved
                              ? AppColors.supportiveBorder
                              : AppColors.reflectiveBorder,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _lastPicked!.reactionText,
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
                ),
              ],
            ],
          ),
        ),
        if (_solved) ...[
          if (widget.unlockedStickerHint != null) ...[
            const SizedBox(height: 12),
            StickerUnlockNoticeStrip(message: widget.unlockedStickerHint!),
          ],
          const SizedBox(height: 16),
          GameButton(
            key: const Key('emotion_sticker_next_button'),
            label: 'Lanjut Cerita',
            icon: Icons.arrow_forward_rounded,
            variant: GameButtonVariant.secondary,
            reducedMotion: widget.reducedMotion,
            onPressed: widget.isTransitioning ? null : widget.onContinue,
          ),
        ],
      ],
    );
  }

  /// Membangun tampilan mode v2 (multi-select hingga `maxSelect`, opsi eksklusif
  /// `notSure`, konfirmasi `Lanjut`, respons suportif dengan TTS, serta pilih ulang).
  Widget _buildV2Board(BuildContext context, String resolvedPrompt) {
    final weather = _confirmed
        ? HeartWeather.partlySunny
        : resolveHeartWeatherForNode(widget.node);
    final disableAnim = shouldReduceMotion(
      context,
      reducedMotion: widget.reducedMotion,
    );
    final notSure = widget.node.notSure;
    final bannerText = _confirmed
        ? 'Terima kasih sudah berbagi pendapatmu!'
        : (_effectiveMaxSelect >= 2
              ? 'Pilih 1 atau 2 stiker perasaan.'
              : (widget.effectiveMaxSelect != null
                    ? 'Pilih 1 stiker perasaan.'
                    : 'Pilih stiker perasaan yang paling cocok.'));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SceneIllustrationCard(
          assetId: widget.node.assetId,
          actors: widget.actors,
          heartWeather: weather,
          reducedMotion: widget.reducedMotion,
          overlay: AnimatedContainer(
            key: const Key('emotion_sticker_drop_zone'),
            duration: disableAnim
                ? Duration.zero
                : const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: _confirmed
                  ? AppColors.supportiveBg
                  : AppColors.surface.withValues(alpha: 0.94),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: _confirmed ? AppColors.secondary : AppColors.primary,
                width: 2.2,
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  _confirmed
                      ? Icons.auto_awesome_rounded
                      : Icons.touch_app_rounded,
                  color: _confirmed ? AppColors.secondary : AppColors.primary,
                  size: 22,
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    bannerText,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w800,
                      fontSize: 14,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        GameCard(
          borderColor: _confirmed ? AppColors.secondary : AppColors.primary,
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
                    resolvedPrompt,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  VoiceOverListenButton(
                    key: const Key('story_listen_button'),
                    nodeId: widget.node.nodeId,
                    reducedMotion: widget.reducedMotion,
                    fallbackText: resolvedPrompt,
                    forceTtsFallback: resolvedPrompt != widget.node.prompt,
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                alignment: WrapAlignment.center,
                children: [
                  for (final sticker in widget.node.stickers)
                    _V2EmotionChoiceCard(
                      key: Key('emotion_sticker_${sticker.id}'),
                      icon: _iconForKey(sticker.emojiKey),
                      label: sticker.label,
                      semanticPrefix: 'Stiker emosi',
                      accentColor: _colorForKey(sticker.emojiKey),
                      selected: _selectedIds.contains(sticker.id),
                      reducedMotion: widget.reducedMotion,
                      onTap: () => _toggleEmotionV2(sticker),
                    ),
                  if (notSure != null)
                    _V2EmotionChoiceCard(
                      key: const Key('emotion_board_not_sure'),
                      icon: Icons.help_outline_rounded,
                      label: notSure.labelFor(widget.preferShortText),
                      semanticPrefix: 'Pilihan',
                      accentColor: AppColors.secondary,
                      selected: _notSureSelected,
                      reducedMotion: widget.reducedMotion,
                      onTap: _toggleNotSureV2,
                    ),
                ],
              ),
              if (_hasV2Selection) ...[
                const SizedBox(height: 16),
                GameButton(
                  key: const Key('emotion_board_confirm'),
                  label: 'Lanjut',
                  icon: Icons.check_rounded,
                  variant: GameButtonVariant.primary,
                  reducedMotion: widget.reducedMotion,
                  onPressed: _confirmV2Selection,
                ),
              ],
              if (_confirmed && _confirmedResponseText != null) ...[
                const SizedBox(height: 14),
                Semantics(
                  liveRegion: true,
                  child: Container(
                    key: const Key('emotion_board_response_card'),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.supportiveBg,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: AppColors.supportiveBorder,
                        width: 1.6,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              Icons.auto_awesome_rounded,
                              color: AppColors.supportiveBorder,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _confirmedResponseText!,
                                style: const TextStyle(
                                  color: AppColors.textPrimary,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 15,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: VoiceOverListenButton(
                            key: const Key(
                              'emotion_board_response_listen_button',
                            ),
                            nodeId: '${widget.node.nodeId}_response',
                            reducedMotion: widget.reducedMotion,
                            fallbackText: _confirmedResponseText!,
                            forceTtsFallback: true,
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
        if (_confirmed) ...[
          if (widget.unlockedStickerHint != null) ...[
            const SizedBox(height: 12),
            StickerUnlockNoticeStrip(message: widget.unlockedStickerHint!),
          ],
          const SizedBox(height: 16),
          GameButton(
            key: const Key('emotion_sticker_next_button'),
            label: 'Lanjut Cerita',
            icon: Icons.arrow_forward_rounded,
            variant: GameButtonVariant.secondary,
            reducedMotion: widget.reducedMotion,
            onPressed: widget.isTransitioning ? null : widget.onContinue,
          ),
        ],
      ],
    );
  }
}

/// Kartu pilihan emosi / `notSure` untuk mode Schema v2 dengan target sentuh
/// minimal `64×64 dp`, penanda terpilih non-warna (cincin bingkai + ikon
/// centang), dan label `Semantics` eksplisit (`terpilih` / `belum dipilih`).
class _V2EmotionChoiceCard extends StatefulWidget {
  /// Membuat kartu pilihan emosi v2 dengan [icon], [label], warna [accentColor],
  /// status [selected], preferensi [reducedMotion], dan callback [onTap].
  const _V2EmotionChoiceCard({
    super.key,
    required this.icon,
    required this.label,
    required this.semanticPrefix,
    required this.accentColor,
    required this.selected,
    required this.reducedMotion,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String semanticPrefix;
  final Color accentColor;
  final bool selected;
  final bool reducedMotion;
  final VoidCallback onTap;

  /// Membuat state fokus keyboard untuk [_V2EmotionChoiceCard].
  @override
  State<_V2EmotionChoiceCard> createState() => _V2EmotionChoiceCardState();
}

class _V2EmotionChoiceCardState extends State<_V2EmotionChoiceCard> {
  bool _focused = false;

  /// Membangun kartu pilihan dengan target sentuh `>= 64 dp`, penanda cincin +
  /// ikon centang saat terpilih, dan `Semantics` status pilihan.
  @override
  Widget build(BuildContext context) {
    final bg = widget.selected ? widget.accentColor : AppColors.surface;
    final fg = widget.selected ? Colors.white : AppColors.textPrimary;
    final statusWord = widget.selected ? 'terpilih' : 'belum dipilih';
    final disableAnim = shouldReduceMotion(
      context,
      reducedMotion: widget.reducedMotion,
    );

    return Semantics(
      button: true,
      enabled: true,
      selected: widget.selected,
      label: '${widget.semanticPrefix} ${widget.label}, $statusWord',
      child: AnimatedContainer(
        duration: disableAnim
            ? Duration.zero
            : const Duration(milliseconds: 160),
        constraints: const BoxConstraints(
          minHeight: AppMetrics.minTouchTarget,
          minWidth: 96,
        ),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: _focused
                ? AppColors.textPrimary
                : (widget.selected
                      ? AppColors.textPrimary
                      : widget.accentColor),
            width: (_focused || widget.selected) ? 2.8 : 2.0,
          ),
          boxShadow: [
            if (_focused) ...doubleRingFocusShadows,
            if (widget.selected)
              const BoxShadow(
                color: AppColors.goldBright,
                spreadRadius: 2.0,
                blurRadius: 0,
              ),
            BoxShadow(
              color: widget.accentColor.withValues(alpha: 0.30),
              offset: const Offset(0, 3),
              blurRadius: 0,
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: widget.onTap,
            onFocusChange: (focused) {
              if (_focused != focused) setState(() => _focused = focused);
            },
            child: ExcludeSemantics(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      widget.icon,
                      color: widget.selected
                          ? Colors.white
                          : widget.accentColor,
                      size: 22,
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        widget.label,
                        style: TextStyle(
                          color: fg,
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                        ),
                      ),
                    ),
                    if (widget.selected) ...[
                      const SizedBox(width: 6),
                      const Icon(
                        Icons.check_circle_rounded,
                        color: Colors.white,
                        size: 20,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
