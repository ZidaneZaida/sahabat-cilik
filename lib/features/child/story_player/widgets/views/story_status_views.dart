import 'package:flutter/material.dart';

import '../../../../../app/theme/app_theme.dart';
import '../../../../../core/widgets/game_ui.dart';
import '../../../../../core/widgets/responsive_container.dart';

/// Tampilan status memuat episode di Story Player berupa kartu ramah anak
/// dengan indikator progres berputar dan label singkat.
class StoryLoadingView extends StatelessWidget {
  /// Membuat tampilan status memuat cerita tanpa ketergantungan state atau
  /// navigasi.
  const StoryLoadingView({super.key});

  /// Merender kartu memuat di tengah layar berisi indikator loading dan teks
  /// `Membuka cerita...`.
  @override
  Widget build(BuildContext context) {
    return Center(
      child: GameCard(
        backgroundColor: AppColors.surface.withValues(alpha: 0.94),
        borderColor: AppColors.primary,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
        child: const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 14),
            Text(
              'Membuka cerita...',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Tampilan status galat ramah anak ketika episode tidak dapat dimuat,
/// menyajikan pesan non-teknis dan tombol kembali ke Beranda Anak melalui
/// callback orkestrator.
class StoryErrorView extends StatelessWidget {
  /// Membuat tampilan galat cerita dengan teks [message] ramah anak,
  /// preferensi [reducedMotion], dan callback [onBackToHome].
  const StoryErrorView({
    super.key,
    required this.message,
    required this.reducedMotion,
    required this.onBackToHome,
  });

  final String message;
  final bool reducedMotion;
  final VoidCallback onBackToHome;

  /// Merender kartu galat responsif dengan ikon buku cerita, pesan ramah anak,
  /// serta tombol `Kembali ke Beranda Anak` tanpa rincian teknis.
  @override
  Widget build(BuildContext context) {
    return ResponsiveReadingContainer(
      child: GameCard(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.auto_stories_rounded,
              size: 48,
              color: AppColors.primary,
            ),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 18),
            GameButton(
              label: 'Kembali ke Beranda Anak',
              icon: Icons.home_rounded,
              reducedMotion: reducedMotion,
              onPressed: onBackToHome,
            ),
          ],
        ),
      ),
    );
  }
}

/// Tampilan status kosong ketika belum ada node cerita aktif yang siap
/// ditampilkan di Story Player.
class StoryEmptyView extends StatelessWidget {
  /// Membuat tampilan status kosong dengan preferensi [reducedMotion] dan
  /// callback [onBackToHome] menuju Beranda Anak.
  const StoryEmptyView({
    super.key,
    required this.reducedMotion,
    required this.onBackToHome,
  });

  final bool reducedMotion;
  final VoidCallback onBackToHome;

  /// Merender kartu status kosong responsif berisi pesan `Cerita belum siap
  /// dibuka.` dan tombol `Kembali ke Beranda Anak`.
  @override
  Widget build(BuildContext context) {
    return ResponsiveReadingContainer(
      child: GameCard(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Cerita belum siap dibuka.'),
            const SizedBox(height: 14),
            GameButton(
              label: 'Kembali ke Beranda Anak',
              icon: Icons.home_rounded,
              reducedMotion: reducedMotion,
              onPressed: onBackToHome,
            ),
          ],
        ),
      ),
    );
  }
}
