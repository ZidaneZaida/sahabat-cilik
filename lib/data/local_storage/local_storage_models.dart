import 'package:flutter/material.dart';

import '../../core/assets/app_assets.dart';
import '../../game_engine/models/grade_track.dart';

/// Daftar pilihan cepat (*preset*) dan sanitasi nama panggilan ramah anak.
/// Mendukung nama panggilan kustom aman (maks. 15 karakter, hanya huruf/angka/spasi)
/// maupun pilihan cepat, serta menyaring karakter berbahaya dan input terlalu panjang.
abstract final class NicknamePresets {
  static const int maxLength = 15;

  static const List<String> allowed = <String>[
    'Sahabat Bintang',
    'Sahabat Pelangi',
    'Sahabat Awan',
    'Sahabat Mentari',
    'Sahabat Embun',
  ];

  static final RegExp _disallowedCharsPattern = RegExp(r'[^A-Za-z0-9 ]');
  static final RegExp _multiSpacePattern = RegExp(r'\s+');

  /// Membersihkan [value] menjadi nama panggilan lokal yang aman:
  /// - Hanya menyisakan huruf ASCII, angka, dan spasi.
  /// - Merapikan spasi ganda dan menghapus spasi di awal/akhir (*trim*).
  /// - Menolak string kosong atau yang melebihi [maxLength] (15 karakter) -> `null`.
  static String? sanitize(Object? value) {
    if (value is! String) return null;
    final stripped = value
        .replaceAll(_disallowedCharsPattern, '')
        .replaceAll(_multiSpacePattern, ' ')
        .trim();
    if (stripped.isEmpty || stripped.length > maxLength) {
      return null;
    }
    return stripped;
  }
}

/// Daftar *allowlist* ID avatar lokal anak.
abstract final class AvatarPresets {
  static const List<String> allowed = <String>[
    'avatar_01',
    'avatar_02',
    'avatar_03',
    'avatar_04',
    'avatar_05',
    'avatar_06',
  ];

  static final Set<String> _allowedSet = Set<String>.unmodifiable(allowed);

  /// Memvalidasi dan mengembalikan ID avatar dari [value] bila termasuk *allowlist*, atau `null` bila tidak valid.
  static String? tryParse(Object? value) {
    if (value is! String) return null;
    return _allowedSet.contains(value) ? value : null;
  }
}

/// Daftar *allowlist* ID minat/hobi ramah anak untuk personalisasi lokal
/// tanpa menyimpan data sensitif seperti gender atau foto.
abstract final class InterestPresets {
  /// Batas maksimal minat/hobi yang dapat dipilih anak saat onboarding.
  static const int maxSelections = 2;

  /// Daftar ID minat/hobi sah yang diakui aplikasi secara offline.
  static const List<String> allowed = <String>[
    'menggambar',
    'olahraga',
    'membaca',
    'musik',
    'sains',
    'memasak',
    'hewan',
    'membangun',
  ];

  static final Set<String> _allowedSet = Set<String>.unmodifiable(allowed);

  /// Menyaring [raw] menjadi daftar unik ID minat/hobi yang valid (maksimal
  /// [maxSelections]), aman terhadap profil lama tanpa field `interests`.
  static List<String> sanitizeList(Object? raw) {
    if (raw is! Iterable) return const <String>[];
    final cleaned = <String>[];
    for (final item in raw) {
      if (item is! String) continue;
      final normalized = item.trim().toLowerCase();
      if (_allowedSet.contains(normalized) && !cleaned.contains(normalized)) {
        cleaned.add(normalized);
        if (cleaned.length >= maxSelections) break;
      }
    }
    return List<String>.unmodifiable(cleaned);
  }
}

/// Daftar *allowlist* nomor kelas SD (`'1'`–`'6'`) dan pemetaannya ke
/// [GradeTrack] untuk personalisasi onboarding lokal.
abstract final class GradeNumberPresets {
  /// Daftar nomor kelas SD yang sah (`'1'` hingga `'6'`).
  static const List<String> allowed = <String>['1', '2', '3', '4', '5', '6'];

  static final Set<String> _allowedSet = Set<String>.unmodifiable(allowed);

  /// Memvalidasi dan mengembalikan nomor kelas `'1'`–`'6'` dari [raw], atau
  /// `null` bila tidak valid/kosong (aman bagi data profil lama).
  static String? tryParse(Object? raw) {
    if (raw is! String) return null;
    final trimmed = raw.trim();
    return _allowedSet.contains(trimmed) ? trimmed : null;
  }

  /// Memetakan nomor kelas [grade] (`'1'`–`'3'` vs `'4'`–`'6'`) ke jalur
  /// pembelajaran [GradeTrack] yang sesuai.
  static GradeTrack trackForGrade(String grade) {
    return switch (grade.trim()) {
      '4' || '5' || '6' => GradeTrack.grade46,
      _ => GradeTrack.grade13,
    };
  }
}

/// Daftar preset dan sanitasi cita-cita ramah anak (maksimal 15 karakter,
/// hanya huruf/angka/spasi, tersimpan lokal tanpa data sensitif).
abstract final class DreamPresets {
  /// Panjang maksimal teks cita-cita kustom ramah anak.
  static const int maxLength = 15;

  /// Enam pilihan preset cita-cita inklusif anak SD.
  static const List<String> allowed = <String>[
    'Dokter',
    'Polisi',
    'Astronot',
    'Guru',
    'Pilot',
    'Youtuber',
  ];

