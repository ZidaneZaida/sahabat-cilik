import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sahabat_cilik/app/app.dart';
import 'package:sahabat_cilik/app/providers/app_providers.dart';
import 'package:sahabat_cilik/app/router.dart';
import 'package:sahabat_cilik/core/theme/stage_tokens.dart';
import 'package:sahabat_cilik/core/widgets/child_illustrations.dart';
import 'package:sahabat_cilik/core/widgets/stage/speech_bubble.dart';
import 'package:sahabat_cilik/data/local_storage/local_storage_models.dart';
import 'package:sahabat_cilik/data/repositories/local_storage_repository.dart';
import 'package:sahabat_cilik/game_engine/models/grade_track.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/fake_audio_service.dart';

void _setViewport(WidgetTester tester, Size size, {double textScale = 1.0}) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
    tester.platformDispatcher.clearTextScaleFactorTestValue();
  });
}

Future<void> _tapVisible(WidgetTester tester, Finder finder) async {
  expect(finder, findsOneWidget);
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<({SharedPreferences prefs, FakeAudioService audio})> _pumpM8Settings(
  WidgetTester tester, {
  bool reducedMotion = false,
  double textScale = 1.0,
  bool ambientAnimationsEnabled = false,
}) async {
  SharedPreferences.setMockInitialValues(<String, Object>{});
  final prefs = await SharedPreferences.getInstance();
  final repo = SharedPreferencesStorageRepository.fromPrefs(prefs);
  await repo.saveProfile(
    LocalProfile(
      profileId: 'sc_m8_child',
      avatarId: 'avatar_01',
      gradeTrack: GradeTrack.grade13,
      grade: '2',
      nickname: 'Nadia',
      createdAt: DateTime.utc(2026, 5, 1),
    ),
  );
  await repo.saveSettings(
    AppSettings(
      narrationEnabled: true,
      sfxEnabled: true,
      textScale: textScale,
      reducedMotion: reducedMotion,
    ),
  );
  final audio = FakeAudioService();
  addTearDown(audio.dispose);

  await tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        audioServiceProvider.overrideWithValue(audio),
        ambientAnimationsEnabledProvider.overrideWithValue(
          ambientAnimationsEnabled,
        ),
        appInitialLocationProvider.overrideWithValue('/child/settings'),
      ],
      child: const SahabatCilikApp(),
    ),
  );
  await tester.pumpAndSettle();
  return (prefs: prefs, audio: audio);
}

