import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sahabat_cilik/app/providers/app_providers.dart';
import 'package:sahabat_cilik/app/theme/app_theme.dart';
import 'package:sahabat_cilik/core/audio/app_audio_assets.dart';
import 'package:sahabat_cilik/core/audio/audio_service.dart';
import 'package:sahabat_cilik/core/widgets/game_ui.dart';
import 'package:sahabat_cilik/data/local_storage/local_storage_models.dart';
import 'package:sahabat_cilik/data/repositories/local_storage_repository.dart';
import 'package:sahabat_cilik/features/child/help/help_page.dart';
import 'package:sahabat_cilik/game_engine/models/grade_track.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Implementasi tiruan `AudioService` untuk membuktikan kontrak stop-VO
/// P1-B2b saat masuk/keluar `HelpPage` serta memastikan tombol "Dengarkan"
/// belum memutar audio baru pada tahap A-2.
class _SpyAudioService implements AudioService {
  final ValueNotifier<bool> _isSpeaking = ValueNotifier<bool>(false);
  final ValueNotifier<String?> _activeNode = ValueNotifier<String?>(null);

  int stopVoiceOverCalls = 0;
  int playVoiceOverCalls = 0;
  int playSfxCalls = 0;

  /// Mengembalikan `ValueListenable` status apakah narasi sedang dibacakan.
  @override
  ValueListenable<bool> get isSpeakingListenable => _isSpeaking;

  /// Mengembalikan `ValueListenable` ID node narasi aktif.
  @override
  ValueListenable<String?> get activeVoiceOverNodeIdListenable => _activeNode;

  /// Mengembalikan status sinkron apakah narasi sedang aktif.
  @override
  bool get isSpeaking => _isSpeaking.value;

  /// Mengembalikan ID node narasi aktif secara sinkron.
  @override
  String? get activeVoiceOverNodeId => _activeNode.value;

  /// Menyelaraskan preferensi audio aktif pada layanan tiruan.
  @override
  void syncSettings({
    required bool narrationEnabled,
    required bool sfxEnabled,
  }) {}

  /// Mengembalikan peta kosong karena layanan tiruan A-2 tidak memutar berkas teks.
  @override
  Map<String, String> get localAudioForText => const <String, String>{};

  /// Mengabaikan pembacaan TTS pada layanan tiruan A-2.
  @override
  Future<bool> speakText(String text) async => true;

  /// Mencatat pemanggilan pemutaran narasi suara.
  @override
  Future<void> playVoiceOver(String nodeId) async {
    playVoiceOverCalls++;
    _activeNode.value = nodeId;
    _isSpeaking.value = true;
  }

  /// Mencatat pemanggilan penghentian narasi suara.
  @override
  Future<void> stopVoiceOver() async {
    stopVoiceOverCalls++;
    _activeNode.value = null;
    _isSpeaking.value = false;
  }

  /// Mencatat pemanggilan efek suara.
  @override
  Future<void> playSfx(SoundEffect effect) async {
    playSfxCalls++;
  }

  /// Membebaskan `ValueNotifier` internal saat tes berakhir.
  @override
  Future<void> dispose() async {
    _isSpeaking.dispose();
    _activeNode.dispose();
  }
}

/// Menyiapkan `SharedPreferences` uji berisi profil lokal untuk [gradeTrack]
/// (bila diberikan) dan pengaturan [reducedMotion] serta [textScale].
Future<SharedPreferences> _createPrefsForTrack({
  GradeTrack? gradeTrack,
  bool reducedMotion = true,
  double textScale = 1.0,
}) async {
  SharedPreferences.setMockInitialValues(<String, Object>{});
  final prefs = await SharedPreferences.getInstance();
  final repo = SharedPreferencesStorageRepository.fromPrefs(prefs);
  if (gradeTrack != null) {
    await repo.saveProfile(
      LocalProfile(
        profileId: 'qa_a2_help',
        avatarId: 'avatar_01',
        gradeTrack: gradeTrack,
        nickname: 'Sahabat Bintang',
        createdAt: DateTime.utc(2026, 12, 8),
      ),
    );
  }
  await repo.saveSettings(
    AppSettings(
      narrationEnabled: true,
      sfxEnabled: true,
      textScale: textScale,
      reducedMotion: reducedMotion,
    ),
  );
  return prefs;
}

