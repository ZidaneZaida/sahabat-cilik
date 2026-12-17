import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sahabat_cilik/app/app.dart';
import 'package:sahabat_cilik/app/providers/app_providers.dart';
import 'package:sahabat_cilik/app/router.dart';
import 'package:sahabat_cilik/app/theme/app_theme.dart';
import 'package:sahabat_cilik/data/local_storage/local_storage_models.dart';
import 'package:sahabat_cilik/data/repositories/local_storage_repository.dart';
import 'package:sahabat_cilik/features/parent/parent_corner_page.dart';
import 'package:sahabat_cilik/features/teacher/teacher_corner_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Mengatur ukuran viewport uji [size] dengan `devicePixelRatio = 1.0` dan
/// faktor skala teks [textScale], lalu meresetnya otomatis pada `addTearDown`.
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

/// Menyiapkan `SharedPreferences` lokal uji dengan pengaturan [reducedMotion]
/// dan [textScale] tanpa menyentuh backend.
Future<SharedPreferences> _createPrefs({
  bool reducedMotion = false,
  double textScale = 1.0,
}) async {
  SharedPreferences.setMockInitialValues(<String, Object>{});
  final prefs = await SharedPreferences.getInstance();
  final repo = SharedPreferencesStorageRepository.fromPrefs(prefs);
  await repo.saveSettings(
    AppSettings(
      narrationEnabled: false,
      sfxEnabled: false,
      textScale: textScale,
      reducedMotion: reducedMotion,
    ),
  );
  return prefs;
}

