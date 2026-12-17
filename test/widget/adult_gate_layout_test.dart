import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:sahabat_cilik/app/providers/app_providers.dart';
import 'package:sahabat_cilik/app/theme/app_theme.dart';
import 'package:sahabat_cilik/core/widgets/stage/chunky_button.dart';
import 'package:sahabat_cilik/features/shared/widgets/adult_gate_dialog.dart';
import 'package:sahabat_cilik/features/shared/widgets/companion_bottom_sheet.dart';

/// Mengatur ukuran viewport fisik [size] dan skala teks [textScale] untuk tes
/// lalu meresetnya otomatis melalui `addTearDown`.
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

/// Menangkap seluruh pesan `FlutterError` (termasuk `RenderFlex overflowed`)
/// selama aksi [action] berlangsung agar angka overflow dapat dilaporkan jujur.
Future<List<String>> _captureFlutterErrors(
  Future<void> Function() action,
) async {
  final captured = <String>[];
  final prevOnError = FlutterError.onError;
  FlutterError.onError = (details) {
    captured.add(details.exceptionAsString());
  };
  try {
    await action();
  } finally {
    FlutterError.onError = prevOnError;
  }
  return captured;
}

/// Membaca soal perkalian pada gerbang dewasa lalu mengembalikan jawaban benarnya.
int _readGateCorrectAnswer(WidgetTester tester) {
  final qText = tester
      .widget<Text>(find.byKey(const Key('adult_gate_question')))
      .data!;
  final match = RegExp(r'(\d+)\s*×\s*(\d+)').firstMatch(qText)!;
  return int.parse(match.group(1)!) * int.parse(match.group(2)!);
}

/// Menemukan tombol opsi jawaban salah pertama pada gerbang perkalian dewasa.
Key _findWrongOptionKey(WidgetTester tester) {
  final correct = _readGateCorrectAnswer(tester);
  final wrongBtn = tester
      .widgetList<ChunkyButton>(
        find.descendant(
          of: find.byKey(const Key('adult_gate_dialog')),
          matching: find.byType(ChunkyButton),
        ),
      )
      .firstWhere((btn) => btn.label != '$correct');
  return wrongBtn.key!;
}

