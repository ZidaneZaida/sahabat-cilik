import 'dart:async';

import 'package:flutter/material.dart';

import '../../game_engine/models/story_node.dart';

/// Lima karakter inti Sahabat Cilik dengan warna aksen WCAG AA.
enum StoryCharacterId {
  bima('Bima', Color(0xFF165BAA)),
  lala('Lala', Color(0xFF0F6B5D)),
  riko('Riko', Color(0xFF9A4D00)),
  dito('Dito', Color(0xFF5B328A)),
  buSari('Bu Sari', Color(0xFF0C5E52));

  const StoryCharacterId(this.displayName, this.accentColor);

  final String displayName;
  final Color accentColor;

  static StoryCharacterId? tryFromKey(String? raw) {
    if (raw == null) return null;
    final normalized = raw.trim().toLowerCase();
    return switch (normalized) {
      'bima' => StoryCharacterId.bima,
      'lala' => StoryCharacterId.lala,
      'riko' => StoryCharacterId.riko,
      'dito' => StoryCharacterId.dito,
      'bu sari' || 'bu_sari' => StoryCharacterId.buSari,
      _ => null,
    };
  }

  static StoryCharacterId? fromActiveSpeaker(ActiveSpeaker? speaker) {
    return switch (speaker) {
      ActiveSpeaker.bima => StoryCharacterId.bima,
      ActiveSpeaker.lala => StoryCharacterId.lala,
      ActiveSpeaker.riko => StoryCharacterId.riko,
      ActiveSpeaker.dito => StoryCharacterId.dito,
      ActiveSpeaker.buSari => StoryCharacterId.buSari,
      ActiveSpeaker.narrator || null => null,
    };
  }
}

/// Ekspresi karakter untuk panggung visual novel Sahabat Cilik.
enum CharacterExpression {
  senang('senang'),
  sedih('sedih'),
  mengejek('mengejek'),
  terkejut('terkejut'),
  khawatir('khawatir'),
  ragu('ragu'),
  lega('lega'),
  suportif('ramah'),
  serius('serius');

  const CharacterExpression(this.label);

  final String label;
}

/// Registry terpusat & *type-safe* untuk seluruh 16 aset ilustrasi lokal
/// **Sahabat Cilik** (100% offline bundle, 0 jaringan/CDN eksternal).
abstract final class AppAssets {
  // --- 3 Latar Sekolah (JPEG teroptimasi maks 1280px) ---
  static const String bgHalamanSekolah =
      'assets/images/backgrounds/bg_halaman_sekolah.jpg';
  static const String bgKoridorSekolah =
      'assets/images/backgrounds/bg_koridor_sekolah.jpg';
  static const String bgRuangGuru =
      'assets/images/backgrounds/bg_ruang_guru.jpg';

  // --- Latar Episode 02 (Taman Bermain) ---
  static const String bgTamanBermain =
      'assets/images/backgrounds/bg_taman_bermain.jpeg';

  // --- Latar Episode 03 (Perpustakaan Sekolah) ---
  static const String bgPerpustakaan =
      'assets/images/backgrounds/bg_perpustakaan.jpeg';

  // --- 8 Sprite Karakter Knees-Up Transparan (RGBA PNG tinggi 720px) ---
  static const String charBimaSedih =
      'assets/images/characters/char_bima_sedih.png';
  static const String charBimaSenang =
      'assets/images/characters/char_bima_senang.png';
  static const String charLalaSenang =
      'assets/images/characters/char_lala_senang.png';
  static const String charLalaKhawatir =
      'assets/images/characters/char_lala_khawatir.png';
  static const String charRikoMengejek =
      'assets/images/characters/char_riko_mengejek.png';
  static const String charRikoTerkejut =
      'assets/images/characters/char_riko_terkejut.png';
  static const String charDitoRagu =
      'assets/images/characters/char_dito_ragu.png';
  static const String charBuSariRamah =
      'assets/images/characters/char_bu_sari_ramah.png';

  // --- 1 Lencana Penghargaan (RGBA PNG maks 512px) ---
  static const String badgeEp01SahabatPeduli =
      'assets/images/rewards/badge_ep01_sahabat_peduli.png';

  // --- 4 Stiker Koleksi (RGBA PNG maks 512px, siap pakai untuk Tahap 3) ---
  static const String stickerBukuBima =
      'assets/images/stickers/sticker_buku_bima.png';
  static const String stickerPelangiSekolah =
      'assets/images/stickers/sticker_pelangi_sekolah.png';
  static const String stickerAyunanCeria =
      'assets/images/stickers/sticker_ayunan_ceria.png';
  static const String stickerKucingSekolah =
      'assets/images/stickers/sticker_kucing_sekolah.png';

