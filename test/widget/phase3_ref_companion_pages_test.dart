import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sahabat_cilik/app/app.dart';
import 'package:sahabat_cilik/app/providers/app_providers.dart';
import 'package:sahabat_cilik/app/router.dart';
import 'package:sahabat_cilik/core/widgets/stage/character_stage.dart';
import 'package:sahabat_cilik/core/widgets/stage/companion_stage_frame.dart';
import 'package:sahabat_cilik/core/widgets/stage/stage_shell.dart';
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

/// Memasang [SahabatCilikApp] langsung pada rute Ruang Pendamping [location].
Future<void> _pumpCompanion(
  WidgetTester tester, {
  required String location,
  bool reducedMotion = false,
}) async {
  SharedPreferences.setMockInitialValues(<String, Object>{});
  final prefs = await SharedPreferences.getInstance();
  await SharedPreferencesStorageRepository.fromPrefs(prefs).saveSettings(
    AppSettings(
      narrationEnabled: false,
      sfxEnabled: false,
      reducedMotion: reducedMotion,
    ),
  );
  await tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        ambientAnimationsEnabledProvider.overrideWithValue(false),
        appInitialLocationProvider.overrideWithValue(location),
      ],
      child: const SahabatCilikApp(),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('FASE 3 — Ruang Pendamping (Area Orang Tua & Area Guru)', () {
    testWidgets(
      'Area Orang Tua (/parent) tampil dalam CompanionStageFrame dengan Bu Sari (Desktop) & CompanionTipBox serta bebas TextField',
      (tester) async {
        _setViewport(tester, const Size(1280, 900));
        await _pumpCompanion(tester, location: '/parent');

        expect(find.byType(StageShell), findsOneWidget);
        expect(find.byType(CompanionStageFrame), findsOneWidget);
        expect(find.byType(CharacterStage), findsOneWidget);
        expect(find.byKey(const Key('parent_quick_tip_box')), findsOneWidget);
        expect(find.byType(TextField), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Area Guru (/teacher) tampil dalam CompanionStageFrame dengan Bu Sari (Desktop), Papan Proyektor, & CompanionTipBox',
      (tester) async {
        _setViewport(tester, const Size(1280, 900));
        await _pumpCompanion(tester, location: '/teacher');

        expect(find.byType(StageShell), findsOneWidget);
        expect(find.byType(CompanionStageFrame), findsOneWidget);
        expect(find.byType(CharacterStage), findsOneWidget);
        expect(find.byKey(const Key('teacher_quick_tip_box')), findsOneWidget);
        expect(find.byType(TextField), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Responsif 360x640 @ TextScaler 1.5x dengan reducedMotion=true: Area Orang Tua & Area Guru bebas overflow',
      (tester) async {
        _setViewport(tester, const Size(360, 640), textScale: 1.5);
        await _pumpCompanion(tester, location: '/parent', reducedMotion: true);
        expect(find.byType(CharacterStage), findsNothing);
        expect(tester.takeException(), isNull);

        await _pumpCompanion(tester, location: '/teacher', reducedMotion: true);
        expect(find.byType(CharacterStage), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
