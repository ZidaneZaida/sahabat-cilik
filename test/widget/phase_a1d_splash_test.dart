import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sahabat_cilik/app/providers/app_providers.dart';
import 'package:sahabat_cilik/app/theme/app_theme.dart';
import 'package:sahabat_cilik/core/widgets/micro_splash_overlay.dart';
import 'package:sahabat_cilik/data/local_storage/local_storage_models.dart';
import 'package:sahabat_cilik/data/repositories/local_storage_repository.dart';
import 'package:sahabat_cilik/game_engine/models/grade_track.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Mengatur ukuran viewport fisik [size] dan skala teks [textScale] untuk tes,
/// lalu meresetnya otomatis saat tes selesai.
void _setViewport(
  WidgetTester tester,
  Size size, {
  double textScale = 1.0,
}) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
    tester.platformDispatcher.clearTextScaleFactorTestValue();
  });
}

/// Menyiapkan `SharedPreferences` lokal uji dengan nama panggilan opsional
/// [nickname] dan pengaturan [reducedMotion].
Future<SharedPreferences> _createPrefs({
  String? nickname,
  bool reducedMotion = false,
}) async {
  SharedPreferences.setMockInitialValues(<String, Object>{});
  final prefs = await SharedPreferences.getInstance();
  final repo = SharedPreferencesStorageRepository.fromPrefs(prefs);
  if (nickname != null) {
    await repo.saveProfile(
      LocalProfile(
        profileId: 'qa_a1d_splash',
        avatarId: 'avatar_01',
        gradeTrack: GradeTrack.grade13,
        nickname: nickname,
        createdAt: DateTime.utc(2026, 12, 8),
      ),
    );
  }
  await repo.saveSettings(
    AppSettings(
      narrationEnabled: false,
      sfxEnabled: false,
      textScale: 1.0,
      reducedMotion: reducedMotion,
    ),
  );
  return prefs;
}

