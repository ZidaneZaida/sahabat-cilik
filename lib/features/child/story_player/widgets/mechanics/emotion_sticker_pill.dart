import 'package:flutter/material.dart';

import '../../../../../app/theme/app_theme.dart';
import 'mechanic_shared_widgets.dart';

/// Chip stiker emosi individual dengan target sentuh ramah anak, indikator fokus
/// keyboard *double-ring*, dan pelabelan semantik pembaca layar.
class EmotionStickerPill extends StatefulWidget {
  /// Membuat tombol chip stiker emosi dengan [icon], teks [label], warna [accentColor], status [selected]/[solved], dan aksi ketuk [onTap].
  const EmotionStickerPill({
    super.key,
    required this.icon,
    required this.label,
    required this.accentColor,
    required this.selected,
    required this.solved,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color accentColor;
  final bool selected;
  final bool solved;
  final VoidCallback? onTap;

  /// Membuat state internal [_EmotionStickerPillState] untuk melacak status fokus keyboard chip stiker.
  @override
  State<EmotionStickerPill> createState() => _EmotionStickerPillState();
}

class _EmotionStickerPillState extends State<EmotionStickerPill> {
  bool _focused = false;

  /// Membangun chip stiker emosi dengan semantik tombol, efek fokus ganda, dan `ExcludeSemantics` pada label visual internal.
  @override
  Widget build(BuildContext context) {
    final bg = widget.solved
        ? AppColors.secondary
        : (widget.selected ? widget.accentColor : AppColors.surface);
    final fg = (widget.solved || widget.selected)
        ? Colors.white
        : AppColors.textPrimary;

    return Semantics(
      button: true,
      enabled: widget.onTap != null,
      selected: widget.selected || widget.solved,
      label: 'Stiker emosi ${widget.label}',
      child: Container(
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
                : (widget.solved
                    ? AppColors.secondaryDark
                    : widget.accentColor),
            width: _focused ? 2.6 : 2,
          ),
          boxShadow: [
            if (_focused) ...doubleRingFocusShadows,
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
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      widget.solved ? Icons.check_circle_rounded : widget.icon,
                      color: (widget.solved || widget.selected)
                          ? Colors.white
                          : widget.accentColor,
                      size: 22,
                    ),
                    const SizedBox(width: 6),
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
