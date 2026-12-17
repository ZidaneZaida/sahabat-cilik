import 'package:flutter/foundation.dart';
import 'package:sahabat_cilik/core/audio/app_audio_assets.dart';
import 'package:sahabat_cilik/core/audio/audio_service.dart';

/// Implementasi *fake* [AudioService] untuk pengujian *widget* dan *integration test*
/// tanpa menyentuh *platform channel* asli (`0 MissingPluginException`).
final class FakeAudioService implements AudioService {
  final ValueNotifier<bool> _isSpeaking = ValueNotifier<bool>(false);
  final ValueNotifier<String?> _activeNodeId = ValueNotifier<String?>(null);

  final List<String> playedVoiceOvers = <String>[];
  final List<String> spokenTexts = <String>[];
  final List<SoundEffect> playedSfx = <SoundEffect>[];
  int stopVoiceOverCount = 0;

  bool narrationEnabled = true;
  bool sfxEnabled = true;
  bool simulateTtsUnavailable = false;
  Map<String, String> customLocalAudioForText = const <String, String>{};
  bool disposed = false;

  @override
  ValueListenable<bool> get isSpeakingListenable => _isSpeaking;

  @override
  ValueListenable<String?> get activeVoiceOverNodeIdListenable => _activeNodeId;

  @override
  bool get isSpeaking => _isSpeaking.value;

  @override
  String? get activeVoiceOverNodeId => _activeNodeId.value;

  @override
  void syncSettings({
    required bool narrationEnabled,
    required bool sfxEnabled,
  }) {
    this.narrationEnabled = narrationEnabled;
    this.sfxEnabled = sfxEnabled;
    if (!narrationEnabled) {
      stopVoiceOver();
    }
  }

  @override
  Future<void> playVoiceOver(String nodeId) async {
    if (disposed || !narrationEnabled) return;
    if (AppAudioAssets.voiceOverForNode(nodeId) == null) return;
    if (_isSpeaking.value) {
      stopVoiceOverCount += 1;
    }
    playedVoiceOvers.add(nodeId);
    _isSpeaking.value = true;
    _activeNodeId.value = nodeId;
  }

  @override
  Future<void> stopVoiceOver() async {
    stopVoiceOverCount += 1;
    if (!disposed) {
      _isSpeaking.value = false;
      _activeNodeId.value = null;
    }
  }

  @override
  Map<String, String> get localAudioForText => customLocalAudioForText;

  @override
  Future<bool> speakText(String text) async {
    final trimmed = text.trim();
    if (disposed || trimmed.isEmpty) return false;
    spokenTexts.add(trimmed);
    if (!narrationEnabled) return true;
    if (customLocalAudioForText.containsKey(trimmed)) {
      return true;
    }
    if (simulateTtsUnavailable) {
      await playSfx(SoundEffect.buttonTap);
      return false;
    }
    return true;
  }

  @override
  Future<void> playSfx(SoundEffect effect) async {
    if (disposed || !sfxEnabled) return;
    playedSfx.add(effect);
  }

  /// Mensimulasikan klip narasi selesai dibacakan.
  void completeCurrentVoiceOver() {
    if (disposed) return;
    _isSpeaking.value = false;
    _activeNodeId.value = null;
  }

  void clearLogs() {
    playedVoiceOvers.clear();
    spokenTexts.clear();
    playedSfx.clear();
    stopVoiceOverCount = 0;
  }

  @override
  Future<void> dispose() async {
    if (disposed) return;
    disposed = true;
    _isSpeaking.dispose();
    _activeNodeId.dispose();
  }
}
