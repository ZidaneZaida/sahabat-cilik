import 'package:flutter/foundation.dart';

import '../../../../data/local_storage/local_storage_models.dart';
import '../../../../game_engine/models/grade_track.dart';

/// Tingkatan presentasi berdasarkan kelas SD anak untuk menyesuaikan penyajian
/// antarmuka cerita secara bertahap tanpa mengubah skema JSON maupun state inti.
enum GradeTier {
  /// Tingkat 1 untuk anak SD **Kelas 1–2** (berorientasi suara dan kalimat sangat singkat).
  tier1,

  /// Tingkat 2 untuk anak SD **Kelas 3–4** (transisi membaca mandiri dengan panduan visual).
  tier2,

  /// Tingkat 3 untuk anak SD **Kelas 5–6** (refleksi lebih mendalam bagi pembaca lancar).
  tier3;

  /// Memetakan nomor kelas [grade] (`'1'`–`'6'`) bersama jalur konten [track]
  /// menjadi [GradeTier].
  ///
  /// Pemetaan sah:
  /// - `'1'`, `'2'` pada [GradeTrack.grade13] → [GradeTier.tier1]
  /// - `'3'` pada [GradeTrack.grade13] → [GradeTier.tier2]
  /// - `'4'` pada [GradeTrack.grade46] → [GradeTier.tier2]
  /// - `'5'`, `'6'` pada [GradeTrack.grade46] → [GradeTier.tier3]
  ///
  /// Jika [grade] bernilai `null`, tidak dapat diuraikan, berada di luar `1–6`,
  /// atau tidak konsisten dengan [track] (`1–3` harus cocok dengan `grade_1_3`,
  /// `4–6` harus cocok dengan `grade_4_6`), fungsi ini memercayai [track] dan
  /// mengembalikan tingkat terendah pada jalur tersebut (`grade_1_3` → [tier1],
  /// `grade_4_6` → [tier2]).
  static GradeTier fromGrade(String? grade, GradeTrack track) {
    final normalized = grade?.trim();
    return switch (track) {
      GradeTrack.grade13 => switch (normalized) {
        '1' || '2' => GradeTier.tier1,
        '3' => GradeTier.tier2,
        _ => GradeTier.tier1,
      },
      GradeTrack.grade46 => switch (normalized) {
        '4' => GradeTier.tier2,
        '5' || '6' => GradeTier.tier3,
        _ => GradeTier.tier2,
      },
    };
  }

  /// Menurunkan [GradeTier] dari profil lokal [profile].
  ///
  /// Mengembalikan [GradeTier.tier1] apabila [profile] bernilai `null`.
  static GradeTier fromProfile(LocalProfile? profile) {
    if (profile == null) {
      return GradeTier.tier1;
    }
    return fromGrade(profile.grade, profile.gradeTrack);
  }
}

/// Konfigurasi perilaku dan dimensi antarmuka per [GradeTier] untuk Story Player.
///
/// Nilai bawaan pada konstruktor cocok dengan perilaku standar (Tier 2) sehingga
/// setiap widget yang tidak menerima konfigurasi khusus tetap berperilaku identik.
@immutable
final class TierUiConfig {
  /// Membuat konfigurasi tampilan tier secara eksplisit dengan nilai bawaan
  /// yang mempertahankan perilaku standar saat ini.
  const TierUiConfig({
    this.preferShortText = false,
    this.choiceCardMinHeight = 64.0,
    this.choiceCardFontSize = 17.5,
    this.speakOnNodeEntry = false,
    this.idleHighlightDelay,
    this.prominentUpstanderTrigger = false,
  });

  /// Mengembalikan konfigurasi [TierUiConfig] standar untuk [tier].
  ///
  /// - [GradeTier.tier1] (Kelas 1–2): `preferShortText: true`, kartu pilihan
  ///   `88 dp` / `20 sp`, bicara otomatis sekali via TTS saat masuk node tanpa
  ///   aset VO terekam, dan sorotan tombol Dengarkan setelah `12 detik` diam.
  /// - [GradeTier.tier2] (Kelas 3–4): perilaku standar saat ini.
  /// - [GradeTier.tier3] (Kelas 5–6): tombol pemicu Jurus Upstander lebih
  ///   menonjol di lokasi yang sudah ditampilkan oleh gerbang yang ada.
  factory TierUiConfig.forTier(GradeTier tier) {
    return switch (tier) {
      GradeTier.tier1 => const TierUiConfig(
        preferShortText: true,
        choiceCardMinHeight: 88.0,
        choiceCardFontSize: 20.0,
        speakOnNodeEntry: true,
        idleHighlightDelay: Duration(seconds: 12),
        prominentUpstanderTrigger: false,
      ),
      GradeTier.tier2 => const TierUiConfig(),
      GradeTier.tier3 => const TierUiConfig(prominentUpstanderTrigger: true),
    };
  }

  /// Apakah teks singkat (`shortText`) diprioritaskan.
  final bool preferShortText;

  /// Tinggi minimal kartu pilihan [StoryChoiceCardButton] (dalam `dp`).
  final double choiceCardMinHeight;

  /// Ukuran font label kartu pilihan [StoryChoiceCardButton] (dalam `sp`).
  final double choiceCardFontSize;

  /// Apakah teks tampilan dibacakan sekali via TTS saat masuk node tanpa aset VO.
  final bool speakOnNodeEntry;

  /// Jeda diam sebelum menyorot tombol Dengarkan sekali, atau `null` jika nonaktif.
  final Duration? idleHighlightDelay;

  /// Apakah tombol pemicu Jurus Upstander dibuat lebih menonjol saat tampil.
  final bool prominentUpstanderTrigger;
}
