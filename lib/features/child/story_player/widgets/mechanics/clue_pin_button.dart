import 'package:flutter/material.dart';

import '../../../../../app/theme/app_theme.dart';
import '../../../../../core/widgets/game_ui.dart';
import '../../../../../game_engine/models/story_node.dart';
import 'mechanic_shared_widgets.dart';

/// Tombol pin kaca pembesar untuk satu petunjuk pada mekanik **Cari 3 Petunjuk**
/// dengan kepatuhan `shouldReduceMotion`, cincin fokus ganda, dan semantik tombol.
class CluePinButton extends StatefulWidget {
  /// Membuat tombol pin petunjuk untuk [clue] dengan status ditemukan [found], preferensi [reducedMotion], dan callback [onTap].
  const CluePinButton({
    super.key,
    required this.clue,
    required this.found,
    required this.reducedMotion,
    required this.onTap,
  });

  final ClueHuntItem clue;
  final bool found;
  final bool reducedMotion;
  final VoidCallback onTap;

  /// Membuat state internal [_CluePinButtonState] untuk melacak fokus keyboard pada pin petunjuk.
  @override
  State<CluePinButton> createState() => _CluePinButtonState();
}

class _CluePinButtonState extends State<CluePinButton> {
  bool _focused = false;

  /// Membangun pin petunjuk dengan animasi warna yang menghormati `shouldReduceMotion`, *double-ring focus*, dan `ExcludeSemantics`.
  @override
  Widget build(BuildContext context) {
    final found = widget.found;
    return Semantics(
      button: true,
      selected: found,
      label: found
          ? 'Petunjuk ditemukan: ${widget.clue.label}'
          : 'Ketuk petunjuk: ${widget.clue.label}',
      child: AnimatedContainer(
        duration: shouldReduceMotion(
          context,
          reducedMotion: widget.reducedMotion,
        )
            ? Duration.zero
            : const Duration(milliseconds: 200),
        constraints: const BoxConstraints(
          minHeight: AppMetrics.minTouchTarget,
          minWidth: AppMetrics.minTouchTarget,
        ),
        decoration: BoxDecoration(
          color: found ? AppColors.secondary : AppColors.goldSoft,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: _focused
                ? AppColors.textPrimary
                : (found ? AppColors.secondaryDark : AppColors.goldText),
            width: _focused ? 2.6 : 2,
          ),
          boxShadow: [
            if (_focused) ...doubleRingFocusShadows,
            BoxShadow(
              color: (found ? AppColors.secondaryDark : AppColors.goldText)
                  .withValues(alpha: 0.30),
              offset: const Offset(0, 3),
              blurRadius: 0,
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            key: Key('clue_pin_${widget.clue.id}'),
            borderRadius: BorderRadius.circular(14),
            onTap: widget.onTap,
            onFocusChange: (focused) {
              if (_focused != focused) setState(() => _focused = focused);
            },
            child: ExcludeSemantics(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      found ? Icons.check_circle_rounded : Icons.search_rounded,
                      color: found ? Colors.white : AppColors.goldText,
                      size: 20,
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        widget.clue.label,
                        style: TextStyle(
                          color: found ? Colors.white : AppColors.textPrimary,
                          fontWeight: FontWeight.w800,
                          fontSize: 13.5,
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
