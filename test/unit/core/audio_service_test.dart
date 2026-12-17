import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sahabat_cilik/core/audio/app_audio_assets.dart';
import 'package:sahabat_cilik/core/audio/audio_service.dart';
import 'package:sahabat_cilik/data/local_storage/local_storage_models.dart';
import 'package:sahabat_cilik/data/repositories/local_storage_repository.dart';
import 'package:sahabat_cilik/game_engine/models/grade_track.dart';
import 'package:shared_preferences/shared_preferences.dart';

final class _FakeChannelPlayer implements AudioChannelPlayer {
  final StreamController<void> _completeController =
      StreamController<void>.broadcast();

  final List<String> playedAssets = <String>[];
  int configureCalls = 0;
  int stopCalls = 0;
  int disposeCalls = 0;
  bool? lastMixWithOthers;
  Object? errorOnPlay;
  Object? errorOnStop;
  Completer<void>? nextPlayGate;
  Completer<void>? nextStopGate;

  @override
  Stream<void> get onComplete => _completeController.stream;

  @override
  Future<void> configure({
    required double volume,
    required bool mixWithOthers,
  }) async {
    configureCalls += 1;
    lastMixWithOthers = mixWithOthers;
  }

  @override
  Future<void> playAsset(String assetSourcePath) async {
    if (errorOnPlay != null) throw errorOnPlay!;
    playedAssets.add(assetSourcePath);
    final gate = nextPlayGate;
    if (gate != null) {
      nextPlayGate = null;
      await gate.future;
    }
  }

  @override
  Future<void> stop() async {
    stopCalls += 1;
    final gate = nextStopGate;
    if (gate != null) {
      nextStopGate = null;
      await gate.future;
    }
    if (errorOnStop != null) throw errorOnStop!;
  }

  void emitComplete() {
    if (!_completeController.isClosed) {
      _completeController.add(null);
    }
  }

