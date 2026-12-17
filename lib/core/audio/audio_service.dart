import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

import 'app_audio_assets.dart';

/// Kontrak layanan audio 100% lokal (*offline*) untuk **Sahabat Cilik**.
///
/// Memisahkan 2 saluran independen (**Narasi / Voice-Over** & **SFX**) agar
/// klik tombol tidak pernah memutus narasi yang sedang dibacakan, serta
/// memudahkan *injection* [NoOpAudioService] / `FakeAudioService` saat testing.
abstract interface class AudioService {
  /// Status apakah narasi cerita sedang aktif dibacakan.
  ValueListenable<bool> get isSpeakingListenable;

  /// `nodeId` yang sedang dibacakan (atau `null` bila hening).
  ValueListenable<String?> get activeVoiceOverNodeIdListenable;

  /// Nilai sinkron apakah narasi cerita sedang aktif dibacakan saat ini.
  bool get isSpeaking;

  /// Nilai sinkron `nodeId` yang narasinya sedang aktif diputar, atau `null` bila hening.
  String? get activeVoiceOverNodeId;

  /// Menyelaraskan preferensi lokal `AppSettings` ke layanan audio.
  /// Mematikan [narrationEnabled] langsung menghentikan narasi aktif, dan
  /// mematikan [sfxEnabled] langsung menghentikan efek suara aktif.
  void syncSettings({
    required bool narrationEnabled,
    required bool sfxEnabled,
  });

  /// Memutar klip narasi lokal untuk [nodeId] yang ada di *allowlist*.
  /// Otomatis menghentikan narasi sebelumnya (anti-tumpang-tindih).
  Future<void> playVoiceOver(String nodeId);

  /// Menghentikan narasi aktif seketika.
  Future<void> stopVoiceOver();

  /// Peta opsional teks dialog ke path aset audio lokal (`.mp3`/`.wav`)
  /// sehingga kalimat yang sudah memiliki rekaman lokal diputar dari berkas,
  /// sedangkan kalimat lainnya dibacakan otomatis oleh mesin TTS lokal.
  Map<String, String> get localAudioForText;

  /// Membacakan [text] secara lokal: memutar aset dari [localAudioForText]
  /// bila tersedia, atau menggunakan `FlutterTts` berbahasa Indonesia (`id-ID`).
  ///
  /// Mengembalikan `true` jika berhasil diputar (atau narasi sengaja dibisukan),
  /// dan `false` jika engine TTS bahasa Indonesia tidak tersedia/gagal
  /// (setelah otomatis memutar SFX pop sebagai *fallback* agar tidak senyap).
  Future<bool> speakText(String text);

  /// Memutar satu efek suara ramah anak lokal pada saluran SFX independen.
  Future<void> playSfx(SoundEffect effect);

  /// Melepas sumber daya pemutar audio secara aman.
  Future<void> dispose();
}

/// Adaptor tipis satu saluran pemutar aset lokal agar [AudioPlayersAudioService]
/// tetap 100% dapat diuji secara unit tanpa menyentuh *platform channel* asli.
@visibleForTesting
abstract interface class AudioChannelPlayer {
  /// Stream notifikasi yang terpancar setiap kali pemutaran satu klip aset selesai.
  Stream<void> get onComplete;

  /// Mengonfigurasi volume dan mode fokus audio saluran sebelum pemutaran pertama.
  Future<void> configure({required double volume, required bool mixWithOthers});

  /// Memutar berkas audio lokal sesuai [assetSourcePath] relatif terhadap `assets/`.
  Future<void> playAsset(String assetSourcePath);

  /// Menghentikan pemutaran yang sedang berlangsung pada saluran ini.
  Future<void> stop();

  /// Melepas seluruh sumber daya pemutar audio saluran ini.
  Future<void> dispose();
}

/// Adaptor tipis mesin *Text-to-Speech* lokal agar integrasi `flutter_tts`
/// dapat diuji secara unit tanpa bergantung pada *platform channel* asli.
@visibleForTesting
abstract interface class TtsEngine {
  /// Mengembalikan daftar kode bahasa TTS yang tersedia pada perangkat.
  Future<List<String>> getLanguages();

