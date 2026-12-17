import 'package:flutter/material.dart';

import '../../../../../app/theme/app_theme.dart';
import '../../../../../core/widgets/game_ui.dart';
import '../../../../../game_engine/models/story_node.dart';

/// Bilah Floating Tactile HUD di bagian atas Story Player yang menyajikan
/// tombol keluar, indikator Cuaca Hati, tombol bisu/nyala cepat, serta tombol
/// bantuan ramah anak tanpa menyimpan state aplikasi, navigasi, atau audio.
class StoryPlayerHud extends StatelessWidget {
  /// Membuat bilah HUD pemutar cerita dari data presentasi status suara,
  /// Cuaca Hati aktif, preferensi `reducedMotion`, status lebar `isWideHud`,
  /// serta tiga callback aksi ke orkestrator halaman.
  const StoryPlayerHud({
    super.key,
    required this.effectiveWeather,
    required this.soundActive,
    required this.narrationEnabled,
    required this.sfxEnabled,
    required this.reducedMotion,
    required this.isWideHud,
    required this.onExit,
    required this.onToggleSound,
    required this.onHelp,
  });

  final HeartWeather effectiveWeather;
  final bool soundActive;
  final bool narrationEnabled;
  final bool sfxEnabled;
  final bool reducedMotion;
  final bool isWideHud;
  final VoidCallback onExit;
  final VoidCallback onToggleSound;
  final VoidCallback onHelp;

  /// Menentukan label tooltip dan semantik tombol suara berdasarkan kombinasi
  /// status aktif audio keseluruhan, narasi, dan efek suara.
  String _resolveSoundTooltip() {
    if (!soundActive) {
      return 'Suara mati, ketuk untuk menyalakan suara';
    }
    if (!narrationEnabled) {
      return 'Hanya efek suara yang aktif, ketuk untuk mematikan semua suara';
    }
    if (!sfxEnabled) {
      return 'Hanya narasi yang aktif, ketuk untuk mematikan semua suara';
    }
    return 'Suara aktif, ketuk untuk mematikan suara';
  }

  /// Membangun bar HUD responsif berbatas `AppMetrics.maxReadingWidth` yang
  /// berisi tombol keluar, pil Cuaca Hati, sakelar cepat suara, dan tombol
  /// bantuan berjarak lega `10 dp` dengan label adaptif berdasarkan `isWideHud`.
  @override
  Widget build(BuildContext context) {
    final soundTooltip = _resolveSoundTooltip();

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 6),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: AppMetrics.maxReadingWidth,
          ),
          child: Row(
            children: [
              FloatingHudButton(
                key: const Key('story_player_exit_button'),
                icon: Icons.close_rounded,
                tooltip: 'Keluar dari cerita',
                foregroundColor: AppColors.primary,
                borderColor: AppColors.primary,
                onPressed: onExit,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: HeartWeatherPill(
                      weather: effectiveWeather,
                      reducedMotion: reducedMotion,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              FloatingHudButton(
                key: const Key('story_player_sound_toggle_button'),
                icon: soundActive
                    ? Icons.volume_up_rounded
                    : Icons.volume_off_rounded,
                tooltip: soundTooltip,
                backgroundColor: soundActive
                    ? AppColors.primarySoft
                    : AppColors.surfaceSoft,
                foregroundColor: soundActive
                    ? AppColors.primary
                    : AppColors.textSecondary,
                borderColor: soundActive ? AppColors.primary : AppColors.border,
                onPressed: onToggleSound,
              ),
              const SizedBox(width: 10),
              FloatingHudButton(
                key: const Key('story_player_help_button'),
                icon: Icons.support_rounded,
                label: isWideHud ? 'Bantuan' : null,
                tooltip: 'Aku Butuh Bantuan',
                backgroundColor: AppColors.helpSoft,
                foregroundColor: AppColors.helpAccent,
                borderColor: AppColors.helpAccent,
                onPressed: onHelp,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
