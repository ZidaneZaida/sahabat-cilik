import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:sahabat_cilik/app/providers/app_providers.dart';
import 'package:sahabat_cilik/core/widgets/game_ui.dart';
import 'package:sahabat_cilik/data/local_storage/local_storage_models.dart';
import 'package:sahabat_cilik/data/repositories/local_storage_repository.dart';
import 'package:sahabat_cilik/features/child/onboarding/child_onboarding_page.dart';
import 'package:sahabat_cilik/features/garden/presentation/garden_page.dart';
import 'package:sahabat_cilik/game_engine/models/grade_track.dart';
import 'package:sahabat_cilik/game_engine/models/story_node.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FailingWriteKeyValueStore implements KeyValueStore {
  _FailingWriteKeyValueStore(this._inner);
  final KeyValueStore _inner;

  @override
  String? getString(String key) => _inner.getString(key);

  @override
  Future<bool> setString(String key, String value) async => false;

  @override
  Future<bool> remove(String key) => _inner.remove(key);
}

Future<void> _tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<SharedPreferences> _seedProfileAndGarden({
  required Set<String> unlockedIds,
  List<PlacedSticker> placed = const <PlacedSticker>[],
  bool reducedMotion = false,
}) async {
  SharedPreferences.setMockInitialValues(<String, Object>{});
  final prefs = await SharedPreferences.getInstance();
  final repo = SharedPreferencesStorageRepository.fromPrefs(prefs);
  await repo.saveProfile(
    LocalProfile(
      profileId: 'sc_garden_widget',
      avatarId: 'avatar_01',
      gradeTrack: GradeTrack.grade13,
      nickname: 'Nadia',
      createdAt: DateTime.utc(2026, 12, 1),
    ),
  );
  await repo.saveSettings(AppSettings(reducedMotion: reducedMotion));
  await repo.saveGardenState(
    GardenState(
      unlockedStickerIds: unlockedIds,
      placedStickers: placed,
    ),
  );
  return prefs;
}

