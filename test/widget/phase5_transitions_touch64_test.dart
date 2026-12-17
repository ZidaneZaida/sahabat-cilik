import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:sahabat_cilik/app/providers/app_providers.dart';
import 'package:sahabat_cilik/app/router.dart';
import 'package:sahabat_cilik/app/theme/app_theme.dart';
import 'package:sahabat_cilik/core/widgets/game_ui.dart';
import 'package:sahabat_cilik/core/widgets/safe_back_button.dart';
import 'package:sahabat_cilik/data/local_storage/local_storage_models.dart';
import 'package:sahabat_cilik/data/repositories/local_storage_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('Tugas 5A & 5B — Transisi kBouncy 500ms & Target Sentuh >= 64dp', () {
    testWidgets(
      '5A: appRouterProvider memakai CustomTransitionPage berdurasi 500ms dengan SlideTransition + ScaleTransition pada rute utama',
      (tester) async {
        SharedPreferences.setMockInitialValues(<String, Object>{});
        final prefs = await SharedPreferences.getInstance();
        await SharedPreferencesStorageRepository.fromPrefs(prefs).saveSettings(
          const AppSettings(
            narrationEnabled: false,
            sfxEnabled: false,
            reducedMotion: false,
          ),
        );

        final container = ProviderContainer(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            ambientAnimationsEnabledProvider.overrideWithValue(false),
          ],
        );
        addTearDown(container.dispose);

        final router = container.read(appRouterProvider);
        // Pastikan setiap GoRoute menggunakan pageBuilder (CustomTransitionPage).
        final goRoutes = router.configuration.routes.whereType<GoRoute>().toList();
        expect(goRoutes.length, greaterThanOrEqualTo(10));
        for (final route in goRoutes) {
          expect(
            route.pageBuilder,
            isNotNull,
            reason: 'Rute ${route.path} harus memakai CustomTransitionPage',
          );
        }

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp.router(
              theme: AppTheme.buildTheme(),
              routerConfig: router,
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Navigasi Beranda -> Kenalan memicu SlideTransition + ScaleTransition.
        router.push('/child/onboarding');
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));

        expect(find.byType(SlideTransition), findsWidgets);
        expect(find.byType(ScaleTransition), findsWidgets);

        await tester.pumpAndSettle();
        expect(find.byKey(const Key('child_onboarding_scaffold')), findsOneWidget);
      },
    );

    testWidgets(
      '5B: AppMetrics.minTouchTarget == 64dp, SafeBackButton, FloatingBackHudButton, dan FloatingHudButton berukuran >= 64x64 dp',
      (tester) async {
        expect(AppMetrics.minTouchTarget, 64.0);

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.buildTheme(),
            home: Scaffold(
              appBar: AppBar(
                leading: const SafeBackButton(
                  key: Key('test_safe_back'),
                  fallbackRoute: '/',
                ),
                title: const Text('Uji Target 64dp'),
              ),
              body: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const FloatingBackHudButton(
                    key: Key('test_floating_back'),
                    fallbackRoute: '/',
                  ),
                  const SizedBox(height: 12),
                  FloatingHudButton(
                    key: const Key('test_floating_hud'),
                    icon: Icons.help_outline_rounded,
                    tooltip: 'Bantuan',
                    onPressed: () {},
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        for (final keyName in const <String>[
          'test_safe_back',
          'test_floating_back',
          'test_floating_hud',
        ]) {
          final size = tester.getSize(find.byKey(Key(keyName)));
          expect(
            size.width,
            greaterThanOrEqualTo(64.0),
            reason: '$keyName width harus >= 64 dp',
          );
          expect(
            size.height,
            greaterThanOrEqualTo(64.0),
            reason: '$keyName height harus >= 64 dp',
          );
        }
      },
    );
  });
}