  /// Mengatur kode bahasa pembacaan TTS (mis. `'id-ID'`).
  Future<void> setLanguage(String language);

  /// Mengatur kecepatan bicara TTS (`0.5` di perangkat mobile, `0.85` di Web).
  Future<void> setSpeechRate(double rate);

  /// Mengatur tinggi nada suara ramah anak (mis. `1.3`).
  Future<void> setPitch(double pitch);

  /// Membacakan [text] melalui mesin TTS lokal perangkat.
  Future<void> speak(String text);

  /// Menghentikan pembacaan TTS yang sedang berlangsung.
  Future<void> stop();
}

/// Implementasi produksi [TtsEngine] berbasis `flutter_tts` 100% *offline*.
final class _FlutterTtsEngine implements TtsEngine {
  final FlutterTts _tts = FlutterTts();

  /// Mengambil daftar bahasa terpasang dari mesin TTS perangkat.
  @override
  Future<List<String>> getLanguages() async {
    final raw = await _tts.getLanguages;
    if (raw is List) {
      return raw.map((e) => e.toString()).toList(growable: false);
    }
    return const <String>[];
  }

  /// Meneruskan kode bahasa [language] ke `FlutterTts`.
  @override
  Future<void> setLanguage(String language) async {
    await _tts.setLanguage(language);
  }

  /// Meneruskan kecepatan bicara [rate] ke `FlutterTts`.
  @override
  Future<void> setSpeechRate(double rate) async {
    await _tts.setSpeechRate(rate);
  }

  /// Meneruskan tinggi nada [pitch] ke `FlutterTts`.
  @override
  Future<void> setPitch(double pitch) async {
    await _tts.setPitch(pitch);
  }

  /// Membacakan [text] menggunakan `FlutterTts`.
  @override
  Future<void> speak(String text) async {
    await _tts.speak(text);
  }

  /// Menghentikan pembacaan aktif `FlutterTts`.
  @override
  Future<void> stop() async {
    await _tts.stop();
  }
}

final class _AudioPlayersChannel implements AudioChannelPlayer {
  /// Membuat adaptor satu saluran `AudioPlayer` dengan identitas [playerId] terpisah.
  _AudioPlayersChannel({required String playerId})
      : _player = AudioPlayer(playerId: playerId);

  final AudioPlayer _player;
  bool _configured = false;
  Future<void>? _configureFuture;

  /// Meneruskan event penyelesaian pemutaran dari `AudioPlayer` ke listener saluran.
  @override
  Stream<void> get onComplete => _player.onPlayerComplete;

  /// Menyiapkan `ReleaseMode`, [volume], dan konteks audio non-Web secara *idempotent* serta aman terhadap pemanggilan paralel.
  @override
  Future<void> configure({
    required double volume,
    required bool mixWithOthers,
  }) {
    if (_configured) return Future<void>.value();
    final inFlight = _configureFuture;
    if (inFlight != null) return inFlight;

    final task = () async {
      try {
        await _player.setReleaseMode(ReleaseMode.stop);
        await _player.setVolume(volume);
        if (!kIsWeb) {
          final context = AudioContextConfig(
            focus: mixWithOthers
                ? AudioContextConfigFocus.mixWithOthers
                : AudioContextConfigFocus.gain,
          ).build();
          await _player.setAudioContext(context);
        }
        _configured = true;
      } catch (_) {
        _configureFuture = null;
        rethrow;
      }
    }();
    _configureFuture = task;
    return task;
  }

  /// Memutar aset lokal melalui `AssetSource` hanya jika [assetSourcePath] lolos *allowlist* [AppAudioAssets].
  @override
  Future<void> playAsset(String assetSourcePath) async {
    // Defense-in-depth: hanya `AssetSource` lokal dalam prefix audio resmi.
    if (!AppAudioAssets.isAllowedAssetSourcePath(assetSourcePath)) return;
    await _player.play(AssetSource(assetSourcePath));
  }