void main() {
  group('GardenPage — Taman Sahabatku Interaktif, Aksesibel, & Responsif', () {
    testWidgets(
      'Direct URL refresh (/child/garden) tanpa profil lewat GoRouter aktual aman & CTA Onboarding berjalan',
      (tester) async {
        SharedPreferences.setMockInitialValues(<String, Object>{});
        final prefs = await SharedPreferences.getInstance();
        final router = GoRouter(
          initialLocation: '/child/garden',
          routes: [
            GoRoute(
              path: '/child/garden',
              builder: (context, state) => const GardenPage(),
            ),
            GoRoute(
              path: '/child/onboarding',
              builder: (context, state) => const ChildOnboardingPage(),
            ),
            GoRoute(
              path: '/',
              builder: (context, state) => const Scaffold(body: Text('Beranda')),
            ),
          ],
        );
        addTearDown(router.dispose);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              sharedPreferencesProvider.overrideWithValue(prefs),
              ambientAnimationsEnabledProvider.overrideWithValue(false),
            ],
            child: MaterialApp.router(routerConfig: router),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Yuk Siapkan Profilmu Dulu!'), findsOneWidget);
        await _tapVisible(
          tester,
          find.byKey(const Key('garden_no_profile_onboarding_cta')),
        );
        expect(find.byKey(const Key('child_onboarding_scaffold')), findsOneWidget);
        expect(find.text('Kamu kelas berapa?'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Dual Interaction: tempel via tap, pindah via drag & kontrol geser aksesibel, '
      'balon pesan ramah, stiker terkunci, langit pelangi saat 4/4 terpasang, & Rapikan',
      (tester) async {
        tester.view.physicalSize = const Size(900, 820);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final prefs = await _seedProfileAndGarden(
          unlockedIds: const <String>{GardenStickerCatalog.kucingSekolahId},
        );
        final repo = SharedPreferencesStorageRepository.fromPrefs(prefs);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              sharedPreferencesProvider.overrideWithValue(prefs),
              ambientAnimationsEnabledProvider.overrideWithValue(false),
            ],
            child: const MaterialApp(home: GardenPage()),
          ),
        );
        await tester.pumpAndSettle();

        // 1. Ketuk stiker terkunci -> pesan penyemangat konkret (no shame).
        await _tapVisible(
          tester,
          find.byKey(const Key('garden_tray_sticker_pelangi_sekolah')),
        );
        expect(
          find.textContaining('Rakit Kalimat Berani di Episode 01'),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('garden_placed_sticker_pelangi_sekolah')),
          findsNothing,
        );

        // 2. Ketuk stiker terbuka (Kucing Sekolah) -> terpasang di kanvas & balon pesan muncul.
        await _tapVisible(
          tester,
          find.byKey(const Key('garden_tray_sticker_kucing_sekolah')),
        );
        expect(
          find.byKey(const Key('garden_placed_sticker_kucing_sekolah')),
          findsOneWidget,
        );
        final totalCatalog = GardenStickerCatalog.all.length;
        expect(find.text('1/$totalCatalog'), findsOneWidget);
        expect(
          find.textContaining('Meong! Kucing Sekolah senang main bersamamu!'),
          findsOneWidget,
        );

        // 3. Kontrol aksesibel keyboard/non-drag: geser kanan & atas -> koordinat berubah & tersimpan.
        final beforeMove = (await repo.readGardenState())
            .data!
            .placedById(GardenStickerCatalog.kucingSekolahId)!;
        await _tapVisible(
          tester,
          find.byKey(const Key('garden_move_right_button')),
        );
        await _tapVisible(
          tester,
          find.byKey(const Key('garden_move_up_button')),
        );
        final afterNudge = (await repo.readGardenState())
            .data!
            .placedById(GardenStickerCatalog.kucingSekolahId)!;
        expect(afterNudge.x, greaterThan(beforeMove.x));
        expect(afterNudge.y, lessThan(beforeMove.y));

        // 4. Seret (drag) stiker di kanvas -> posisi terbarui & tersimpan.
        await tester.drag(
          find.byKey(const Key('garden_placed_sticker_kucing_sekolah')),
          const Offset(80, -40),
        );
        await tester.pumpAndSettle();
        final afterDrag = (await repo.readGardenState())
            .data!
            .placedById(GardenStickerCatalog.kucingSekolahId)!;
        expect(afterDrag.x, greaterThan(afterNudge.x));

        // 5. Ketuk tombol "Simpan ke Laci" -> stiker kembali ke laci (0/4).
        await _tapVisible(
          tester,
          find.byKey(const Key('garden_remove_sticker_button')),
        );
        expect(
          find.byKey(const Key('garden_placed_sticker_kucing_sekolah')),
          findsNothing,
        );
        expect(find.text('0/$totalCatalog'), findsOneWidget);

        // 6. Uji seret dari Laci ke Kanvas (Draggable -> DragTarget).
        final trayCenter = tester.getCenter(
          find.byKey(const Key('garden_tray_sticker_kucing_sekolah')),
        );
        final canvasCenter = tester.getCenter(
          find.byKey(const Key('garden_canvas_drop_area')),
        );
        await tester.drag(
          find.byKey(const Key('garden_tray_sticker_kucing_sekolah')),
          canvasCenter - trayCenter,
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('garden_placed_sticker_kucing_sekolah')),
          findsOneWidget,
        );
        expect(find.text('1/$totalCatalog'), findsOneWidget);
      },
    );

    testWidgets(
      'Semua 4 stiker terpasang mengubah langit ke HeartWeather.rainbow dan Rapikan mengembalikan ke laci',
      (tester) async {
        tester.view.physicalSize = const Size(900, 820);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final prefs = await _seedProfileAndGarden(
          unlockedIds: GardenStickerCatalog.allowedIds,
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              sharedPreferencesProvider.overrideWithValue(prefs),
              ambientAnimationsEnabledProvider.overrideWithValue(false),
            ],
            child: const MaterialApp(home: GardenPage()),
          ),
        );
        await tester.pumpAndSettle();

        // Awalnya langit partlySunny.
        expect(
          tester.widget<AtmosphericStageLayer>(find.byType(AtmosphericStageLayer)).heartWeather,
          HeartWeather.partlySunny,
        );

        for (final info in GardenStickerCatalog.all) {
          await _tapVisible(tester, find.byKey(Key('garden_tray_${info.id}')));
        }

        final totalCatalog = GardenStickerCatalog.all.length;
        expect(find.text('$totalCatalog/$totalCatalog'), findsOneWidget);
        expect(
          find.textContaining('Pelangi muncul di Taman Sahabatku!'),
          findsOneWidget,
        );
        expect(
          tester.widget<AtmosphericStageLayer>(find.byType(AtmosphericStageLayer)).heartWeather,
          HeartWeather.rainbow,
        );

        // Rapikan -> batal -> stiker tetap terpasang semua.
        await _tapVisible(tester, find.byKey(const Key('garden_tidy_button')));
        await _tapVisible(
          tester,
          find.byKey(const Key('garden_tidy_cancel_button')),
        );
        expect(find.text('$totalCatalog/$totalCatalog'), findsOneWidget);

        // Rapikan -> konfirmasi -> semua kembali ke laci, koleksi tetap terbuka semua.
        await _tapVisible(tester, find.byKey(const Key('garden_tidy_button')));
        await _tapVisible(
          tester,
          find.byKey(const Key('garden_tidy_confirm_button')),
        );
        expect(find.text('0/$totalCatalog'), findsOneWidget);
        expect(
          find.textContaining('$totalCatalog/$totalCatalog Terbuka'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'Keyboard fisik (CallbackShortcuts: ArrowRight, ArrowUp, Delete) dan kegagalan tulis storage (EC-005) aman',
      (tester) async {
        tester.view.physicalSize = const Size(900, 820);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final prefs = await _seedProfileAndGarden(
          unlockedIds: GardenStickerCatalog.allowedIds,
          placed: <PlacedSticker>[
            PlacedSticker(
              stickerId: GardenStickerCatalog.kucingSekolahId,
              x: 0.30,
              y: 0.66,
            ),
          ],
        );
        final repo = SharedPreferencesStorageRepository.fromPrefs(prefs);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              sharedPreferencesProvider.overrideWithValue(prefs),
              ambientAnimationsEnabledProvider.overrideWithValue(false),
            ],
            child: const MaterialApp(home: GardenPage()),
          ),
        );
        await tester.pumpAndSettle();

        // Ketuk stiker agar terfokus (InkWell.focusNode.requestFocus), lalu kirim tombol panah fisik & Delete.
        await _tapVisible(
          tester,
          find.byKey(const Key('garden_placed_sticker_kucing_sekolah')),
        );

        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await tester.pumpAndSettle();
        final afterRight = (await repo.readGardenState())
            .data!
            .placedById(GardenStickerCatalog.kucingSekolahId)!;
        expect(afterRight.x, greaterThan(0.30));

        await tester.sendKeyEvent(LogicalKeyboardKey.delete);
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('garden_placed_sticker_kucing_sekolah')),
          findsNothing,
        );

        // Uji kegagalan tulis (StorageWriteResult.failed) -> banner ramah muncul, 0 crash.
        final failingRepo = SharedPreferencesStorageRepository(
          _FailingWriteKeyValueStore(SharedPreferencesKeyValueStore(prefs)),
        );
        await tester.pumpWidget(
          ProviderScope(
            key: UniqueKey(),
            overrides: [
              sharedPreferencesProvider.overrideWithValue(prefs),
              localStorageRepositoryProvider.overrideWithValue(failingRepo),
              ambientAnimationsEnabledProvider.overrideWithValue(false),
            ],
            child: const MaterialApp(home: GardenPage()),
          ),
        );
        await tester.pumpAndSettle();

        await _tapVisible(
          tester,
          find.byKey(const Key('garden_tray_sticker_kucing_sekolah')),
        );
        expect(find.byKey(const Key('garden_feedback_banner')), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Kepatuhan reducedMotion, MediaQuery(disableAnimations: true), dan fallback EC-013 stiker rusak',
      (tester) async {
        final prefs = await _seedProfileAndGarden(
          unlockedIds: GardenStickerCatalog.allowedIds,
          placed: <PlacedSticker>[
            PlacedSticker(
              stickerId: GardenStickerCatalog.kucingSekolahId,
              x: 0.3,
              y: 0.6,
            ),
          ],
          reducedMotion: true,
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              sharedPreferencesProvider.overrideWithValue(prefs),
              // Tetap true untuk membuktikan MediaQuery(disableAnimations: true) & reducedMotion menghentikan animasi.
              ambientAnimationsEnabledProvider.overrideWithValue(true),
            ],
            child: const MaterialApp(
              home: MediaQuery(
                data: MediaQueryData(disableAnimations: true),
                child: GardenPage(
                  overrideStickerAssetPaths: <String, String>{
                    GardenStickerCatalog.kucingSekolahId:
                        'assets/images/missing_sticker.png',
                  },
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(
          find.byKey(
            const Key('garden_sticker_fallback_sticker_kucing_sekolah'),
          ),
          findsWidgets,
        );
        // Ketuk stiker saat reducedMotion aktif -> tetap menampilkan pesan & tidak timeout.
        await _tapVisible(
          tester,
          find.byKey(const Key('garden_placed_sticker_kucing_sekolah')),
        );
        expect(
          find.textContaining('Meong! Kucing Sekolah senang main bersamamu!'),
          findsOneWidget,
        );
      },
    );

    Future<void> verifyResponsiveGarden(
      WidgetTester tester, {
      required Size viewportSize,
      required double textScale,
    }) async {
      tester.view.physicalSize = viewportSize;
      tester.view.devicePixelRatio = 1.0;
      tester.platformDispatcher.textScaleFactorTestValue = textScale;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        tester.platformDispatcher.clearTextScaleFactorTestValue();
      });

      final prefs = await _seedProfileAndGarden(
        unlockedIds: GardenStickerCatalog.allowedIds,
        placed: GardenStickerCatalog.all
            .map(
              (s) => PlacedSticker(
                stickerId: s.id,
                x: s.defaultX,
                y: s.defaultY,
              ),
            )
            .toList(growable: false),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            ambientAnimationsEnabledProvider.overrideWithValue(false),
          ],
          child: const MaterialApp(home: GardenPage()),
        ),
      );
      await tester.pumpAndSettle();

      // Pilih 1 stiker agar bilah kontrol aksesibel & balon pesan sama-sama tampil di viewport!
      await _tapVisible(
        tester,
        find.byKey(const Key('garden_placed_sticker_kucing_sekolah')),
      );
      expect(
        find.byKey(const Key('garden_accessible_control_bar')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('garden_feedback_banner')), findsOneWidget);
      expect(tester.takeException(), isNull);
    }

    testWidgets('Bebas overflow pada 360x640 portrait @ textScale 1.3x', (tester) async {
      await verifyResponsiveGarden(
        tester,
        viewportSize: const Size(360, 640),
        textScale: 1.3,
      );
    });

    testWidgets('Bebas overflow pada 640x360 landscape @ textScale 1.3x', (tester) async {
      await verifyResponsiveGarden(
        tester,
        viewportSize: const Size(640, 360),
        textScale: 1.3,
      );
    });

    testWidgets('Bebas overflow pada 1280x800 desktop @ textScale 1.3x', (tester) async {
      await verifyResponsiveGarden(
        tester,
        viewportSize: const Size(1280, 800),
        textScale: 1.3,
      );
    });

    testWidgets('Bebas overflow pada batas maksimum textScale 1.4x (360x640 & 640x360)', (tester) async {
      await verifyResponsiveGarden(
        tester,
        viewportSize: const Size(360, 640),
        textScale: 1.4,
      );
    });

    testWidgets('Bebas overflow pada 640x360 landscape @ textScale 1.4x', (tester) async {
      await verifyResponsiveGarden(
        tester,
        viewportSize: const Size(640, 360),
        textScale: 1.4,
      );
    });
  });
}