  static final RegExp _disallowedCharsPattern = RegExp(r'[^A-Za-z0-9 ]');
  static final RegExp _multiSpacePattern = RegExp(r'\s+');

  /// Membersihkan [value] menjadi teks cita-cita aman maksimal [maxLength]
  /// karakter, atau `null` bila kosong/tidak sah.
  static String? sanitize(Object? value) {
    if (value is! String) return null;
    final stripped = value
        .replaceAll(_disallowedCharsPattern, '')
        .replaceAll(_multiSpacePattern, ' ')
        .trim();
    if (stripped.isEmpty || stripped.length > maxLength) {
      return null;
    }
    return stripped;
  }
}

/// Status progres satu episode pada satu jalur kelas.
enum EpisodeStatus {
  locked('locked'),
  available('available'),
  inProgress('in_progress'),
  completed('completed');

  /// Membuat status progres episode [EpisodeStatus] beserta representasi JSON [wireValue].
  const EpisodeStatus(this.wireValue);

  final String wireValue;

  /// Mengonversi nilai mentah JSON [value] menjadi [EpisodeStatus], atau `null` bila tidak dikenal.
  static EpisodeStatus? tryParse(Object? value) {
    if (value is! String) return null;
    for (final status in EpisodeStatus.values) {
      if (status.wireValue == value) return status;
    }
    return null;
  }
}

final RegExp _snakeIdPattern = RegExp(r'^[a-z0-9_]+$');
final RegExp _profileIdPattern = RegExp(r'^[a-zA-Z0-9_-]{4,64}$');

/// Profil lokal sederhana anak dengan prinsip minimalisasi data lokal (`sc_v1_local_profile`).
///
/// Menyimpan `profileId` acak, avatar lokal, jalur kelas, nomor kelas opsional
/// (`'1'`–`'6'`), pilihan minat/hobi opsional (maks. 2 ID preset), cita-cita
/// opsional (maks. 15 karakter), dan nama panggilan opsional hanya di perangkat
/// ini (aplikasi tidak pernah menyimpan gender, foto, nama lengkap, NIK, nama
/// sekolah, akun, telemetri, maupun mengirim data ke server mana pun).
@immutable
final class LocalProfile {
  /// Membuat profil lokal baru, otomatis membersihkan [nickname], [interests],
  /// [grade], dan [dream] agar aman serta *backward-compatible*.
  LocalProfile({
    required this.profileId,
    required this.avatarId,
    required this.gradeTrack,
    required this.createdAt,
    String? nickname,
    Iterable<String> interests = const <String>[],
    String? grade,
    String? dream,
  }) : nickname = NicknamePresets.sanitize(nickname),
       interests = InterestPresets.sanitizeList(interests),
       grade = GradeNumberPresets.tryParse(grade),
       dream = DreamPresets.sanitize(dream);

  final String profileId;
  final String? nickname;
  final String avatarId;
  final GradeTrack gradeTrack;
  final DateTime createdAt;
  final List<String> interests;
  final String? grade;
  final String? dream;

  /// Menghasilkan salinan [LocalProfile] dengan pembaruan opsional pada avatar,
  /// jalur kelas, panggilan, daftar minat/hobi [interests], nomor kelas
  /// [grade], atau cita-cita [dream].
  LocalProfile copyWith({
    String? avatarId,
    GradeTrack? gradeTrack,
    String? nickname,
    bool clearNickname = false,
    Iterable<String>? interests,
    String? grade,
    bool clearGrade = false,
    String? dream,
    bool clearDream = false,
  }) {
    return LocalProfile(
      profileId: profileId,
      avatarId: avatarId ?? this.avatarId,
      gradeTrack: gradeTrack ?? this.gradeTrack,
      createdAt: createdAt,
      nickname: clearNickname ? null : (nickname ?? this.nickname),
      interests: interests ?? this.interests,
      grade: clearGrade ? null : (grade ?? this.grade),
      dream: clearDream ? null : (dream ?? this.dream),
    );
  }

  /// Menserialisasikan [LocalProfile] ke peta JSON dengan stempel waktu
  /// `createdAt` berformat ISO-8601 UTC serta field lokal `interests`, `grade`,
  /// dan `dream` (tanpa field gender/foto).
  Map<String, dynamic> toJson() => <String, dynamic>{
    'profileId': profileId,
    'nickname': nickname,
    'avatarId': avatarId,
    'gradeTrack': gradeTrack.wireValue,
    'createdAt': createdAt.toUtc().toIso8601String(),
    'interests': interests,
    'grade': grade,
    'dream': dream,
  };

  /// Memvalidasi dan mendeserialisasikan payload mentah [raw] menjadi
  /// [LocalProfile], tetap kompatibel dengan profil lama yang belum memiliki
  /// field `interests`, `grade`, atau `dream`, atau `null` bila field inti
  /// tidak valid.
  static LocalProfile? tryFromJson(Object? raw) {
    if (raw is! Map<String, dynamic>) return null;
    final profileId = raw['profileId'];
    final avatarId = AvatarPresets.tryParse(raw['avatarId']);
    final gradeTrack = GradeTrack.tryParse(raw['gradeTrack']);
    final createdAtRaw = raw['createdAt'];

    if (profileId is! String || !_profileIdPattern.hasMatch(profileId)) {
      return null;
    }
    if (avatarId == null || gradeTrack == null || createdAtRaw is! String) {
      return null;
    }
    final createdAt = DateTime.tryParse(createdAtRaw);
    if (createdAt == null) return null;

    return LocalProfile(
      profileId: profileId,
      nickname: NicknamePresets.sanitize(raw['nickname']),
      avatarId: avatarId,
      gradeTrack: gradeTrack,
      createdAt: createdAt.toUtc(),
      interests: InterestPresets.sanitizeList(raw['interests']),
      grade: GradeNumberPresets.tryParse(raw['grade']),
      dream: DreamPresets.sanitize(raw['dream']),
    );
  }
}