  // --- Stiker Episode 02 (Lapangan & Taman Bermain) ---
  static const String stickerBolaKebersamaan =
      'assets/images/stickers/sticker_bola_kebersamaan.png';

  // --- Stiker Episode 03 (Perpustakaan Sekolah) ---
  static const String stickerBukuCeria =
      'assets/images/stickers/sticker_buku_ceria.png';
  static const String stickerLampuBelajar =
      'assets/images/stickers/sticker_lampu_belajar.png';

  /// Daftar lengkap seluruh 16 aset gambar lokal terdaftar di `pubspec.yaml`.
  static const List<String> allImages = <String>[
    bgHalamanSekolah,
    bgKoridorSekolah,
    bgRuangGuru,
    charBimaSedih,
    charBimaSenang,
    charLalaSenang,
    charLalaKhawatir,
    charRikoMengejek,
    charRikoTerkejut,
    charDitoRagu,
    charBuSariRamah,
    badgeEp01SahabatPeduli,
    stickerBukuBima,
    stickerPelangiSekolah,
    stickerAyunanCeria,
    stickerKucingSekolah,
  ];

  /// Daftar 3 aset hero *above-the-fold* untuk layar awal (hemat bandwidth Web).
  static const List<String> homeHeroPrecacheImages = <String>[
    bgHalamanSekolah,
    charBimaSenang,
    charLalaSenang,
  ];

  /// Daftar 12 aset aktif yang dipakai sepanjang alur Episode 01 untuk precache.
  static const List<String> episode01PrecacheImages = <String>[
    bgHalamanSekolah,
    bgKoridorSekolah,
    bgRuangGuru,
    charBimaSedih,
    charBimaSenang,
    charLalaSenang,
    charLalaKhawatir,
    charRikoMengejek,
    charRikoTerkejut,
    charDitoRagu,
    charBuSariRamah,
    badgeEp01SahabatPeduli,
  ];

  /// Daftar aset aktif yang dipakai sepanjang alur Episode 02 untuk precache.
  static const List<String> episode02PrecacheImages = <String>[
    bgTamanBermain,
    charBimaSedih,
    charBimaSenang,
    charLalaSenang,
    charLalaKhawatir,
    charRikoMengejek,
    charRikoTerkejut,
    charDitoRagu,
    charBuSariRamah,
    stickerAyunanCeria,
    stickerBolaKebersamaan,
  ];

  /// Daftar aset aktif yang dipakai sepanjang alur Episode 03 untuk precache.
  static const List<String> episode03PrecacheImages = <String>[
    bgPerpustakaan,
    charBimaSedih,
    charBimaSenang,
    charLalaSenang,
    charLalaKhawatir,
    charRikoMengejek,
    charRikoTerkejut,
    charBuSariRamah,
    stickerBukuCeria,
    stickerLampuBelajar,
  ];

  /// Pemetaan latar berdasarkan ID lokasi (mendukung ID JSON `bg_school_*`,
  /// `bg_taman_bermain`, `bg_perpustakaan`, maupun kunci deskriptif bahasa Indonesia).
  static String backgroundForAssetId(String? assetId) {
    final normalized = assetId?.trim().toLowerCase();
    return switch (normalized) {
      'bg_perpustakaan' || 'perpustakaan' || 'bg_library' => bgPerpustakaan,
      'bg_taman_bermain' ||
      'taman_bermain' ||
      'bg_playground' => bgTamanBermain,
      'bg_school_corridor' ||
      'koridor_sekolah' ||
      'bg_koridor_sekolah' => bgKoridorSekolah,
      'bg_teacher_room' || 'ruang_guru' || 'bg_ruang_guru' => bgRuangGuru,
      'bg_school_yard' ||
      'halaman_sekolah' ||
      'bg_halaman_sekolah' ||
      _ => bgHalamanSekolah,
    };
  }

