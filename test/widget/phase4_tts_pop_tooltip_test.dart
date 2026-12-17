import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sahabat_cilik/app/providers/app_providers.dart';
import 'package:sahabat_cilik/core/audio/app_audio_assets.dart';
import 'package:sahabat_cilik/core/audio/audio_service.dart';
import 'package:sahabat_cilik/core/widgets/stage/chunky_button.dart';
import 'package:sahabat_cilik/core/widgets/stage/speech_bubble.dart';
import 'package:sahabat_cilik/features/child/episodes/episode_map_page.dart';

import '../helpers/fake_audio_service.dart';

/// Stub pemutar saluran audio untuk menguji jalur `localAudioForText` & SFX pop.
final class _StubChannelPlayer implements AudioChannelPlayer {
  final StreamController<void> _completeCtrl = StreamController<void>.broadcast();
  final List<String> playedAssets = <String>[];
  int stopCount = 0;

  @override
  Stream<void> get onComplete => _completeCtrl.stream;

  @override
  Future<void> configure({
    required double volume,
    required bool mixWithOthers,
  }) async {}

  @override
  Future<void> playAsset(String assetSourcePath) async {
    playedAssets.add(assetSourcePath);
  }

  @override
  Future<void> stop() async {
    stopCount += 1;
  }

  @override
  Future<void> dispose() async {
    await _completeCtrl.close();
  }
}

/// Stub mesin TTS untuk memverifikasi `setLanguage`, `setSpeechRate`, `setPitch`,
/// `speak`, dan *fallback* saat bahasa Indonesia tidak tersedia.
final class _StubTtsEngine implements TtsEngine {
  _StubTtsEngine({
    this.languages = const <String>['id-ID', 'en-US'],
    this.throwOnSpeak = false,
  });

  final List<String> languages;
  final bool throwOnSpeak;

  String? configuredLanguage;
  double? configuredRate;
  double? configuredPitch;
  final List<String> spoken = <String>[];
  int stopCount = 0;

  @override
  Future<List<String>> getLanguages() async => languages;

  @override
  Future<void> setLanguage(String language) async {
    configuredLanguage = language;
  }

  @override
  Future<void> setSpeechRate(double rate) async {
    configuredRate = rate;
  }

  @override
  Future<void> setPitch(double pitch) async {
    configuredPitch = pitch;
  }

  @override
  Future<void> speak(String text) async {
    if (throwOnSpeak) {
      throw StateError('Simulated TTS failure');
    }
    spoken.add(text);
  }

  @override
  Future<void> stop() async {
    stopCount += 1;
  }
}