/// Checkpoint sesi cerita aktif untuk *resume* (`sc_v1_story_session`).
@immutable
final class StorySession {
  /// Membuat objek checkpoint sesi cerita yang mencatat posisi [currentNodeId] dan versi konten [contentVersion].
  const StorySession({
    required this.profileId,
    required this.episodeId,
    required this.gradeTrack,
    required this.currentNodeId,
    required this.contentVersion,
    required this.updatedAt,
  });

  final String profileId;
  final String episodeId;
  final GradeTrack gradeTrack;
  final String currentNodeId;
  final int contentVersion;
  final DateTime updatedAt;

  /// Menserialisasikan [StorySession] ke peta JSON dengan stempel waktu `updatedAt` berformat ISO-8601 UTC.
  Map<String, dynamic> toJson() => <String, dynamic>{
    'profileId': profileId,
    'episodeId': episodeId,
    'gradeTrack': gradeTrack.wireValue,
    'currentNodeId': currentNodeId,
    'contentVersion': contentVersion,
    'updatedAt': updatedAt.toUtc().toIso8601String(),
  };

  /// Memvalidasi dan mendeserialisasikan payload mentah [raw] menjadi [StorySession], atau `null` bila terdapat field korup.
  static StorySession? tryFromJson(Object? raw) {
    if (raw is! Map<String, dynamic>) return null;
    final profileId = raw['profileId'];
    final episodeId = raw['episodeId'];
    final gradeTrack = GradeTrack.tryParse(raw['gradeTrack']);
    final currentNodeId = raw['currentNodeId'];
    final contentVersion = raw['contentVersion'];
    final updatedAtRaw = raw['updatedAt'];

    if (profileId is! String || !_profileIdPattern.hasMatch(profileId)) {
      return null;
    }
    if (episodeId is! String || !_snakeIdPattern.hasMatch(episodeId)) {
      return null;
    }
    if (gradeTrack == null) return null;
    if (currentNodeId is! String || !_snakeIdPattern.hasMatch(currentNodeId)) {
      return null;
    }
    if (contentVersion is! int || contentVersion < 1) return null;
    if (updatedAtRaw is! String) return null;
    final updatedAt = DateTime.tryParse(updatedAtRaw);
    if (updatedAt == null) return null;

    return StorySession(
      profileId: profileId,
      episodeId: episodeId,
      gradeTrack: gradeTrack,
      currentNodeId: currentNodeId,
      contentVersion: contentVersion,
      updatedAt: updatedAt.toUtc(),
    );
  }
}

/// Progres penyelesaian episode terikat pada `profileId + gradeTrack + episodeId`.
@immutable
final class EpisodeProgress {
  /// Membuat entri progres episode untuk satu kombinasi [profileId], [gradeTrack], dan [episodeId].
  const EpisodeProgress({
    required this.profileId,
    required this.episodeId,
    required this.gradeTrack,
    required this.status,
    this.completedAt,
  });

  final String profileId;
  final String episodeId;
  final GradeTrack gradeTrack;
  final EpisodeStatus status;
  final DateTime? completedAt;

  /// Kunci komposit unik berformat `profileId::gradeTrack::episodeId` untuk deduplikasi daftar progres.
  String get compositeKey => '$profileId::${gradeTrack.wireValue}::$episodeId';

  /// Menserialisasikan [EpisodeProgress] ke peta JSON dengan stempel waktu opsional `completedAt` dalam UTC.
  Map<String, dynamic> toJson() => <String, dynamic>{
    'profileId': profileId,
    'episodeId': episodeId,
    'gradeTrack': gradeTrack.wireValue,
    'status': status.wireValue,
    'completedAt': completedAt?.toUtc().toIso8601String(),
  };

  /// Memvalidasi dan mendeserialisasikan payload mentah [raw] menjadi [EpisodeProgress], atau `null` bila tidak valid.
  static EpisodeProgress? tryFromJson(Object? raw) {
    if (raw is! Map<String, dynamic>) return null;
    final profileId = raw['profileId'];
    final episodeId = raw['episodeId'];
    final gradeTrack = GradeTrack.tryParse(raw['gradeTrack']);
    final status = EpisodeStatus.tryParse(raw['status']);
    final completedAtRaw = raw['completedAt'];

    if (profileId is! String || !_profileIdPattern.hasMatch(profileId)) {
      return null;
    }
    if (episodeId is! String || !_snakeIdPattern.hasMatch(episodeId)) {
      return null;
    }
    if (gradeTrack == null || status == null) return null;

    DateTime? completedAt;
    if (completedAtRaw != null) {
      if (completedAtRaw is! String) return null;
      completedAt = DateTime.tryParse(completedAtRaw)?.toUtc();
      if (completedAt == null) return null;
    }

    return EpisodeProgress(
      profileId: profileId,
      episodeId: episodeId,
      gradeTrack: gradeTrack,
      status: status,
      completedAt: completedAt,
    );
  }
}