  /// Menghentikan pemutaran aktif pada `AudioPlayer` milik saluran ini.
  @override
  Future<void> stop() => _player.stop();

  /// Melepas instansi `AudioPlayer` milik saluran ini.
  @override
  Future<void> dispose() => _player.dispose();
}

/// Implementasi produksi [AudioService] berbasis `audioplayers` (*offline* `AssetSource`)
/// dengan 2 pemutar independen (`_voPlayer` & `_sfxPlayer`), anti-tumpang-tindih,
/// pengaman *race condition* bertoken pada VO & SFX, serta pelindung *Web autoplay*
/// / galat senyap (`EC-013`).
final class AudioPlayersAudioService implements AudioService {
  /// Membuat layanan audio produksi dengan factory opsional [voPlayerFactory],
  /// [sfxPlayerFactory], [ttsEngineFactory], dan peta [localAudioForText]
  /// untuk kebutuhan jalur rekaman lokal maupun injeksi pengujian.
  AudioPlayersAudioService({
    @visibleForTesting AudioChannelPlayer Function()? voPlayerFactory,
    @visibleForTesting AudioChannelPlayer Function()? sfxPlayerFactory,
    @visibleForTesting TtsEngine Function()? ttsEngineFactory,
    Map<String, String> localAudioForText = const <String, String>{},
  })  : _voPlayerFactory =
            voPlayerFactory ?? (() => _AudioPlayersChannel(playerId: 'sc_vo')),
        _sfxPlayerFactory = sfxPlayerFactory ??
            (() => _AudioPlayersChannel(playerId: 'sc_sfx')),
        _ttsEngineFactory = ttsEngineFactory ?? (() => _FlutterTtsEngine()),
        _localAudioForText =
            Map<String, String>.unmodifiable(localAudioForText);

  final AudioChannelPlayer Function() _voPlayerFactory;
  final AudioChannelPlayer Function() _sfxPlayerFactory;
  final TtsEngine Function() _ttsEngineFactory;
  final Map<String, String> _localAudioForText;

  AudioChannelPlayer? _voPlayer;
  AudioChannelPlayer? _sfxPlayer;
  TtsEngine? _ttsEngine;
  StreamSubscription<void>? _voCompleteSub;

  final ValueNotifier<bool> _isSpeaking = ValueNotifier<bool>(false);
  final ValueNotifier<String?> _activeNodeId = ValueNotifier<String?>(null);

  bool _narrationEnabled = true;
  bool _sfxEnabled = true;
  bool _disposed = false;
  int _voRequestToken = 0;
  int _activeVoToken = 0;
  int _sfxRequestToken = 0;

  /// Mengekspos `ValueListenable` status narasi aktif untuk pembaruan reaktif UI.
  @override
  ValueListenable<bool> get isSpeakingListenable => _isSpeaking;

  /// Mengekspos `ValueListenable` `nodeId` narasi yang sedang diputar untuk indikator tombol dengarkan.
  @override
  ValueListenable<String?> get activeVoiceOverNodeIdListenable => _activeNodeId;

  /// Mengembalikan status terkini apakah narasi sedang berbunyi pada saluran VO.
  @override
  bool get isSpeaking => _isSpeaking.value;

  /// Mengembalikan `nodeId` yang sedang dinarasikan pada saluran VO, atau `null` bila hening.
  @override
  String? get activeVoiceOverNodeId => _activeNodeId.value;

  /// Mengembalikan peta teks ke path audio lokal yang terdaftar saat ini.
  @override
  Map<String, String> get localAudioForText => _localAudioForText;

  /// Menginisialisasi mesin TTS secara *lazy* agar tidak menyentuh *platform
  /// channel* sebelum tombol suara benar-benar ditekan.
  TtsEngine? _ensureTtsEngine() {
    if (_disposed) return null;
    if (_ttsEngine != null) return _ttsEngine;
    try {
      final engine = _ttsEngineFactory();
      _ttsEngine = engine;
      return engine;
    } catch (_) {
      return null;
    }
  }

