import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme/app_theme.dart';

/// Kembali ke halaman sebelumnya jika *navigation stack* tersedia,
/// atau arahkan ke [fallbackRoute] dengan aman bila *stack* kosong
/// (misalnya setelah *direct URL refresh* di Flutter Web).
void popOrGo(BuildContext context, String fallbackRoute) {
  if (context.canPop()) {
    context.pop();
  } else {
    context.go(fallbackRoute);
  }
}

/// Tombol **Kembali** eksplisit di `AppBar` dengan *fallback* aman ke halaman induk.
/// Menggunakan `BackButton` standar Material di dalam area sentuh `64×64 dp`
/// agar ramah jari anak SD dan terdeteksi otomatis oleh *screen reader* maupun
/// `tester.pageBack()`.
class SafeBackButton extends StatelessWidget {
  /// Membuat tombol kembali [SafeBackButton] dengan rute cadangan [fallbackRoute].
  const SafeBackButton({
    super.key,
    required this.fallbackRoute,
  });

  final String fallbackRoute;

  /// Membangun `BackButton` di dalam hit-box transparan `64×64 dp`.
  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: AppMetrics.minTouchTarget,
      height: AppMetrics.minTouchTarget,
      child: Center(
        child: BackButton(
          style: IconButton.styleFrom(
            minimumSize: const Size(
              AppMetrics.minTouchTarget,
              AppMetrics.minTouchTarget,
            ),
          ),
          onPressed: () => popOrGo(context, fallbackRoute),
        ),
      ),
    );
  }
}

/// Tombol **Kembali** 3D bundar mengambang untuk layar bermain *full-bleed*
/// tanpa `AppBar` kotak, tetap menggunakan `BackButton` agar 100% aksesibel,
/// memiliki cincin fokus keyboard WCAG 2.2 AA, dan kompatibel dengan `tester.pageBack()`.
class FloatingBackHudButton extends StatefulWidget {
  const FloatingBackHudButton({
    super.key,
    required this.fallbackRoute,
  });

  final String fallbackRoute;

  @override
  State<FloatingBackHudButton> createState() => _FloatingBackHudButtonState();
}

class _FloatingBackHudButtonState extends State<FloatingBackHudButton> {
  bool _isFocused = false;

  @override
  Widget build(BuildContext context) {
    return Focus(
      canRequestFocus: false,
      onFocusChange: (focused) {
        if (_isFocused != focused) {
          setState(() => _isFocused = focused);
        }
      },
      child: Container(
        constraints: const BoxConstraints(
          minHeight: AppMetrics.minTouchTarget,
          minWidth: AppMetrics.minTouchTarget,
        ),
        decoration: BoxDecoration(
          color: AppColors.surface,
          shape: BoxShape.circle,
          border: Border.all(
            color: _isFocused ? AppColors.textPrimary : AppColors.primary,
            width: _isFocused ? 2.4 : 1.8,
          ),
          boxShadow: [
            if (_isFocused) ...const [
              BoxShadow(
                color: AppColors.textPrimary,
                spreadRadius: 4.5,
                blurRadius: 0,
              ),
              BoxShadow(
                color: AppColors.goldBright,
                spreadRadius: 2.5,
                blurRadius: 0,
              ),
            ],
            BoxShadow(
              color: AppColors.primary.withValues(alpha: 0.35),
              offset: const Offset(0, 3),
              blurRadius: 0,
            ),
          ],
        ),
        child: BackButton(
          color: AppColors.primary,
          onPressed: () => popOrGo(context, widget.fallbackRoute),
        ),
      ),
    );
  }
}