/// Buku besar reward *idempotent* dengan kunci komposit
/// `profileId::gradeTrack::sourceEpisodeId::contentVersion`.
@immutable
final class RewardLedgerEntry {
  /// Membuat catatan pemberian reward lokal yang unik per profil, jalur kelas, episode sumber, dan versi konten.
  const RewardLedgerEntry({
    required this.profileId,
    required this.gradeTrack,
    required this.sourceEpisodeId,
    required this.contentVersion,
    required this.rewardId,
    required this.awardedAt,
  });

  final String profileId;
  final GradeTrack gradeTrack;
  final String sourceEpisodeId;
  final int contentVersion;
  final String rewardId;
  final DateTime awardedAt;

  /// Kunci komposit *idempotent* berformat `profileId::gradeTrack::sourceEpisodeId::contentVersion` untuk mencegah duplikasi reward.
  String get compositeKey =>
      '$profileId::${gradeTrack.wireValue}::$sourceEpisodeId::$contentVersion';

  /// Menserialisasikan [RewardLedgerEntry] ke peta JSON dengan stempel waktu `awardedAt` berformat ISO-8601 UTC.
  Map<String, dynamic> toJson() => <String, dynamic>{
    'profileId': profileId,
    'gradeTrack': gradeTrack.wireValue,
    'sourceEpisodeId': sourceEpisodeId,
    'contentVersion': contentVersion,
    'rewardId': rewardId,
    'awardedAt': awardedAt.toUtc().toIso8601String(),
  };

  /// Memvalidasi dan mendeserialisasikan payload mentah [raw] menjadi [RewardLedgerEntry], atau `null` bila format tidak sah.
  static RewardLedgerEntry? tryFromJson(Object? raw) {
    if (raw is! Map<String, dynamic>) return null;
    final profileId = raw['profileId'];
    final gradeTrack = GradeTrack.tryParse(raw['gradeTrack']);
    final sourceEpisodeId = raw['sourceEpisodeId'];
    final contentVersion = raw['contentVersion'];
    final rewardId = raw['rewardId'];
    final awardedAtRaw = raw['awardedAt'];

    if (profileId is! String || !_profileIdPattern.hasMatch(profileId)) {
      return null;
    }
    if (gradeTrack == null) return null;
    if (sourceEpisodeId is! String ||
        !_snakeIdPattern.hasMatch(sourceEpisodeId)) {
      return null;
    }
    if (contentVersion is! int || contentVersion < 1) return null;
    if (rewardId is! String || !_snakeIdPattern.hasMatch(rewardId)) return null;
    if (awardedAtRaw is! String) return null;
    final awardedAt = DateTime.tryParse(awardedAtRaw);
    if (awardedAt == null) return null;

    return RewardLedgerEntry(
      profileId: profileId,
      gradeTrack: gradeTrack,
      sourceEpisodeId: sourceEpisodeId,
      contentVersion: contentVersion,
      rewardId: rewardId,
      awardedAt: awardedAt.toUtc(),
    );
  }
}

/// Preferensi aplikasi lokal termasuk aksesibilitas & kontrol audio terpisah
/// (`sc_v1_app_settings`). Tetap dipertahankan melewati Reset 2 Langkah (`EC-032`).
@immutable
final class AppSettings {
  /// Membuat konfigurasi lokal aksesibilitas dan audio dengan dukungan fallback parameter lama [audioEnabled] saat [narrationEnabled]/[sfxEnabled] tidak diisi.
  const AppSettings({
    bool? audioEnabled,
    bool? narrationEnabled,
    bool? sfxEnabled,
    this.textScale = 1.0,
    this.reducedMotion = false,
  }) : narrationEnabled = narrationEnabled ?? audioEnabled ?? true,
       sfxEnabled = sfxEnabled ?? audioEnabled ?? true;

  static const double minTextScale = 1.0;
  static const double maxTextScale = 1.4;
  static const AppSettings defaults = AppSettings();

  /// Apakah suara narasi cerita (*voice-over*) aktif.
  final bool narrationEnabled;

  /// Apakah efek suara interaksi game (*SFX*) aktif.
  final bool sfxEnabled;

  /// Kompatibilitas ringkas: `true` bila minimal salah satu saluran audio aktif.
  bool get audioEnabled => narrationEnabled || sfxEnabled;

  final double textScale;
  final bool reducedMotion;

  /// Menghasilkan salinan [AppSettings] dengan pembaruan selektif serta penjagaan batas skala teks melalui [_clampTextScale].
  AppSettings copyWith({
    bool? audioEnabled,
    bool? narrationEnabled,
    bool? sfxEnabled,
    double? textScale,
    bool? reducedMotion,
  }) {
    return AppSettings(
      narrationEnabled:
          narrationEnabled ?? audioEnabled ?? this.narrationEnabled,
      sfxEnabled: sfxEnabled ?? audioEnabled ?? this.sfxEnabled,
      textScale: _clampTextScale(textScale ?? this.textScale),
      reducedMotion: reducedMotion ?? this.reducedMotion,
    );
  }

  /// Menserialisasikan [AppSettings] ke peta JSON termasuk field kompatibilitas `audioEnabled`.
  Map<String, dynamic> toJson() => <String, dynamic>{
    'audioEnabled': audioEnabled,
    'narrationEnabled': narrationEnabled,
    'sfxEnabled': sfxEnabled,
    'textScale': textScale,
    'reducedMotion': reducedMotion,
  };