  /// Menginisialisasi pemutar VO secara *lazy* beserta listener penyelesaian klip, atau mengembalikan `null` bila sudah dilepas/gagal.
  AudioChannelPlayer? _ensureVoPlayer() {
    if (_disposed) return null;
    if (_voPlayer != null) return _voPlayer;
    try {
      final player = _voPlayerFactory();
      _voPlayer = player;
      _voCompleteSub = player.onComplete.listen((_) {
        // Hanya reset status jika tidak ada request VO baru yang sedang berjalan.
        if (!_disposed && _activeVoToken == _voRequestToken) {
          _setSpeakingState(speaking: false, nodeId: null);
        }
      });
      return player;
    } catch (_) {
      return null;
    }
  }

  /// Menginisialisasi pemutar SFX secara *lazy*, atau mengembalikan `null` bila layanan sudah dilepas atau gagal dibuat.
  AudioChannelPlayer? _ensureSfxPlayer() {
    if (_disposed) return null;
    if (_sfxPlayer != null) return _sfxPlayer;
    try {
      final player = _sfxPlayerFactory();
      _sfxPlayer = player;
      return player;
    } catch (_) {
      return null;
    }
  }

  /// Memperbarui notifier status bicara dan `nodeId` aktif secara aman hanya jika nilai berubah dan layanan belum dilepas.
  void _setSpeakingState({required bool speaking, required String? nodeId}) {
    if (_disposed) return;
    if (_isSpeaking.value != speaking) {
      _isSpeaking.value = speaking;
    }
    if (_activeNodeId.value != nodeId) {
      _activeNodeId.value = nodeId;
    }
  }

  /// Menyelaraskan sakelar [narrationEnabled] dan [sfxEnabled] serta menghentikan saluran yang dimatikan secara langsung.
  @override
  void syncSettings({
    required bool narrationEnabled,
    required bool sfxEnabled,
  }) {
    if (_disposed) return;
    _narrationEnabled = narrationEnabled;
    _sfxEnabled = sfxEnabled;
    if (!narrationEnabled) {
      unawaited(stopVoiceOver());
    }
    if (!sfxEnabled) {
      _sfxRequestToken++;
      final sfx = _sfxPlayer;
      if (sfx != null) {
        unawaited(_safeStop(sfx));
      }
    }
  }

  /// Memutar klip narasi lokal untuk [nodeId] pada saluran VO dengan pengaman *allowlist*, anti-tumpang-tindih, token anti-*race*, dan tangkap galat senyap.
  @override
  Future<void> playVoiceOver(String nodeId) async {
    if (_disposed || !_narrationEnabled) return;
    final bundlePath = AppAudioAssets.voiceOverForNode(nodeId);
    if (bundlePath == null) return;
    final sourcePath = AppAudioAssets.toAssetSourcePath(bundlePath);
    if (!AppAudioAssets.isAllowedAssetSourcePath(sourcePath)) return;

    final token = ++_voRequestToken;
    final player = _ensureVoPlayer();
    if (player == null) return;

    try {
      await player.configure(volume: 0.92, mixWithOthers: false);
      if (token != _voRequestToken) return;
      if (_disposed || !_narrationEnabled) {
        _setSpeakingState(speaking: false, nodeId: null);
        return;
      }

      // Anti-tumpang-tindih: hentikan narasi sebelumnya sebelum memutar yang baru.
      await player.stop();
      if (token != _voRequestToken) return;
      if (_disposed || !_narrationEnabled) {
        _setSpeakingState(speaking: false, nodeId: null);
        return;
      }

      _activeVoToken = token;
      _setSpeakingState(speaking: true, nodeId: nodeId);
      await player.playAsset(sourcePath);

      // Jika sudah digantikan request baru, JANGAN menghentikan player milik request baru!
      if (token != _voRequestToken) return;
      if (_disposed || !_narrationEnabled) {
        await _safeStop(player);
        _setSpeakingState(speaking: false, nodeId: null);
      }
    } catch (_) {
      // EC-013: tangkap penolakan autoplay Web / PlatformException secara senyap.
      if (token == _voRequestToken) {
        _setSpeakingState(speaking: false, nodeId: null);
      }
    }
  }

