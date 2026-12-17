import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../app/providers/app_providers.dart';
import '../../../../../app/theme/app_theme.dart';
import '../../../../../core/audio/app_audio_assets.dart';
import '../../../../../core/theme/stage_tokens.dart';
import '../../../../../core/widgets/game_ui.dart';
import '../../../../../game_engine/models/story_node.dart';

/// Mengembalikan bayangan cincin fokus ganda independen milik kartu pilihan
/// cerita untuk memastikan fokus kibor terlihat jelas dan kontras tinggi.
List<BoxShadow> _buildChoiceCardDoubleRingFocusShadows() {
  return const <BoxShadow>[
    BoxShadow(color: AppColors.textPrimary, spreadRadius: 4.5, blurRadius: 0),
    BoxShadow(color: AppColors.goldBright, spreadRadius: 2.5, blurRadius: 0),
  ];
}

/// Tombol kartu pilihan cerita dengan umpan balik sentuh taktil, cincin fokus
/// ganda ramah kibor, dan indikator opsi yang sudah pernah dicoba sebelumnya.
class StoryChoiceCardButton extends StatefulWidget {
  /// Membuat tombol kartu pilihan untuk satu `StoryChoice` beserta penanda
  /// `wasTried`, preferensi `reducedMotion`, ukuran opsional [minHeight] /
  /// [overrideMinHeight] dan [labelFontSize] / [overrideFontSize] (bawaan
  /// identik standar `64 dp` / `17.5 sp`), serta callback ketika dipilih.
  const StoryChoiceCardButton({
    super.key,
    required this.choice,
    required this.wasTried,
    required this.reducedMotion,
    required this.onPressed,
    this.minHeight = StageRadii.minTouchTarget,
    this.labelFontSize = 17.5,
    this.overrideMinHeight,
    this.overrideFontSize,
  });

  final StoryChoice choice;
  final bool wasTried;
  final bool reducedMotion;
  final VoidCallback? onPressed;
  final double minHeight;
  final double labelFontSize;
  final double? overrideMinHeight;
  final double? overrideFontSize;

  /// Membuat state interaktif penekanan dan fokus kibor untuk
  /// `StoryChoiceCardButton`.
  @override
  State<StoryChoiceCardButton> createState() => _StoryChoiceCardButtonState();
}

/// State internal `StoryChoiceCardButton` yang melacak status tekan sentuhan
/// dan fokus kibor untuk merender efek skala serta cincin fokus ganda.
class _StoryChoiceCardButtonState extends State<StoryChoiceCardButton> {
  bool _pressed = false;
  bool _focused = false;

  /// Membangun kartu tombol pilihan bersemantik lengkap dengan huruf opsi,
  /// teks pilihan, label status pernah dicoba, serta animasi tekan yang
  /// menghormati `shouldReduceMotion`.
  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;
    final disableAnim = shouldReduceMotion(
      context,
      reducedMotion: widget.reducedMotion,
    );

    final semanticChoiceLabel = widget.wasTried
        ? 'Pilihan ${widget.choice.choiceId.toUpperCase()}: ${widget.choice.label}, sudah dicoba sebelumnya'
        : 'Pilihan ${widget.choice.choiceId.toUpperCase()}: ${widget.choice.label}';

    final effectiveMinHeight = widget.overrideMinHeight ?? widget.minHeight;
    final effectiveFontSize = widget.overrideFontSize ?? widget.labelFontSize;

    final isDown = _pressed && enabled && !disableAnim;
    final fillColor = widget.wasTried
        ? StageColors.teal
        : StageColors.primaryBlue;
    final darkColor = widget.wasTried
        ? StageColors.tealD
        : StageColors.primaryBlueD;

    return Semantics(
      button: true,
      enabled: enabled,
      label: semanticChoiceLabel,
      child: AnimatedContainer(
        duration: disableAnim
            ? Duration.zero
            : const Duration(milliseconds: 120),
        curve: kBouncy,
        transform: Matrix4.identity()
          ..translateByDouble(0.0, isDown ? 4.0 : 0.0, 0.0, 1.0),
        constraints: BoxConstraints(minHeight: effectiveMinHeight),
        decoration: BoxDecoration(
          color: fillColor,
          borderRadius: BorderRadius.circular(StageRadii.r24),
          border: _focused
              ? Border.all(color: StageColors.purple, width: 3.5)
              : null,
          boxShadow: [
            if (_focused) ..._buildChoiceCardDoubleRingFocusShadows(),
            BoxShadow(
              color: darkColor,
              offset: Offset(0, isDown ? 2 : 6),
              blurRadius: 0,
            ),
            BoxShadow(
              color: darkColor.withValues(alpha: 0.28),
              offset: Offset(0, isDown ? 4 : 12),
              blurRadius: isDown ? 8 : 16,
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(StageRadii.r24),
          child: InkWell(
            borderRadius: BorderRadius.circular(StageRadii.r24),
            onTap: widget.onPressed,
            onFocusChange: (focused) {
              if (_focused != focused) setState(() => _focused = focused);
            },
            onTapDown: enabled
                ? (_) {
                    HapticFeedback.lightImpact();
                    try {
                      final container = ProviderScope.containerOf(
                        context,
                        listen: false,
                      );
                      unawaited(
                        container
                            .read(audioServiceProvider)
                            .playSfx(SoundEffect.buttonTap),
                      );
                    } catch (_) {
                      // Aman saat widget dirender terisolasi tanpa ProviderScope.
                    }
                    setState(() => _pressed = true);
                  }
                : null,
            onTapUp: enabled ? (_) => setState(() => _pressed = false) : null,
            onTapCancel: enabled
                ? () => setState(() => _pressed = false)
                : null,
            child: ExcludeSemantics(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 18,
                      backgroundColor: Colors.white,
                      child: Text(
                        widget.choice.choiceId.toUpperCase(),
                        style: StageTypography.headline(
                          fontSize: 16,
                          color: darkColor,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.choice.label,
                            style: StageTypography.headline(
                              fontSize: effectiveFontSize,
                              color: Colors.white,
                              height: 1.3,
                            ),
                          ),
                          if (widget.wasTried) ...[
                            const SizedBox(height: 4),
                            Text(
                              'Sudah dicoba sebelumnya',
                              style: StageTypography.body(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w800,
                                color: Colors.white.withValues(alpha: 0.9),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Icon(
                      Icons.arrow_forward_rounded,
                      size: 20,
                      color: Colors.white,
                    ),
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
