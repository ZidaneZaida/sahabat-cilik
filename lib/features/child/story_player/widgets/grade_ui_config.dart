import 'package:flutter/foundation.dart';

import '../../../../data/local_storage/local_storage_models.dart';
import '../../../../game_engine/models/grade_track.dart';
import 'grade_tier_config.dart';

/// Tingkat penonjolan tombol pemicu **Jurus Upstander** (*"Apa yang Bisa Kamu
/// Lakukan?"*) pada layar adegan konflik.
enum UpstanderProminence {
  /// Tampilan standar (Kelas 1–3): tombol berbingkai lembut di bawah Kacamata
  /// Empati dengan target sentuh minimal `64 dp`.
  normal,

  /// Tampilan menengah (Kelas 4): tombol berbingkai tegas bertinggi minimal
  /// `68 dp` dengan penekanan visual tambahan di bawah Kacamata Empati.
  medium,

  /// Tampilan menonjol (Kelas 5–6): tombol penuh berkontras tinggi minimal
  /// `76 dp` yang diletakkan di atas Kacamata Empati.
  prominent,
}

/// Konfigurasi presentasi dan perilaku antarmuka per nomor kelas SD (`'1'`–`'6'`)
/// untuk Story Player yang dikomposisikan di atas [GradeTier] dan [TierUiConfig].
///
/// Nilai setiap kelas didefinisikan sebagai konstanta eksplisit yang sudah
/// direkonsiliasi terhadap kontrak tes yang ada (termasuk `idleHintMs = 12000`
/// untuk Kelas 1), tanpa menduplikasi pemetaan tier dari [GradeTier] maupun
/// [TierUiConfig].
@immutable
final class GradeUiConfig {
  /// Membuat konfigurasi tampilan untuk satu nomor kelas SD.
  const GradeUiConfig._({
    required this.grade,
    required this.tier,
    required this.tierConfig,
    required this.maxSelectCap,
    required this.choiceMinHeight,
    required this.choiceFontSize,
    required this.speakDelayMs,
    required this.idleHintMs,
    required this.upstanderProminence,
    required this.promoteReflection,
  });

  /// Profil bawaan untuk **Kelas 1 SD** (`tier1`):
  /// - `maxSelectCap: 1` (fokus satu stiker emosi)
  /// - kartu pilihan ekstra lega `88 dp` / `22 sp`
  /// - bicara otomatis langsung (`speakDelayMs: 0`) saat node tanpa VO terekam
  /// - sorotan diam tombol Dengarkan pada `12000 ms` (rekonsiliasi kontrak M3)
  static final GradeUiConfig grade1 = GradeUiConfig._(
    grade: '1',
    tier: GradeTier.fromGrade('1', GradeTrack.grade13),
    tierConfig: TierUiConfig.forTier(
      GradeTier.fromGrade('1', GradeTrack.grade13),
    ),
    maxSelectCap: 1,
    choiceMinHeight: 88.0,
    choiceFontSize: 22.0,
    speakDelayMs: 0,
    idleHintMs: 12000,
    upstanderProminence: UpstanderProminence.normal,
    promoteReflection: false,
  );

  /// Profil bawaan untuk **Kelas 2 SD** (`tier1`):
  /// - `maxSelectCap: 1`
  /// - kartu pilihan lega `88 dp` / `20 sp`
  /// - jeda bicara otomatis `1000 ms` sebelum TTS fallback
  /// - sorotan diam tombol Dengarkan pada `10000 ms`
  static final GradeUiConfig grade2 = GradeUiConfig._(
    grade: '2',
    tier: GradeTier.fromGrade('2', GradeTrack.grade13),
    tierConfig: TierUiConfig.forTier(
      GradeTier.fromGrade('2', GradeTrack.grade13),
    ),
    maxSelectCap: 1,
    choiceMinHeight: 88.0,
    choiceFontSize: 20.0,
    speakDelayMs: 1000,
    idleHintMs: 10000,
    upstanderProminence: UpstanderProminence.normal,
    promoteReflection: false,
  );

  /// Profil bawaan untuk **Kelas 3 SD** (`tier2`):
  /// - `maxSelectCap: 2` (boleh pilih hingga 2 stiker emosi pada node v2)
  /// - kartu pilihan `72 dp` / `18 sp`
  /// - jeda bicara otomatis `3000 ms` sebelum TTS fallback
  /// - sorotan diam tombol Dengarkan pada `12000 ms`
  static final GradeUiConfig grade3 = GradeUiConfig._(
    grade: '3',
    tier: GradeTier.fromGrade('3', GradeTrack.grade13),
    tierConfig: TierUiConfig.forTier(
      GradeTier.fromGrade('3', GradeTrack.grade13),
    ),
    maxSelectCap: 2,
    choiceMinHeight: 72.0,
    choiceFontSize: 18.0,
    speakDelayMs: 3000,
    idleHintMs: 12000,
    upstanderProminence: UpstanderProminence.normal,
    promoteReflection: false,
  );

  /// Profil bawaan untuk **Kelas 4 SD** (`tier2`):
  /// - `maxSelectCap: 2`
  /// - kartu pilihan standar `64 dp` / `17.5 sp`
  /// - TTS manual (`speakDelayMs: null`)
  /// - sorotan diam tombol Dengarkan pada `12000 ms`
  /// - penonjolan tombol Jurus Upstander tingkat [UpstanderProminence.medium]
  static final GradeUiConfig grade4 = GradeUiConfig._(
    grade: '4',
    tier: GradeTier.fromGrade('4', GradeTrack.grade46),
    tierConfig: TierUiConfig.forTier(
      GradeTier.fromGrade('4', GradeTrack.grade46),
    ),
    maxSelectCap: 2,
    choiceMinHeight: 64.0,
    choiceFontSize: 17.5,
    speakDelayMs: null,
    idleHintMs: 12000,
    upstanderProminence: UpstanderProminence.medium,
    promoteReflection: false,
  );

