import 'package:flutter/material.dart';

import '../../../../../app/theme/app_theme.dart';
import 'mechanic_shared_widgets.dart';

/// Balok kata individual untuk mekanik **Rakit Kalimat Berani** dengan target
/// sentuh ramah anak, fokus keyboard *double-ring*, dan pelabelan semantik.
class SentenceWordBlock extends StatefulWidget {
  /// Membuat balok kata dengan label teks [text] dan aksi ketuk [onTap].
  const SentenceWordBlock({
    super.key,
    required this.text,
    required this.onTap,
  });

  final String text;
  final VoidCallback? onTap;

  /// Membuat state internal [_SentenceWordBlockState] untuk melacak fokus keyboard balok kata.
  @override
  State<SentenceWordBlock> createState() => _SentenceWordBlockState();
}

class _SentenceWordBlockState extends State<SentenceWordBlock> {
  bool _focused = false;

  /// Membangun balok kata interaktif dengan semantik tombol, cincin fokus ganda, dan `ExcludeSemantics` pada teks visual internal.
  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: widget.onTap != null,
      label: 'Balok kalimat: ${widget.text}',
      child: Container(
        constraints: const BoxConstraints(
          minHeight: AppMetrics.minTouchTarget,
          minWidth: AppMetrics.minTouchTarget,
        ),
        decoration: BoxDecoration(
          color: AppColors.primarySoft,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: _focused ? AppColors.textPrimary : AppColors.primary,
            width: _focused ? 2.6 : 1.8,
          ),
          boxShadow: [
            if (_focused) ...doubleRingFocusShadows,
            BoxShadow(
              color: AppColors.primary.withValues(alpha: 0.25),
              offset: const Offset(0, 3),
              blurRadius: 0,
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: widget.onTap,
            onFocusChange: (focused) {
              if (_focused != focused) setState(() => _focused = focused);
            },
            child: ExcludeSemantics(
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Text(
                  widget.text,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
