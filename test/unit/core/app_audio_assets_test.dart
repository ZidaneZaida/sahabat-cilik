import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sahabat_cilik/core/audio/app_audio_assets.dart';

bool _isValidWavHeader(Uint8List bytes) {
  if (bytes.lengthInBytes <= 44) return false;
  final riff = String.fromCharCodes(bytes.sublist(0, 4));
  final wave = String.fromCharCodes(bytes.sublist(8, 12));
  if (riff != 'RIFF' || wave != 'WAVE') return false;
  final bd = ByteData.sublistView(bytes);
  final channels = bd.getUint16(22, Endian.little);
  final sampleRate = bd.getUint32(24, Endian.little);
  final bitsPerSample = bd.getUint16(34, Endian.little);
  return channels == 1 && sampleRate == 22050 && bitsPerSample == 16;
}

bool _isValidMp3Header(Uint8List bytes) {
  if (bytes.lengthInBytes <= 512) return false;
  final isId3 =
      bytes[0] == 0x49 && bytes[1] == 0x44 && bytes[2] == 0x33; // "ID3"
  final isFrameSync = bytes[0] == 0xFF && (bytes[1] & 0xE0) == 0xE0;
  return isId3 || isFrameSync;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('AppAudioAssets — 38 aset audio lokal (8 SFX + 30 VO Episode 01)', () {
    test('mendaftarkan tepat 8 SFX & 30 VO dan menolak nodeId asing / traversal', () {
      expect(SoundEffect.values.length, 8);
      expect(AppAudioAssets.allSfxBundlePaths.length, 8);
      expect(AppAudioAssets.ep01Grade13NodeIds.length, 14);
      expect(AppAudioAssets.ep01Grade46NodeIds.length, 16);
      expect(AppAudioAssets.allVoiceOverBundlePaths.length, 30);
      expect(AppAudioAssets.allAudioBundlePaths.length, 38);

      // Uji allowlist & pencegahan path traversal.
      expect(
        AppAudioAssets.voiceOverForNode('ep01_g13_intro'),
        'assets/audio/vo/ep01_g13_intro.mp3',
      );
      expect(
        AppAudioAssets.voiceOverForNode('ep01_g46_end'),
        'assets/audio/vo/ep01_g46_end.mp3',
      );
      expect(AppAudioAssets.voiceOverForNode(''), isNull);
      expect(AppAudioAssets.voiceOverForNode('../secret'), isNull);
      expect(AppAudioAssets.voiceOverForNode('https://example.com/a.mp3'), isNull);
      expect(AppAudioAssets.voiceOverForNode('ep99_unknown'), isNull);

      // Uji defense-in-depth isAllowedAssetSourcePath.
      expect(
        AppAudioAssets.isAllowedAssetSourcePath('audio/sfx/sfx_button_tap.wav'),
        isTrue,
      );
      expect(
        AppAudioAssets.isAllowedAssetSourcePath('audio/vo/ep01_g13_intro.mp3'),
        isTrue,
      );
      expect(AppAudioAssets.isAllowedAssetSourcePath('../secret.mp3'), isFalse);
      expect(
        AppAudioAssets.isAllowedAssetSourcePath(r'audio\sfx\sfx_button_tap.wav'),
        isFalse,
      );
      expect(
        AppAudioAssets.isAllowedAssetSourcePath('https://cdn.example.com/a.mp3'),
        isFalse,
      );
      expect(AppAudioAssets.isAllowedAssetSourcePath(''), isFalse);

      // Uji pemotongan prefix assets/ untuk AssetSource.
      expect(
        SoundEffect.buttonTap.assetSourcePath,
        'audio/sfx/sfx_button_tap.wav',
      );
      expect(
        AppAudioAssets.toAssetSourcePath('assets/audio/vo/ep01_g13_intro.mp3'),
        'audio/vo/ep01_g13_intro.mp3',
      );
    });

    test('sinkron 100% dengan seluruh nodeId pada JSON Episode 01 (grade_1_3 & grade_4_6)',
        () async {
      final g13Json = jsonDecode(
        await rootBundle.loadString('assets/content/episodes/ep01_grade_1_3.json'),
      ) as Map<String, dynamic>;
      final g46Json = jsonDecode(
        await rootBundle.loadString('assets/content/episodes/ep01_grade_4_6.json'),
      ) as Map<String, dynamic>;

      final jsonNodeIds = <String>{
        for (final node in (g13Json['nodes'] as List<dynamic>))
          (node as Map<String, dynamic>)['nodeId'] as String,
        for (final node in (g46Json['nodes'] as List<dynamic>))
          (node as Map<String, dynamic>)['nodeId'] as String,
      };

      expect(jsonNodeIds.length, 30);
      expect(AppAudioAssets.allowedVoiceOverNodeIds, equals(jsonNodeIds));
    });

    test('seluruh 8 file SFX dapat dimuat lewat rootBundle dengan header WAV valid > 0 byte',
        () async {
      for (final sfx in SoundEffect.values) {
        final data = await rootBundle.load(sfx.bundlePath);
        final bytes = data.buffer.asUint8List();
        expect(
          bytes.lengthInBytes,
          greaterThan(44),
          reason: 'SFX ${sfx.bundlePath} tidak boleh kosong.',
        );
        expect(
          _isValidWavHeader(bytes),
          isTrue,
          reason: 'Header WAV tidak sah pada ${sfx.bundlePath}.',
        );
      }
    });

    test('seluruh 30 file VO Episode 01 dapat dimuat lewat rootBundle dengan header MP3 valid > 0 byte',
        () async {
      for (final nodeId in AppAudioAssets.allowedVoiceOverNodeIds) {
        final path = AppAudioAssets.voiceOverForNode(nodeId)!;
        final data = await rootBundle.load(path);
        final bytes = data.buffer.asUint8List();
        expect(
          bytes.lengthInBytes,
          greaterThan(512),
          reason: 'VO $path terlalu kecil / kosong.',
        );
        expect(
          _isValidMp3Header(bytes),
          isTrue,
          reason: 'Header MP3 tidak sah pada $path.',
        );
      }
    });
  });
}
