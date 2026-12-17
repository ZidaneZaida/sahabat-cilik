import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sahabat_cilik/app/providers/app_providers.dart';
import 'package:sahabat_cilik/app/theme/app_theme.dart';
import 'package:sahabat_cilik/data/local_storage/local_storage_models.dart';
import 'package:sahabat_cilik/data/repositories/local_storage_repository.dart';
import 'package:sahabat_cilik/features/child/story_player/story_player_page.dart';
import 'package:sahabat_cilik/game_engine/models/grade_track.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Mengatur ukuran viewport fisik [size] dan skala teks [textScale], lalu
/// mengembalikannya otomatis pada `addTearDown`.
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

/// Membuat `SharedPreferences` uji berisi profil dan checkpoint pada
/// [gradeTrack] serta [nodeId] target untuk langsung membuka panggung cerita.
Future<SharedPreferences> _createSeededPrefs({
  required GradeTrack gradeTrack,
  required String nodeId,
  bool reducedMotion = true,
  double textScale = 1.0,
}) async {
  SharedPreferences.setMockInitialValues(<String, Object>{});
  final prefs = await SharedPreferences.getInstance();
  final repo = SharedPreferencesStorageRepository.fromPrefs(prefs);
  await repo.saveProfile(
    LocalProfile(
      profileId: 'qa_b1_player',
      avatarId: 'avatar_01',
      gradeTrack: gradeTrack,
      nickname: 'Sahabat Bintang',
      createdAt: DateTime.utc(2026, 12, 8),
    ),
  );
  await repo.saveSettings(
    AppSettings(
      narrationEnabled: false,
      sfxEnabled: false,
      textScale: textScale,
      reducedMotion: reducedMotion,
    ),
  );
  await repo.saveCheckpoint(
    StorySession(
      profileId: 'qa_b1_player',
      episodeId: 'ep01',
      gradeTrack: gradeTrack,
      currentNodeId: nodeId,
      contentVersion: 2,
      updatedAt: DateTime.utc(2026, 12, 8),
    ),
  );
  return prefs;
}

/// Memompa `StoryPlayerPage` langsung pada [gradeTrack] dan [nodeId] dengan
/// kontrol [reducedMotion], [ambientEnabled], dan [textScale].
Future<void> _pumpStoryAtNode(
  WidgetTester tester, {
  required GradeTrack gradeTrack,
  required String nodeId,
  bool reducedMotion = true,
  bool ambientEnabled = false,
  double textScale = 1.0,
}) async {
  final prefs = await _createSeededPrefs(
    gradeTrack: gradeTrack,
    nodeId: nodeId,
    reducedMotion: reducedMotion,
    textScale: textScale,
  );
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
            textScaler: TextScaler.linear(textScale),
          ),
          child: const StoryPlayerPage(episodeId: 'ep01'),
        ),
      ),
    ),
  );
  if (ambientEnabled) {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
  } else {
    await tester.pumpAndSettle();
  }
}