void main() {
  group('Tugas 4B, 4C, & 4D — TTS, Pop onTapDown, & Tooltip Kembali', () {
    test(
      '4B Unit: AudioPlayersAudioService.speakText memakai id-ID, pitch 1.3, localAudioForText, dan fallback SFX pop saat id-ID tidak ada',
      () async {
        // 1. Jalur TTS id-ID tersedia.
        final vo1 = _StubChannelPlayer();
        final sfx1 = _StubChannelPlayer();
        final tts1 = _StubTtsEngine(languages: const <String>['en-US', 'id-ID']);
        final service1 = AudioPlayersAudioService(
          voPlayerFactory: () => vo1,
          sfxPlayerFactory: () => sfx1,
          ttsEngineFactory: () => tts1,
          localAudioForText: <String, String>{
            'Halo lokal': AppAudioAssets.voiceOverForNode('ep01_g13_intro')!,
          },
        );

        final okTts = await service1.speakText('Halo! Mau main sama aku?');
        expect(okTts, isTrue);
        expect(tts1.configuredLanguage, 'id-ID');
        expect(tts1.configuredRate, 0.5);
        expect(tts1.configuredPitch, 1.3);
        expect(tts1.spoken, const <String>['Halo! Mau main sama aku?']);

        // 2. Jalur localAudioForText cocok -> putar berkas lokal tanpa TTS baru.
        final okLocal = await service1.speakText('Halo lokal');
        expect(okLocal, isTrue);
        expect(vo1.playedAssets.length, 1);
        expect(tts1.spoken.length, 1);
        await service1.dispose();

        // 3. Jalur fallback: perangkat tidak punya bahasa Indonesia -> SFX pop + false.
        final vo2 = _StubChannelPlayer();
        final sfx2 = _StubChannelPlayer();
        final tts2 = _StubTtsEngine(languages: const <String>['en-US']);
        final service2 = AudioPlayersAudioService(
          voPlayerFactory: () => vo2,
          sfxPlayerFactory: () => sfx2,
          ttsEngineFactory: () => tts2,
        );

        final okFallback = await service2.speakText('Halo Lala!');
        expect(okFallback, isFalse);
        expect(tts2.spoken, isEmpty);
        expect(sfx2.playedAssets, contains(SoundEffect.buttonTap.assetSourcePath));
        await service2.dispose();

        // 4. Jalur fallback exception TTS -> tertangkap aman + SFX pop + false.
        final vo3 = _StubChannelPlayer();
        final sfx3 = _StubChannelPlayer();
        final tts3 = _StubTtsEngine(throwOnSpeak: true);
        final service3 = AudioPlayersAudioService(
          voPlayerFactory: () => vo3,
          sfxPlayerFactory: () => sfx3,
          ttsEngineFactory: () => tts3,
        );

        final okErr = await service3.speakText('Halo error!');
        expect(okErr, isFalse);
        expect(sfx3.playedAssets, contains(SoundEffect.buttonTap.assetSourcePath));
        await service3.dispose();
      },
    );

    testWidgets(
      '4B Widget: ketuk tombol suara SpeechBubble memanggil speakText dan menampilkan SnackBar fallback saat TTS tidak tersedia',
      (tester) async {
        final fakeAudio = FakeAudioService();

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              audioServiceProvider.overrideWithValue(fakeAudio),
            ],
            child: const MaterialApp(
              home: Scaffold(
                body: Center(
                  child: SpeechBubble(
                    text: 'Halo! Mau main sama aku?',
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // 1. TTS normal -> speakText terpanggil dengan teks balon.
        await tester.tap(find.byKey(const Key('speech_bubble_speak_button')));
        await tester.pumpAndSettle();
        expect(
          fakeAudio.spokenTexts,
          const <String>['Halo! Mau main sama aku?'],
        );

        // 2. Simulasi perangkat tanpa TTS id-ID -> SFX pop + SnackBar pesan ramah.
        fakeAudio.simulateTtsUnavailable = true;
        await tester.tap(find.byKey(const Key('speech_bubble_speak_button')));
        await tester.pumpAndSettle();
        expect(fakeAudio.playedSfx, contains(SoundEffect.buttonTap));
        expect(find.text('Suara belum tersedia di HP ini'), findsOneWidget);
      },
    );

    testWidgets(
      '4C Widget: ChunkyButton memutar SFX pop (SoundEffect.buttonTap) langsung saat onTapDown',
      (tester) async {
        final fakeAudio = FakeAudioService();
        var tapped = 0;

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              audioServiceProvider.overrideWithValue(fakeAudio),
              ambientAnimationsEnabledProvider.overrideWithValue(false),
            ],
            child: MaterialApp(
              home: Scaffold(
                body: Center(
                  child: ChunkyButton(
                    key: const Key('chunky_pop_test'),
                    label: 'MAIN YUK!',
                    onPressed: () => tapped += 1,
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Tekan ke bawah (onTapDown) sebelum melepas -> pop sudah berbunyi.
        final gesture = await tester.startGesture(
          tester.getCenter(find.byKey(const Key('chunky_pop_test'))),
        );
        await tester.pump();
        expect(fakeAudio.playedSfx, contains(SoundEffect.buttonTap));
        expect(tapped, 0);

        await gesture.up();
        await tester.pumpAndSettle();
        expect(tapped, 1);
      },
    );

    testWidgets(
      '4D Widget: EpisodeMapPage menggunakan Tooltip Bahasa Indonesia "Kembali" (0 Tooltip "Back")',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              audioServiceProvider.overrideWithValue(FakeAudioService()),
              ambientAnimationsEnabledProvider.overrideWithValue(false),
            ],
            child: const MaterialApp(
              home: EpisodeMapPage(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byTooltip('Kembali'), findsOneWidget);
        expect(find.byTooltip('Back'), findsNothing);
      },
    );
  });
}
