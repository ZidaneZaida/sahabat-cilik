import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers/app_providers.dart';
import '../../theme/stage_tokens.dart';

/// Arah ekor segitiga putih pada [SpeechBubble].
enum SpeechTailSide {
  right,
  bottom,
}

/// Balon ucapan putih (`.bubble.r`) persis referensi HTML dengan radius `24 dp`,
/// bayangan berlapis [StageShadows.soft], ekor segitiga `CustomPaint`, teks
/// `Fredoka 700` ukuran `22–26 sp`, serta tombol bulat kuning 🔊 (`64×64 dp`)
/// yang membacakan [text] melalui `AudioService.speakText` (`localAudioForText`
/// atau `FlutterTts` berbahasa Indonesia `id-ID` + *fallback* SFX pop &
/// `SnackBar` `'Suara belum tersedia di HP ini'`).
class SpeechBubble extends ConsumerStatefulWidget {
  /// Membuat balon ucapan untuk teks [text], arah ekor [tailSide], ukuran
  /// huruf [fontSize], lebar maksimal [maxWidth], dan callback tambahan
  /// opsional [onSpeak].
  const SpeechBubble({
    super.key,
    required this.text,
    this.onSpeak,
    this.tailSide = SpeechTailSide.right,
    this.fontSize = 23,
    this.maxWidth = 310,
  });

  final String text;
  final VoidCallback? onSpeak;
  final SpeechTailSide tailSide;
  final double fontSize;
  final double maxWidth;

  /// Membuat state pengelola fokus keyboard & pembacaan TTS tombol 🔊.
  @override
  ConsumerState<SpeechBubble> createState() => _SpeechBubbleState();
}

/// State internal [SpeechBubble] untuk fokus keyboard dan pembacaan TTS aman.
class _SpeechBubbleState extends ConsumerState<SpeechBubble> {
  bool _focused = false;

  /// Menjalankan pembacaan suara teks balon via `audioServiceProvider.speakText`
  /// dan menampilkan `SnackBar` ramah anak bila TTS bahasa Indonesia belum
  /// tersedia di perangkat.
  Future<void> _handleSpeak() async {
    HapticFeedback.lightImpact();
    widget.onSpeak?.call();
    final ok = await ref.read(audioServiceProvider).speakText(widget.text);
    if (!ok && mounted) {
      final messenger = ScaffoldMessenger.maybeOf(context);
      messenger
        ?..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            backgroundColor: StageColors.ink,
            content: Text(
              'Suara belum tersedia di HP ini',
              style: StageTypography.body(
                fontSize: 15,
                color: Colors.white,
              ),
            ),
          ),
        );
    }
  }

  /// Membangun balon ucapan putih lengkap dengan ekor segitiga dan tombol 🔊.
  @override
  Widget build(BuildContext context) {
    final bubbleBox = ConstrainedBox(
      constraints: BoxConstraints(maxWidth: widget.maxWidth),
      child: Container(
        decoration: BoxDecoration(
          color: StageColors.cardWhite,
          borderRadius: BorderRadius.circular(StageRadii.r24),
          boxShadow: StageShadows.soft,
        ),
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.centerRight,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 14, 72, 14),
              child: Text(
                widget.text,
                style: StageTypography.headline(
                  fontSize: widget.fontSize,
                  color: StageColors.ink,
                  height: 1.25,
                ),
              ),
            ),
            Positioned(
              right: 4,
              child: Tooltip(
                message: 'Dengarkan',
                excludeFromSemantics: true,
                child: Semantics(
                  button: true,
                  label: 'Dengarkan',
                  child: FocusableActionDetector(
                    onShowFocusHighlight: (f) => setState(() => _focused = f),
                    mouseCursor: SystemMouseCursors.click,
                    shortcuts: const <ShortcutActivator, Intent>{
                      SingleActivator(LogicalKeyboardKey.enter):
                          ActivateIntent(),
                      SingleActivator(LogicalKeyboardKey.space):
                          ActivateIntent(),
                    },
                    actions: <Type, Action<Intent>>{
                      ActivateIntent: CallbackAction<ActivateIntent>(
                        onInvoke: (_) {
                          unawaited(_handleSpeak());
                          return null;
                        },
                      ),
                    },
                    child: GestureDetector(
                      key: const Key('speech_bubble_speak_button'),
                      behavior: HitTestBehavior.opaque,
                      onTap: () => unawaited(_handleSpeak()),
                      child: SizedBox(
                        width: StageRadii.minTouchTarget,
                        height: StageRadii.minTouchTarget,
                        child: Center(
                          child: Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: StageColors.sunYellow,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: _focused
                                    ? StageColors.focusPurple
                                    : StageColors.cardWhite,
                                width: _focused ? 4 : 3,
                              ),
                              boxShadow: StageShadows.pill(
                                StageColors.sunYellowD,
                              ),
                            ),
                            child: const Icon(
                              Icons.volume_up_rounded,
                              color: StageColors.ink,
                              size: 24,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );

    final tail = CustomPaint(
      size: widget.tailSide == SpeechTailSide.right
          ? const Size(12, 22)
          : const Size(22, 12),
      painter: _BubbleTailPainter(side: widget.tailSide),
    );

    return Semantics(
      container: true,
      label: widget.text,
      child: widget.tailSide == SpeechTailSide.right
          ? Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Flexible(child: bubbleBox),
                tail,
              ],
            )
          : Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                bubbleBox,
                tail,
              ],
            ),
    );
  }
}

/// Pelukis ekor segitiga putih tipis untuk [SpeechBubble].
class _BubbleTailPainter extends CustomPainter {
  /// Membuat pelukis ekor balon ucapan pada sisi [side].
  const _BubbleTailPainter({required this.side});

  final SpeechTailSide side;

  /// Melukis segitiga putih menyambung ke tepi balon.
  @override
  void paint(Canvas canvas, Size size) {
    final path = Path();
    if (side == SpeechTailSide.right) {
      path
        ..moveTo(0, 0)
        ..lineTo(size.width, size.height * 0.5)
        ..lineTo(0, size.height)
        ..close();
    } else {
      path
        ..moveTo(0, 0)
        ..lineTo(size.width * 0.5, size.height)
        ..lineTo(size.width, 0)
        ..close();
    }
    canvas.drawPath(path, Paint()..color = StageColors.cardWhite);
  }

  /// Melukis ulang hanya jika arah ekor berubah.
  @override
  bool shouldRepaint(covariant _BubbleTailPainter oldDelegate) =>
      oldDelegate.side != side;
}
