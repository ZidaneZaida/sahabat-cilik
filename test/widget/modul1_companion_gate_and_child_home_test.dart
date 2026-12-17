import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:sahabat_cilik/app/app.dart';
import 'package:sahabat_cilik/app/providers/app_providers.dart';
import 'package:sahabat_cilik/app/router.dart';
import 'package:sahabat_cilik/app/theme/app_theme.dart';
import 'package:sahabat_cilik/core/widgets/stage/chunky_button.dart';
import 'package:sahabat_cilik/data/local_storage/local_storage_models.dart';
import 'package:sahabat_cilik/data/repositories/local_storage_repository.dart';
import 'package:sahabat_cilik/features/about/about_privacy_page.dart';
import 'package:sahabat_cilik/features/shared/widgets/adult_gate_dialog.dart';
import 'package:sahabat_cilik/features/shared/widgets/companion_bottom_sheet.dart';
import 'package:sahabat_cilik/game_engine/models/grade_track.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Mengatur ukuran viewport fisik dan skala teks uji dengan pembersihan otomatis.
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

/// Memastikan target terlihat di layar lalu mengetuknya dengan aman.
Future<void> _tapVisible(WidgetTester tester, Finder finder) async {
  expect(finder, findsOneWidget);
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// Membaca soal perkalian pada gerbang dewasa lalu mengembalikan jawaban benarnya.
int _readGateCorrectAnswer(WidgetTester tester) {
  final qText = tester
      .widget<Text>(find.byKey(const Key('adult_gate_question')))
      .data!;
  final match = RegExp(r'(\d+)\s*×\s*(\d+)').firstMatch(qText)!;
  return int.parse(match.group(1)!) * int.parse(match.group(2)!);
}

/// Mengetuk salah satu opsi jawaban salah pada gerbang perkalian dewasa.
Future<void> _tapGateWrongOption(WidgetTester tester) async {
  final correct = _readGateCorrectAnswer(tester);
  final wrongBtn = tester
      .widgetList<ChunkyButton>(
        find.descendant(
          of: find.byKey(const Key('adult_gate_dialog')),
          matching: find.byType(ChunkyButton),
        ),
      )
      .firstWhere((btn) => btn.label != '$correct');
  await _tapVisible(tester, find.byKey(wrongBtn.key!));
}

/// Mengetuk opsi jawaban benar pada gerbang perkalian dewasa.
Future<void> _tapGateCorrectOption(WidgetTester tester) async {
  final correct = _readGateCorrectAnswer(tester);
  await _tapVisible(
    tester,
    find.byKey(ValueKey<String>('adult_gate_option_$correct')),
  );
}

/// Memasang aplikasi [SahabatCilikApp] untuk pengujian rute awal [initialLocation]
/// dengan opsi profil lokal awal [withProfile] dan preferensi [reducedMotion].
Future<void> _pumpApp(
  WidgetTester tester, {
  String initialLocation = '/',
  bool withProfile = false,
  bool reducedMotion = false,
}) async {
  SharedPreferences.setMockInitialValues(<String, Object>{});
  final prefs = await SharedPreferences.getInstance();
  final repo = SharedPreferencesStorageRepository.fromPrefs(prefs);
  await repo.saveSettings(
    AppSettings(
      narrationEnabled: false,
      sfxEnabled: false,
      reducedMotion: reducedMotion,
    ),
  );
  if (withProfile) {
    await repo.saveProfile(
      LocalProfile(
        profileId: 'sc_modul1_01',
        avatarId: 'avatar_01',
        gradeTrack: GradeTrack.grade13,
        nickname: 'Sari',
        grade: '2',
        interests: const <String>['membaca'],
        createdAt: DateTime.utc(2026, 12, 13),
      ),
    );
  }
  await tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        ambientAnimationsEnabledProvider.overrideWithValue(false),
        appInitialLocationProvider.overrideWithValue(initialLocation),
      ],
      child: const SahabatCilikApp(),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('Modul 1 — Tes Karakterisasi LandingPage (Gate -> Sheet -> /teacher)', () {
    testWidgets(
      'LandingPage: ketuk tombol pendamping -> jawaban salah tetap di dialog -> batal menutup dialog -> jawaban benar membuka sheet -> ketuk Guru ke /teacher',
      (tester) async {
        _setViewport(tester, const Size(1280, 900));
        await _pumpApp(tester, initialLocation: '/');

        // 1. Buka gerbang perkalian dewasa dari LandingPage.
        await _tapVisible(
          tester,
          find.byKey(const Key('landing_companion_mode_button')),
        );
        expect(find.byKey(const Key('adult_gate_dialog')), findsOneWidget);
        expect(
          find.text('Soal ini untuk orang dewasa ya.'),
          findsOneWidget,
        );

        // 2. Jawaban salah tidak membuka sheet dan memunculkan pesan hangat.
        await _tapGateWrongOption(tester);
        expect(find.byKey(const Key('adult_gate_dialog')), findsOneWidget);
        expect(find.text('Belum tepat. Coba soal baru ya.'), findsOneWidget);
        expect(find.text('Pilih Ruang Pendamping'), findsNothing);

        // 3. Tombol Batal menutup dialog tanpa membuka sheet.
        await _tapVisible(tester, find.byKey(const Key('adult_gate_cancel')));
        expect(find.byKey(const Key('adult_gate_dialog')), findsNothing);
        expect(find.text('Pilih Ruang Pendamping'), findsNothing);

        // 4. Buka kembali lalu jawab benar -> membuka lembar Pilih Ruang Pendamping.
        await _tapVisible(
          tester,
          find.byKey(const Key('landing_companion_mode_button')),
        );
        await _tapGateCorrectOption(tester);
        expect(find.byKey(const Key('adult_gate_dialog')), findsNothing);
        expect(find.text('Pilih Ruang Pendamping'), findsOneWidget);
        expect(find.byKey(const Key('companion_sheet_teacher')), findsOneWidget);
        expect(find.byKey(const Key('companion_sheet_parent')), findsOneWidget);
        expect(find.byKey(const Key('companion_sheet_about')), findsOneWidget);

        // 5. Ketuk tile Guru -> navigasi ke /teacher.
        await _tapVisible(
          tester,
          find.byKey(const Key('companion_sheet_teacher')),
        );
        expect(find.text('Panduan Fasilitasi untuk Guru SD'), findsOneWidget);
      },
    );
  });

  group('Modul 1 — Widget Shared (AdultMultiplicationGateDialog & CompanionBottomSheet)', () {
    testWidgets(
      'showAdultMultiplicationGate mengembalikan false saat Batal, tetap terbuka saat salah tanpa tanda silang/merah, dan mengembalikan true saat benar dengan tombol >= 64dp',
      (tester) async {
        _setViewport(tester, const Size(800, 900));
        bool? lastResult;

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              ambientAnimationsEnabledProvider.overrideWithValue(false),
            ],
            child: MaterialApp(
              theme: AppTheme.buildTheme(),
              home: Scaffold(
                body: Builder(
                  builder: (context) => Center(
                    child: ElevatedButton(
                      key: const Key('open_gate_trigger'),
                      onPressed: () async {
                        lastResult = await showAdultMultiplicationGate(context);
                      },
                      child: const Text('Buka Gerbang'),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // 1. Uji Batal -> mengembalikan false.
        await _tapVisible(tester, find.byKey(const Key('open_gate_trigger')));
        expect(find.byType(AdultMultiplicationGateDialog), findsOneWidget);
        expect(find.byIcon(Icons.close), findsNothing);
        expect(find.byIcon(Icons.cancel), findsNothing);

        // Pastikan seluruh tombol opsi & tombol Batal memiliki tinggi >= 64 dp.
        for (final btn in tester.widgetList<ChunkyButton>(
          find.descendant(
            of: find.byKey(const Key('adult_gate_dialog')),
            matching: find.byType(ChunkyButton),
          ),
        )) {
          final size = tester.getSize(find.byKey(btn.key!));
          expect(size.height, greaterThanOrEqualTo(64.0));
        }
        expect(
          tester.getSize(find.byKey(const Key('adult_gate_cancel'))).height,
          greaterThanOrEqualTo(64.0),
        );

        await _tapVisible(tester, find.byKey(const Key('adult_gate_cancel')));
        expect(lastResult, isFalse);

        // 2. Uji jawaban salah lalu jawaban benar -> mengembalikan true.
        await _tapVisible(tester, find.byKey(const Key('open_gate_trigger')));
        await _tapGateWrongOption(tester);
        expect(find.byKey(const Key('adult_gate_dialog')), findsOneWidget);
        expect(find.text('Belum tepat. Coba soal baru ya.'), findsOneWidget);
        expect(find.byIcon(Icons.close), findsNothing);

        await _tapGateCorrectOption(tester);
        expect(find.byKey(const Key('adult_gate_dialog')), findsNothing);
        expect(lastResult, isTrue);
      },
    );

    testWidgets(
      'showCompanionBottomSheet menampilkan 3 CompanionDestinationTile bertarget >= 64dp dan menavigasi ke /teacher, /parent, /about',
      (tester) async {
        _setViewport(tester, const Size(800, 900));
        final visited = <String>[];

        final router = GoRouter(
          initialLocation: '/host',
          routes: [
            GoRoute(
              path: '/host',
              builder: (context, state) => Scaffold(
                body: Center(
                  child: ElevatedButton(
                    key: const Key('open_sheet_trigger'),
                    onPressed: () => showCompanionBottomSheet(context),
                    child: const Text('Buka Lembar'),
                  ),
                ),
              ),
            ),
            GoRoute(
              path: '/teacher',
              builder: (_, _) {
                visited.add('/teacher');
                return const Scaffold(body: Text('Halaman Guru'));
              },
            ),
            GoRoute(
              path: '/parent',
              builder: (_, _) {
                visited.add('/parent');
                return const Scaffold(body: Text('Halaman Orang Tua'));
              },
            ),
            GoRoute(
              path: '/about',
              builder: (_, _) {
                visited.add('/about');
                return const Scaffold(body: Text('Halaman Tentang'));
              },
            ),
          ],
        );

        await tester.pumpWidget(
          MaterialApp.router(
            theme: AppTheme.buildTheme(),
            routerConfig: router,
          ),
        );
        await tester.pumpAndSettle();

        for (final entry in const <({String key, String route, String text})>[
          (
            key: 'companion_sheet_teacher',
            route: '/teacher',
            text: 'Halaman Guru',
          ),
          (
            key: 'companion_sheet_parent',
            route: '/parent',
            text: 'Halaman Orang Tua',
          ),
          (
            key: 'companion_sheet_about',
            route: '/about',
            text: 'Halaman Tentang',
          ),
        ]) {
          await _tapVisible(
            tester,
            find.byKey(const Key('open_sheet_trigger')),
          );
          expect(find.text('Pilih Ruang Pendamping'), findsOneWidget);
          expect(find.byType(CompanionDestinationTile), findsNWidgets(3));
          final tileSize = tester.getSize(find.byKey(Key(entry.key)));
          expect(tileSize.height, greaterThanOrEqualTo(64.0));

          await _tapVisible(tester, find.byKey(Key(entry.key)));
          expect(find.text(entry.text), findsOneWidget);
          expect(visited.last, entry.route);

          router.pop();
          await tester.pumpAndSettle();
        }
      },
    );
  });

  group('Modul 1 — Alur Tombol Area Guru & Orang Tua pada ChildHomePage', () {
    testWidgets(
      'ChildHomePage: tombol >= 64dp, jawaban salah tidak membuka sheet, jawaban benar membuka sheet dan menavigasi ke /teacher, /parent, dan /about tanpa kembali ke LandingPage',
      (tester) async {
        _setViewport(tester, const Size(1280, 900));
        await _pumpApp(
          tester,
          initialLocation: '/child',
          withProfile: true,
        );

        final companionBtnFinder =
            find.byKey(const Key('child_home_companion_switch'));
        expect(companionBtnFinder, findsOneWidget);

        // Verifikasi ukuran target sentuh >= 64 dp.
        final btnSize = tester.getSize(companionBtnFinder);
        expect(btnSize.height, greaterThanOrEqualTo(64.0));
        expect(btnSize.width, greaterThanOrEqualTo(64.0));

        // 1. Ketuk tombol -> membuka gerbang dewasa langsung di ChildHomePage (bukan melompat ke LandingPage).
        await _tapVisible(tester, companionBtnFinder);
        expect(find.byKey(const Key('landing_page_scaffold')), findsNothing);
        expect(find.byKey(const Key('adult_gate_dialog')), findsOneWidget);

        // 2. Jawaban salah -> TIDAK membuka sheet, dialog tetap terbuka.
        await _tapGateWrongOption(tester);
        expect(find.byKey(const Key('adult_gate_dialog')), findsOneWidget);
        expect(find.text('Belum tepat. Coba soal baru ya.'), findsOneWidget);
        expect(find.text('Pilih Ruang Pendamping'), findsNothing);

        // 3. Jawaban benar -> membuka sheet -> ketuk Guru -> /teacher.
        await _tapGateCorrectOption(tester);
        expect(find.text('Pilih Ruang Pendamping'), findsOneWidget);
        await _tapVisible(
          tester,
          find.byKey(const Key('companion_sheet_teacher')),
        );
        expect(find.text('Panduan Fasilitasi untuk Guru SD'), findsOneWidget);

        // Kembali -> mendarat kembali di ChildHomePage (bukan LandingPage).
        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(companionBtnFinder, findsOneWidget);
        expect(find.byKey(const Key('landing_page_scaffold')), findsNothing);

        // 4. Buka lagi -> jawab benar -> ketuk Orang Tua -> /parent.
        await _tapVisible(tester, companionBtnFinder);
        await _tapGateCorrectOption(tester);
        expect(find.text('Pilih Ruang Pendamping'), findsOneWidget);
        await _tapVisible(
          tester,
          find.byKey(const Key('companion_sheet_parent')),
        );
        expect(
          find.text('Panduan Pendampingan Orang Tua & Wali'),
          findsOneWidget,
        );

        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(companionBtnFinder, findsOneWidget);

        // 5. Buka lagi -> jawab benar -> ketuk Tentang & Privasi -> /about.
        await _tapVisible(tester, companionBtnFinder);
        await _tapGateCorrectOption(tester);
        expect(find.text('Pilih Ruang Pendamping'), findsOneWidget);
        await _tapVisible(
          tester,
          find.byKey(const Key('companion_sheet_about')),
        );
        expect(
          find.text(AboutPrivacyPage.contentValidationStatusLabel),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'ChildHomePage dengan reducedMotion=true bebas overflow di 360x640 (tombol >= 64dp) dan alur gerbang dewasa + lembar pendamping bebas overflow di viewport ponsel 390x844',
      (tester) async {
        // 1. ChildHomePage sendiri bebas overflow di 360x640 dengan reducedMotion=true.
        _setViewport(tester, const Size(360, 640));
        await _pumpApp(
          tester,
          initialLocation: '/child',
          withProfile: true,
          reducedMotion: true,
        );
        expect(tester.takeException(), isNull);

        final companionBtnFinder =
            find.byKey(const Key('child_home_companion_switch'));
        await tester.ensureVisible(companionBtnFinder);
        await tester.pumpAndSettle();
        expect(
          tester.getSize(companionBtnFinder).height,
          greaterThanOrEqualTo(64.0),
        );

        // 2. Alur gerbang dewasa & lembar pendamping pada ponsel 390x844 bebas overflow.
        _setViewport(tester, const Size(390, 844));
        await tester.pumpAndSettle();

        await _tapVisible(tester, companionBtnFinder);
        expect(find.byKey(const Key('adult_gate_dialog')), findsOneWidget);
        expect(tester.takeException(), isNull);

        await _tapGateCorrectOption(tester);
        expect(find.text('Pilih Ruang Pendamping'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