  /// Pemetaan sprite karakter knees-up PNG berdasarkan [character] & [expression].
  static String characterSprite(
    StoryCharacterId character,
    CharacterExpression expression,
  ) {
    return switch (character) {
      StoryCharacterId.bima => switch (expression) {
        CharacterExpression.sedih ||
        CharacterExpression.khawatir ||
        CharacterExpression.ragu => charBimaSedih,
        CharacterExpression.senang ||
        CharacterExpression.lega ||
        CharacterExpression.suportif ||
        CharacterExpression.serius ||
        CharacterExpression.mengejek ||
        CharacterExpression.terkejut => charBimaSenang,
      },
      StoryCharacterId.lala => switch (expression) {
        CharacterExpression.khawatir ||
        CharacterExpression.sedih ||
        CharacterExpression.ragu ||
        CharacterExpression.serius => charLalaKhawatir,
        CharacterExpression.senang ||
        CharacterExpression.suportif ||
        CharacterExpression.lega ||
        CharacterExpression.mengejek ||
        CharacterExpression.terkejut => charLalaSenang,
      },
      // Catatan: pada Episode 01, Riko hanya tampil pada ekspresi mengejek dan
      // terkejut/serius. Jika episode mendatang menampilkan Riko berdamai/ramah,
      // tambahkan aset sprite netral/senang baru daripada memakai sprite mengejek.
      StoryCharacterId.riko => switch (expression) {
        CharacterExpression.terkejut ||
        CharacterExpression.serius ||
        CharacterExpression.khawatir ||
        CharacterExpression.sedih ||
        CharacterExpression.ragu => charRikoTerkejut,
        CharacterExpression.mengejek ||
        CharacterExpression.senang ||
        CharacterExpression.lega ||
        CharacterExpression.suportif => charRikoMengejek,
      },
      StoryCharacterId.dito => charDitoRagu,
      StoryCharacterId.buSari => charBuSariRamah,
    };
  }

  /// Pemetaan aset lencana/hadiah penghargaan berdasarkan [badgeId].
  static String rewardBadge(String? badgeId) {
    final normalized = badgeId?.trim().toLowerCase();
    return switch (normalized) {
      'sticker_ayunan_ceria' => stickerAyunanCeria,
      'sticker_bola_kebersamaan' => stickerBolaKebersamaan,
      'sticker_buku_ceria' => stickerBukuCeria,
      'sticker_lampu_belajar' => stickerLampuBelajar,
      'badge_ep01_sahabat_peduli' || _ => badgeEp01SahabatPeduli,
    };
  }

  /// Pemetaan stiker koleksi lokal berdasarkan [stickerId].
  static String? stickerById(String stickerId) {
    return switch (stickerId.trim().toLowerCase()) {
      'sticker_buku_bima' => stickerBukuBima,
      'sticker_pelangi_sekolah' => stickerPelangiSekolah,
      'sticker_ayunan_ceria' => stickerAyunanCeria,
      'sticker_kucing_sekolah' => stickerKucingSekolah,
      'sticker_bola_kebersamaan' => stickerBolaKebersamaan,
      'sticker_buku_ceria' => stickerBukuCeria,
      'sticker_lampu_belajar' => stickerLampuBelajar,
      _ => null,
    };
  }

  /// Daftar stiker lokal untuk precache saat membuka Taman Sahabatku.
  static const List<String> gardenStickerPrecacheImages = <String>[
    stickerKucingSekolah,
    stickerBukuBima,
    stickerPelangiSekolah,
    stickerAyunanCeria,
    stickerBolaKebersamaan,
    stickerBukuCeria,
    stickerLampuBelajar,
  ];

  /// Melakukan *precaching* ringan hanya untuk 3 gambar *above-the-fold* di layar awal.
  static void precacheHomeHero(BuildContext context) {
    _precachePaths(context, homeHeroPrecacheImages);
  }

  /// Melakukan *precaching* non-blocking 4 aset stiker saat membuka Taman Sahabatku.
  static void precacheGardenStickers(BuildContext context) {
    _precachePaths(context, gardenStickerPrecacheImages);
  }

  /// Melakukan *precaching* non-blocking untuk 12 aset Episode 01 saat memasuki
  /// Story Player agar transisi antar-adegan mulus tanpa kedip dan aman di tes.
  static void precacheEpisode01(BuildContext context) {
    _precachePaths(context, episode01PrecacheImages);
  }

  /// Melakukan *precaching* non-blocking untuk aset Episode 02 (Taman Bermain).
  static void precacheEpisode02(BuildContext context) {
    _precachePaths(context, episode02PrecacheImages);
  }

  /// Melakukan *precaching* non-blocking untuk aset Episode 03 (Perpustakaan Sekolah).
  static void precacheEpisode03(BuildContext context) {
    _precachePaths(context, episode03PrecacheImages);
  }

  static void _precachePaths(BuildContext context, List<String> paths) {
    for (final path in paths) {
      unawaited(
        precacheImage(
          AssetImage(path),
          context,
          onError: (_, _) {},
        ).catchError((_) {}),
      );
    }
  }
}