  @override
  Future<void> dispose() async {
    disposeCalls += 1;
    await _completeController.close();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('AudioPlayersAudioService — 2 channel, anti-overlap, & error guard', () {
    late _FakeChannelPlayer voChannel;
    late _FakeChannelPlayer sfxChannel;
    late AudioPlayersAudioService service;

    setUp(() {
      voChannel = _FakeChannelPlayer();
      sfxChannel = _FakeChannelPlayer();
      service = AudioPlayersAudioService(
        voPlayerFactory: () => voChannel,
        sfxPlayerFactory: () => sfxChannel,
      );
    });

    tearDown(() async {
      await service.dispose();
    });

    test('memisahkan saluran VO & SFX: SFX tidak pernah menghentikan VO aktif',
        () async {
      await service.playVoiceOver('ep01_g13_intro');
      expect(service.isSpeaking, isTrue);
      expect(service.activeVoiceOverNodeId, 'ep01_g13_intro');
      expect(voChannel.playedAssets, <String>['audio/vo/ep01_g13_intro.mp3']);
      expect(voChannel.lastMixWithOthers, isFalse);

      final voStopsBeforeSfx = voChannel.stopCalls;
      await service.playSfx(SoundEffect.buttonTap);

      // SFX jalan di channel terpisah (mixWithOthers: true) tanpa menghentikan VO.
      expect(sfxChannel.playedAssets, <String>['audio/sfx/sfx_button_tap.wav']);
      expect(sfxChannel.lastMixWithOthers, isTrue);
      expect(voChannel.stopCalls, voStopsBeforeSfx);
      expect(service.isSpeaking, isTrue);
      expect(service.activeVoiceOverNodeId, 'ep01_g13_intro');

      // Saat VO selesai diputar, isSpeaking kembali ke false.
      voChannel.emitComplete();
      await Future<void>.delayed(Duration.zero);
      expect(service.isSpeaking, isFalse);
      expect(service.activeVoiceOverNodeId, isNull);
    });

    test('anti-tumpang-tindih: VO baru menghentikan VO sebelumnya & menolak nodeId asing',
        () async {
      await service.playVoiceOver('ep01_g13_intro');
      expect(voChannel.stopCalls, 1);

      await service.playVoiceOver('ep01_g13_sc01');
      expect(voChannel.stopCalls, 2);
      expect(
        voChannel.playedAssets,
        <String>['audio/vo/ep01_g13_intro.mp3', 'audio/vo/ep01_g13_sc01.mp3'],
      );
      expect(service.activeVoiceOverNodeId, 'ep01_g13_sc01');

      // NodeId tidak terdaftar / path traversal diabaikan total.
      await service.playVoiceOver('../malicious_node');
      expect(voChannel.playedAssets.length, 2);
    });

    test('mematuhi narrationEnabled & sfxEnabled secara independen', () async {
      await service.playVoiceOver('ep01_g13_intro');
      expect(service.isSpeaking, isTrue);

      // Matikan narasi saja -> VO berhenti seketika, SFX tetap jalan.
      service.syncSettings(narrationEnabled: false, sfxEnabled: true);
      await Future<void>.delayed(Duration.zero);
      expect(service.isSpeaking, isFalse);
      expect(service.activeVoiceOverNodeId, isNull);

      await service.playVoiceOver('ep01_g13_sc01');
      expect(voChannel.playedAssets.length, 1);

      await service.playSfx(SoundEffect.sparkleSuccess);
      expect(sfxChannel.playedAssets.length, 1);

      // Matikan SFX, nyalakan narasi -> SFX aktif dihentikan seketika & SFX baru ditahan.
      final sfxStopsBeforeMute = sfxChannel.stopCalls;
      service.syncSettings(narrationEnabled: true, sfxEnabled: false);
      await Future<void>.delayed(Duration.zero);
      expect(sfxChannel.stopCalls, greaterThan(sfxStopsBeforeMute));

      await service.playSfx(SoundEffect.stickerPop);
      expect(sfxChannel.playedAssets.length, 1);

      await service.playVoiceOver('ep01_g13_sc02');
      expect(voChannel.playedAssets.length, 2);
      expect(service.isSpeaking, isTrue);
    });

    test('race condition VO: request lama yang baru selesai tidak menghentikan VO baru',
        () async {
      final slowPlayGate = Completer<void>();
      voChannel.nextPlayGate = slowPlayGate;

      // Request #1 (intro) tertahan di playAsset.
      final firstFuture = service.playVoiceOver('ep01_g13_intro');
      await Future<void>.delayed(Duration.zero);

      // Request #2 (sc01) mengambil alih & selesai normal.
      await service.playVoiceOver('ep01_g13_sc01');
      expect(service.isSpeaking, isTrue);
      expect(service.activeVoiceOverNodeId, 'ep01_g13_sc01');
      final stopsAfterSecond = voChannel.stopCalls;

      // Selesaikan request #1 yang sudah stale -> TIDAK boleh memanggil stop() atau mereset state sc01.
      slowPlayGate.complete();
      await firstFuture;

      expect(voChannel.stopCalls, stopsAfterSecond);
      expect(service.isSpeaking, isTrue);
      expect(service.activeVoiceOverNodeId, 'ep01_g13_sc01');
    });

    test('race condition SFX: request SFX lama yang tertahan tidak menimpa SFX baru',
        () async {
      final slowStopGate = Completer<void>();
      sfxChannel.nextStopGate = slowStopGate;

      // Request #1 (buttonTap) tertahan di stop().
      final firstFuture = service.playSfx(SoundEffect.buttonTap);
      await Future<void>.delayed(Duration.zero);

      // Request #2 (badgeCelebration) langsung masuk & diputar.
      await service.playSfx(SoundEffect.badgeCelebration);
      expect(
        sfxChannel.playedAssets,
        <String>['audio/sfx/sfx_badge_celebration.wav'],
      );

      // Request #1 selesai dari stop() -> karena token sudah stale, buttonTap TIDAK diputar!
      slowStopGate.complete();
      await firstFuture;
      expect(
        sfxChannel.playedAssets,
        <String>['audio/sfx/sfx_badge_celebration.wav'],
      );
    });

    test('EC-013: tahan penolakan browser autoplay & PlatformException tanpa crash',
        () async {
      voChannel.errorOnPlay =
          Exception('NotAllowedError: play() failed because user did not interact');
      sfxChannel.errorOnPlay =
          PlatformException(code: 'audio_error', message: 'Device busy');

      await expectLater(service.playVoiceOver('ep01_g13_intro'), completes);
      expect(service.isSpeaking, isFalse);
      expect(service.activeVoiceOverNodeId, isNull);

      await expectLater(service.playSfx(SoundEffect.badgeCelebration), completes);
    });

    test('dispose menghentikan narasi dan mengabaikan panggilan lanjutan dengan aman',
        () async {
      await service.playVoiceOver('ep01_g13_intro');
      await service.dispose();

      expect(voChannel.disposeCalls, 1);
      await expectLater(service.playVoiceOver('ep01_g13_sc01'), completes);
      await expectLater(service.playSfx(SoundEffect.buttonTap), completes);
      expect(voChannel.playedAssets.length, 1);
    });
  });

  group('AppSettings audio — kompatibilitas legacy & persistensi melewati Reset 2 Langkah',
      () {
    test('membaca payload legacy audioEnabled tanpa kehilangan preferensi',
        () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        LocalStorageKeys.appSettings: jsonEncode(<String, dynamic>{
          'schemaVersion': 1,
          'data': <String, dynamic>{
            'audioEnabled': false,
            'textScale': 1.2,
            'reducedMotion': true,
          },
        }),
      });
      final prefs = await SharedPreferences.getInstance();
      final repo = SharedPreferencesStorageRepository.fromPrefs(prefs);

      final result = await repo.readSettings();
      expect(result.isFound, isTrue);
      expect(result.data!.narrationEnabled, isFalse);
      expect(result.data!.sfxEnabled, isFalse);
      expect(result.data!.audioEnabled, isFalse);
      expect(result.data!.textScale, 1.2);
      expect(result.data!.reducedMotion, isTrue);
    });

    test('narrationEnabled & sfxEnabled tetap bertahan melewati resetAllProgress (EC-032)',
        () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final prefs = await SharedPreferences.getInstance();
      final repo = SharedPreferencesStorageRepository.fromPrefs(prefs);

      await repo.saveProfile(
        LocalProfile(
          profileId: 'prof_audio1',
          nickname: 'Sahabat Awan',
          avatarId: 'avatar_01',
          gradeTrack: GradeTrack.grade13,
          createdAt: DateTime.utc(2026, 12, 6),
        ),
      );
      await repo.saveSettings(
        const AppSettings(
          narrationEnabled: false,
          sfxEnabled: true,
          textScale: 1.15,
          reducedMotion: true,
        ),
      );

      final reset = await repo.resetAllProgress();
      expect(reset.success, isTrue);
      expect((await repo.readProfile()).isEmpty, isTrue);

      final settingsAfterReset = (await repo.readSettings()).data!;
      expect(settingsAfterReset.narrationEnabled, isFalse);
      expect(settingsAfterReset.sfxEnabled, isTrue);
      expect(settingsAfterReset.audioEnabled, isTrue);
      expect(settingsAfterReset.textScale, 1.15);
      expect(settingsAfterReset.reducedMotion, isTrue);
    });
  });
}
