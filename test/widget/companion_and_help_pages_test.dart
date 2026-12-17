import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sahabat_cilik/app/app.dart';
import 'package:sahabat_cilik/app/providers/app_providers.dart';
import 'package:sahabat_cilik/app/router.dart';
import 'package:sahabat_cilik/app/theme/app_theme.dart';
import 'package:sahabat_cilik/features/about/about_privacy_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _pumpHome(WidgetTester tester, {double textScale = 1.0}) async {
  SharedPreferences.setMockInitialValues(<String, Object>{});
  final prefs = await SharedPreferences.getInstance();
  await tester.pumpWidget(
    MediaQuery(
      data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
      child: ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          ambientAnimationsEnabledProvider.overrideWithValue(false),
          appInitialLocationProvider.overrideWithValue('/home'),
        ],
        child: const SahabatCilikApp(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// Menahan tombol Gerbang Dewasa pada [finder] selama 2 detik hingga lembar
/// navigasi pendamping dewasa terbuka.
Future<void> _holdAdultGate(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  final center = tester.getCenter(finder);
  final gesture = await tester.startGesture(center);
  await tester.pump(const Duration(milliseconds: 2100));
  await gesture.up();
  await tester.pumpAndSettle();
}

void main() {
  group('Teacher Corner, Parent Corner, Bantuan, Tentang/Privasi, & Aksesibilitas',
      () {
    testWidgets('Teacher Corner dapat dibuka tanpa akun & kembali via Back (TC-013)',
        (tester) async {
      await _pumpHome(tester);
      await _holdAdultGate(
        tester,
        find.byKey(const Key('home_companion_guide_button')),
      );
      await _tapVisible(tester, find.byKey(const Key('companion_sheet_teacher')));

      expect(find.text('Panduan Fasilitasi untuk Guru SD'), findsOneWidget);
      // Jargon akademis tidak muncul di body utama; hanya di dalam Bottom Sheet Panduan Fasilitasi.
      expect(find.textContaining('LO-08'), findsNothing);
      expect(find.textContaining('Bandura'), findsNothing);
      expect(find.byType(TextField), findsNothing);

      await _tapVisible(
        tester,
        find.byKey(const Key('teacher_action_facilitation_guide')),
      );
      expect(find.textContaining('LO-08'), findsOneWidget);
      expect(find.textContaining('Bandura'), findsOneWidget);
      Navigator.of(tester.element(find.textContaining('LO-08'))).pop();
      await tester.pumpAndSettle();

      await _tapVisible(
        tester,
        find.byKey(const Key('teacher_action_class_15min')),
      );
      expect(find.textContaining('Cuaca Hati Bima'), findsOneWidget);
      expect(find.textContaining('3 petunjuk'), findsOneWidget);
      Navigator.of(tester.element(find.textContaining('Cuaca Hati Bima'))).pop();
      await tester.pumpAndSettle();

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Ayo Main!'), findsOneWidget);
    });

    testWidgets('Parent Corner dapat dibuka tanpa akun & kembali via Back (TC-014)',
        (tester) async {
      await _pumpHome(tester);
      await _holdAdultGate(
        tester,
        find.byKey(const Key('home_companion_guide_button')),
      );
      await _tapVisible(tester, find.byKey(const Key('companion_sheet_parent')));

      expect(find.text('Panduan Pendampingan Orang Tua & Wali'), findsOneWidget);
      expect(find.byType(TextField), findsNothing);

      await _tapVisible(
        tester,
        find.byKey(const Key('parent_action_local_trail')),
      );
      expect(find.textContaining('Manfaat & Batasan Aplikasi'), findsOneWidget);
      Navigator.of(
        tester.element(find.textContaining('Manfaat & Batasan Aplikasi')),
      ).pop();
      await tester.pumpAndSettle();

      await _tapVisible(
        tester,
        find.byKey(const Key('parent_action_chat_5min')),
      );
      expect(find.textContaining('Cuaca Hati Bima'), findsOneWidget);
      Navigator.of(tester.element(find.textContaining('Cuaca Hati Bima'))).pop();
      await tester.pumpAndSettle();

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Ayo Main!'), findsOneWidget);
    });

    testWidgets(
      'Halaman Aku Butuh Bantuan menampilkan contoh kalimat & 0 form curhat (TC-015)',
      (tester) async {
        await _pumpHome(tester);
        await _tapVisible(tester, find.byKey(const Key('home_help_button')));

        expect(
          find.text('Kamu tidak harus menghadapi ini sendirian.'),
          findsOneWidget,
        );
        expect(find.textContaining('Bu/Pak Guru, tolong'), findsOneWidget);
        expect(
          find.textContaining('Bu/Pak Guru, boleh bicara sebentar?'),
          findsOneWidget,
        );
        expect(find.textContaining('Bisa dengarkan aku?'), findsOneWidget);
        expect(find.textContaining('bukan layanan darurat'), findsOneWidget);
        expect(find.byType(TextField), findsNothing);
        expect(find.byType(TextFormField), findsNothing);

        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(find.text('Ayo Main!'), findsOneWidget);
      },
    );

    testWidgets(
      'Halaman Tentang & Privasi menampilkan label status validasi konten aktual (FR-GEN-004/005)',
      (tester) async {
        await _pumpHome(tester);
        await _holdAdultGate(
          tester,
          find.byKey(const Key('home_companion_guide_button')),
        );
        await _tapVisible(
          tester,
          find.byKey(const Key('companion_sheet_about')),
        );

        expect(
          find.text(AboutPrivacyPage.contentValidationStatusLabel),
          findsOneWidget,
        );
        expect(
          find.textContaining('Penyimpanan 100% Lokal'),
          findsOneWidget,
        );
        expect(
          find.textContaining('Batasan Non-Klinis & Non-Darurat'),
          findsOneWidget,
        );

        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(find.text('Ayo Main!'), findsOneWidget);
      },
    );

    testWidgets(
      'Aksesibilitas: ukuran touch target tombol utama >= 48x48 dp & bebas error saat skala teks 1.3x (TC-020)',
      (tester) async {
        await _pumpHome(tester, textScale: 1.3);

        final playButton = find.byKey(const Key('home_play_cta'));
        final size = tester.getSize(playButton);
        expect(size.height, greaterThanOrEqualTo(AppMetrics.minTouchTarget));
        expect(size.width, greaterThanOrEqualTo(AppMetrics.minTouchTarget));
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Reduced Motion OS mematikan ambient animation meskipun ambientAnimationsEnabledProvider=true (pumpAndSettle aman)',
      (tester) async {
        SharedPreferences.setMockInitialValues(<String, Object>{});
        final prefs = await SharedPreferences.getInstance();
        await tester.pumpWidget(
          MediaQuery(
            data: const MediaQueryData(disableAnimations: true),
            child: ProviderScope(
              overrides: [
                sharedPreferencesProvider.overrideWithValue(prefs),
                appInitialLocationProvider.overrideWithValue('/home'),
                // Sengaja biarkan ambientAnimationsEnabledProvider default (true)!
              ],
              child: const SahabatCilikApp(),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Ayo Main!'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