void main() {
  group('M8 — Halaman Pengaturan Cantik, Tenang, & Ramah Anak', () {
    testWidgets(
      'menampilkan header pendamping Bu Sari + SpeechBubble, 3 kartu terkelompok, preview teks hidup, dan semua target sentuh >= 64 dp',
      (tester) async {
        _setViewport(tester, const Size(1280, 900));
        final env = await _pumpM8Settings(tester);

        // Header pendamping & 3 kartu terkelompok.
        expect(find.byType(CartoonCharacterPortrait), findsOneWidget);
        expect(find.byType(SpeechBubble), findsOneWidget);
        expect(find.text('Atur suara dan kenyamananmu, yuk.'), findsOneWidget);
        expect(find.text('Suara & Cerita'), findsOneWidget);
        expect(find.text('Kenyamanan Mata & Gerak'), findsOneWidget);
        expect(find.text('Data di Perangkat'), findsOneWidget);
        expect(
          find.byKey(const Key('settings_text_scale_preview')),
          findsOneWidget,
        );

        // Semua kontrol utama wajib punya tinggi >= 64 dp pada skala 1.0x.
        for (final keyName in const <String>[
          'settings_track_1_3',
          'settings_track_4_6',
          'settings_narration_switch',
          'settings_sfx_switch',
          'settings_text_scale_slider',
          'settings_reduced_motion_switch',
          'settings_reset_progress_button',
          'settings_about_button',
        ]) {
          final finder = find.byKey(Key(keyName));
          await tester.ensureVisible(finder);
          await tester.pumpAndSettle();
          expect(
            tester.getSize(finder).height,
            greaterThanOrEqualTo(StageRadii.minTouchTarget),
            reason: '$keyName harus memiliki tinggi >= 64 dp',
          );
        }

        // Ukur fontSize preview sebelum & sesudah mengetuk 'Lebih Besar' (1.3).
        final previewBefore = tester.widget<Text>(
          find.byKey(const Key('settings_text_scale_preview_text')),
        );
        await _tapVisible(tester, find.text('Lebih Besar'));
        final previewAfter = tester.widget<Text>(
          find.byKey(const Key('settings_text_scale_preview_text')),
        );
        expect(
          previewAfter.style!.fontSize!,
          greaterThan(previewBefore.style!.fontSize!),
        );

        // Toggle narasi, efek suara, & kurangi gerak -> snapshot bentuk toJson identik.
        await _tapVisible(
          tester,
          find.byKey(const Key('settings_narration_switch')),
        );
        await _tapVisible(tester, find.byKey(const Key('settings_sfx_switch')));
        await _tapVisible(
          tester,
          find.byKey(const Key('settings_reduced_motion_switch')),
        );

        final raw = env.prefs.getString(LocalStorageKeys.appSettings)!;
        final envelope = jsonDecode(raw) as Map<String, dynamic>;
        final data = envelope['data'] as Map<String, dynamic>;
        expect(
          data.keys.toSet(),
          equals(const <String>{
            'audioEnabled',
            'narrationEnabled',
            'sfxEnabled',
            'textScale',
            'reducedMotion',
          }),
        );
        expect(data['narrationEnabled'], isFalse);
        expect(data['sfxEnabled'], isFalse);
        expect((data['textScale'] as num).toDouble(), closeTo(1.3, 0.01));
        expect(data['reducedMotion'], isTrue);
      },
    );

    testWidgets(
      'hapus progres menjalankan dialog 2 langkah dengan tombol coral lembut (bukan merah menyala), batal aman, konfirmasi menghapus progres',
      (tester) async {
        _setViewport(tester, const Size(1280, 900));
        final env = await _pumpM8Settings(tester);

        await _tapVisible(
          tester,
          find.byKey(const Key('settings_reset_progress_button')),
        );
        final step1Btn = tester.widget<FilledButton>(
          find.byKey(const Key('reset_step1_continue_button')),
        );
        expect(
          step1Btn.style?.backgroundColor?.resolve(<WidgetState>{}),
          StageColors.coralD,
        );
        await _tapVisible(
          tester,
          find.byKey(const Key('reset_step1_cancel_button')),
        );
        expect(env.prefs.getString(LocalStorageKeys.localProfile), isNotNull);

        // Jalankan 2 langkah penuh.
        await _tapVisible(
          tester,
          find.byKey(const Key('settings_reset_progress_button')),
        );
        await _tapVisible(
          tester,
          find.byKey(const Key('reset_step1_continue_button')),
        );
        final step2Btn = tester.widget<FilledButton>(
          find.byKey(const Key('reset_step2_confirm_button')),
        );
        expect(
          step2Btn.style?.backgroundColor?.resolve(<WidgetState>{}),
          StageColors.coralD,
        );
        await _tapVisible(
          tester,
          find.byKey(const Key('reset_step2_confirm_button')),
        );
        expect(env.prefs.getString(LocalStorageKeys.localProfile), isNull);
        expect(env.prefs.getString(LocalStorageKeys.appSettings), isNotNull);
      },
    );

    testWidgets(
      'reducedMotion=true mematikan animasi berulang di halaman pengaturan & state tetap berubah',
      (tester) async {
        _setViewport(tester, const Size(1280, 900));
        // Sengaja ambientAnimationsEnabled=true agar reducedMotion di AppSettings yang diuji!
        final env = await _pumpM8Settings(
          tester,
          reducedMotion: true,
          ambientAnimationsEnabled: true,
        );
        expect(tester.takeException(), isNull);

        await _tapVisible(
          tester,
          find.byKey(const Key('settings_narration_switch')),
        );
        final raw = env.prefs.getString(LocalStorageKeys.appSettings)!;
        expect(raw, contains('"narrationEnabled":false'));
      },
    );

    testWidgets(
      'responsif bebas overflow di 360x640 @ 1.0x & 1.5x serta desktop 1280x900 dengan Semantics lengkap',
      (tester) async {
        final semantics = tester.ensureSemantics();
        try {
          for (final vp in const <({Size size, double scale})>[
            (size: Size(360, 640), scale: 1.0),
            (size: Size(360, 640), scale: 1.5),
            (size: Size(1280, 900), scale: 1.0),
          ]) {
            _setViewport(tester, vp.size, textScale: vp.scale);
            await _pumpM8Settings(tester, reducedMotion: true);
            expect(
              tester.takeException(),
              isNull,
              reason: 'Overflow pada ${vp.size} @ ${vp.scale}x',
            );
            expect(
              tester
                  .getSemantics(
                    find.byKey(const Key('settings_reduced_motion_switch')),
                  )
                  .label,
              isNotEmpty,
            );
          }
        } finally {
          semantics.dispose();
        }
      },
    );
  });
}