  /// Mendukung payload baru (`narrationEnabled` + `sfxEnabled`) maupun payload
  /// lama yang hanya menyimpan `audioEnabled` tanpa kehilangan preferensi pengguna.
  static AppSettings? tryFromJson(Object? raw) {
    if (raw is! Map<String, dynamic>) return null;
    final legacyAudio = raw['audioEnabled'];
    final narrationRaw = raw['narrationEnabled'];
    final sfxRaw = raw['sfxEnabled'];
    final textScaleRaw = raw['textScale'];
    final reducedMotion = raw['reducedMotion'];

    if (legacyAudio != null && legacyAudio is! bool) return null;
    if (narrationRaw != null && narrationRaw is! bool) return null;
    if (sfxRaw != null && sfxRaw is! bool) return null;
    if (legacyAudio == null && narrationRaw == null && sfxRaw == null) {
      return null;
    }
    if (reducedMotion is! bool) return null;
    if (textScaleRaw is! num || !textScaleRaw.isFinite) return null;

    final resolvedNarration =
        (narrationRaw as bool?) ?? (legacyAudio as bool?) ?? true;
    final resolvedSfx = (sfxRaw as bool?) ?? (legacyAudio as bool?) ?? true;

    return AppSettings(
      narrationEnabled: resolvedNarration,
      sfxEnabled: resolvedSfx,
      textScale: _clampTextScale(textScaleRaw.toDouble()),
      reducedMotion: reducedMotion,
    );
  }

  /// Membatasi [value] agar selalu berada dalam rentang aman [minTextScale] hingga [maxTextScale].
  static double _clampTextScale(double value) =>
      value.clamp(minTextScale, maxTextScale).toDouble();

  /// Membandingkan kesetaraan nilai seluruh preferensi audio, skala teks, dan pengurangan animasi pada [AppSettings].
  @override
  bool operator ==(Object other) =>
      other is AppSettings &&
      other.narrationEnabled == narrationEnabled &&
      other.sfxEnabled == sfxEnabled &&
      other.textScale == textScale &&
      other.reducedMotion == reducedMotion;

  /// Menghasilkan nilai hash konsisten dari seluruh properti [AppSettings] sesuai kontrak `operator ==`.
  @override
  int get hashCode =>
      Object.hash(narrationEnabled, sfxEnabled, textScale, reducedMotion);
}

/// Metadata baku satu stiker koleksi di **Taman Sahabatku**.
@immutable
final class GardenStickerInfo {
  /// Membuat definisi metadata stiker koleksi beserta jalur aset, petunjuk buka, pesan ketuk, dan posisi bawaan kanvas.
  const GardenStickerInfo({
    required this.id,
    required this.title,
    required this.assetPath,
    required this.unlockHint,
    required this.tapMessage,
    required this.defaultX,
    required this.defaultY,
    required this.fallbackIcon,
    required this.accentColor,
  });

  final String id;
  final String title;
  final String assetPath;
  final String unlockHint;
  final String tapMessage;
  final double defaultX;
  final double defaultY;
  final IconData fallbackIcon;
  final Color accentColor;
}

/// Katalog *allowlist* 7 stiker resmi **Taman Sahabatku** (sinkron dengan `AppAssets`).
abstract final class GardenStickerCatalog {
  static const String kucingSekolahId = 'sticker_kucing_sekolah';
  static const String bukuBimaId = 'sticker_buku_bima';
  static const String pelangiSekolahId = 'sticker_pelangi_sekolah';
  static const String ayunanCeriaId = 'sticker_ayunan_ceria';
  static const String bolaKebersamaanId = 'sticker_bola_kebersamaan';
  static const String bukuCeriaId = 'sticker_buku_ceria';
  static const String lampuBelajarId = 'sticker_lampu_belajar';

