/// Efek suara (*SFX*) ramah anak 100% lokal (*offline*) untuk **Sahabat Cilik**.
enum SoundEffect {
  buttonTap('assets/audio/sfx/sfx_button_tap.wav'),
  stickerPop('assets/audio/sfx/sfx_sticker_pop.wav'),
  sparkleSuccess('assets/audio/sfx/sfx_sparkle_success.wav'),
  gentleTryAgain('assets/audio/sfx/sfx_gentle_try_again.wav'),
  rewind('assets/audio/sfx/sfx_rewind.wav'),
  stickerUnlock('assets/audio/sfx/sfx_sticker_unlock.wav'),
  badgeCelebration('assets/audio/sfx/sfx_badge_celebration.wav'),
  rainbowMagic('assets/audio/sfx/sfx_rainbow_magic.wav');

  const SoundEffect(this.bundlePath);

  /// Path aset lengkap untuk `rootBundle.load(...)`.
  final String bundlePath;

  /// Path relatif tanpa prefix `assets/` untuk `audioplayers` `AssetSource`.
  String get assetSourcePath => AppAudioAssets.toAssetSourcePath(bundlePath);
}

/// Registry terpusat & *type-safe* berbasis *allowlist* untuk seluruh 38 aset audio
/// lokal (*offline*) **Sahabat Cilik** (8 SFX + 30 Voice-Over Episode 01).
///
/// Seluruh pemutaran hanya mengizinkan aset lokal dalam *bundle* (0 URL/jaringan).
abstract final class AppAudioAssets {
  static const String _assetsPrefix = 'assets/';

  /// Daftar *allowlist* 14 `nodeId` Episode 01 jalur Kelas 1–3 SD.
  static const List<String> ep01Grade13NodeIds = <String>[
    'ep01_g13_intro',
    'ep01_g13_sc01',
    'ep01_g13_es01',
    'ep01_g13_sc02',
    'ep01_g13_ch01',
    'ep01_g13_con01_a',
    'ep01_g13_fb01_a',
    'ep01_g13_con01_b',
    'ep01_g13_fb01_b',
    'ep01_g13_con01_c',
    'ep01_g13_fb01_c',
    'ep01_g13_sb01',
    'ep01_g13_ref01',
    'ep01_g13_end',
  ];

  /// Daftar *allowlist* 16 `nodeId` Episode 01 jalur Kelas 4–6 SD.
  static const List<String> ep01Grade46NodeIds = <String>[
    'ep01_g46_intro',
    'ep01_g46_sc01',
    'ep01_g46_cl01',
    'ep01_g46_sc02',
    'ep01_g46_ch01',
    'ep01_g46_con01_a',
    'ep01_g46_fb01_a',
    'ep01_g46_con01_b',
    'ep01_g46_fb01_b',
    'ep01_g46_con01_c',
    'ep01_g46_fb01_c',
    'ep01_g46_con01_d',
    'ep01_g46_fb01_d',
    'ep01_g46_sb01',
    'ep01_g46_ref01',
    'ep01_g46_end',
  ];

  /// Peta *allowlist* 30 `nodeId` Episode 01 -> path bundle MP3 lokal.
  static final Map<String, String> _voiceOverByNodeId =
      Map<String, String>.unmodifiable(<String, String>{
    for (final nodeId in <String>[...ep01Grade13NodeIds, ...ep01Grade46NodeIds])
      nodeId: 'assets/audio/vo/$nodeId.mp3',
  });

  /// Himpunan seluruh 30 `nodeId` yang memiliki narasi VO resmi.
  static final Set<String> allowedVoiceOverNodeIds =
      Set<String>.unmodifiable(_voiceOverByNodeId.keys);

  /// Mengembalikan path aset bundle (`assets/audio/vo/<nodeId>.mp3`) hanya jika
  /// [nodeId] terdaftar dalam *allowlist* resmi; `null` untuk ID asing/tidak sah.
  static String? voiceOverForNode(String nodeId) => _voiceOverByNodeId[nodeId];

  /// Mengembalikan path relatif tanpa prefix `assets/` untuk `AssetSource`.
  static String toAssetSourcePath(String bundlePath) {
    if (bundlePath.startsWith(_assetsPrefix)) {
      return bundlePath.substring(_assetsPrefix.length);
    }
    return bundlePath;
  }

  /// Validasi *defense-in-depth* bahwa [assetSourcePath] benar-benar path aset
  /// audio lokal yang aman (bebas `..`, `\\`, maupun skema URL `://`).
  static bool isAllowedAssetSourcePath(String assetSourcePath) {
    if (assetSourcePath.isEmpty ||
        assetSourcePath.contains('..') ||
        assetSourcePath.contains('\\') ||
        assetSourcePath.contains('://')) {
      return false;
    }
    return assetSourcePath.startsWith('audio/sfx/') ||
        assetSourcePath.startsWith('audio/vo/');
  }

  /// Seluruh 8 path bundle SFX.
  static final List<String> allSfxBundlePaths = List<String>.unmodifiable(
    SoundEffect.values.map((sfx) => sfx.bundlePath),
  );

  /// Seluruh 30 path bundle Voice-Over Episode 01.
  static final List<String> allVoiceOverBundlePaths = List<String>.unmodifiable(
    _voiceOverByNodeId.values,
  );

  /// Seluruh 38 path bundle audio lokal (8 SFX + 30 VO).
  static final List<String> allAudioBundlePaths = List<String>.unmodifiable(
    <String>[...allSfxBundlePaths, ...allVoiceOverBundlePaths],
  );
}
