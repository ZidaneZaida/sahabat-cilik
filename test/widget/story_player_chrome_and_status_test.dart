import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sahabat_cilik/app/app.dart';
import 'package:sahabat_cilik/app/providers/app_providers.dart';
import 'package:sahabat_cilik/core/widgets/game_ui.dart';
import 'package:sahabat_cilik/data/local_storage/local_storage_models.dart';
import 'package:sahabat_cilik/data/repositories/content_repository.dart';
import 'package:sahabat_cilik/data/repositories/local_storage_repository.dart';
import 'package:sahabat_cilik/features/child/story_player/story_player_page.dart';
import 'package:sahabat_cilik/features/child/story_player/widgets/interactive_mechanics.dart';
import 'package:sahabat_cilik/features/child/story_player/widgets/views/story_exit_dialog.dart';
import 'package:sahabat_cilik/features/child/story_player/widgets/views/story_player_hud.dart';
import 'package:sahabat_cilik/features/child/story_player/widgets/views/story_status_views.dart';
import 'package:sahabat_cilik/game_engine/models/grade_track.dart';
import 'package:sahabat_cilik/game_engine/models/story_node.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/fake_audio_service.dart';

Map<String, Object> _seedProfileStorage({
  GradeTrack track = GradeTrack.grade13,
}) {
  final profile = LocalProfile(
    profileId: 'prof_p1b2b_char',
    nickname: 'Bima',
    avatarId: 'avatar_01',
    gradeTrack: track,
    createdAt: DateTime.utc(2026, 12, 7),
  );
  return <String, Object>{
    LocalStorageKeys.localProfile: jsonEncode(<String, dynamic>{
      'schemaVersion': 1,
      'data': profile.toJson(),
    }),
  };
}

Future<FakeAudioService> _pumpAppWithFakeAudio(
  WidgetTester tester, {
  GradeTrack track = GradeTrack.grade13,
  Size viewport = const Size(412, 915),
}) async {
  tester.view.physicalSize = viewport;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

  SharedPreferences.setMockInitialValues(_seedProfileStorage(track: track));
  final prefs = await SharedPreferences.getInstance();
  final fakeAudio = FakeAudioService();
  addTearDown(() => fakeAudio.dispose());

  await tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        ambientAnimationsEnabledProvider.overrideWithValue(false),
        audioServiceProvider.overrideWithValue(fakeAudio),
      ],
      child: const SahabatCilikApp(),
    ),
  );
  await tester.pumpAndSettle();
  return fakeAudio;
}

Future<void> _tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _openEpisode01AtOpeningScene(WidgetTester tester) async {
  await _tapVisible(tester, find.byKey(const Key('landing_child_mode_button')));
  await _tapVisible(tester, find.byKey(const Key('child_home_primary_cta')));
  await _tapVisible(tester, find.byKey(const Key('story_intro_start_button')));
}

Future<void> _advanceFromOpeningSceneToEndingGrade13(
  WidgetTester tester,
) async {
  await _tapVisible(tester, find.byKey(const Key('story_scene_next_button')));
  await _tapVisible(tester, find.byKey(const Key('emotion_sticker_sedih')));
  await _tapVisible(
    tester,
    find.byKey(const Key('emotion_sticker_next_button')),
  );
  await _tapVisible(tester, find.byKey(const Key('story_scene_next_button')));
  await _tapVisible(tester, find.byKey(const Key('choice_button_c')));
  await _tapVisible(
    tester,
    find.byKey(const Key('story_consequence_next_button')),
  );
  await _tapVisible(
    tester,
    find.byKey(const Key('story_feedback_next_button')),
  );
  await _tapVisible(tester, find.byKey(const Key('sentence_block_blk_1')));
  await _tapVisible(tester, find.byKey(const Key('sentence_block_blk_2')));
  await _tapVisible(
    tester,
    find.byKey(const Key('sentence_builder_next_button')),
  );
  await _tapVisible(tester, find.byKey(const Key('reflection_option_guru')));
  await _tapVisible(
    tester,
    find.byKey(const Key('reflection_continue_button')),
  );
}