  static const List<GardenStickerInfo> all = <GardenStickerInfo>[
    GardenStickerInfo(
      id: kucingSekolahId,
      title: 'Kucing Sekolah',
      assetPath: AppAssets.stickerKucingSekolah,
      unlockHint: 'Stiker sambutan yang langsung terbuka begitu profil petualanganmu dibuat!',
      tapMessage: 'Meong! Kucing Sekolah senang main bersamamu!',
      defaultX: 0.24,
      defaultY: 0.72,
      fallbackIcon: Icons.pets_rounded,
      accentColor: Color(0xFF9A4600),
    ),
    GardenStickerInfo(
      id: bukuBimaId,
      title: 'Buku Gambar Bima',
      assetPath: AppAssets.stickerBukuBima,
      unlockHint: 'Selesaikan tantangan tebak perasaan atau cari petunjuk di Episode 01 untuk membuka Buku Gambar Bima!',
      tapMessage: 'Buku gambar Bima penuh warna ceria!',
      defaultX: 0.76,
      defaultY: 0.68,
      fallbackIcon: Icons.menu_book_rounded,
      accentColor: Color(0xFF165BAA),
    ),
    GardenStickerInfo(
      id: pelangiSekolahId,
      title: 'Pelangi Sekolah',
      assetPath: AppAssets.stickerPelangiSekolah,
      unlockHint: 'Selesaikan Rakit Kalimat Berani di Episode 01 untuk membuka Pelangi Sekolah!',
      tapMessage: 'Pelangi muncul saat kita saling menjaga!',
      defaultX: 0.50,
      defaultY: 0.34,
      fallbackIcon: Icons.looks_rounded,
      accentColor: Color(0xFF5B328A),
    ),
    GardenStickerInfo(
      id: ayunanCeriaId,
      title: 'Ayunan Ceria',
      assetPath: AppAssets.stickerAyunanCeria,
      unlockHint:
          'Tamatkan Episode 01 atau Episode 02 untuk membuka Ayunan Ceria!',
      tapMessage: 'Yuk main ayunan bersama teman!',
      defaultX: 0.50,
      defaultY: 0.66,
      fallbackIcon: Icons.park_rounded,
      accentColor: Color(0xFF0F6B5D),
    ),
    GardenStickerInfo(
      id: bolaKebersamaanId,
      title: 'Bola Kebersamaan',
      assetPath: AppAssets.stickerBolaKebersamaan,
      unlockHint:
          'Tamatkan Episode 02 Taman Bermain untuk membuka Bola Kebersamaan!',
      tapMessage: 'Seru sekali bermain bola bersama semua teman!',
      defaultX: 0.72,
      defaultY: 0.42,
      fallbackIcon: Icons.sports_soccer_rounded,
      accentColor: Color(0xFF165BAA),
    ),
    GardenStickerInfo(
      id: bukuCeriaId,
      title: 'Buku Ceria',
      assetPath: AppAssets.stickerBukuCeria,
      unlockHint:
          'Tamatkan Episode 03 Perpustakaan Sekolah untuk membuka Buku Ceria!',
      tapMessage: 'Membaca bersama teman terasa seru sekali!',
      defaultX: 0.28,
      defaultY: 0.42,
      fallbackIcon: Icons.auto_stories_rounded,
      accentColor: Color(0xFF0F6B5D),
    ),
    GardenStickerInfo(
      id: lampuBelajarId,
      title: 'Lampu Belajar',
      assetPath: AppAssets.stickerLampuBelajar,
      unlockHint: 'Tamatkan Episode 03 Perpustakaan Sekolah untuk membuka Lampu Belajar!',
      tapMessage: 'Lampu belajar menerangi langkah adil kita!',
      defaultX: 0.78,
      defaultY: 0.36,
      fallbackIcon: Icons.lightbulb_rounded,
      accentColor: Color(0xFF9A4600),
    ),
  ];

  static final Map<String, GardenStickerInfo> _byId =
      Map<String, GardenStickerInfo>.unmodifiable(<String, GardenStickerInfo>{
        for (final item in all) item.id: item,
      });

  static final Set<String> allowedIds = Set<String>.unmodifiable(_byId.keys);

  /// Daftar 4 stiker yang terbuka saat Episode 01 selesai (jalur mana saja).
  static const List<String> ep01AllStickerIds = <String>[
    kucingSekolahId,
    bukuBimaId,
    pelangiSekolahId,
    ayunanCeriaId,
  ];

  /// Daftar stiker yang didukung sebagai hadiah Episode 02.
  static const List<String> ep02StickerIds = <String>[
    ayunanCeriaId,
    bolaKebersamaanId,
  ];

  /// Daftar stiker yang didukung sebagai hadiah Episode 03.
  static const List<String> ep03StickerIds = <String>[
    bukuCeriaId,
    lampuBelajarId,
  ];

  /// Mengambil metadata [GardenStickerInfo] berdasarkan [id], atau `null` bila tidak terdaftar.
  static GardenStickerInfo? byId(String id) => _byId[id];

  /// Memeriksa apakah [value] adalah string ID stiker yang termasuk dalam *allowlist* katalog resmi.
  static bool isValidId(Object? value) =>
      value is String && _byId.containsKey(value);
}

/// Satu stiker yang terpasang di kanvas **Taman Sahabatku** dengan koordinat
/// ternormalisasi ter-*clamp* agar aman lintas ukuran layar dan rotasi.
@immutable
final class PlacedSticker {
  /// Membuat instansi stiker terpasang dengan koordinat [x] dan [y] yang otomatis dibatasi ke area aman kanvas.
  PlacedSticker({required this.stickerId, required double x, required double y})
    : x = clampX(x),
      y = clampY(y);

  static const double minX = 0.10;
  static const double maxX = 0.90;
  static const double minY = 0.16;
  static const double maxY = 0.84;

  final String stickerId;
  final double x;
  final double y;

  /// Membatasi koordinat horizontal [value] ke rentang [minX]..[maxX] dengan pembulatan 4 desimal (fallback `0.5` jika non-finit).
  static double clampX(double value) {
    if (!value.isFinite) return 0.5;
    final clamped = value.clamp(minX, maxX).toDouble();
    return (clamped * 10000).round() / 10000.0;
  }

  /// Membatasi koordinat vertikal [value] ke rentang [minY]..[maxY] dengan pembulatan 4 desimal (fallback `0.5` jika non-finit).
  static double clampY(double value) {
    if (!value.isFinite) return 0.5;
    final clamped = value.clamp(minY, maxY).toDouble();
    return (clamped * 10000).round() / 10000.0;
  }

  /// Menghasilkan salinan [PlacedSticker] dengan koordinat [x] atau [y] baru yang tetap ter-*clamp*.
  PlacedSticker copyWith({double? x, double? y}) {
    return PlacedSticker(stickerId: stickerId, x: x ?? this.x, y: y ?? this.y);
  }

  /// Menserialisasikan [PlacedSticker] ke peta JSON berisi `stickerId`, `x`, dan `y`.
  Map<String, dynamic> toJson() => <String, dynamic>{
    'stickerId': stickerId,
    'x': x,
    'y': y,
  };

