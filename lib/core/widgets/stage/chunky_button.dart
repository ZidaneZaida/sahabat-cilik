import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers/app_providers.dart';
import '../../audio/app_audio_assets.dart';
import '../../theme/stage_tokens.dart';
import '../game_ui.dart';

/// Tombol 3D kenyal (`.btn3d` & `.big`) persis referensi HTML:
/// - `AnimatedContainer` dengan `kBouncy` (`120 ms`), turun `6 dp` saat tekan,
/// - bayangan berlapis `StageShadows.button3d`,
/// - kilau putih miring `-8°` di sudut kiri atas,
/// - `HapticFeedback.lightImpact()` saat ditekan,
/// - outline ungu `4 dp` offset `3 dp` saat fokus keyboard,
/// - varian raksasa (`isGiant: true`) berdenyut `1.0 → 1.06` (`1.8 s`),
/// - target sentuh minimal `64 dp` (default `68 dp`),
/// - status nonaktif (*disabled*) tampil abu-abu + opasitas `0.6`.
class ChunkyButton extends ConsumerStatefulWidget {
  /// Membuat tombol 3D kenyal dengan label [label], aksi [onPressed], warna
  /// utama [color], warna bayangan bawah [darkColor], ikon depan [leadingIcon],
  /// ikon belakang [trailingIcon], opsi tombol raksasa [isGiant], dan
  /// preferensi [reducedMotion].
  const ChunkyButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.color = StageColors.primaryBlue,
    this.darkColor = StageColors.primaryBlueD,
    this.leadingIcon,
    this.trailingIcon,
    this.isGiant = false,
    this.expand = false,
    this.minHeight = 68,
    this.fontSize,
    this.semanticsLabel,
    this.reducedMotion = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final Color color;
  final Color darkColor;
  final IconData? leadingIcon;
  final IconData? trailingIcon;
  final bool isGiant;
  final bool expand;
  final double minHeight;
  final double? fontSize;
  final String? semanticsLabel;
  final bool reducedMotion;

  /// Membuat state pengelola efek tekan `6 dp`, denyut `1.06`, dan fokus.
  @override
  ConsumerState<ChunkyButton> createState() => _ChunkyButtonState();
}

