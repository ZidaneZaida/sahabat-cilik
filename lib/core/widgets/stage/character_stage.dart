import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers/app_providers.dart';
import '../../assets/app_assets.dart';
import '../../theme/stage_tokens.dart';
import '../game_ui.dart';

/// Tokoh utama pada panggung cerita **Sahabat Cilik**.
enum CharacterRole {
  lala,
  buSari,
  riko,
}

/// Ekspresi / reaksi karakter yang mudah diperluas bila aset ekspresi baru
/// ditambahkan di masa depan.
enum CharacterMood {
  senang,
  sedih,
  malu,
}

/// Pemetaan aset PNG transparan per pasangan [CharacterRole] dan
/// [CharacterMood] agar mudah diganti tanpa mengubah logika tampilan.
abstract final class CharacterAssetMap {
  /// Mengembalikan path aset PNG lokal sesuai [role] dan [mood].
  static String resolve(CharacterRole role, CharacterMood mood) {
    return switch (role) {
      CharacterRole.lala => switch (mood) {
          CharacterMood.senang => AppAssets.charLalaSenang,
          CharacterMood.sedih => AppAssets.charLalaKhawatir,
          CharacterMood.malu => AppAssets.charLalaKhawatir,
        },
      CharacterRole.buSari => AppAssets.charBuSariRamah,
      CharacterRole.riko => switch (mood) {
          CharacterMood.senang => AppAssets.charRikoMengejek,
          CharacterMood.sedih => AppAssets.charRikoTerkejut,
          CharacterMood.malu => AppAssets.charRikoTerkejut,
        },
    };
  }
}

/// Sprite karakter PNG transparan (`.ch`) menempel di tepi bawah panggung:
/// - **Efek garis putih tebal ala stiker** melalui 4 salinan `ColorFiltered`
///   (`BlendMode.srcIn`, putih) pada offset `(-3,0)`, `(3,0)`, `(0,-3)`, `(0,3)`
///   (BUKAN `ImageFilter`),
/// - **Bayangan lembut** di bawah karakter,
/// - **Animasi napas pelan** `.br` (`scale 1.012 × 1.02`, poros `bottomCenter`,
///   siklus `3.4 s` bolak-balik),
/// - **Reaksi sekali-jalan**: `senang` (lompat `-5%`, scale `1.04/0.98`),
///   `malu` (turun + miring `-3°`, scale `0.93`), `sedih` (getar X `±10 dp`),
/// - Nonaktif penuh bila `reducedMotion`, `MediaQuery.disableAnimations`, atau
///   `ambientAnimationsEnabledProvider == false`.
class CharacterStage extends ConsumerStatefulWidget {
  /// Membuat karakter panggung untuk [role] dengan ekspresi [mood], label
  /// pembaca layar [semanticsLabel], tinggi [height], pemicu reaksi opsional
  /// [reactionTick], opsi cermin horizontal [flipX], serta [reducedMotion].
  const CharacterStage({
    super.key,
    required this.role,
    required this.semanticsLabel,
    this.mood = CharacterMood.senang,
    this.height = 360,
    this.reactionTick = 0,
    this.flipX = false,
    this.animateBreath = true,
    this.reducedMotion = false,
  });

  final CharacterRole role;
  final String semanticsLabel;
  final CharacterMood mood;
  final double height;
  final int reactionTick;
  final bool flipX;
  final bool animateBreath;
  final bool reducedMotion;

  /// Membuat state pengelola animasi napas `3.4 s` dan reaksi karakter.
  @override
  ConsumerState<CharacterStage> createState() => _CharacterStageState();
}