  /// Memvalidasi dan mendeserialisasikan payload mentah [raw] menjadi [PlacedSticker] dengan fallback posisi bawaan katalog bila koordinat tidak finit.
  static PlacedSticker? tryFromJson(Object? raw) {
    if (raw is! Map<String, dynamic>) return null;
    final id = raw['stickerId'];
    if (!GardenStickerCatalog.isValidId(id)) return null;
    final info = GardenStickerCatalog.byId(id as String)!;

    final rawX = raw['x'];
    final rawY = raw['y'];
    final double parsedX = (rawX is num && rawX.isFinite)
        ? rawX.toDouble()
        : info.defaultX;
    final double parsedY = (rawY is num && rawY.isFinite)
        ? rawY.toDouble()
        : info.defaultY;

    return PlacedSticker(stickerId: id, x: parsedX, y: parsedY);
  }

  /// Membandingkan kesetaraan [PlacedSticker] berdasarkan identitas stiker serta koordinat `x` dan `y`.
  @override
  bool operator ==(Object other) =>
      other is PlacedSticker &&
      other.stickerId == stickerId &&
      other.x == x &&
      other.y == y;

  /// Menghasilkan nilai hash dari `stickerId`, `x`, dan `y` agar selaras dengan `operator ==`.
  @override
  int get hashCode => Object.hash(stickerId, x, y);
}

/// State koleksi & penataan stiker lokal **Taman Sahabatku** (`sc_v1_garden_state`).
/// 100% lokal, tervalidasi *allowlist*, maksimal 1 instansi per stiker di kanvas,
/// dan selalu *idempotent*.
@immutable
final class GardenState {
  /// Membuat state taman yang langsung menyaring [unlockedStickerIds] sesuai *allowlist* dan mensanitasi [placedStickers].
  GardenState({
    required Set<String> unlockedStickerIds,
    required List<PlacedSticker> placedStickers,
  }) : unlockedStickerIds = Set<String>.unmodifiable(
         unlockedStickerIds.where(GardenStickerCatalog.isValidId),
       ),
       placedStickers = _sanitizePlaced(
         placedStickers,
         unlockedStickerIds.where(GardenStickerCatalog.isValidId).toSet(),
       );

  /// Konstruktor konstan internal untuk membentuk instansi [GardenState.empty] tanpa koleksi terbuka maupun stiker terpasang.
  const GardenState._empty()
    : unlockedStickerIds = const <String>{},
      placedStickers = const <PlacedSticker>[];

  static const GardenState empty = GardenState._empty();

  /// State awal saat profil anak baru dibuat: **Kucing Sekolah** langsung terbuka.
  factory GardenState.welcome() => GardenState(
    unlockedStickerIds: const <String>{GardenStickerCatalog.kucingSekolahId},
    placedStickers: const <PlacedSticker>[],
  );

  final Set<String> unlockedStickerIds;
  final List<PlacedSticker> placedStickers;

  /// Menyaring daftar [raw] agar hanya memuat stiker yang terdaftar di [validUnlocked] tanpa duplikasi `stickerId`.
  static List<PlacedSticker> _sanitizePlaced(
    List<PlacedSticker> raw,
    Set<String> validUnlocked,
  ) {
    final seen = <String>{};
    final result = <PlacedSticker>[];
    for (final item in raw) {
      if (!validUnlocked.contains(item.stickerId)) continue;
      if (!seen.add(item.stickerId)) continue;
      result.add(item);
    }
    return List<PlacedSticker>.unmodifiable(result);
  }

  /// Mengembalikan `true` jika stiker dengan [stickerId] sudah terbuka dalam koleksi anak.
  bool isUnlocked(String stickerId) => unlockedStickerIds.contains(stickerId);

  /// Mengembalikan `true` jika stiker dengan [stickerId] sedang terpasang di kanvas taman.
  bool isPlaced(String stickerId) =>
      placedStickers.any((item) => item.stickerId == stickerId);

  /// Mencari instansi [PlacedSticker] yang sedang terpasang untuk [stickerId], atau `null` bila belum dipasang.
  PlacedSticker? placedById(String stickerId) {
    for (final item in placedStickers) {
      if (item.stickerId == stickerId) return item;
    }
    return null;
  }

  /// Apakah seluruh 4 stiker sudah dipasang di taman (memicu langit pelangi!).
  bool get isGardenComplete =>
      placedStickers.length >= GardenStickerCatalog.all.length;

  /// Membuka satu atau lebih stiker secara *idempotent* dengan *allowlist* ketat.
  GardenState unlockStickers(Iterable<String> stickerIds) {
    final nextUnlocked = <String>{...unlockedStickerIds};
    var changed = false;
    for (final id in stickerIds) {
      if (GardenStickerCatalog.isValidId(id) && nextUnlocked.add(id)) {
        changed = true;
      }
    }
    if (!changed) return this;
    return GardenState(
      unlockedStickerIds: nextUnlocked,
      placedStickers: placedStickers,
    );
  }