/// State internal [ChunkyButton] yang mengatur gestur tekan 3D & denyut `.big`.
class _ChunkyButtonState extends ConsumerState<ChunkyButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;
  bool _pressed = false;
  bool _focused = false;

  /// Menginisialisasi controller denyut `1.8 s` untuk varian `.big`.
  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    );
  }

  /// Menyelaraskan status denyut terhadap aksesibilitas & mode uji.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncPulse();
  }

  /// Menyelaraskan ulang status denyut saat properti tombol berubah.
  @override
  void didUpdateWidget(covariant ChunkyButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isGiant != widget.isGiant ||
        oldWidget.reducedMotion != widget.reducedMotion ||
        oldWidget.onPressed != widget.onPressed) {
      _syncPulse();
    }
  }

  /// Menyalakan denyut lembut `1.0 → 1.06` hanya bila `isGiant && enabled`
  /// dan gerak tidak dimatikan.
  void _syncPulse() {
    final ambientEnabled = ref.read(ambientAnimationsEnabledProvider);
    final disableAnim = shouldReduceMotion(
      context,
      reducedMotion: widget.reducedMotion || !ambientEnabled,
    );
    if (widget.isGiant && widget.onPressed != null && !disableAnim) {
      if (!_pulseController.isAnimating) {
        _pulseController.repeat(reverse: true);
      }
    } else {
      if (_pulseController.isAnimating) {
        _pulseController.stop();
      }
      _pulseController.value = 0.0;
    }
  }

  /// Melepaskan controller denyut saat tombol dilepas dari pohon widget.
  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  /// Menjalankan aksi tombol dengan getar ringan `HapticFeedback.lightImpact`.
  void _activate() {
    if (widget.onPressed == null) return;
    HapticFeedback.lightImpact();
    widget.onPressed?.call();
  }

  /// Membangun tombol `.btn3d` / `.big` lengkap dengan kilau sudut kiri-atas,
  /// bayangan berlapis, outline fokus ungu `4 dp`, dan `Semantics`.
  @override
  Widget build(BuildContext context) {
    final ambientEnabled = ref.watch(ambientAnimationsEnabledProvider);
    final disableAnim = shouldReduceMotion(
      context,
      reducedMotion: widget.reducedMotion || !ambientEnabled,
    );
    if (disableAnim && _pulseController.isAnimating) {
      _pulseController.stop();
      _pulseController.value = 0.0;
    }

    final enabled = widget.onPressed != null;
    final topColor = widget.isGiant ? StageColors.coral : widget.color;
    final bottomColor = widget.isGiant ? StageColors.coralD : widget.darkColor;
    final radius = widget.isGiant ? StageRadii.r40 : StageRadii.r28;
    final textSize = widget.fontSize ?? (widget.isGiant ? 32.0 : 23.0);
    final effectiveMinH =
        widget.minHeight < StageRadii.minTouchTarget
            ? StageRadii.minTouchTarget
            : widget.minHeight;

    Widget buttonBody = AnimatedContainer(
      duration: disableAnim ? Duration.zero : const Duration(milliseconds: 120),
      curve: kBouncy,
      transform: Matrix4.translationValues(0, (_pressed && enabled) ? 6 : 0, 0),
      width: widget.expand ? double.infinity : null,
      constraints: BoxConstraints(
        minWidth: StageRadii.minTouchTarget,
        minHeight: effectiveMinH,
      ),
      decoration: BoxDecoration(
        color: topColor,
        borderRadius: BorderRadius.circular(radius),
        boxShadow: StageShadows.button3d(
          topColor,
          bottomColor,
          pressed: _pressed && enabled,
          giant: widget.isGiant,
        ),
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // Kilau putih miring -8° di sudut kiri atas (.btn3d:before).
          Positioned(
            left: 18,
            top: 8,
            child: IgnorePointer(
              child: Transform.rotate(
                angle: -0.14,
                child: Container(
                  width: widget.isGiant ? 38 : 28,
                  height: widget.isGiant ? 11 : 9,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.55),
                    borderRadius: BorderRadius.circular(9),
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.symmetric(
              horizontal: widget.isGiant ? 40 : 30,
              vertical: widget.isGiant ? 18 : 16,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: widget.expand ? MainAxisSize.max : MainAxisSize.min,
              children: [
                if (widget.leadingIcon != null) ...[
                  Icon(
                    widget.leadingIcon,
                    color: Colors.white,
                    size: widget.isGiant ? 36 : 26,
                  ),
                  const SizedBox(width: 10),
                ],
                Flexible(
                  child: Text(
                    widget.label,
                    textAlign: TextAlign.center,
                    style: StageTypography.headline(
                      fontSize: textSize,
                      color: Colors.white,
                      height: 1.15,
                      shadows: const <Shadow>[
                        Shadow(
                          color: Color(0x33000000),
                          offset: Offset(0, 2),
                        ),
                      ],
                    ),
                  ),
                ),
                if (widget.trailingIcon != null) ...[
                  const SizedBox(width: 10),
                  Icon(
                    widget.trailingIcon,
                    color: Colors.white,
                    size: widget.isGiant ? 34 : 26,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );

    if (!enabled) {
      buttonBody = Opacity(
        opacity: 0.6,
        child: ColorFiltered(
          colorFilter: const ColorFilter.matrix(<double>[
            0.35, 0.50, 0.15, 0, 0,
            0.35, 0.50, 0.15, 0, 0,
            0.35, 0.50, 0.15, 0, 0,
            0, 0, 0, 1, 0,
          ]),
          child: buttonBody,
        ),
      );
    }

    if (widget.isGiant && enabled && !disableAnim) {
      buttonBody = AnimatedBuilder(
        animation: _pulseController,
        builder: (context, child) {
          final scale = 1.0 +
              (Curves.easeInOut.transform(_pulseController.value) * 0.06);
          return Transform.scale(scale: scale, child: child);
        },
        child: buttonBody,
      );
    }

    // Outline fokus keyboard ungu 4dp offset 3dp (:focus-visible).
    final wrappedWithFocus = Container(
      padding: _focused ? const EdgeInsets.all(3) : EdgeInsets.zero,
      decoration: _focused
          ? BoxDecoration(
              borderRadius: BorderRadius.circular(radius + 6),
              border: Border.all(color: StageColors.focusPurple, width: 4),
            )
          : null,
      child: Padding(
        padding: EdgeInsets.only(bottom: widget.isGiant ? 10 : 8),
        child: buttonBody,
      ),
    );

    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.semanticsLabel ?? widget.label,
      child: FocusableActionDetector(
        enabled: enabled,
        onShowFocusHighlight: (f) => setState(() => _focused = f),
        mouseCursor:
            enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
        shortcuts: const <ShortcutActivator, Intent>{
          SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
          SingleActivator(LogicalKeyboardKey.space): ActivateIntent(),
        },
        actions: <Type, Action<Intent>>{
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              HapticFeedback.lightImpact();
              unawaited(
                ref.read(audioServiceProvider).playSfx(SoundEffect.buttonTap),
              );
              _activate();
              return null;
            },
          ),
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: enabled
              ? (_) {
                  HapticFeedback.lightImpact();
                  unawaited(
                    ref
                        .read(audioServiceProvider)
                        .playSfx(SoundEffect.buttonTap),
                  );
                  setState(() => _pressed = true);
                }
              : null,
          onTapUp: enabled ? (_) => setState(() => _pressed = false) : null,
          onTapCancel: enabled ? () => setState(() => _pressed = false) : null,
          onTap: enabled ? _activate : null,
          child: wrappedWithFocus,
        ),
      ),
    );
  }
}