/// Mengetuk elemen [finder] setelah menggulir agar tampak di viewport.
Future<void> _tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// Menjalankan seluruh rangkaian verifikasi Fase B-1 untuk Napas Balon 3 Detik
/// dan Kacamata Empati pada panggung cerita.
void main() {
  group('Fase B-1 — Napas Balon 3 Detik & Kacamata Empati', () {
    testWidgets(
      'Napas Balon muncul pada Cuaca Hati negatif, hilang pada cuaca cerah, dan menampilkan siklus Tarik Napas -> Hembuskan',
      (tester) async {
        // 1. Pada node cuaca negatif (rainy), tombol Napas Balon harus tampil.
        _setViewport(tester, const Size(1280, 900));
        await _pumpStoryAtNode(
          tester,
          gradeTrack: GradeTrack.grade13,
          nodeId: 'ep01_g13_sc01',
          reducedMotion: false,
          ambientEnabled: true,
        );

        final breathBtn = find.byKey(const Key('story_balloon_breath_button'));
        expect(breathBtn, findsOneWidget);
        expect(tester.getSize(breathBtn).height, greaterThanOrEqualTo(48.0));

        await tester.ensureVisible(breathBtn);
        await tester.pump(const Duration(milliseconds: 100));
        await tester.tap(breathBtn);
        await tester.pump(const Duration(milliseconds: 400));

        expect(find.byKey(const Key('balloon_breath_overlay')), findsOneWidget);
        expect(find.text('Tarik Napas...'), findsOneWidget);

        // Setelah melewati 3 detik, fase berpindah ke "Hembuskan...".
        await tester.pump(const Duration(milliseconds: 3200));
        expect(find.text('Hembuskan...'), findsOneWidget);

        // Tombol Selesai (>= 48 dp) menutup overlay secara bersih.
        final doneBtn = find.byKey(const Key('balloon_breath_done_button'));
        expect(tester.getSize(doneBtn).height, greaterThanOrEqualTo(48.0));
        await tester.tap(doneBtn);
        await tester.pump(const Duration(milliseconds: 200));
        expect(find.byKey(const Key('balloon_breath_overlay')), findsNothing);

        // 2. Pada node cuaca positif (partly_sunny), tombol Napas Balon tidak muncul.
        await _pumpStoryAtNode(
          tester,
          gradeTrack: GradeTrack.grade13,
          nodeId: 'ep01_g13_con01_b',
          reducedMotion: true,
          ambientEnabled: false,
        );
        expect(
          find.byKey(const Key('story_balloon_breath_button')),
          findsNothing,
        );
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Napas Balon menjadi statis (skala tetap 1.0 & tanpa ticker berputar) saat reducedMotion=true',
      (tester) async {
        _setViewport(tester, const Size(360, 640));
        await _pumpStoryAtNode(
          tester,
          gradeTrack: GradeTrack.grade13,
          nodeId: 'ep01_g13_sc01',
          reducedMotion: true,
          ambientEnabled: true,
        );

        await _tapVisible(
          tester,
          find.byKey(const Key('story_balloon_breath_button')),
        );
        expect(find.byKey(const Key('balloon_breath_overlay')), findsOneWidget);

        // pumpAndSettle selesai seketika tanpa timeout karena tidak ada animasi berulang.
        final frames = await tester.pumpAndSettle();
        expect(frames, equals(1));

        final scaleTransform = tester.widget<Transform>(
          find.byKey(const Key('balloon_breath_scale')),
        );
        expect(scaleTransform.transform.getMaxScaleOnAxis(), closeTo(1.0, 0.001));
        expect(find.text('Tarik Napas...'), findsOneWidget);

        // Mode statis menyediakan tombol ganti fase yang tenang.
        await _tapVisible(
          tester,
          find.byKey(const Key('balloon_breath_phase_toggle')),
        );
        expect(find.text('Hembuskan...'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Kacamata Empati muncul di node konflik dan menampilkan 3 peran (Bima, Lala, Riko) dengan teks perasaan tepat',
      (tester) async {
        _setViewport(tester, const Size(1280, 900));
        await _pumpStoryAtNode(
          tester,
          gradeTrack: GradeTrack.grade13,
          nodeId: 'ep01_g13_sc01',
          reducedMotion: true,
        );

        final empathyBtn = find.byKey(const Key('story_empathy_lens_button'));
        expect(empathyBtn, findsOneWidget);
        expect(find.text('Lihat Perasaan Teman'), findsOneWidget);
        expect(tester.getSize(empathyBtn).height, greaterThanOrEqualTo(48.0));

        await _tapVisible(tester, empathyBtn);
        expect(
          find.byKey(const Key('empathy_lens_bottom_sheet')),
          findsOneWidget,
        );

        // Tab 1 (default): Korban (Bima).
        expect(find.byKey(const Key('empathy_tab_bima')), findsOneWidget);
        expect(find.byKey(const Key('empathy_tab_lala')), findsOneWidget);
        expect(find.byKey(const Key('empathy_tab_riko')), findsOneWidget);
        expect(
          find.textContaining(
            'Aku merasa sedih dan malu. Aku hanya ingin bermain bersama.',
          ),
          findsOneWidget,
        );

        // Tab 2: Penonton (Lala).
        await _tapVisible(tester, find.byKey(const Key('empathy_tab_lala')));
        expect(
          find.textContaining(
            'Aku takut ikut diejek. Tapi aku ingin menolong Bima.',
          ),
          findsOneWidget,
        );

        // Tab 3: Pelaku (Riko) — tidak membenarkan bullying.
        await _tapVisible(tester, find.byKey(const Key('empathy_tab_riko')));
        expect(
          find.textContaining(
            'Aku ingin terlihat keren di depan teman-teman. Tapi caraku menyakiti Bima. Ini salah.',
          ),
          findsOneWidget,
        );

        // Tutup jurnal & pastikan 0 TextField.
        expect(find.byType(TextField), findsNothing);
        expect(find.byType(TextFormField), findsNothing);
        await _tapVisible(
          tester,
          find.byKey(const Key('empathy_lens_close_button')),
        );
        expect(
          find.byKey(const Key('empathy_lens_bottom_sheet')),
          findsNothing,
        );

        // Node non-konflik (ep01_g13_con01_b) tidak memunculkan tombol Kacamata Empati.
        await _pumpStoryAtNode(
          tester,
          gradeTrack: GradeTrack.grade13,
          nodeId: 'ep01_g13_con01_b',
          reducedMotion: true,
        );
        expect(find.byKey(const Key('story_empathy_lens_button')), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Aksesibilitas 360x640 @ TextScaler.linear(1.5): Napas Balon & Kacamata Empati bebas overflow dan 0 TextField',
      (tester) async {
        _setViewport(tester, const Size(360, 640), textScale: 1.5);
        await _pumpStoryAtNode(
          tester,
          gradeTrack: GradeTrack.grade46,
          nodeId: 'ep01_g46_sc01',
          reducedMotion: true,
          textScale: 1.5,
        );
        expect(find.byType(TextField), findsNothing);
        expect(tester.takeException(), isNull);

        // Buka Napas Balon di 360x640 @ 1.5x.
        await _tapVisible(
          tester,
          find.byKey(const Key('story_balloon_breath_button')),
        );
        expect(find.byKey(const Key('balloon_breath_overlay')), findsOneWidget);
        expect(find.byType(TextField), findsNothing);
        expect(tester.takeException(), isNull);
        await _tapVisible(
          tester,
          find.byKey(const Key('balloon_breath_done_button')),
        );

        // Buka Kacamata Empati di 360x640 @ 1.5x dan uji ketiga tab.
        await _tapVisible(
          tester,
          find.byKey(const Key('story_empathy_lens_button')),
        );
        expect(
          find.byKey(const Key('empathy_lens_bottom_sheet')),
          findsOneWidget,
        );
        await _tapVisible(tester, find.byKey(const Key('empathy_tab_lala')));
        await _tapVisible(tester, find.byKey(const Key('empathy_tab_riko')));
        expect(find.byType(TextField), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