/// Memompa satu halaman [page] terisolasi di dalam `ProviderScope` dan
/// `MaterialApp` dengan tema resmi `AppTheme`.
Future<void> _pumpPage(
  WidgetTester tester,
  Widget page, {
  bool reducedMotion = true,
  double textScale = 1.0,
}) async {
  final prefs = await _createPrefs(
    reducedMotion: reducedMotion,
    textScale: textScale,
  );
  await tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        ambientAnimationsEnabledProvider.overrideWithValue(false),
      ],
      child: MaterialApp(
        theme: AppTheme.buildTheme(),
        home: MediaQuery(
          data: MediaQueryData(
            size: tester.view.physicalSize / tester.view.devicePixelRatio,
            textScaler: TextScaler.linear(textScale),
          ),
          child: page,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// Mengetuk elemen [finder] setelah menggulir agar terlihat di viewport.
Future<void> _tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// Menjalankan seluruh skenario verifikasi Fase A-3 (Gerbang Dewasa 2 detik,
/// Hybrid Layout `/parent`, Hybrid Layout `/teacher` + Papan Diskusi Proyektor,
/// aksesibilitas `1,5×`, `reducedMotion`, dan 0 `TextField`).
void main() {
  group('Fase A-3 — Gerbang Dewasa, Parent Corner, & Teacher Corner Hybrid', () {
    testWidgets(
      'Gerbang Dewasa Tahan 2 Detik: ketuk singkat ditolak, tahan 2 detik membuka menu pendamping (termasuk reducedMotion)',
      (tester) async {
        for (final reducedMotion in <bool>[false, true]) {
          _setViewport(tester, const Size(1280, 1000));
          final prefs = await _createPrefs(reducedMotion: reducedMotion);
          await tester.pumpWidget(
            ProviderScope(
              key: ValueKey<String>('home_gate_$reducedMotion'),
              overrides: [
                sharedPreferencesProvider.overrideWithValue(prefs),
                ambientAnimationsEnabledProvider.overrideWithValue(false),
                appInitialLocationProvider.overrideWithValue('/home'),
              ],
              child: const SahabatCilikApp(),
            ),
          );
          await tester.pumpAndSettle();

          final gateBtn = find.byKey(const Key('home_companion_guide_button'));
          await tester.ensureVisible(gateBtn);
          await tester.pumpAndSettle();
          expect(find.text('Tahan untuk Orang Tua / Guru'), findsOneWidget);
          expect(tester.getSize(gateBtn).height, greaterThanOrEqualTo(48.0));

          // 1. Tekan singkat (500 ms) tidak boleh membuka menu pendamping.
          final center = tester.getCenter(gateBtn);
          final shortGesture = await tester.startGesture(center);
          await tester.pump(const Duration(milliseconds: 500));
          expect(find.text('Menahan 2 detik...'), findsOneWidget);
          await shortGesture.up();
          await tester.pumpAndSettle();

          expect(find.byKey(const Key('companion_sheet_teacher')), findsNothing);
          expect(
            find.textContaining('Tahan tombol selama 2 detik'),
            findsOneWidget,
          );

          // 2. Tahan penuh 2 detik membuka panel navigasi Orang Tua / Guru.
          final holdGesture = await tester.startGesture(center);
          await tester.pump(const Duration(milliseconds: 2100));
          await holdGesture.up();
          await tester.pumpAndSettle();

          expect(
            find.byKey(const Key('companion_sheet_teacher')),
            findsOneWidget,
          );
          expect(
            find.byKey(const Key('companion_sheet_parent')),
            findsOneWidget,
          );
          expect(find.byKey(const Key('companion_sheet_about')), findsOneWidget);
          expect(tester.takeException(), isNull);
        }
      },
    );

    testWidgets(
      'Parent Corner Hybrid Layout: 3 kartu aksi membuka BottomSheet bergulir, ringkasan /about tampil, & 0 TextField',
      (tester) async {
        _setViewport(tester, const Size(360, 640));
        await _pumpPage(tester, const ParentCornerPage());

        expect(find.text('Panduan Pendampingan Orang Tua & Wali'), findsOneWidget);
        expect(find.byKey(const Key('parent_action_chat_5min')), findsOneWidget);
        expect(find.byKey(const Key('parent_action_say_avoid')), findsOneWidget);
        expect(
          find.byKey(const Key('parent_action_local_trail')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('parent_open_about_button')),
          findsOneWidget,
        );
        expect(find.byType(TextField), findsNothing);
        expect(find.byType(TextFormField), findsNothing);

        // Buka BottomSheet Kartu Obrolan 5 Menit.
        await _tapVisible(
          tester,
          find.byKey(const Key('parent_action_chat_5min')),
        );
        expect(find.byKey(const Key('parent_sheet_chat_5min')), findsOneWidget);
        expect(find.textContaining('Cuaca Hati Bima'), findsOneWidget);
        Navigator.of(
          tester.element(find.byKey(const Key('parent_sheet_chat_5min'))),
        ).pop();
        await tester.pumpAndSettle();

        // Buka BottomSheet Katakan Ini / Hindari Ini.
        await _tapVisible(
          tester,
          find.byKey(const Key('parent_action_say_avoid')),
        );
        expect(find.byKey(const Key('parent_sheet_say_avoid')), findsOneWidget);
        expect(find.textContaining('Katakan Ini'), findsWidgets);
        expect(find.textContaining('Hindari Ini'), findsWidgets);
        Navigator.of(
          tester.element(find.byKey(const Key('parent_sheet_say_avoid'))),
        ).pop();
        await tester.pumpAndSettle();

        // Buka BottomSheet Jejak Belajar Lokal.
        await _tapVisible(
          tester,
          find.byKey(const Key('parent_action_local_trail')),
        );
        expect(
          find.byKey(const Key('parent_sheet_local_trail')),
          findsOneWidget,
        );
        expect(find.textContaining('Jalur Kelas Aktif'), findsOneWidget);
        expect(find.byType(TextField), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Teacher Corner Hybrid Layout: jargon akademis hanya di BottomSheet Panduan Fasilitasi & Papan Proyektor merender teks besar',
      (tester) async {
        _setViewport(tester, const Size(1280, 800));
        await _pumpPage(tester, const TeacherCornerPage());

        // Jargon akademis TIDAK boleh muncul di body utama.
        expect(find.textContaining('LO-01'), findsNothing);
        expect(find.textContaining('LO-08'), findsNothing);
        expect(find.textContaining('Bandura'), findsNothing);
        expect(find.byType(TextField), findsNothing);

        // Buka BottomSheet Panduan Fasilitasi -> jargon akademis tampil di sini.
        await _tapVisible(
          tester,
          find.byKey(const Key('teacher_action_facilitation_guide')),
        );
        expect(
          find.byKey(const Key('teacher_sheet_facilitation_guide')),
          findsOneWidget,
        );
        expect(find.textContaining('LO-01'), findsOneWidget);
        expect(find.textContaining('Bandura'), findsOneWidget);
        Navigator.of(
          tester.element(
            find.byKey(const Key('teacher_sheet_facilitation_guide')),
          ),
        ).pop();
        await tester.pumpAndSettle();

        // Buka Papan Diskusi Proyektor layar penuh & navigasi slide 1 -> 2 -> 3.
        await _tapVisible(
          tester,
          find.byKey(const Key('teacher_open_projector_button')),
        );
        expect(
          find.byKey(const Key('teacher_projector_dialog')),
          findsOneWidget,
        );

        final headlineWidget = tester.widget<Text>(
          find.byKey(const Key('projector_headline_text')),
        );
        expect(headlineWidget.style?.fontSize, greaterThanOrEqualTo(26.0));
        expect(find.textContaining('1 / 3'), findsOneWidget);

        await _tapVisible(tester, find.byKey(const Key('projector_next_button')));
        expect(find.textContaining('2 / 3'), findsOneWidget);

        await _tapVisible(tester, find.byKey(const Key('projector_next_button')));
        expect(find.textContaining('3 / 3'), findsOneWidget);

        final closeBtn = find.byKey(const Key('projector_close_button'));
        expect(tester.getSize(closeBtn).height, greaterThanOrEqualTo(48.0));
        await _tapVisible(tester, closeBtn);
        expect(find.byKey(const Key('teacher_projector_dialog')), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Aksesibilitas 360x640 @ TextScaler.linear(1.5): /parent, /teacher, BottomSheet, & Proyektor bebas overflow',
      (tester) async {
        _setViewport(tester, const Size(360, 640), textScale: 1.5);
        await _pumpPage(tester, const ParentCornerPage(), textScale: 1.5);
        await _tapVisible(
          tester,
          find.byKey(const Key('parent_action_chat_5min')),
        );
        expect(find.byKey(const Key('parent_sheet_chat_5min')), findsOneWidget);
        expect(tester.takeException(), isNull);

        _setViewport(tester, const Size(360, 640), textScale: 1.5);
        await _pumpPage(tester, const TeacherCornerPage(), textScale: 1.5);
        expect(tester.takeException(), isNull);
        await _tapVisible(
          tester,
          find.byKey(const Key('teacher_open_projector_button')),
        );
        expect(
          find.byKey(const Key('teacher_projector_dialog')),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      },
    );
  });
}
