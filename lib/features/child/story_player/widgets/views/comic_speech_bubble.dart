import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../../app/theme/app_theme.dart';
import '../../../../../core/theme/stage_tokens.dart';
import '../../../../../core/widgets/child_illustrations.dart';
import '../../../../../core/widgets/game_ui.dart';
import '../../../../../game_engine/models/story_node.dart';

/// Balon dialog komik dengan lencana warna pembicara, tombol dengarkan narasi,
/// dan efek *typewriter* terikat yang dapat diungkap seketika saat diketuk.
class ComicSpeechBubble extends StatefulWidget {
  /// Membuat balon dialog komik untuk node cerita aktif beserta pembicara,
  /// teks dialog, teks singkat/varian Schema v2 opsional, flag sesi in-memory,
  /// preferensi `preferShortText` dan `reducedMotion`, lencana konteks opsional,
  /// serta mode `compact` untuk layar berdimensi vertikal pendek (`< 640 dp`).
  const ComicSpeechBubble({
    super.key,
    required this.nodeId,
    required this.speaker,
    required this.text,
    required this.reducedMotion,
    this.shortText,
    this.variants = const <StoryTextVariant>[],
    this.sessionFlags = const <String>{},
    this.preferShortText = false,
    this.forceTtsFallback,
    this.badgeText,
    this.compact = false,
  });

  final String nodeId;
  final String speaker;
  final String text;
  final bool reducedMotion;
  final String? shortText;
  final List<StoryTextVariant> variants;
  final Set<String> sessionFlags;
  final bool preferShortText;
  final bool? forceTtsFallback;
  final String? badgeText;
  final bool compact;

  /// Membuat state pengelola animasi *typewriter* untuk `ComicSpeechBubble`.
  @override
  State<ComicSpeechBubble> createState() => _ComicSpeechBubbleState();
}