  /// Membatalkan permintaan narasi berjalan, mereset status bicara, dan menghentikan pemutar VO serta TTS secara aman.
  @override
  Future<void> stopVoiceOver() async {
    _voRequestToken++;
    _activeVoToken = 0;
    _setSpeakingState(speaking: false, nodeId: null);
    final player = _voPlayer;
    if (player != null) {
      await _safeStop(player);
    }
    await _safeStopTts();
  }

  /// Membacakan [text] secara *offline*:
  /// 1. Jika [text] terdaftar di [localAudioForText], putar berkas lokalnya.
  /// 2. Jika tidak, gunakan `FlutterTts` (`id-ID`, rate `0.5` mobile / `0.85`
  ///    web, pitch `1.3`).
  /// 3. Jika perangkat tidak mendukung `id-ID` atau terjadi galat, putar SFX
  ///    pop dan kembalikan `false` agar UI menampilkan pemberitahuan ramah.
  @override
  Future<bool> speakText(String text) async {
    final trimmed = text.trim();
    if (_disposed || trimmed.isEmpty) return false;
    if (!_narrationEnabled) {
      return true;
    }

    // 1. Cek jalur rekaman audio lokal (.mp3/.wav) terlebih dahulu.
    final mappedPath = _localAudioForText[trimmed];
    if (mappedPath != null) {
      final sourcePath = AppAudioAssets.toAssetSourcePath(mappedPath);
      if (AppAudioAssets.isAllowedAssetSourcePath(sourcePath)) {
        final player = _ensureVoPlayer();
        if (player != null) {
          try {
            await _safeStopTts();
            await player.configure(volume: 0.92, mixWithOthers: false);
            await player.stop();
            await player.playAsset(sourcePath);
            return true;
          } catch (_) {
            // Lanjut ke fallback TTS bila pemutaran berkas gagal.
          }
        }
      }
    }

    // 2. Jalur TTS offline (flutter_tts) dibungkus try-catch ketat.
    try {
      final engine = _ensureTtsEngine();
      if (engine == null) {
        await playSfx(SoundEffect.buttonTap);
        return false;
      }
      final languages = await engine.getLanguages();
      final hasIndonesian = languages.any((lang) {
        final normalized = lang.toLowerCase().replaceAll('_', '-');
        return normalized == 'id' || normalized.startsWith('id-');
      });
      if (!hasIndonesian) {
        await playSfx(SoundEffect.buttonTap);
        return false;
      }

      await stopVoiceOver();
      await engine.setLanguage('id-ID');
      // Rate 0.5 di mobile setara dengan ~0.85 di Web SpeechSynthesis.
      await engine.setSpeechRate(kIsWeb ? 0.85 : 0.5);
      await engine.setPitch(1.3);
      await engine.speak(trimmed);
      return true;
    } catch (_) {
      await playSfx(SoundEffect.buttonTap);
      return false;
    }
  }

  /// Memutar satu efek suara [effect] pada saluran SFX independen (mode `mixWithOthers`) tanpa memutus narasi VO.
  @override
  Future<void> playSfx(SoundEffect effect) async {
    if (_disposed || !_sfxEnabled) return;
    final sourcePath = effect.assetSourcePath;
    if (!AppAudioAssets.isAllowedAssetSourcePath(sourcePath)) return;

    final token = ++_sfxRequestToken;
    final player = _ensureSfxPlayer();
    if (player == null) return;

    try {
      await player.configure(volume: 0.72, mixWithOthers: true);
      if (token != _sfxRequestToken || _disposed || !_sfxEnabled) return;

      await player.stop();
      if (token != _sfxRequestToken || _disposed || !_sfxEnabled) return;

      await player.playAsset(sourcePath);
      if (token != _sfxRequestToken) return;
      if (_disposed || !_sfxEnabled) {
        await _safeStop(player);
      }
    } catch (_) {
      // EC-013: jangan pernah crash saat SFX gagal atau diblokir browser autoplay.
    }
  }