  /// Memasang stiker (jika belum terpasang) atau memperbarui posisinya (maks. 1 per stiker).
  GardenState placeOrMoveSticker({
    required String stickerId,
    double? x,
    double? y,
  }) {
    if (!isUnlocked(stickerId)) return this;
    final info = GardenStickerCatalog.byId(stickerId);
    if (info == null) return this;

    final existing = placedById(stickerId);
    final nextX = x ?? existing?.x ?? info.defaultX;
    final nextY = y ?? existing?.y ?? info.defaultY;
    final updated = PlacedSticker(stickerId: stickerId, x: nextX, y: nextY);

    final nextList = <PlacedSticker>[
      for (final item in placedStickers)
        if (item.stickerId != stickerId) item,
      updated,
    ];
    return GardenState(
      unlockedStickerIds: unlockedStickerIds,
      placedStickers: nextList,
    );
  }

  /// Mengembalikan satu stiker dari kanvas ke laci bawah.
  GardenState removePlacedSticker(String stickerId) {
    if (!isPlaced(stickerId)) return this;
    return GardenState(
      unlockedStickerIds: unlockedStickerIds,
      placedStickers: placedStickers
          .where((item) => item.stickerId != stickerId)
          .toList(growable: false),
    );
  }

  /// Mengembalikan seluruh stiker dari kanvas ke laci bawah sambil mempertahankan koleksi terbuka.
  GardenState clearPlacedStickers() {
    if (placedStickers.isEmpty) return this;
    return GardenState(
      unlockedStickerIds: unlockedStickerIds,
      placedStickers: const <PlacedSticker>[],
    );
  }

  /// Menyelaraskan `GardenState` dengan profil aktif & progres lama (*backfill* aman):
  /// - Tanpa profil -> `GardenState.empty`.
  /// - Ada profil -> minimal `sticker_kucing_sekolah` terbuka.
  /// - Sudah tamat `ep01` atau punya `badge_ep01_sahabat_peduli` pada profil aktif ->
  ///   seluruh 4 stiker terbuka idempotent.
  GardenState reconciledWith({
    required bool hasProfile,
    String? profileId,
    required List<EpisodeProgress> progressList,
    required List<RewardLedgerEntry> rewardLedger,
  }) {
    if (!hasProfile) return GardenState.empty;

    final nextUnlocked = <String>{
      ...unlockedStickerIds,
      GardenStickerCatalog.kucingSekolahId,
    };

    final completedEp01 =
        progressList.any(
          (p) =>
              (profileId == null || p.profileId == profileId) &&
              p.episodeId == 'ep01' &&
              p.status == EpisodeStatus.completed,
        ) ||
        rewardLedger.any(
          (r) =>
              (profileId == null || r.profileId == profileId) &&
              (r.sourceEpisodeId == 'ep01' ||
                  r.rewardId == 'badge_ep01_sahabat_peduli'),
        );

    if (completedEp01) {
      nextUnlocked.addAll(GardenStickerCatalog.ep01AllStickerIds);
    }

    for (final entry in rewardLedger) {
      if ((profileId == null || entry.profileId == profileId) &&
          GardenStickerCatalog.isValidId(entry.rewardId)) {
        nextUnlocked.add(entry.rewardId);
      }
    }

    return GardenState(
      unlockedStickerIds: nextUnlocked,
      placedStickers: placedStickers,
    );
  }

  /// Menserialisasikan daftar stiker terbuka dan stiker terpasang pada [GardenState] ke peta JSON.
  Map<String, dynamic> toJson() => <String, dynamic>{
    'unlockedStickerIds': unlockedStickerIds.toList(growable: false),
    'placedStickers': placedStickers
        .map((item) => item.toJson())
        .toList(growable: false),
  };

  /// Deserialisasi tahan korup:
  /// - Jika struktur akar bukan Map atau field list bukan List -> `null` (korup).
  /// - ID stiker asing dibuang diam-diam (*allowlist*), duplikat dipangkas,
  ///   dan koordinat *out-of-range* / `NaN` di-*clamp* dengan aman.
  static GardenState? tryFromJson(Object? raw) {
    if (raw is! Map<String, dynamic>) return null;
    final unlockedRaw = raw['unlockedStickerIds'];
    final placedRaw = raw['placedStickers'];
    if (unlockedRaw is! List || placedRaw is! List) return null;

    final unlocked = <String>{};
    for (final entry in unlockedRaw) {
      if (GardenStickerCatalog.isValidId(entry)) {
        unlocked.add(entry as String);
      }
    }

    final placed = <PlacedSticker>[];
    for (final entry in placedRaw) {
      final parsed = PlacedSticker.tryFromJson(entry);
      if (parsed != null && unlocked.contains(parsed.stickerId)) {
        placed.add(parsed);
      }
    }

    return GardenState(unlockedStickerIds: unlocked, placedStickers: placed);
  }

  /// Membandingkan kesetaraan [GardenState] berdasarkan himpunan stiker terbuka dan urutan daftar stiker terpasang.
  @override
  bool operator ==(Object other) {
    if (other is! GardenState) return false;
    if (other.unlockedStickerIds.length != unlockedStickerIds.length ||
        !other.unlockedStickerIds.containsAll(unlockedStickerIds)) {
      return false;
    }
    if (other.placedStickers.length != placedStickers.length) return false;
    for (var i = 0; i < placedStickers.length; i++) {
      if (other.placedStickers[i] != placedStickers[i]) return false;
    }
    return true;
  }

  /// Menghasilkan nilai hash tak berurutan untuk [unlockedStickerIds] dan berurutan untuk [placedStickers] sesuai `operator ==`.
  @override
  int get hashCode => Object.hash(
    Object.hashAllUnordered(unlockedStickerIds),
    Object.hashAll(placedStickers),
  );
}
