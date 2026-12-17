import 'package:flutter/material.dart';

/// Kurva animasi kenyal (*bouncy*) utama yang dipakai pada seluruh transisi
/// masuk layar, tekan-lepas [ChunkyButton], dan pemilihan balon kelas.
const Cubic kBouncy = Cubic(0.34, 1.56, 0.64, 1.0);

/// Palet warna resmi **Sahabat Cilik** sesuai referensi desain
/// `sahabat-cilik-referensi.html` untuk anak SD kelas 1–3 (6–9 tahun).
abstract final class StageColors {
  static const Color primaryBlue = Color(0xFF1E6FE0);
  static const Color primaryBlueD = Color(0xFF1659AC);
  static const Color sunYellow = Color(0xFFFFC93C);
  static const Color sunYellowD = Color(0xFFD9A000);
  static const Color teal = Color(0xFF19B38A);
  static const Color tealD = Color(0xFF0E8A68);
  static const Color coral = Color(0xFFFF7A6B);
  static const Color coralD = Color(0xFFD9564A);
  static const Color purple = Color(0xFF8E6CF0);
  static const Color ink = Color(0xFF1F2A44);
  static const Color pageCream = Color(0xFFFFF6E0);
  static const Color cardWhite = Color(0xFFFFFFFF);

  /// Warna pendukung latar panggung, input teks, dan bayangan kartu.
  static const Color stageBackdrop = Color(0xFFF6D9A8);
  static const Color inputFill = Color(0xFFF4F8FF);
  static const Color inputBorder = Color(0xFFBFD3F2);
  static const Color cardShadowTint = Color(0xFFD6E4F7);
  static const Color balloonString = Color(0xFF8A9BB8);
  static const Color veilTint = Color(0x9EFFFAEB);
  static const Color gateBarrier = Color(0x991F2A44);
  static const Color focusPurple = Color(0xFF8E6CF0);

  /// Urutan 5 warna ceria huruf judul `"Sahabat Cilik"` dan konfeti.
  static const List<Color> titleAndConfettiPalette = <Color>[
    sunYellow,
    coral,
    teal,
    purple,
    primaryBlue,
  ];
}

/// Konstanta radius membulat untuk kartu, balon ucapan, tombol 3D, dan panggung.
abstract final class StageRadii {
  static const double r20 = 20.0;
  static const double r24 = 24.0;
  static const double r28 = 28.0;
  static const double r32 = 32.0;
  static const double r36 = 36.0;
  static const double r40 = 40.0;
  static const double pill = 99.0;

  /// Ukuran target sentuh minimal anak SD kelas 1–3 (`64×64 dp`).
  static const double minTouchTarget = 64.0;
}

/// Koleksi bayangan berlapis (*crisp near + soft far*) agar tidak ada satu pun
/// elemen utama memakai bayangan tunggal yang datar.
abstract final class StageShadows {
  /// Bayangan lembut berlapis untuk kartu tempel, balon ucapan, dan dialog.
  static const List<BoxShadow> soft = <BoxShadow>[
    BoxShadow(
      color: StageColors.cardShadowTint,
      offset: Offset(0, 6),
      blurRadius: 0,
    ),
    BoxShadow(
      color: Color(0x33000000),
      offset: Offset(0, 18),
      blurRadius: 28,
    ),
  ];

  /// Bayangan panggung utama `.stage`: bingkai putih `6 dp` + bayangan jauh biru.
  static const List<BoxShadow> stageFrame = <BoxShadow>[
    BoxShadow(
      color: StageColors.cardWhite,
      offset: Offset.zero,
      blurRadius: 0,
      spreadRadius: 6,
    ),
    BoxShadow(
      color: Color(0x471E3C78),
      offset: Offset(0, 22),
      blurRadius: 50,
    ),
  ];

  /// Bayangan 3D berlapis untuk [ChunkyButton] (menipis ketika [pressed] aktif).
  static List<BoxShadow> button3d(
    Color c,
    Color cD, {
    bool pressed = false,
    bool giant = false,
  }) {
    if (pressed) {
      return <BoxShadow>[
        BoxShadow(
          color: cD,
          offset: const Offset(0, 2),
          blurRadius: 0,
        ),
        BoxShadow(
          color: cD.withValues(alpha: 0.30),
          offset: const Offset(0, 4),
          blurRadius: 8,
        ),
      ];
    }
    return <BoxShadow>[
      BoxShadow(
        color: cD,
        offset: Offset(0, giant ? 10 : 8),
        blurRadius: 0,
      ),
      BoxShadow(
        color: giant
            ? const Color(0x66D9564A)
            : const Color(0x59225AAC),
        offset: Offset(0, giant ? 20 : 16),
        blurRadius: giant ? 26 : 22,
      ),
    ];
  }

  /// Bayangan berlapis untuk pil atas, tombol mute, dan lencana kecil.
  static List<BoxShadow> pill(Color crispColor) {
    return <BoxShadow>[
      BoxShadow(
        color: crispColor,
        offset: const Offset(0, 4),
        blurRadius: 0,
      ),
      const BoxShadow(
        color: Color(0x281E3C78),
        offset: Offset(0, 10),
        blurRadius: 16,
      ),
    ];
  }
}

/// Pembangun tipografi lokal 100% *offline* yang menunjuk ke keluarga
/// `'Fredoka'` (judul/tombol/balon) dan `'Nunito'` (isi) dengan fallback
/// sistem bulat saat berkas `.ttf` belum ditaruh di `assets/fonts/`.
abstract final class StageTypography {
  static const String headlineFamily = 'Fredoka';
  static const String bodyFamily = 'Nunito';
  static const List<String> roundedFallback = <String>[
    'Arial Rounded MT Bold',
    'Segoe UI',
    'Roboto',
    'sans-serif',
  ];

  /// Gaya teks judul, tombol 3D, dan balon ucapan (`Fredoka` tebal membulat).
  static TextStyle headline({
    required double fontSize,
    FontWeight fontWeight = FontWeight.w700,
    Color color = StageColors.ink,
    double? height,
    List<Shadow>? shadows,
  }) {
    return TextStyle(
      fontFamily: headlineFamily,
      fontFamilyFallback: roundedFallback,
      fontSize: fontSize,
      fontWeight: fontWeight,
      fontVariations: <FontVariation>[
        FontVariation('wght', fontWeight.value.toDouble()),
      ],
      color: color,
      height: height,
      shadows: shadows,
    );
  }

  /// Gaya teks isi, tautan, dan lencana (`Nunito` jelas ramah anak kelas 1–3).
  static TextStyle body({
    required double fontSize,
    FontWeight fontWeight = FontWeight.w800,
    Color color = StageColors.ink,
    double? height,
    TextDecoration? decoration,
  }) {
    return TextStyle(
      fontFamily: bodyFamily,
      fontFamilyFallback: roundedFallback,
      fontSize: fontSize,
      fontWeight: fontWeight,
      fontVariations: <FontVariation>[
        FontVariation('wght', fontWeight.value.toDouble()),
      ],
      color: color,
      height: height ?? 1.3,
      decoration: decoration,
    );
  }
}