  /// Menghentikan [player] sambil menelan pengecualian platform agar alur aplikasi tidak terganggu.
  Future<void> _safeStop(AudioChannelPlayer player) async {
    try {
      await player.stop();
    } catch (_) {
      // Abaikan galat stop secara aman.
    }
  }

  /// Menghentikan mesin TTS aktif secara aman tanpa melempar pengecualian.
  Future<void> _safeStopTts() async {
    final tts = _ttsEngine;
    if (tts == null) return;
    try {
      await tts.stop();
    } catch (_) {
      // Abaikan galat stop TTS secara aman.
    }
  }

  /// Melepas subscription, menghentikan serta membuang kedua pemutar saluran, dan melepas seluruh `ValueNotifier` secara *idempotent*.
  @override
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    _voRequestToken++;
    _activeVoToken = 0;
    _sfxRequestToken++;
    await _safeStopTts();
    _ttsEngine = null;
    try {
      await _voCompleteSub?.cancel();
    } catch (_) {}
    _voCompleteSub = null;

    final vo = _voPlayer;
    final sfx = _sfxPlayer;
    _voPlayer = null;
    _sfxPlayer = null;

    if (vo != null) {
      await _safeStop(vo);
      try {
        await vo.dispose();
      } catch (_) {}
    }
    if (sfx != null) {
      await _safeStop(sfx);
      try {
        await sfx.dispose();
      } catch (_) {}
    }

    _isSpeaking.dispose();
    _activeNodeId.dispose();
  }
}

/// Implementasi *no-op* aman untuk pengujian headless tanpa *platform channel*.
final class NoOpAudioService implements AudioService {
  final ValueNotifier<bool> _isSpeaking = ValueNotifier<bool>(false);
  final ValueNotifier<String?> _activeNodeId = ValueNotifier<String?>(null);

  /// Mengekspos `ValueListenable` status narasi yang selalu bernilai `false` pada mode *no-op*.
  @override
  ValueListenable<bool> get isSpeakingListenable => _isSpeaking;

  /// Mengekspos `ValueListenable` `nodeId` aktif yang selalu bernilai `null` pada mode *no-op*.
  @override
  ValueListenable<String?> get activeVoiceOverNodeIdListenable => _activeNodeId;

  /// Selalu mengembalikan `false` karena layanan *no-op* tidak memutar audio.
  @override
  bool get isSpeaking => false;

  /// Selalu mengembalikan `null` karena tidak ada narasi yang aktif pada mode *no-op*.
  @override
  String? get activeVoiceOverNodeId => null;

  /// Mengabaikan penyelarasan pengaturan audio secara aman pada mode *no-op*.
  @override
  void syncSettings({
    required bool narrationEnabled,
    required bool sfxEnabled,
  }) {}

  /// Mengabaikan permintaan pemutaran narasi pada pengujian *headless* tanpa memanggil *platform channel*.
  @override
  Future<void> playVoiceOver(String nodeId) async {}

  /// Mengabaikan permintaan penghentian narasi pada mode *no-op*.
  @override
  Future<void> stopVoiceOver() async {}

  /// Mengembalikan peta kosong karena mode *no-op* tidak memutar audio lokal.
  @override
  Map<String, String> get localAudioForText => const <String, String>{};

  /// Mengabaikan permintaan pembacaan TTS pada mode *no-op* dan mengembalikan `true`.
  @override
  Future<bool> speakText(String text) async => true;

  /// Mengabaikan permintaan pemutaran SFX pada pengujian *headless*.
  @override
  Future<void> playSfx(SoundEffect effect) async {}

  /// Melepas kedua `ValueNotifier` internal milik layanan *no-op*.
  @override
  Future<void> dispose() async {
    _isSpeaking.dispose();
    _activeNodeId.dispose();
  }
}