void main() {
  group('P1-B2b Tahap 1 — Characterization Tests StoryPlayerPage', () {
    testWidgets(
      'Group A — Dialog Null Result: menutup dialog via backdrop (null) tidak keluar dan tidak menghentikan VO',
      (tester) async {
        final audio = await _pumpAppWithFakeAudio(tester);
        await _openEpisode01AtOpeningScene(tester);

        expect(find.byType(StoryPlayerPage), findsOneWidget);
        expect(audio.activeVoiceOverNodeId, 'ep01_g13_sc01');
        expect(audio.isSpeaking, isTrue);

        await _tapVisible(
          tester,
          find.byKey(const Key('story_player_exit_button')),
        );
        expect(find.text('Keluar dari cerita?'), findsOneWidget);

        final stopsBeforeDismiss = audio.stopVoiceOverCount;
        // Ketuk area backdrop modal di luar AlertDialog untuk menghasilkan null.
        await tester.tapAt(const Offset(10, 10));
        await tester.pumpAndSettle();

        expect(find.text('Keluar dari cerita?'), findsNothing);
        expect(find.byType(StoryPlayerPage), findsOneWidget);
        expect(
          find.byKey(const Key('story_scene_next_button')),
          findsOneWidget,
        );
        expect(audio.stopVoiceOverCount, stopsBeforeDismiss);
        expect(audio.isSpeaking, isTrue);
      },
    );

    testWidgets(
      'Group B1 — PopScope sesi aktif: Back sistem memunculkan dialog konfirmasi tanpa langsung keluar',
      (tester) async {
        final audio = await _pumpAppWithFakeAudio(tester);
        await _openEpisode01AtOpeningScene(tester);

        final popScope = tester.widget<PopScope<dynamic>>(
          find.descendant(
            of: find.byType(StoryPlayerPage),
            matching: find.byWidgetPredicate((widget) => widget is PopScope),
          ),
        );
        expect(popScope.canPop, isFalse);

        final stopsBeforeBack = audio.stopVoiceOverCount;
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();

        expect(find.text('Keluar dari cerita?'), findsOneWidget);
        expect(find.byType(StoryPlayerPage), findsOneWidget);
        expect(audio.stopVoiceOverCount, stopsBeforeBack);

        await _tapVisible(
          tester,
          find.byKey(const Key('exit_dialog_continue_button')),
        );
        expect(find.text('Keluar dari cerita?'), findsNothing);
        expect(find.byType(StoryPlayerPage), findsOneWidget);
      },
    );

    testWidgets(
      'Group B2 — PopScope sesi tidak aktif (EndingNode): Back sistem langsung keluar tanpa dialog konfirmasi',
      (tester) async {
        await _pumpAppWithFakeAudio(tester);
        await _openEpisode01AtOpeningScene(tester);
        await _advanceFromOpeningSceneToEndingGrade13(tester);

        expect(find.byType(StoryPlayerPage), findsOneWidget);
        expect(
          find.byKey(const Key('ending_back_to_home_button')),
          findsOneWidget,
        );

        final popScope = tester.widget<PopScope<dynamic>>(
          find.descendant(
            of: find.byType(StoryPlayerPage),
            matching: find.byWidgetPredicate((widget) => widget is PopScope),
          ),
        );
        expect(popScope.canPop, isTrue);

        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();

        expect(find.text('Keluar dari cerita?'), findsNothing);
        expect(find.byType(StoryPlayerPage), findsNothing);
        expect(find.byKey(const Key('child_home_primary_cta')), findsOneWidget);
      },
    );

    testWidgets(
      'Group C — Help Stops VO: membuka /child/help dari HUD menghentikan narasi aktif',
      (tester) async {
        final audio = await _pumpAppWithFakeAudio(tester);
        await _openEpisode01AtOpeningScene(tester);

        expect(audio.activeVoiceOverNodeId, 'ep01_g13_sc01');
        expect(audio.isSpeaking, isTrue);
        final stopsBeforeHelp = audio.stopVoiceOverCount;

        await _tapVisible(
          tester,
          find.byKey(const Key('story_player_help_button')),
        );

        expect(
          find.text('Kamu tidak harus menghadapi ini sendirian.'),
          findsOneWidget,
        );
        expect(audio.stopVoiceOverCount, greaterThan(stopsBeforeHelp));
        expect(audio.isSpeaking, isFalse);
      },
    );

    testWidgets(
      'Group D — Help Return Does Not Replay VO: kembali dari /child/help mempertahankan node dan tidak memutar ulang VO otomatis',
      (tester) async {
        final audio = await _pumpAppWithFakeAudio(tester);
        await _openEpisode01AtOpeningScene(tester);

        expect(audio.playedVoiceOvers.last, 'ep01_g13_sc01');
        expect(audio.isSpeaking, isTrue);
        final playedCountBeforeHelp = audio.playedVoiceOvers.length;
        final stopsBeforeHelp = audio.stopVoiceOverCount;

        await _tapVisible(
          tester,
          find.byKey(const Key('story_player_help_button')),
        );
        expect(
          find.text('Kamu tidak harus menghadapi ini sendirian.'),
          findsOneWidget,
        );
        expect(audio.stopVoiceOverCount, greaterThan(stopsBeforeHelp));
        expect(audio.isSpeaking, isFalse);

        await tester.pageBack();
        await tester.pumpAndSettle();

        expect(find.byType(StoryPlayerPage), findsOneWidget);
        expect(
          find.byKey(const Key('story_scene_next_button')),
          findsOneWidget,
        );
        expect(find.textContaining('Riko mengejek Bima'), findsOneWidget);
        expect(audio.playedVoiceOvers.length, playedCountBeforeHelp);
        expect(audio.isSpeaking, isFalse);
      },
    );
  });

  group('P1-B2b Modul 1 — StoryPlayerHud & Breakpoint 439/440 dp', () {
    testWidgets(
      'Isolasi StoryPlayerHud: 3 Key, tipe FloatingHudButton, 3 callback, compact vs wide, Semantics, dan reducedMotion',
      (tester) async {
        var exitCount = 0;
        var toggleCount = 0;
        var helpCount = 0;

        Future<void> pumpHud({
          required bool soundActive,
          required bool narrationEnabled,
          required bool sfxEnabled,
          required bool reducedMotion,
          required bool isWideHud,
          HeartWeather weather = HeartWeather.rainy,
        }) async {
          await tester.pumpWidget(
            MaterialApp(
              home: Scaffold(
                body: StoryPlayerHud(
                  effectiveWeather: weather,
                  soundActive: soundActive,
                  narrationEnabled: narrationEnabled,
                  sfxEnabled: sfxEnabled,
                  reducedMotion: reducedMotion,
                  isWideHud: isWideHud,
                  onExit: () => exitCount++,
                  onToggleSound: () => toggleCount++,
                  onHelp: () => helpCount++,
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
        }

        final semanticsHandle = tester.ensureSemantics();
        try {
          // 1. Compact HUD (isWideHud: false), semua suara aktif, reducedMotion: false.
          await pumpHud(
            soundActive: true,
            narrationEnabled: true,
            sfxEnabled: true,
            reducedMotion: false,
            isWideHud: false,
          );

          final exitBtn = find.byKey(const Key('story_player_exit_button'));
          final soundBtn = find.byKey(
            const Key('story_player_sound_toggle_button'),
          );
          final helpBtn = find.byKey(const Key('story_player_help_button'));

          expect(tester.widget(exitBtn), isA<FloatingHudButton>());
          expect(tester.widget(soundBtn), isA<FloatingHudButton>());
          expect(tester.widget(helpBtn), isA<FloatingHudButton>());
          expect(find.text('Bantuan'), findsNothing);
          expect(
            tester.getSemantics(find.byType(HeartWeatherPill)).label,
            'Cuaca Hati saat ini: Hati Hujan\nHati Hujan',
          );
          expect(find.bySemanticsLabel('Keluar dari cerita'), findsOneWidget);
          expect(find.bySemanticsLabel('Aku Butuh Bantuan'), findsOneWidget);
          expect(
            find.bySemanticsLabel('Suara aktif, ketuk untuk mematikan suara'),
            findsOneWidget,
          );

          final pillAnimNormal = tester.widget<AnimatedContainer>(
            find.descendant(
              of: find.byType(HeartWeatherPill),
              matching: find.byType(AnimatedContainer),
            ),
          );
          expect(pillAnimNormal.duration, const Duration(milliseconds: 240));

          await tester.tap(exitBtn);
          await tester.tap(soundBtn);
          await tester.tap(helpBtn);
          expect(exitCount, 1);
          expect(toggleCount, 1);
          expect(helpCount, 1);

          // 2. Varian tooltip: suara mati + isWideHud: true + reducedMotion: true.
          await pumpHud(
            soundActive: false,
            narrationEnabled: false,
            sfxEnabled: false,
            reducedMotion: true,
            isWideHud: true,
            weather: HeartWeather.partlySunny,
          );
          expect(find.text('Bantuan'), findsOneWidget);
          expect(
            find.bySemanticsLabel('Suara mati, ketuk untuk menyalakan suara'),
            findsOneWidget,
          );
          expect(
            tester.getSemantics(find.byType(HeartWeatherPill)).label,
            'Cuaca Hati saat ini: Mulai Cerah\nMulai Cerah',
          );
          final pillAnimReduced = tester.widget<AnimatedContainer>(
            find.descendant(
              of: find.byType(HeartWeatherPill),
              matching: find.byType(AnimatedContainer),
            ),
          );
          expect(pillAnimReduced.duration, Duration.zero);

          // 3. Varian tooltip: hanya efek suara aktif.
          await pumpHud(
            soundActive: true,
            narrationEnabled: false,
            sfxEnabled: true,
            reducedMotion: false,
            isWideHud: false,
          );
          expect(
            find.bySemanticsLabel(
              'Hanya efek suara yang aktif, ketuk untuk mematikan semua suara',
            ),
            findsOneWidget,
          );

          // 4. Varian tooltip: hanya narasi aktif.
          await pumpHud(
            soundActive: true,
            narrationEnabled: true,
            sfxEnabled: false,
            reducedMotion: false,
            isWideHud: false,
          );
          expect(
            find.bySemanticsLabel(
              'Hanya narasi yang aktif, ketuk untuk mematikan semua suara',
            ),
            findsOneWidget,
          );
        } finally {
          semanticsHandle.dispose();
        }
      },
    );

    testWidgets(
      'Breakpoint StoryPlayerPage (MediaQuery.sizeOf.width): 439 dp tanpa label Bantuan, 440 dp menampilkan Bantuan',
      (tester) async {
        await _pumpAppWithFakeAudio(tester, viewport: const Size(439, 800));
        await _openEpisode01AtOpeningScene(tester);

        expect(find.byType(StoryPlayerHud), findsOneWidget);
        expect(find.text('Bantuan'), findsNothing);

        tester.view.physicalSize = const Size(440, 800);
        await tester.pumpAndSettle();

        expect(find.text('Bantuan'), findsOneWidget);
      },
    );
  });

  group('P1-B2b Modul 2 — showStoryExitDialog & Integrasi Exit Guard', () {
    testWidgets(
      'Isolasi showStoryExitDialog: hasil true, false, null, urutan tombol, tipe, Key, scrollable, dan Semantics',
      (tester) async {
        bool? dialogResult = true;

        Future<void> openIsolatedDialog() async {
          dialogResult = null;
          await tester.pumpWidget(
            MaterialApp(
              home: Scaffold(
                body: Builder(
                  builder: (context) => Center(
                    child: ElevatedButton(
                      onPressed: () async {
                        dialogResult = await showStoryExitDialog(context);
                      },
                      child: const Text('Buka Dialog'),
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.tap(find.text('Buka Dialog'));
          await tester.pumpAndSettle();
        }

        final semanticsHandle = tester.ensureSemantics();
        try {
          // 1. Uji hasil false + verifikasi properti AlertDialog, urutan tombol, Key, dan Semantics.
          await openIsolatedDialog();
          final dialog = tester.widget<AlertDialog>(find.byType(AlertDialog));
          expect(dialog.scrollable, isTrue);
          expect(find.text('Keluar dari cerita?'), findsOneWidget);
          expect(
            find.text(
              'Kemajuan ceritamu sudah disimpan sampai bagian ini. '
              'Kamu bisa melanjutkannya lagi nanti dari Beranda Anak.',
            ),
            findsOneWidget,
          );
          expect(dialog.actions, hasLength(2));
          expect(dialog.actions![0], isA<OutlinedButton>());
          expect(dialog.actions![1], isA<FilledButton>());
          expect(
            tester.widget(find.byKey(const Key('exit_dialog_continue_button'))),
            isA<OutlinedButton>(),
          );
          expect(
            tester.widget(
              find.byKey(const Key('exit_dialog_confirm_exit_button')),
            ),
            isA<FilledButton>(),
          );
          expect(find.bySemanticsLabel('Lanjut Bermain'), findsOneWidget);
          expect(find.bySemanticsLabel('Kembali ke Beranda'), findsOneWidget);

          await tester.tap(
            find.byKey(const Key('exit_dialog_continue_button')),
          );
          await tester.pumpAndSettle();
          expect(dialogResult, isFalse);

          // 2. Uji hasil true.
          await openIsolatedDialog();
          await tester.tap(
            find.byKey(const Key('exit_dialog_confirm_exit_button')),
          );
          await tester.pumpAndSettle();
          expect(dialogResult, isTrue);

          // 3. Uji hasil null via ketuk backdrop modal.
          dialogResult = true;
          await openIsolatedDialog();
          await tester.tapAt(const Offset(10, 10));
          await tester.pumpAndSettle();
          expect(dialogResult, isNull);
        } finally {
          semanticsHandle.dispose();
        }
      },
    );

    testWidgets(
      'Integrasi Exit Dialog: false mempertahankan sesi/VO, true menghentikan VO lalu kembali ke Beranda Anak',
      (tester) async {
        final audio = await _pumpAppWithFakeAudio(tester);
        await _openEpisode01AtOpeningScene(tester);

        expect(audio.isSpeaking, isTrue);
        final stopsBeforeCancel = audio.stopVoiceOverCount;

        // Pilih false ("Lanjut Bermain") -> tetap di StoryPlayerPage & VO berlanjut.
        await _tapVisible(
          tester,
          find.byKey(const Key('story_player_exit_button')),
        );
        await _tapVisible(
          tester,
          find.byKey(const Key('exit_dialog_continue_button')),
        );
        expect(find.byType(StoryPlayerPage), findsOneWidget);
        expect(audio.stopVoiceOverCount, stopsBeforeCancel);
        expect(audio.isSpeaking, isTrue);

        // Pilih true ("Kembali ke Beranda") -> VO dihentikan dan keluar ke Beranda Anak.
        final stopsBeforeConfirm = audio.stopVoiceOverCount;
        await _tapVisible(
          tester,
          find.byKey(const Key('story_player_exit_button')),
        );
        await _tapVisible(
          tester,
          find.byKey(const Key('exit_dialog_confirm_exit_button')),
        );
        expect(find.byType(StoryPlayerPage), findsNothing);
        expect(find.byKey(const Key('child_home_primary_cta')), findsOneWidget);
        expect(audio.stopVoiceOverCount, greaterThan(stopsBeforeConfirm));
        expect(audio.isSpeaking, isFalse);
      },
    );
  });

  group(
    'P1-B2b Modul 3 — StoryStatusViews, Skala Teks 1.5x, & Kepemilikan 9 Key',
    () {
      testWidgets(
        'Isolasi StoryLoadingView, StoryErrorView, dan StoryEmptyView: teks, ikon, callback, reducedMotion, tanpa Retry, dan pesan aman anak',
        (tester) async {
          // 1. StoryLoadingView
          await tester.pumpWidget(
            const MaterialApp(home: Scaffold(body: StoryLoadingView())),
          );
          expect(find.byType(CircularProgressIndicator), findsOneWidget);
          expect(find.byType(GameCard), findsOneWidget);
          expect(find.text('Membuka cerita...'), findsOneWidget);
          expect(find.textContaining('Coba Lagi'), findsNothing);

          // 2. StoryErrorView dengan pesan aktual ramah anak dari LocalAssetContentRepository('invalid_ep')
          final repo = LocalAssetContentRepository();
          final loadResult = await repo.loadEpisode(
            episodeId: 'invalid_ep',
            gradeTrack: GradeTrack.grade13,
          );
          expect(loadResult, isA<ContentLoadFailure>());
          final friendlyMessage =
              (loadResult as ContentLoadFailure).userFriendlyMessage;
          expect(friendlyMessage, isNot(contains('Exception')));
          expect(friendlyMessage, isNot(contains('StackTrace')));
          expect(friendlyMessage, isNot(contains('assets/')));
          expect(friendlyMessage, isNot(contains('.json')));

          var errorBackCount = 0;
          await tester.pumpWidget(
            MaterialApp(
              home: Scaffold(
                body: StoryErrorView(
                  message: friendlyMessage,
                  reducedMotion: true,
                  onBackToHome: () => errorBackCount++,
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.byIcon(Icons.auto_stories_rounded), findsOneWidget);
          expect(find.text(friendlyMessage), findsOneWidget);
          expect(find.text('Kembali ke Beranda Anak'), findsOneWidget);
          expect(find.textContaining('Coba Lagi'), findsNothing);

          final errorBtnScale = tester.widget<AnimatedScale>(
            find.descendant(
              of: find.byType(GameButton),
              matching: find.byType(AnimatedScale),
            ),
          );
          expect(errorBtnScale.duration, Duration.zero);

          await tester.tap(find.text('Kembali ke Beranda Anak'));
          await tester.pumpAndSettle();
          expect(errorBackCount, 1);

          // 3. StoryEmptyView (reducedMotion: false -> durasi animasi aktif > 0, reducedMotion: true -> Duration.zero)
          var emptyBackCount = 0;
          await tester.pumpWidget(
            MaterialApp(
              home: Scaffold(
                body: StoryEmptyView(
                  reducedMotion: false,
                  onBackToHome: () => emptyBackCount++,
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.text('Cerita belum siap dibuka.'), findsOneWidget);
          expect(find.text('Kembali ke Beranda Anak'), findsOneWidget);
          expect(find.textContaining('Coba Lagi'), findsNothing);
          final emptyScaleNormal = tester.widget<AnimatedScale>(
            find.descendant(
              of: find.byType(GameButton),
              matching: find.byType(AnimatedScale),
            ),
          );
          expect(emptyScaleNormal.duration, greaterThan(Duration.zero));

          await tester.pumpWidget(
            MaterialApp(
              home: Scaffold(
                body: StoryEmptyView(
                  reducedMotion: true,
                  onBackToHome: () => emptyBackCount++,
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          final emptyScaleReduced = tester.widget<AnimatedScale>(
            find.descendant(
              of: find.byType(GameButton),
              matching: find.byType(AnimatedScale),
            ),
          );
          expect(emptyScaleReduced.duration, Duration.zero);

          await tester.tap(find.text('Kembali ke Beranda Anak'));
          await tester.pumpAndSettle();
          expect(emptyBackCount, 1);
        },
      );

      testWidgets(
        'Skala teks Flutter 1.5x (TextScaler.linear(1.5)) pada mobile 360x640 bebas overflow: StoryPlayerHud, showStoryExitDialog, StoryErrorView',
        (tester) async {
          tester.view.physicalSize = const Size(360, 640);
          tester.view.devicePixelRatio = 1.0;
          addTearDown(() {
            tester.view.resetPhysicalSize();
            tester.view.resetDevicePixelRatio();
          });

          Widget wrap15x(Widget child) {
            return MaterialApp(
              home: MediaQuery(
                data: const MediaQueryData(
                  size: Size(360, 640),
                  textScaler: TextScaler.linear(1.5),
                ),
                child: Scaffold(body: child),
              ),
            );
          }

          // 1. StoryPlayerHud compact Grade 1–3 pada 360x640 @ 1.5x.
          await tester.pumpWidget(
            wrap15x(
              StoryPlayerHud(
                effectiveWeather: HeartWeather.rainy,
                soundActive: true,
                narrationEnabled: true,
                sfxEnabled: true,
                reducedMotion: true,
                isWideHud: false,
                onExit: () {},
                onToggleSound: () {},
                onHelp: () {},
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);

          // 2. Exit Dialog aktual pada 360x640 @ 1.5x.
          await tester.pumpWidget(
            wrap15x(
              Builder(
                builder: (context) => Center(
                  child: ElevatedButton(
                    onPressed: () => showStoryExitDialog(context),
                    child: const Text('Buka'),
                  ),
                ),
              ),
            ),
          );
          await tester.tap(find.text('Buka'));
          await tester.pumpAndSettle();
          expect(find.text('Keluar dari cerita?'), findsOneWidget);
          expect(tester.takeException(), isNull);

          // 3. StoryErrorView pada 360x640 @ 1.5x.
          await tester.pumpWidget(
            wrap15x(
              StoryErrorView(
                message: 'Cerita belum bisa dibuka sekarang. Ayo kembali ke beranda dulu, ya.',
                reducedMotion: true,
                onBackToHome: () {},
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(find.text('Kembali ke Beranda Anak'), findsOneWidget);
          expect(tester.takeException(), isNull);
        },
      );

      testWidgets(
        'Verifikasi kepemilikan tipe widget untuk seluruh 9 Key/ValueKey asli pada StoryPlayerPage',
        (tester) async {
          // Jalur grade_1_3: cek 3 HUD Key, 2 Exit Dialog Key, ValueKey(nodeId), es_*, dan sb_*.
          await _pumpAppWithFakeAudio(tester, track: GradeTrack.grade13);
          await _openEpisode01AtOpeningScene(tester);

          expect(
            tester.widget(find.byKey(const Key('story_player_exit_button'))),
            isA<FloatingHudButton>(),
          );
          expect(
            tester.widget(
              find.byKey(const Key('story_player_sound_toggle_button')),
            ),
            isA<FloatingHudButton>(),
          );
          expect(
            tester.widget(find.byKey(const Key('story_player_help_button'))),
            isA<FloatingHudButton>(),
          );
          expect(
            tester.widget(find.byKey(const ValueKey<String>('ep01_g13_sc01'))),
            isA<KeyedSubtree>(),
          );

          // Buka Exit Dialog untuk verifikasi 2 Key tombol dialog.
          await _tapVisible(
            tester,
            find.byKey(const Key('story_player_exit_button')),
          );
          expect(
            tester.widget(find.byKey(const Key('exit_dialog_continue_button'))),
            isA<OutlinedButton>(),
          );
          expect(
            tester.widget(
              find.byKey(const Key('exit_dialog_confirm_exit_button')),
            ),
            isA<FilledButton>(),
          );
          await _tapVisible(
            tester,
            find.byKey(const Key('exit_dialog_continue_button')),
          );

          // Lanjut ke EmotionStickerBoard -> verifikasi ValueKey('es_ep01_g13_es01').
          await _tapVisible(
            tester,
            find.byKey(const Key('story_scene_next_button')),
          );
          expect(
            tester.widget(
              find.byKey(const ValueKey<String>('es_ep01_g13_es01')),
            ),
            isA<EmotionStickerBoard>(),
          );

          // Selesaikan ke SentenceBuilderTray -> verifikasi ValueKey('sb_ep01_g13_sb01').
          await _tapVisible(
            tester,
            find.byKey(const Key('emotion_sticker_sedih')),
          );
          await _tapVisible(
            tester,
            find.byKey(const Key('emotion_sticker_next_button')),
          );
          await _tapVisible(
            tester,
            find.byKey(const Key('story_scene_next_button')),
          );
          await _tapVisible(tester, find.byKey(const Key('choice_button_c')));
          await _tapVisible(
            tester,
            find.byKey(const Key('story_consequence_next_button')),
          );
          await _tapVisible(
            tester,
            find.byKey(const Key('story_feedback_next_button')),
          );
          expect(
            tester.widget(
              find.byKey(const ValueKey<String>('sb_ep01_g13_sb01')),
            ),
            isA<SentenceBuilderTray>(),
          );

          // Jalur grade_4_6: verifikasi ValueKey('cl_ep01_g46_cl01') -> ClueHuntStageOverlay.
          await _pumpAppWithFakeAudio(tester, track: GradeTrack.grade46);
          await _openEpisode01AtOpeningScene(tester);
          await _tapVisible(
            tester,
            find.byKey(const Key('story_scene_next_button')),
          );
          expect(
            tester.widget(
              find.byKey(const ValueKey<String>('cl_ep01_g46_cl01')),
            ),
            isA<ClueHuntStageOverlay>(),
          );
        },
      );
    },
  );
}