/// Memasang host minimal ber-`ProviderScope` untuk membuka gerbang dewasa
/// dengan preferensi [reducedMotion].
Future<void> _pumpGateHost(
  WidgetTester tester, {
  required void Function(bool passed) onResult,
  bool reducedMotion = false,
}) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pumpAndSettle();
  await tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      overrides: [
        ambientAnimationsEnabledProvider.overrideWithValue(false),
      ],
      child: MaterialApp(
        key: UniqueKey(),
        theme: AppTheme.buildTheme(),
        builder: (context, child) {
          final mq = MediaQuery.of(context);
          return MediaQuery(
            data: mq.copyWith(disableAnimations: reducedMotion),
            child: child!,
          );
        },
        home: Scaffold(
          body: Builder(
            builder: (context) => Center(
              child: ElevatedButton(
                key: const Key('trigger_adult_gate'),
                onPressed: () async {
                  final passed = await showAdultMultiplicationGate(context);
                  onResult(passed);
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
}

/// Memasang host minimal ber-`GoRouter` untuk membuka lembar pendamping
/// [showCompanionBottomSheet] dan melacak rute tujuan yang dikunjungi.
Future<GoRouter> _pumpSheetHost(
  WidgetTester tester, {
  required List<String> visitedRoutes,
}) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pumpAndSettle();
  final router = GoRouter(
    initialLocation: '/host',
    routes: [
      GoRoute(
        path: '/host',
        builder: (context, state) => Scaffold(
          body: Center(
            child: ElevatedButton(
              key: const Key('trigger_companion_sheet'),
              onPressed: () => showCompanionBottomSheet(context),
              child: const Text('Buka Lembar'),
            ),
          ),
        ),
      ),
      GoRoute(
        path: '/teacher',
        builder: (_, _) {
          visitedRoutes.add('/teacher');
          return const Scaffold(body: Text('Area Guru'));
        },
      ),
      GoRoute(
        path: '/parent',
        builder: (_, _) {
          visitedRoutes.add('/parent');
          return const Scaffold(body: Text('Area Orang Tua'));
        },
      ),
      GoRoute(
        path: '/about',
        builder: (_, _) {
          visitedRoutes.add('/about');
          return const Scaffold(body: Text('Tentang & Privasi'));
        },
      ),
    ],
  );
  await tester.pumpWidget(
    MaterialApp.router(
      key: UniqueKey(),
      theme: AppTheme.buildTheme(),
      routerConfig: router,
    ),
  );
  await tester.pumpAndSettle();
  return router;
}

void main() {
  group('Modul 1b — Layout & Overflow AdultMultiplicationGateDialog', () {
    testWidgets(
      'AdultMultiplicationGateDialog bebas overflow pada 360x640 skala teks 1.0 dan 1.5, serta melaporkan 2.0 dan landscape 640x360',
      (tester) async {
        final matrix = <({String label, Size size, double scale, bool mustBeZero})>[
          (label: '360x640 @ 1.0x', size: const Size(360, 640), scale: 1.0, mustBeZero: true),
          (label: '360x640 @ 1.5x', size: const Size(360, 640), scale: 1.5, mustBeZero: true),
          (label: '360x640 @ 2.0x', size: const Size(360, 640), scale: 2.0, mustBeZero: false),
          (label: '640x360 @ 1.0x (landscape)', size: const Size(640, 360), scale: 1.0, mustBeZero: false),
          (label: '640x360 @ 1.5x (landscape)', size: const Size(640, 360), scale: 1.5, mustBeZero: false),
          (label: '1280x900 @ 1.0x (desktop muat)', size: const Size(1280, 900), scale: 1.0, mustBeZero: true),
        ];

        final mandatoryFailures = <String>[];

        for (final c in matrix) {
          _setViewport(tester, c.size, textScale: c.scale);
          final errors = await _captureFlutterErrors(() async {
            await _pumpGateHost(tester, onResult: (_) {});
            await tester.tap(find.byKey(const Key('trigger_adult_gate')));
            await tester.pumpAndSettle();
          });

          if (c.mustBeZero && errors.isNotEmpty) {
            mandatoryFailures.add('${c.label}: ${errors.join(" ; ")}');
          }
        }

        expect(
          mandatoryFailures,
          isEmpty,
          reason: 'Gerbang dewasa tidak boleh overflow pada viewport wajib: $mandatoryFailures',
        );
      },
    );

    testWidgets(
      'AdultMultiplicationGateDialog saat muat (1280x900 @ 1.0x) tidak menggulir (maxScrollExtent == 0) dan mempertahankan ukuran tombol >= 64dp',
      (tester) async {
        _setViewport(tester, const Size(1280, 900));
        await _pumpGateHost(tester, onResult: (_) {});
        await tester.tap(find.byKey(const Key('trigger_adult_gate')));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('adult_gate_dialog')), findsOneWidget);
        expect(find.byIcon(Icons.close), findsNothing);
        expect(find.byIcon(Icons.cancel), findsNothing);

        final scrollableFinder = find.descendant(
          of: find.byKey(const Key('adult_gate_dialog')),
          matching: find.byType(Scrollable),
        );
        if (scrollableFinder.evaluate().isNotEmpty) {
          final scrollableState = tester.state<ScrollableState>(scrollableFinder);
          expect(
            scrollableState.position.maxScrollExtent,
            equals(0.0),
            reason: 'Saat dialog sudah muat pada layar besar, scroll tidak boleh aktif',
          );
        }

        for (final btn in tester.widgetList<ChunkyButton>(
          find.descendant(
            of: find.byKey(const Key('adult_gate_dialog')),
            matching: find.byType(ChunkyButton),
          ),
        )) {
          final btnSize = tester.getSize(find.byKey(btn.key!));
          expect(btnSize.width, greaterThanOrEqualTo(64.0));
          expect(btnSize.height, greaterThanOrEqualTo(64.0));
        }
        expect(
          tester.getSize(find.byKey(const Key('adult_gate_cancel'))).height,
          greaterThanOrEqualTo(64.0),
        );
      },
    );

    testWidgets(
      'AdultMultiplicationGateDialog pada 360x640 @ 1.5x dengan reducedMotion=true: tombol jawaban dapat dijangkau via scroll, jawaban salah tidak lulus, jawaban benar mengembalikan true',
      (tester) async {
        _setViewport(tester, const Size(360, 640), textScale: 1.5);
        bool? gateResult;
        await _pumpGateHost(
          tester,
          reducedMotion: true,
          onResult: (passed) => gateResult = passed,
        );

        await tester.tap(find.byKey(const Key('trigger_adult_gate')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('adult_gate_dialog')), findsOneWidget);

        // Pastikan tombol jawaban tetap berukuran >= 64 dp (lebar 104 dp).
        final wrongKey = _findWrongOptionKey(tester);
        final wrongSize = tester.getSize(find.byKey(wrongKey));
        expect(wrongSize.width, greaterThanOrEqualTo(64.0));
        expect(wrongSize.height, greaterThanOrEqualTo(64.0));

        // Gulir agar tombol salah terlihat lalu ketuk -> tidak lulus & pesan hangat muncul.
        await tester.ensureVisible(find.byKey(wrongKey));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(wrongKey));
        await tester.pumpAndSettle();

        expect(gateResult, isNull);
        expect(find.byKey(const Key('adult_gate_dialog')), findsOneWidget);
        expect(find.text('Belum tepat. Coba soal baru ya.'), findsOneWidget);

        // Baca soal baru, gulir agar tombol benar terlihat lalu ketuk -> lulus (true).
        final correct = _readGateCorrectAnswer(tester);
        final correctFinder =
            find.byKey(ValueKey<String>('adult_gate_option_$correct'));
        await tester.ensureVisible(correctFinder);
        await tester.pumpAndSettle();
        await tester.tap(correctFinder);
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('adult_gate_dialog')), findsNothing);
        expect(gateResult, isTrue);
      },
    );

    testWidgets(
      'AdultMultiplicationGateDialog pada landscape 640x360 @ 1.0x: tombol jawaban tetap dapat dijangkau via scroll dan mengembalikan true saat benar',
      (tester) async {
        _setViewport(tester, const Size(640, 360), textScale: 1.0);
        bool? gateResult;
        await _pumpGateHost(
          tester,
          onResult: (passed) => gateResult = passed,
        );

        await tester.tap(find.byKey(const Key('trigger_adult_gate')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('adult_gate_dialog')), findsOneWidget);

        final correct = _readGateCorrectAnswer(tester);
        final correctFinder =
            find.byKey(ValueKey<String>('adult_gate_option_$correct'));
        await tester.ensureVisible(correctFinder);
        await tester.pumpAndSettle();
        await tester.tap(correctFinder);
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('adult_gate_dialog')), findsNothing);
        expect(gateResult, isTrue);
      },
    );
  });

  group('Modul 1b — Layout & Overflow showCompanionBottomSheet', () {
    testWidgets(
      'showCompanionBottomSheet bebas overflow pada 360x640 @ 1.0x & 1.5x, melaporkan 2.0x & landscape 640x360, serta semua 3 tile tetap dapat dijangkau (>= 64dp)',
      (tester) async {
        final matrix = <({String label, Size size, double scale, bool mustBeZero})>[
          (label: '360x640 @ 1.0x', size: const Size(360, 640), scale: 1.0, mustBeZero: true),
          (label: '360x640 @ 1.5x', size: const Size(360, 640), scale: 1.5, mustBeZero: true),
          (label: '360x640 @ 2.0x', size: const Size(360, 640), scale: 2.0, mustBeZero: false),
          (label: '640x360 @ 1.0x (landscape)', size: const Size(640, 360), scale: 1.0, mustBeZero: false),
          (label: '640x360 @ 1.5x (landscape)', size: const Size(640, 360), scale: 1.5, mustBeZero: false),
        ];

        final mandatoryFailures = <String>[];

        for (final c in matrix) {
          _setViewport(tester, c.size, textScale: c.scale);
          final visited = <String>[];
          final errors = await _captureFlutterErrors(() async {
            await _pumpSheetHost(tester, visitedRoutes: visited);
            await tester.tap(find.byKey(const Key('trigger_companion_sheet')));
            await tester.pumpAndSettle();

            // Pastikan ketiga tile dapat digulir & berukuran >= 64 dp.
            for (final keyName in const <String>[
              'companion_sheet_teacher',
              'companion_sheet_parent',
              'companion_sheet_about',
            ]) {
              final tileFinder = find.byKey(Key(keyName));
              await tester.ensureVisible(tileFinder);
              await tester.pumpAndSettle();
              expect(
                tester.getSize(tileFinder).height,
                greaterThanOrEqualTo(64.0),
              );
            }
          });

          if (c.mustBeZero && errors.isNotEmpty) {
            mandatoryFailures.add('${c.label}: ${errors.join(" ; ")}');
          }
        }

        expect(
          mandatoryFailures,
          isEmpty,
          reason: 'Lembar pendamping tidak boleh overflow pada viewport wajib: $mandatoryFailures',
        );
      },
    );
  });
}
