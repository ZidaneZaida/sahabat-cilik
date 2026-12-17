import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/widgets/micro_splash_overlay.dart';
import 'providers/app_providers.dart';
import 'router.dart';
import 'theme/app_theme.dart';

/// Root widget aplikasi Sahabat Cilik yang menghubungkan `go_router`,
/// tema aksesibel WCAG AA, preferensi skala teks lokal (`AppSettings.textScale`),
/// serta overlay singkat [MicroSplashOverlay] di atas rute aktif tanpa memutus
/// *deep-link*.
class SahabatCilikApp extends ConsumerWidget {
  /// Membuat widget root aplikasi Sahabat Cilik.
  const SahabatCilikApp({super.key});

  /// Membangun `MaterialApp.router` dengan penggabungan skala teks lokal dan
  /// pemasangan [MicroSplashOverlay] di atas layar rute aktif.
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);
    final settings = ref.watch(appStateProvider).value?.settings;
    final userScale = settings?.textScale ?? 1.0;

    return MaterialApp.router(
      title: 'Sahabat Cilik',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.buildTheme(),
      routerConfig: router,
      builder: (context, child) {
        final mediaQuery = MediaQuery.of(context);
        final combinedScale =
            (mediaQuery.textScaler.scale(1.0) * userScale).clamp(1.0, 1.8);
        return MediaQuery(
          data: mediaQuery.copyWith(
            textScaler: TextScaler.linear(combinedScale),
          ),
          child: Stack(
            children: [
              child ?? const SizedBox.shrink(),
              const Positioned.fill(
                child: MicroSplashOverlay(),
              ),
            ],
          ),
        );
      },
    );
  }
}