/// Memompa [MicroSplashOverlay] di atas sebuah layar tombol uji untuk
/// memverifikasi kemunculan, durasi, perilaku `reducedMotion`, serta
/// pembebasan interaksi setelah *fade-out*.
Future<void> _pumpSplashHost(
  WidgetTester tester, {
  required SharedPreferences prefs,
  bool ambientEnabled = true,
  bool disableOsAnimations = false,
  VoidCallback? onUnderlyingTap,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        ambientAnimationsEnabledProvider.overrideWithValue(ambientEnabled),
      ],
      child: MaterialApp(
        theme: AppTheme.buildTheme(),
        home: MediaQuery(
          data: MediaQueryData(
            size: tester.view.physicalSize / tester.view.devicePixelRatio,
            disableAnimations: disableOsAnimations,
            textScaler: TextScaler.linear(
              tester.platformDispatcher.textScaleFactor,
            ),
          ),
          child: Stack(
            children: [
              Scaffold(
                body: Center(
                  child: FilledButton(
                    key: const Key('underlying_action_button'),
                    onPressed: onUnderlyingTap ?? () {},
                    child: const Text('Tombol Di Bawah Splash'),
                  ),
                ),
              ),
              const Positioned.fill(
                child: MicroSplashOverlay(),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Menjalankan rangkaian pengujian Fase A-1d untuk [MicroSplashOverlay].
void main() {
  group('Fase A-1d — Living Micro-Splash Overlay', () {
    testWidgets(
      'Splash muncul dengan sapaan personal, awan bergerak, lalu menghilang setelah 1500 ms + 300 ms fade-out',
      (tester) async {
        _setViewport(tester, const Size(360, 640));
        final prefs = await _createPrefs(
          nickname: 'Sahabat Bintang',
          reducedMotion: false,
        );
        var tappedUnderlying = false;

        await _pumpSplashHost(
          tester,
          prefs: prefs,
          ambientEnabled: true,
          onUnderlyingTap: () => tappedUnderlying = true,
        );
        // Biarkan FutureProvider membaca profil lokal dan awan mulai bergerak.
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));

        expect(find.byKey(const Key('micro_splash_overlay')), findsOneWidget);
        expect(find.text('Halo, Sahabat Bintang!'), findsOneWidget);
        expect(find.byType(TextField), findsNothing);

        // Pastikan awan kiri & kanan benar-benar bergeser pada mode animasi normal.
        final leftCloud = tester.widget<Transform>(
          find.byKey(const Key('micro_splash_left_cloud')),
        );
        final rightCloud = tester.widget<Transform>(
          find.byKey(const Key('micro_splash_right_cloud')),
        );
        expect(leftCloud.transform.getTranslation().x, lessThan(0.0));
        expect(rightCloud.transform.getTranslation().x, greaterThan(0.0));

        // Setelah melewati 1500 ms tampil + 300 ms fade-out, overlay harus menghilang penuh.
        await tester.pump(const Duration(milliseconds: 1100));
        await tester.pump(const Duration(milliseconds: 350));
        await tester.pump();

        expect(find.byKey(const Key('micro_splash_overlay')), findsNothing);

        // Interaksi pada layar di bawah tidak terblokir setelah fade-out.
        await tester.tap(find.byKey(const Key('underlying_action_button')));
        await tester.pump();
        expect(tappedUnderlying, isTrue);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Sapaan default "Halo, Sahabat Cilik!" tampil ketika profil belum memiliki nama panggilan',
      (tester) async {
        _setViewport(tester, const Size(1280, 800));
        final prefs = await _createPrefs(reducedMotion: false);

        await _pumpSplashHost(
          tester,
          prefs: prefs,
          ambientEnabled: true,
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));

        expect(find.byKey(const Key('micro_splash_overlay')), findsOneWidget);
        expect(find.text('Halo, Sahabat Cilik!'), findsOneWidget);

        // Selesaikan splash secara bersih sebelum tes berakhir.
        await tester.pump(const Duration(milliseconds: 1800));
        await tester.pump();
        expect(find.byKey(const Key('micro_splash_overlay')), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'reducedMotion=true melewati animasi geser awan (statis) dan menghilang setelah 500 ms',
      (tester) async {
        _setViewport(tester, const Size(360, 640));
        final prefs = await _createPrefs(reducedMotion: true);

        await _pumpSplashHost(
          tester,
          prefs: prefs,
          ambientEnabled: true,
          disableOsAnimations: true,
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));

        expect(find.byKey(const Key('micro_splash_overlay')), findsOneWidget);

        // Pada reducedMotion=true, tidak ada animasi geser pada awan kiri & kanan.
        final leftCloud = tester.widget<Transform>(
          find.byKey(const Key('micro_splash_left_cloud')),
        );
        final rightCloud = tester.widget<Transform>(
          find.byKey(const Key('micro_splash_right_cloud')),
        );
        expect(leftCloud.transform.getTranslation().x, equals(0.0));
        expect(rightCloud.transform.getTranslation().x, equals(0.0));

        // Setelah total > 500 ms, overlay statis otomatis menghilang.
        await tester.pump(const Duration(milliseconds: 350));
        await tester.pump();
        expect(find.byKey(const Key('micro_splash_overlay')), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Splash pada 360x640 dengan TextScaler.linear(1.5) bebas overflow',
      (tester) async {
        _setViewport(tester, const Size(360, 640), textScale: 1.5);
        final prefs = await _createPrefs(
          nickname: 'Sahabat Pelangi',
          reducedMotion: true,
        );

        await _pumpSplashHost(
          tester,
          prefs: prefs,
          ambientEnabled: false,
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));

        expect(find.byKey(const Key('micro_splash_overlay')), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.pumpAndSettle();
        expect(find.byKey(const Key('micro_splash_overlay')), findsNothing);
      },
    );
  });
}