/// State internal `ComicSpeechBubble` yang mengatur siklus hidup
/// `AnimationController` untuk efek ketik terikat dan respons `reducedMotion`.
class _ComicSpeechBubbleState extends State<ComicSpeechBubble>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  /// Menyelesaikan teks tampilan akhir melalui satu helper bersama
  /// [resolveVariantText] agar tampilan visual dan fallback TTS selalu identik.
  String _resolveTextFor(ComicSpeechBubble widgetConfig) => resolveVariantText(
    baseText: widgetConfig.text,
    baseShortText: widgetConfig.shortText,
    variants: widgetConfig.variants,
    sessionFlags: widgetConfig.sessionFlags,
    preferShort: widgetConfig.preferShortText,
  );

  /// Menginisialisasi `AnimationController` dengan durasi terikat antara
  /// 200 ms hingga 600 ms mengikuti panjang teks dialog yang telah diresolusi.
  @override
  void initState() {
    super.initState();
    final resolvedText = _resolveTextFor(widget);
    final ms = math.min(600, math.max(200, resolvedText.length * 9));
    _controller = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: ms),
    );
  }

  /// Menyesuaikan progres animasi terhadap `shouldReduceMotion` saat
  /// dependensi konteks berubah, lalu memulai animasi jika diizinkan.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final disableAnim = shouldReduceMotion(
      context,
      reducedMotion: widget.reducedMotion,
    );
    if (disableAnim) {
      if (_controller.value < 1.0) _controller.value = 1.0;
    } else if (_controller.status == AnimationStatus.dismissed) {
      _controller.forward();
    }
  }

  /// Memperbarui durasi dan memutar ulang atau langsung menuntaskan efek ketik
  /// ketika teks dialog teresolusi atau preferensi `reducedMotion` berubah.
  @override
  void didUpdateWidget(covariant ComicSpeechBubble oldWidget) {
    super.didUpdateWidget(oldWidget);
    final oldResolved = _resolveTextFor(oldWidget);
    final newResolved = _resolveTextFor(widget);
    if (oldResolved != newResolved ||
        oldWidget.reducedMotion != widget.reducedMotion) {
      final disableAnim = shouldReduceMotion(
        context,
        reducedMotion: widget.reducedMotion,
      );
      if (disableAnim) {
        _controller.value = 1.0;
      } else {
        final ms = math.min(600, math.max(200, newResolved.length * 9));
        _controller.duration = Duration(milliseconds: ms);
        _controller
          ..reset()
          ..forward();
      }
    }
  }

  /// Melepaskan `AnimationController` saat balon dialog dihapus dari pohon
  /// widget agar tidak terjadi kebocoran ticker.
  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Menampilkan seluruh teks dialog seketika ketika anak mengetuk balon yang
  /// masih menjalankan animasi *typewriter*.
  void _revealImmediately() {
    if (_controller.value < 1.0) {
      _controller.value = 1.0;
    }
  }

  /// Menentukan warna aksen balon dialog berdasarkan identitas karakter
  /// pembicara atau kembali ke `AppColors.primary` bila tidak dikenali.
  Color _speakerColor() {
    final char = StoryCharacterId.tryFromKey(widget.speaker);
    if (char != null) return char.accentColor;
    return AppColors.primary;
  }

  /// Membangun penunjuk segitiga komik (`10 dp` normal atau `8 dp` ringkas),
  /// kartu dialog berbingkai warna pembicara (`padding` `18 dp` normal atau
  /// `14 dp` ringkas), tombol narasi suara, dan teks dialog bersemantik lengkap.
  @override
  Widget build(BuildContext context) {
    final disableAnim = shouldReduceMotion(
      context,
      reducedMotion: widget.reducedMotion,
    );
    final speakerColor = _speakerColor();
    final pointerHeight = widget.compact ? 8.0 : 10.0;
    final cardPadding = widget.compact ? 14.0 : 18.0;
    final resolvedText = _resolveTextFor(widget);
    final shouldForceTts =
        widget.forceTtsFallback ?? (resolvedText != widget.text);

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final isTyping = !disableAnim && _controller.value < 1.0;
        final totalLen = resolvedText.length;
        final visibleLen = disableAnim
            ? totalLen
            : (_controller.value * totalLen).ceil().clamp(0, totalLen);
        final visibleText = resolvedText.substring(0, visibleLen);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(left: 26),
              child: CustomPaint(
                size: Size(22, pointerHeight),
                painter: _BubblePointerPainter(
                  fillColor: AppColors.surface,
                  borderColor: speakerColor,
                ),
              ),
            ),
            GameCard(
              backgroundColor: StageColors.cardWhite,
              borderColor: speakerColor,
              shadowColor: StageColors.cardShadowTint,
              padding: EdgeInsets.all(cardPadding),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      ExcludeSemantics(
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: speakerColor,
                                borderRadius: BorderRadius.circular(
                                  StageRadii.pill,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.22),
                                    offset: const Offset(0, 3),
                                    blurRadius: 0,
                                  ),
                                ],
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.chat_bubble_rounded,
                                    size: 14,
                                    color: Colors.white,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    widget.speaker,
                                    style: StageTypography.headline(
                                      fontSize: 15,
                                      color: Colors.white,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (widget.badgeText != null)
                              Text(
                                widget.badgeText!,
                                style: StageTypography.body(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                          ],
                        ),
                      ),
                      VoiceOverListenButton(
                        key: const Key('story_listen_button'),
                        nodeId: widget.nodeId,
                        reducedMotion: widget.reducedMotion,
                        fallbackText: resolvedText,
                        forceTtsFallback: shouldForceTts,
                      ),
                    ],
                  ),
                  SizedBox(height: widget.compact ? 8 : 12),
                  Semantics(
                    label: '${widget.speaker} berkata: $resolvedText',
                    child: Material(
                      color: Colors.transparent,
                      borderRadius: BorderRadius.circular(12),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: isTyping ? _revealImmediately : null,
                        child: ExcludeSemantics(
                          child: Text(
                            visibleText,
                            style: StageTypography.headline(
                              fontSize: widget.compact ? 18 : 20,
                              color: StageColors.ink,
                              height: 1.4,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Pelukis segitiga penunjuk di bagian atas `ComicSpeechBubble` agar balon
/// dialog mengarah ke panggung ilustrasi karakter.
class _BubblePointerPainter extends CustomPainter {
  /// Membuat pelukis penunjuk balon dengan warna isi dan warna garis tepi.
  const _BubblePointerPainter({
    required this.fillColor,
    required this.borderColor,
  });

  final Color fillColor;
  final Color borderColor;

  /// Melukis bentuk segitiga isi balon beserta garis tepi sisi miringnya.
  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(0, size.height)
      ..lineTo(size.width * 0.5, 0)
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(path, Paint()..color = fillColor);

    final stroke = Path()
      ..moveTo(0, size.height)
      ..lineTo(size.width * 0.5, 0)
      ..lineTo(size.width, size.height);
    canvas.drawPath(
      stroke,
      Paint()
        ..color = borderColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8,
    );
  }

  /// Menentukan apakah penunjuk perlu dilukis ulang ketika warna isi atau
  /// warna garis tepi berubah.
  @override
  bool shouldRepaint(covariant _BubblePointerPainter oldDelegate) =>
      oldDelegate.fillColor != fillColor ||
      oldDelegate.borderColor != borderColor;
}
