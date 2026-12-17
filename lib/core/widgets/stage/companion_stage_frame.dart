import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../assets/app_assets.dart';
import '../../theme/stage_tokens.dart';
import 'character_stage.dart';
import 'stage_shell.dart';

/// Bingkai panggung **Ruang Pendamping** (`#parent` pada referensi HTML) yang
/// menyatukan Area Orang Tua dan Area Guru ke dalam [StageShell] berlatar ruang
/// guru (`bg_ruang_guru.jpg`) dengan lapisan kabut lembut `.veil` dan karakter
/// **Bu Sari** statis di sisi kanan bawah pada layar lebar (`>= 820 dp`).
class CompanionStageFrame extends StatelessWidget {
  /// Membuat bingkai panggung Ruang Pendamping untuk [child] dengan preferensi
  /// [reducedMotion].
  const CompanionStageFrame({
    super.key,
    required this.child,
    this.reducedMotion = false,
  });

  final Widget child;
  final bool reducedMotion;

  /// Membangun panggung ruang guru responsif (kolom kiri + Bu Sari kanan pada
  /// layar lebar, kolom gulir penuh pada ponsel).
  @override
  Widget build(BuildContext context) {
    return StageShell(
      backgroundAsset: AppAssets.bgRuangGuru,
      showVeil: true,
      veilOpacity: 0.72,
      reducedMotion: reducedMotion,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final showDesktopSari = constraints.maxWidth >= 820;
          if (!showDesktopSari) {
            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
              child: child,
            );
          }

          final w = constraints.maxWidth;
          final h = constraints.maxHeight;
          final contentWidth = math.min(w * 0.66, 650.0);
          final sariHeight = (h * 0.72).clamp(260.0, 460.0);

          return Stack(
            children: [
              // Karakter Bu Sari statis di sisi kanan bawah (persis #parent HTML).
              Positioned(
                right: w * 0.02,
                bottom: 0,
                child: IgnorePointer(
                  child: CharacterStage(
                    key: const Key('companion_busari_character'),
                    role: CharacterRole.buSari,
                    semanticsLabel: 'Bu Sari',
                    height: sariHeight,
                    animateBreath: false,
                    reducedMotion: true,
                  ),
                ),
              ),
              // Kolom panduan utama bergulir di sisi kiri.
              Positioned(
                left: 20,
                top: 0,
                bottom: 0,
                width: contentWidth,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(4, 16, 12, 28),
                  child: child,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Kotak catatan/pemantik pendampingan (`.par .tip`) berlatar hijau mint
/// `#E6F6F0` dengan aksen garis tepi kiri teal `8 dp` persis referensi HTML.
class CompanionTipBox extends StatelessWidget {
  /// Membuat kotak tips pendampingan dengan teks [text] dan ikon [icon].
  const CompanionTipBox({
    super.key,
    required this.text,
    this.icon = Icons.lightbulb_rounded,
  });

  final String text;
  final IconData icon;

  /// Membangun kotak tips kontras tinggi bergaris tepi kiri teal `8 dp`.
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      decoration: BoxDecoration(
        color: const Color(0xFFE6F6F0),
        borderRadius: BorderRadius.circular(14),
        border: const Border(
          left: BorderSide(color: StageColors.teal, width: 8),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: StageColors.tealD, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: StageTypography.body(
                fontSize: 15.5,
                fontWeight: FontWeight.w700,
                color: StageColors.ink,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
