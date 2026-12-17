import 'package:flutter/material.dart';

import '../../core/theme/stage_tokens.dart';

/// Token warna Sahabat Cilik yang seluruh pasangan teks/latarnya memenuhi
/// kontras minimum **WCAG 2.2 AA (>= 4.5:1 untuk teks normal, >= 3:1 untuk UI)**.
abstract final class AppColors {
  // Permukaan & latar hangat ramah anak.
  static const Color background = Color(0xFFFFFBF2);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceSoft = Color(0xFFF3F6FA);
  static const Color border = Color(0xFFC5D0E0);

  // Teks kontras tinggi (> 14:1 dan > 7.5:1 di atas background/surface).
  static const Color textPrimary = Color(0xFF16233B);
  static const Color textSecondary = Color(0xFF3E4E68);

  // Aksi utama & sekunder (teks putih #FFFFFF memiliki kontras >= 6.0:1).
  static const Color primary = Color(0xFF165BAA);
  static const Color primaryDark = Color(0xFF0D3E78);
  static const Color primarySoft = Color(0xFFE7F0FB);
  static const Color secondary = Color(0xFF0F6B5D);
  static const Color secondaryDark = Color(0xFF094B41);
  static const Color secondarySoft = Color(0xFFE5F5F1);

  // Tombol bantuan & peringatan aman (teks putih #FFFFFF kontras ~6.0:1).
  static const Color helpAccent = Color(0xFF9A4D00);
  static const Color helpDark = Color(0xFF6B3400);
  static const Color helpSoft = Color(0xFFFFF2E2);

  // Aksen bintang/lencana game (goldText di atas goldSoft kontras >= 6.2:1).
  static const Color goldBright = Color(0xFFFFC947);
  static const Color goldSoft = Color(0xFFFFF6DB);
  static const Color goldBorder = Color(0xFFD99500);
  static const Color goldText = Color(0xFF7A4B00);

  // Latar langit & taman sekolah untuk nuansa game kartun hangat.
  static const Color skyTop = Color(0xFFD6ECFF);
  static const Color skyMid = Color(0xFFF1F8FF);
  static const Color meadowBottom = Color(0xFFFFF9E8);
  static const Color grassLight = Color(0xFF9BE09B);
  static const Color grassMid = Color(0xFF5FB46F);

  // Feedback & status.
  static const Color supportiveBg = Color(0xFFE6F6F0);
  static const Color supportiveBorder = Color(0xFF0F6B5D);
  static const Color reflectiveBg = Color(0xFFE8F1FC);
  static const Color reflectiveBorder = Color(0xFF165BAA);

  // Aksi destruktif (reset progres — teks putih #FFFFFF kontras ~6.0:1).
  static const Color danger = Color(0xFFB42318);
  static const Color dangerSoft = Color(0xFFFEECEB);
}

/// Konstanta tata letak dan aksesibilitas terukur.
abstract final class AppMetrics {
  /// Ukuran minimal *touch target* ramah anak SD (`64×64 dp`, melampaui WCAG 48 dp).
  static const double minTouchTarget = 64.0;

  /// Lebar baca maksimal pada Web/desktop agar nyaman dibaca anak SD.
  static const double maxReadingWidth = 760.0;

  /// Lebar maksimal untuk halaman beranda/peta pada layar lebar.
  static const double maxDashboardWidth = 960.0;

  static const double radiusMd = 14.0;
  static const double radiusLg = 20.0;
}

/// Pembangun tema lokal Flutter tanpa ketergantungan font remote/CDN.
abstract final class AppTheme {
  static ThemeData buildTheme() {
    const colorScheme = ColorScheme(
      brightness: Brightness.light,
      primary: AppColors.primary,
      onPrimary: Colors.white,
      primaryContainer: AppColors.primarySoft,
      onPrimaryContainer: AppColors.textPrimary,
      secondary: AppColors.secondary,
      onSecondary: Colors.white,
      secondaryContainer: AppColors.secondarySoft,
      onSecondaryContainer: AppColors.textPrimary,
      error: AppColors.danger,
      onError: Colors.white,
      errorContainer: AppColors.dangerSoft,
      onErrorContainer: AppColors.textPrimary,
      surface: AppColors.surface,
      onSurface: AppColors.textPrimary,
      onSurfaceVariant: AppColors.textSecondary,
      outline: AppColors.border,
    );

    const buttonMinSize = Size(
      AppMetrics.minTouchTarget,
      AppMetrics.minTouchTarget,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      fontFamily: StageTypography.bodyFamily,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: StageColors.pageCream,
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 1,
        centerTitle: false,
        toolbarHeight: AppMetrics.minTouchTarget,
        leadingWidth: AppMetrics.minTouchTarget,
        titleTextStyle: TextStyle(
          color: AppColors.textPrimary,
          fontSize: 20,
          fontWeight: FontWeight.w700,
        ),
      ),
      textTheme: const TextTheme(
        headlineMedium: TextStyle(
          color: AppColors.textPrimary,
          fontSize: 24,
          fontWeight: FontWeight.w800,
          height: 1.3,
        ),
        headlineSmall: TextStyle(
          color: AppColors.textPrimary,
          fontSize: 21,
          fontWeight: FontWeight.w700,
          height: 1.35,
        ),
        titleLarge: TextStyle(
          color: AppColors.textPrimary,
          fontSize: 19,
          fontWeight: FontWeight.w700,
          height: 1.35,
        ),
        titleMedium: TextStyle(
          color: AppColors.textPrimary,
          fontSize: 17,
          fontWeight: FontWeight.w700,
          height: 1.35,
        ),
        bodyLarge: TextStyle(
          color: AppColors.textPrimary,
          fontSize: 16,
          fontWeight: FontWeight.w400,
          height: 1.55,
        ),
        bodyMedium: TextStyle(
          color: AppColors.textSecondary,
          fontSize: 15,
          fontWeight: FontWeight.w400,
          height: 1.5,
        ),
        labelLarge: TextStyle(
          color: AppColors.textPrimary,
          fontSize: 16,
          fontWeight: FontWeight.w700,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          minimumSize: buttonMinSize,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppMetrics.radiusMd),
          ),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          minimumSize: buttonMinSize,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppMetrics.radiusMd),
          ),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.primary,
          side: const BorderSide(color: AppColors.primary, width: 1.5),
          minimumSize: buttonMinSize,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppMetrics.radiusMd),
          ),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.primary,
          minimumSize: buttonMinSize,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          minimumSize: buttonMinSize,
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppMetrics.radiusLg),
          side: const BorderSide(color: AppColors.border, width: 1.2),
        ),
      ),
    );
  }
}