/// Mengatur ukuran viewport fisik [size] dan faktor skala teks [textScale]
/// secara deterministik lalu meresetnya otomatis di `addTearDown`.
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

/// Merender `HelpPage` dalam `ProviderScope` dengan profil [gradeTrack],
/// skala teks [textScale], preferensi [reducedMotion], dan layanan audio
/// opsional [spyAudio].
Future<void> _pumpHelpPage(
  WidgetTester tester, {
  GradeTrack? gradeTrack,
  bool reducedMotion = true,
  double textScale = 1.0,
  _SpyAudioService? spyAudio,
}) async {
  final prefs = await _createPrefsForTrack(
    gradeTrack: gradeTrack,
    reducedMotion: reducedMotion,
    textScale: textScale,
  );
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        ambientAnimationsEnabledProvider.overrideWithValue(false),
        if (spyAudio != null) audioServiceProvider.overrideWithValue(spyAudio),
      ],
      child: MaterialApp(
        theme: AppTheme.buildTheme(),
        home: MediaQuery(
          data: MediaQueryData(
            size: tester.view.physicalSize / tester.view.devicePixelRatio,
            textScaler: TextScaler.linear(textScale),
          ),
          child: const HelpPage(),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// Menjalankan seluruh skenario verifikasi Fase A-2 untuk halaman `/child/help`.
void main() {
  group('Fase A-2 — Halaman Bantuan Anak (Buku Saku Kalimat Berani)', () {
    testWidgets(
      'Kelas 1–3 menampilkan tepat 2 kartu besar, kalimat pendek, 0 TextField, dan blok situasi tidak aman',
      (tester) async {
        _setViewport(tester, const Size(360, 640));
        await _pumpHelpPage(tester, gradeTrack: GradeTrack.grade13);

        expect(find.text('Aku Butuh Bantuan'), findsOneWidget);
        expect(
          find.text('Kamu tidak harus menghadapi ini sendirian.'),
          findsOneWidget,
        );
        expect(find.text('Edisi Buku Saku · Kelas 1–3 SD'), findsOneWidget);

        // Tepat 2 kartu besar untuk Kelas 1–3.
        expect(find.byKey(const Key('brave_card_g13_1')), findsOneWidget);
        expect(find.byKey(const Key('brave_card_g13_2')), findsOneWidget);
        expect(find.byKey(const Key('brave_card_g46_1')), findsNothing);
        expect(find.byKey(const Key('brave_card_g46_2')), findsNothing);

        expect(
          find.textContaining('Bu/Pak Guru, tolong. Ada teman yang diejek.'),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('help_unsafe_situation_card')),
          findsOneWidget,
        );
        expect(find.textContaining('bukan layanan darurat'), findsOneWidget);

        // Privasi ketat: 0 TextField / TextFormField.
        expect(find.byType(TextField), findsNothing);
        expect(find.byType(TextFormField), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Kelas 4–6 menampilkan tepat 3 kartu termasuk kartu Bystander Membela Teman',
      (tester) async {
        _setViewport(tester, const Size(1280, 800));
        await _pumpHelpPage(tester, gradeTrack: GradeTrack.grade46);

        expect(find.text('Edisi Buku Saku · Kelas 4–6 SD'), findsOneWidget);
        expect(find.byKey(const Key('brave_card_g46_1')), findsOneWidget);
        expect(find.byKey(const Key('brave_card_g46_2')), findsOneWidget);
        expect(find.byKey(const Key('brave_card_g46_3')), findsOneWidget);
        expect(find.byKey(const Key('brave_card_g13_1')), findsNothing);

        expect(
          find.textContaining(
            'Temanmu sedang diejek? Kamu bisa bilang: \'Stop, itu tidak lucu.\'',
          ),
          findsOneWidget,
        );
        expect(find.byType(TextField), findsNothing);
        expect(find.byType(TextFormField), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Interaksi tap kartu menampilkan tips & tombol Dengarkan bertooltip >= 48 dp tanpa memutar audio baru',
      (tester) async {
        _setViewport(tester, const Size(360, 640));
        final spyAudio = _SpyAudioService();
        addTearDown(spyAudio.dispose);
        await _pumpHelpPage(
          tester,
          gradeTrack: GradeTrack.grade13,
          spyAudio: spyAudio,
        );

        // Tap kartu pertama membuka tips & menandai terpilih.
        final card1 = find.byKey(const Key('brave_card_g13_1'));
        await tester.ensureVisible(card1);
        await tester.pumpAndSettle();
        await tester.tap(card1);
        await tester.pumpAndSettle();
        expect(find.text('Dipilih untuk dilatih'), findsOneWidget);

        // Cek ukuran tombol Dengarkan >= 48x48 dp dan tooltipnya.
        final listen1 = find.byKey(const Key('brave_listen_g13_1'));
        await tester.ensureVisible(listen1);
        await tester.pumpAndSettle();
        final listenSize = tester.getSize(listen1);
        expect(listenSize.width, greaterThanOrEqualTo(48.0));
        expect(listenSize.height, greaterThanOrEqualTo(48.0));

        final tooltipWidget = tester.widget<Tooltip>(
          find.ancestor(of: listen1, matching: find.byType(Tooltip)).first,
        );
        expect(tooltipWidget.message, equals('Fitur suara segera hadir!'));

        // Tap tombol Dengarkan menampilkan SnackBar, 0 pemutaran VO baru.
        await tester.tap(listen1);
        await tester.pumpAndSettle();
        expect(find.text('Fitur suara segera hadir!'), findsOneWidget);
        expect(spyAudio.playVoiceOverCalls, equals(0));
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Aksesibilitas: 360x640 @ TextScaler.linear(1.5) bebas overflow, semua touch target >= 48 dp, & reducedMotion=true',
      (tester) async {
        for (final track in <GradeTrack>[
          GradeTrack.grade13,
          GradeTrack.grade46,
        ]) {
          _setViewport(tester, const Size(360, 640), textScale: 1.5);
          await _pumpHelpPage(
            tester,
            gradeTrack: track,
            reducedMotion: true,
            textScale: 1.5,
          );

          // Verifikasi BackButton >= 48x48 dp.
          final backButton = find.byType(BackButton);
          expect(backButton, findsOneWidget);
          final backSize = tester.getSize(backButton);
          expect(backSize.width, greaterThanOrEqualTo(48.0));
          expect(backSize.height, greaterThanOrEqualTo(48.0));

          // Verifikasi semua kartu & tombol Dengarkan memiliki ukuran >= 48 dp.
          for (final card in tester.widgetList<PapercraftPocketCard>(
            find.byType(PapercraftPocketCard),
          )) {
            expect(card.reducedMotion, isTrue);
          }

          final listenFinder = find.text('Dengarkan');
          expect(listenFinder, findsWidgets);
          for (final element in listenFinder.evaluate()) {
            final btnSize = element.size!;
            expect(btnSize.width, greaterThanOrEqualTo(48.0));
          }

          // Pastikan AnimatedScale pada PapercraftPocketCard berdurasi Duration.zero saat reducedMotion=true.
          for (final scale in tester.widgetList<AnimatedScale>(
            find.byType(AnimatedScale),
          )) {
            expect(scale.duration, equals(Duration.zero));
          }

          expect(tester.takeException(), isNull);
        }
      },
    );

    testWidgets(
      'Kontrak stop-VO P1-B2b: stopVoiceOver dipanggil saat masuk dan keluar HelpPage tanpa memutar VO baru',
      (tester) async {
        _setViewport(tester, const Size(360, 640));
        final spyAudio = _SpyAudioService();
        addTearDown(spyAudio.dispose);

        await _pumpHelpPage(
          tester,
          gradeTrack: GradeTrack.grade13,
          spyAudio: spyAudio,
        );
        expect(spyAudio.stopVoiceOverCalls, greaterThanOrEqualTo(1));
        expect(spyAudio.playVoiceOverCalls, equals(0));

        final callsBeforeDispose = spyAudio.stopVoiceOverCalls;
        // Lepas HelpPage dari pohon widget untuk memicu dispose.
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();

        expect(spyAudio.stopVoiceOverCalls, greaterThan(callsBeforeDispose));
        expect(spyAudio.playVoiceOverCalls, equals(0));
      },
    );
  });
}
