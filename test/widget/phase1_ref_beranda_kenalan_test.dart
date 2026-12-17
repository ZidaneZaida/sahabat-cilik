import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sahabat_cilik/app/app.dart';
import 'package:sahabat_cilik/app/providers/app_providers.dart';
import 'package:sahabat_cilik/app/router.dart';
import 'package:sahabat_cilik/core/widgets/stage/balloon_button.dart';
import 'package:sahabat_cilik/core/widgets/stage/character_stage.dart';
import 'package:sahabat_cilik/core/widgets/stage/chunky_button.dart';
import 'package:sahabat_cilik/core/widgets/stage/speech_bubble.dart';
import 'package:sahabat_cilik/core/widgets/stage/stage_shell.dart';
import 'package:sahabat_cilik/core/widgets/stage/sticky_card.dart';
import 'package:sahabat_cilik/data/local_storage/local_storage_models.dart';
import 'package:sahabat_cilik/data/repositories/local_storage_repository.dart';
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

/// Memastikan target terlihat lalu mengetuknya dengan aman.
Future<void> _tapVisible(WidgetTester tester, Finder finder) async {
  expect(finder, findsOneWidget);
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// Memasang [SahabatCilikApp] dengan [initialLocation] dan opsi [reducedMotion].
Future<SharedPreferences> _pumpApp(
  WidgetTester tester, {
  String initialLocation = '/',
  bool reducedMotion = false,
}) async {
  SharedPreferences.setMockInitialValues(<String, Object>{});
  final prefs = await SharedPreferences.getInstance();
  await SharedPreferencesStorageRepository.fromPrefs(prefs).saveSettings(
    AppSettings(
      narrationEnabled: true,
      sfxEnabled: true,
      reducedMotion: reducedMotion,
    ),
  );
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
  return prefs;
}

void main() {
  group('FASE 1 — BERANDA & KENALAN (Referensi HTML Native Flutter)', () {
    testWidgets(
      'BERANDA menampilkan panggung, Lala, SpeechBubble, MAIN YUK!, tombol mute, target >= 64dp, dan gerbang perkalian dewasa (salah -> soal baru, benar -> Ruang Pendamping)',
      (tester) async {
        _setViewport(tester, const Size(1280, 900));
        final prefs = await _pumpApp(tester, initialLocation: '/');

        // Komponen utama Beranda sesuai referensi HTML.
        expect(find.byType(StageShell), findsOneWidget);
        expect(find.byType(CharacterStage), findsOneWidget);
        expect(find.byType(SpeechBubble), findsOneWidget);
        expect(find.text('Halo! Mau main sama aku?'), findsOneWidget);
        expect(find.text('MAIN YUK!'), findsOneWidget);
        expect(
          find.text('100% offline · tanpa akun · tanpa iklan'),
          findsOneWidget,
        );

        // Verifikasi seluruh target sentuh utama >= 64 dp.
        for (final keyName in const <String>[
          'landing_mute_button',
          'landing_companion_mode_button',
          'landing_child_mode_button',
        ]) {
          final size = tester.getSize(find.byKey(Key(keyName)));
          expect(
            size.height,
            greaterThanOrEqualTo(64.0),
            reason: '$keyName harus memiliki tinggi >= 64 dp',
          );
        }

        // Toggle tombol bisu menyimpan perubahan suara ke AppSettings.
        await _tapVisible(tester, find.byKey(const Key('landing_mute_button')));
        expect(
          prefs.getString(LocalStorageKeys.appSettings),
          contains('"sfxEnabled":false'),
        );

        // Buka gerbang perkalian dewasa.
        await _tapVisible(
          tester,
          find.byKey(const Key('landing_companion_mode_button')),
        );
        expect(find.byKey(const Key('adult_gate_dialog')), findsOneWidget);
        expect(
          find.text('Soal ini untuk orang dewasa ya.'),
          findsOneWidget,
        );

        // Uji jawaban SALAH -> tampil pesan hangat & soal tetap terbuka.
        final q1Text = tester
            .widget<Text>(find.byKey(const Key('adult_gate_question')))
            .data!;
        final m1 = RegExp(r'(\d+)\s*×\s*(\d+)').firstMatch(q1Text)!;
        final correct1 = int.parse(m1.group(1)!) * int.parse(m1.group(2)!);
        final wrongBtn = tester
            .widgetList<ChunkyButton>(
              find.descendant(
                of: find.byKey(const Key('adult_gate_dialog')),
                matching: find.byType(ChunkyButton),
              ),
            )
            .firstWhere((b) => b.label != '$correct1');
        await _tapVisible(tester, find.byKey(wrongBtn.key!));
        expect(find.text('Belum tepat. Coba soal baru ya.'), findsOneWidget);
        expect(find.byKey(const Key('adult_gate_dialog')), findsOneWidget);

        // Uji jawaban BENAR -> membuka lembar Pilih Ruang Pendamping.
        final q2Text = tester
            .widget<Text>(find.byKey(const Key('adult_gate_question')))
            .data!;
        final m2 = RegExp(r'(\d+)\s*×\s*(\d+)').firstMatch(q2Text)!;
        final correct2 = int.parse(m2.group(1)!) * int.parse(m2.group(2)!);
        await _tapVisible(
          tester,
          find.byKey(ValueKey<String>('adult_gate_option_$correct2')),
        );
        expect(find.text('Pilih Ruang Pendamping'), findsOneWidget);
      },
    );

    testWidgets(
      'KENALAN menampilkan Bu Sari, StickyCard, tepat 6 balon Kelas 1–6 (2x3), tombol Lanjut nonaktif sebelum pilih balon, dan simpan profil grade 5 -> Jalur Kelas 4–6 SD tanpa gender',
      (tester) async {
        _setViewport(tester, const Size(1280, 900));
        final prefs = await _pumpApp(
          tester,
          initialLocation: '/child/onboarding',
        );

        expect(find.byType(StageShell), findsOneWidget);
        expect(find.byType(CharacterStage), findsOneWidget);
        expect(find.byType(StickyCard), findsOneWidget);
        expect(
          find.text('Halo! Aku Bu Sari. Siapa panggilanmu?'),
          findsOneWidget,
        );
        expect(find.text('Kamu kelas berapa?'), findsOneWidget);
        expect(find.byType(BalloonButton), findsNWidgets(6));
        for (var g = 1; g <= 6; g++) {
          expect(find.byKey(Key('class_balloon_$g')), findsOneWidget);
        }

        // Tombol Lanjut HARUS nonaktif (onPressed == null) sebelum memilih kelas.
        final submitBefore = tester.widget<ChunkyButton>(
          find.byKey(const Key('onboarding_submit_button')),
        );
        expect(submitBefore.onPressed, isNull);

        // Ketik nama panggilan & pilih Balon Kelas 5 (jalur Kelas 4–6 SD).
        await tester.enterText(
          find.byKey(const Key('onboarding_nickname_input')),
          'Lala Ceria!',
        );
        await tester.pumpAndSettle();
        await _tapVisible(tester, find.byKey(const Key('class_balloon_5')));

        final submitAfter = tester.widget<ChunkyButton>(
          find.byKey(const Key('onboarding_submit_button')),
        );
        expect(submitAfter.onPressed, isNotNull);

        // Simpan dan verifikasi mendarat di Beranda Anak + jalur 4–6 + 0 gender.
        await _tapVisible(
          tester,
          find.byKey(const Key('onboarding_submit_button')),
        );
        expect(find.text('Halo, Lala Ceria!'), findsOneWidget);
        expect(find.text('Jalur Kelas 4–6 SD'), findsOneWidget);

        final rawProfile = prefs.getString(LocalStorageKeys.localProfile);
        expect(rawProfile, isNotNull);
        expect(rawProfile!.toLowerCase(), isNot(contains('gender')));
        final data = (jsonDecode(rawProfile) as Map<String, dynamic>)['data']
            as Map<String, dynamic>;
        expect(data['grade'], '5');
        expect(data['gradeTrack'], 'grade_4_6');
        expect(data['nickname'], 'Lala Ceria');
      },
    );

    testWidgets(
      'Responsif & Aksesibilitas: 360x640 @ TextScaler 1.5x dengan reducedMotion=true bebas overflow pada BERANDA & KENALAN',
      (tester) async {
        _setViewport(tester, const Size(360, 640), textScale: 1.5);
        await _pumpApp(tester, initialLocation: '/', reducedMotion: true);
        expect(tester.takeException(), isNull);

        await _tapVisible(
          tester,
          find.byKey(const Key('landing_child_mode_button')),
        );
        expect(find.byKey(const Key('child_onboarding_scaffold')), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