/// State internal [CharacterStage] yang menggerakkan napas & reaksi ekspresi.
class _CharacterStageState extends ConsumerState<CharacterStage>
    with TickerProviderStateMixin {
  late final AnimationController _breathController;
  late final AnimationController _reactionController;

  /// Menginisialisasi controller napas `3.4 s` dan reaksi `700 ms`.
  @override
  void initState() {
    super.initState();
    _breathController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3400),
    );
    _reactionController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
  }

  /// Menyelaraskan status animasi napas terhadap aksesibilitas & mode uji.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncBreath();
  }

  /// Memicu reaksi baru bila [reactionTick] bertambah dan menyelaraskan napas.
  @override
  void didUpdateWidget(covariant CharacterStage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.reducedMotion != widget.reducedMotion ||
        oldWidget.animateBreath != widget.animateBreath) {
      _syncBreath();
    }
    if (widget.reactionTick > oldWidget.reactionTick && !_isDisabled()) {
      _reactionController.forward(from: 0);
    }
  }

  /// Memeriksa apakah animasi harus dimatikan.
  bool _isDisabled() {
    final ambientEnabled = ref.read(ambientAnimationsEnabledProvider);
    return shouldReduceMotion(
      context,
      reducedMotion: widget.reducedMotion || !ambientEnabled,
    );
  }

  /// Menyalakan atau menghentikan animasi napas `3.4 s`.
  void _syncBreath() {
    if (!widget.animateBreath || _isDisabled()) {
      if (_breathController.isAnimating) {
        _breathController.stop();
      }
      _breathController.value = 0.0;
    } else if (!_breathController.isAnimating) {
      _breathController.repeat(reverse: true);
    }
  }

  /// Melepaskan kedua controller animasi saat widget dihapus.
  @override
  void dispose() {
    _breathController.dispose();
    _reactionController.dispose();
    super.dispose();
  }

  /// Membangun satu lapisan gambar PNG terkompresi (`ResizeImage`).
  Widget _buildImageLayer(String path, {ColorFilter? colorFilter}) {
    final img = Image(
      image: ResizeImage(AssetImage(path), width: 540),
      height: widget.height,
      fit: BoxFit.contain,
      alignment: Alignment.bottomCenter,
      filterQuality: FilterQuality.medium,
      excludeFromSemantics: true,
      errorBuilder: (_, _, _) => SizedBox(
        height: widget.height * 0.6,
        width: widget.height * 0.45,
        child: const Icon(
          Icons.emoji_emotions_rounded,
          size: 56,
          color: StageColors.primaryBlue,
        ),
      ),
    );
    if (colorFilter == null) return img;
    return ColorFiltered(colorFilter: colorFilter, child: img);
  }

  /// Membangun karakter ber-outline stiker putih 4-arah + bayangan lembut +
  /// animasi napas `3.4 s` dan reaksi `senang`/`malu`/`sedih`.
  @override
  Widget build(BuildContext context) {
    final ambientEnabled = ref.watch(ambientAnimationsEnabledProvider);
    final disableAnim = shouldReduceMotion(
      context,
      reducedMotion: widget.reducedMotion || !ambientEnabled,
    );
    if (disableAnim && _breathController.isAnimating) {
      _breathController.stop();
      _breathController.value = 0.0;
    }

    final assetPath = CharacterAssetMap.resolve(widget.role, widget.mood);
    const whiteFilter = ColorFilter.mode(Colors.white, BlendMode.srcIn);
    const shadowFilter = ColorFilter.mode(Color(0x45000000), BlendMode.srcIn);

    final stickerStack = Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.bottomCenter,
      children: [
        // Bayangan lembut di belakang bawah karakter.
        Transform.translate(
          offset: const Offset(0, 8),
          child: _buildImageLayer(assetPath, colorFilter: shadowFilter),
        ),
        // 4 lapisan outline putih tebal ala stiker (-3,0), (3,0), (0,-3), (0,3).
        Transform.translate(
          offset: const Offset(-3, 0),
          child: _buildImageLayer(assetPath, colorFilter: whiteFilter),
        ),
        Transform.translate(
          offset: const Offset(3, 0),
          child: _buildImageLayer(assetPath, colorFilter: whiteFilter),
        ),
        Transform.translate(
          offset: const Offset(0, -3),
          child: _buildImageLayer(assetPath, colorFilter: whiteFilter),
        ),
        Transform.translate(
          offset: const Offset(0, 3),
          child: _buildImageLayer(assetPath, colorFilter: whiteFilter),
        ),
        // Gambar PNG asli di tengah.
        _buildImageLayer(assetPath),
      ],
    );

    Widget animated = stickerStack;
    if (!disableAnim) {
      animated = AnimatedBuilder(
        animation: Listenable.merge(<Listenable>[
          _breathController,
          _reactionController,
        ]),
        builder: (context, child) {
          final bt = Curves.easeInOut.transform(_breathController.value);
          var sx = 1.0 + (0.012 * bt);
          var sy = 1.0 + (0.020 * bt);
          var dx = 0.0;
          var dy = 0.0;
          var rot = 0.0;

          if (_reactionController.isAnimating || _reactionController.value > 0) {
            final rt = _reactionController.value;
            switch (widget.mood) {
              case CharacterMood.senang:
                final bump = math.sin(rt * math.pi);
                dy = -widget.height * 0.05 * bump;
                sx *= 1.0 + 0.04 * bump;
                sy *= 1.0 - 0.02 * bump;
              case CharacterMood.malu:
                final eased = Curves.easeOut.transform(rt);
                dy = widget.height * 0.07 * eased;
                sx *= 1.0 - 0.07 * eased;
                sy *= 1.0 - 0.07 * eased;
                rot = -0.052 * eased;
              case CharacterMood.sedih:
                dx = math.sin(rt * math.pi * 4) * 10.0 * (1.0 - rt);
            }
          }

          if (widget.flipX) sx = -sx;

          return Transform.translate(
            offset: Offset(dx, dy),
            child: Transform.rotate(
              angle: rot,
              alignment: Alignment.bottomCenter,
              child: Transform(
                alignment: Alignment.bottomCenter,
                transform: Matrix4.diagonal3Values(sx, sy, 1.0),
                child: child,
              ),
            ),
          );
        },
        child: stickerStack,
      );
    } else if (widget.flipX) {
      animated = Transform(
        alignment: Alignment.bottomCenter,
        transform: Matrix4.diagonal3Values(-1.0, 1.0, 1.0),
        child: stickerStack,
      );
    }

    return Semantics(
      image: true,
      label: widget.semanticsLabel,
      child: Align(
        alignment: Alignment.bottomCenter,
        child: animated,
      ),
    );
  }
}
