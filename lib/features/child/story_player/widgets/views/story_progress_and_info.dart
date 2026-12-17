import 'package:flutter/material.dart';

import '../../../../../app/theme/app_theme.dart';
import '../../../../../core/widgets/game_ui.dart';

/// Progress bar bergaya jejak bintang yang selalu disertai label teks dan ikon
/// untuk menunjukkan posisi langkah anak sepanjang episode cerita.
class StarTrailProgressBar extends StatelessWidget {
  /// Membuat widget bilah progres jejak bintang berdasarkan langkah aktif,
  /// total langkah cerita, serta preferensi `reducedMotion`.
  const StarTrailProgressBar({
    super.key,
    required this.currentStep,
    required this.totalSteps,
    required this.reducedMotion,
  });

  final int currentStep;
  final int totalSteps;
  final bool reducedMotion;

  /// Membangun kartu progres dengan label semantik langkah, deretan ikon
  /// bintang, dan bilah kemajuan linier yang menghormati `reducedMotion`.
  @override
  Widget build(BuildContext context) {
    final progress = (currentStep / totalSteps).clamp(0.0, 1.0);
    return Semantics(
      label: 'Progres cerita langkah $currentStep dari $totalSteps',
      child: GameCard(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        borderColor: AppColors.goldBorder,
        backgroundColor: AppColors.surface.withValues(alpha: 0.94),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 6,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.auto_awesome_rounded,
                      color: AppColors.goldText,
                      size: 18,
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        'Jejak Cerita • Langkah $currentStep dari $totalSteps',
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w800,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: List<Widget>.generate(totalSteps, (index) {
                    final stepNumber = index + 1;
                    final reached = stepNumber <= currentStep;
                    final isCurrent = stepNumber == currentStep;
                    return Padding(
                      padding: const EdgeInsets.only(left: 1),
                      child: Icon(
                        reached
                            ? Icons.star_rounded
                            : Icons.star_outline_rounded,
                        size: isCurrent ? 20 : 16,
                        color: reached
                            ? AppColors.goldText
                            : AppColors.textSecondary,
                      ),
                    );
                  }),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: TweenAnimationBuilder<double>(
                tween: Tween<double>(begin: 0, end: progress),
                duration: reducedMotion
                    ? Duration.zero
                    : const Duration(milliseconds: 260),
                curve: Curves.easeOut,
                builder: (context, value, _) {
                  return LinearProgressIndicator(
                    value: value,
                    minHeight: 8,
                    backgroundColor: AppColors.goldSoft,
                    valueColor: const AlwaysStoppedAnimation<Color>(
                      AppColors.goldText,
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Pita pemberitahuan ringkas yang menampilkan informasi pembaruan episode atau
/// peringatan penyimpanan lokal di bagian atas layar pemutar cerita.
class StoryInfoStrip extends StatelessWidget {
  /// Membuat pita informasi dengan teks pesan dan ikon pendamping.
  const StoryInfoStrip({
    super.key,
    required this.message,
    required this.icon,
  });

  final String message;
  final IconData icon;

  /// Merender wadah pita informasi berbingkai aksen bantuan beserta ikon dan
  /// teks pesan yang mudah dibaca.
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.helpSoft,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.helpAccent),
      ),
      child: Row(
        children: [
          Icon(icon, color: AppColors.helpAccent),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w600,
                fontSize: 14,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