  /// Profil bawaan untuk **Kelas 5 SD** (`tier3`):
  /// - `maxSelectCap: 2`
  /// - kartu pilihan standar `64 dp` / `17.5 sp`
  /// - TTS manual (`speakDelayMs: null`), sorotan diam `12000 ms`
  /// - penonjolan tombol Jurus Upstander [UpstanderProminence.prominent]
  /// - penonjolan kartu refleksi (`promoteReflection: true`)
  static final GradeUiConfig grade5 = GradeUiConfig._(
    grade: '5',
    tier: GradeTier.fromGrade('5', GradeTrack.grade46),
    tierConfig: TierUiConfig.forTier(
      GradeTier.fromGrade('5', GradeTrack.grade46),
    ),
    maxSelectCap: 2,
    choiceMinHeight: 64.0,
    choiceFontSize: 17.5,
    speakDelayMs: null,
    idleHintMs: 12000,
    upstanderProminence: UpstanderProminence.prominent,
    promoteReflection: true,
  );

  /// Profil bawaan untuk **Kelas 6 SD** (`tier3`), selaras dengan [grade5].
  static final GradeUiConfig grade6 = GradeUiConfig._(
    grade: '6',
    tier: GradeTier.fromGrade('6', GradeTrack.grade46),
    tierConfig: TierUiConfig.forTier(
      GradeTier.fromGrade('6', GradeTrack.grade46),
    ),
    maxSelectCap: 2,
    choiceMinHeight: 64.0,
    choiceFontSize: 17.5,
    speakDelayMs: null,
    idleHintMs: 12000,
    upstanderProminence: UpstanderProminence.prominent,
    promoteReflection: true,
  );

  /// Memetakan nomor kelas [grade] (`'1'`–`'6'`) bersama jalur konten [track]
  /// menjadi [GradeUiConfig].
  ///
  /// Aturan *fallback* aman: bila [grade] bernilai `null`, kosong, tidak valid,
  /// berada di luar `1–6`, atau tidak konsisten dengan [track] (`1–3` untuk
  /// [GradeTrack.grade13], `4–6` untuk [GradeTrack.grade46]), fungsi ini
  /// memercayai [track] dan mengembalikan kelas awal jalur tersebut (`'1'` untuk
  /// `grade_1_3`, `'4'` untuk `grade_4_6`).
  factory GradeUiConfig.fromGrade(String? grade, GradeTrack track) {
    final normalized = grade?.trim();
    return switch (track) {
      GradeTrack.grade13 => switch (normalized) {
        '1' => grade1,
        '2' => grade2,
        '3' => grade3,
        _ => grade1,
      },
      GradeTrack.grade46 => switch (normalized) {
        '4' => grade4,
        '5' => grade5,
        '6' => grade6,
        _ => grade4,
      },
    };
  }

  /// Menurunkan [GradeUiConfig] dari profil lokal [profile].
  ///
  /// Mengembalikan [grade1] apabila [profile] bernilai `null`.
  factory GradeUiConfig.fromProfile(LocalProfile? profile) {
    if (profile == null) {
      return grade1;
    }
    return GradeUiConfig.fromGrade(profile.grade, profile.gradeTrack);
  }

  /// Nomor kelas SD teresolusi (`'1'` sampai `'6'`).
  final String grade;

  /// Tingkatan [GradeTier] hasil delegasi langsung dari [GradeTier.fromGrade].
  final GradeTier tier;

  /// Konfigurasi tier induk hasil delegasi langsung dari [TierUiConfig.forTier].
  final TierUiConfig tierConfig;

  /// Apakah teks singkat (`shortText`) diprioritaskan (didelegasikan ke
  /// [tierConfig]).
  bool get preferShortText => tierConfig.preferShortText;

  /// Batas atas jumlah stiker emosi yang dapat dipilih anak pada papan v2
  /// (`1` untuk Kelas 1–2, `2` untuk Kelas 3–6).
  final int maxSelectCap;

  /// Tinggi minimal kartu pilihan [StoryChoiceCardButton] (dalam `dp`).
  final double choiceMinHeight;

  /// Ukuran font label kartu pilihan [StoryChoiceCardButton] (dalam `sp`).
  final double choiceFontSize;

  /// Jeda (dalam milidetik) sebelum membacakan teks secara otomatis via TTS
  /// pada node tanpa aset VO terekam, atau `null` bila TTS hanya manual.
  final int? speakDelayMs;

  /// Durasi diam (dalam milidetik) sebelum menampilkan sorotan tombol Dengarkan.
  final int idleHintMs;

  /// Tingkat penonjolan tombol pemicu **Jurus Upstander** pada adegan konflik.
  final UpstanderProminence upstanderProminence;

  /// Apakah kartu dan opsi refleksi akhir ditonjolkan secara visual (Kelas 5–6).
  final bool promoteReflection;

  /// Menghitung batas pilihan efektif papan stiker emosi sebagai
  /// `min(nodeMaxSelect, maxSelectCap)` dengan batas aman minimal `1`.
  int effectiveMaxSelectFor(int nodeMaxSelect) {
    final boundedNode = nodeMaxSelect < 1 ? 1 : nodeMaxSelect;
    return boundedNode < maxSelectCap ? boundedNode : maxSelectCap;
  }
}
