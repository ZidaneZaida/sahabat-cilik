import 'package:flutter/material.dart';

import '../../../app/providers/app_providers.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/theme/stage_tokens.dart';
import '../../../data/local_storage/local_storage_models.dart';
import '../../../game_engine/models/grade_track.dart';

/// Singkatan nama bulan dalam Bahasa Indonesia untuk tampilan tanggal ramah
/// baca pada ringkasan aktivitas lokal.
const List<String> _kIndoShortMonths = <String>[
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'Mei',
  'Jun',
  'Jul',
  'Agu',
  'Sep',
  'Okt',
  'Nov',
  'Des',
];

/// Memformat [dateTime] menjadi tanggal singkat Bahasa Indonesia yang manusiawi
/// (contoh: `'12 Des 2026'` atau `'hari ini'` bila jatuh pada tanggal yang sama
/// dengan [now]).
String formatIndonesianDate(DateTime dateTime, {DateTime? now}) {
  final localTarget = dateTime.toLocal();
  final localNow = (now ?? DateTime.now()).toLocal();
  if (localTarget.year == localNow.year &&
      localTarget.month == localNow.month &&
      localTarget.day == localNow.day) {
    return 'hari ini';
  }
  final monthLabel = _kIndoShortMonths[localTarget.month - 1];
  return '${localTarget.day} $monthLabel ${localTarget.year}';
}

/// Mengubah kode [episodeId] menjadi nama episode deskriptif yang mudah dibaca
/// pendamping tanpa membocorkan detail pilihan anak.
String _episodeDisplayTitle(String episodeId) {
  return switch (episodeId) {
    'ep01' => 'Episode 01',
    'ep02' => 'Episode 02',
    'ep03' => 'Episode 03',
    _ => episodeId,
  };
}

/// Menghasilkan daftar kalimat **Jejak Aktivitas** yang 100% deskriptif, netral,
/// non-evaluatif, dan murni diturunkan dari data persisten yang sudah ada pada
/// [appState] (tanpa menulis data baru dan tanpa kesimpulan sifat anak).
List<String> buildActivityTrailLines(AppState? appState, {DateTime? now}) {
  if (appState == null) {
    return const <String>['Belum ada aktivitas tercatat.'];
  }

  final hasEarnedExtraSticker = appState.gardenState.unlockedStickerIds.any(
    (id) => id != GardenStickerCatalog.kucingSekolahId,
  );
  final hasAnyActivity =
      appState.progressList.isNotEmpty ||
      appState.rewardLedger.isNotEmpty ||
      hasEarnedExtraSticker ||
      appState.gardenState.placedStickers.isNotEmpty ||
      appState.activeSession != null;

  if (!hasAnyActivity) {
    return const <String>['Belum ada aktivitas tercatat.'];
  }

  final lines = <String>[];
  final profile = appState.profile;

  // 1. Jalur kelas aktif (dari LocalProfile.grade / gradeTrack).
  if (profile != null) {
    final cleanGrade = profile.grade?.trim();
    if (cleanGrade != null && cleanGrade.isNotEmpty) {
      lines.add('Sedang menjelajah jalur Kelas $cleanGrade.');
    } else {
      final trackLabel = profile.gradeTrack == GradeTrack.grade13
          ? 'Kelas 1–3 SD'
          : 'Kelas 4–6 SD';
      lines.add('Sedang menjelajah jalur $trackLabel.');
    }
  }

  // 2. Status Episode 01–03 (dari EpisodeProgress).
  for (final episodeId in const <String>['ep01', 'ep02', 'ep03']) {
    final matching = appState.progressList
        .where((p) => p.episodeId == episodeId)
        .toList();
    if (matching.isEmpty) continue;

    final completedItems = matching
        .where((p) => p.status == EpisodeStatus.completed)
        .toList();
    final title = _episodeDisplayTitle(episodeId);

    if (completedItems.isNotEmpty) {
      completedItems.sort((a, b) {
        final da = a.completedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        final db = b.completedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        return db.compareTo(da);
      });
      final latestDate = completedItems.first.completedAt;
      if (latestDate != null) {
        lines.add(
          '$title selesai pada ${formatIndonesianDate(latestDate, now: now)}.',
        );
      } else {
        lines.add('$title sudah selesai dijelajahi.');
      }
    } else if (matching.any((p) => p.status == EpisodeStatus.inProgress)) {
      lines.add('$title sedang dimainkan.');
    }
  }

  // 3. Lencana terbuka (dari RewardLedgerEntry, mengambil tanggal terbaru).
  if (appState.rewardLedger.isNotEmpty) {
    final sortedRewards = List<RewardLedgerEntry>.from(appState.rewardLedger)
      ..sort((a, b) => b.awardedAt.compareTo(a.awardedAt));
    final latestAwarded = sortedRewards.first.awardedAt;
    lines.add(
      'Membuka ${appState.rewardLedger.length} lencana pada '
      '${formatIndonesianDate(latestAwarded, now: now)}.',
    );
  }

  // 4. Koleksi & pemasangan stiker Taman Sahabatku (dari GardenState).
  final unlockedStickers = appState.gardenState.unlockedStickerIds.length;
  final placedStickers = appState.gardenState.placedStickers.length;
  if (unlockedStickers > 0 || placedStickers > 0) {
    lines.add(
      'Sudah membuka $unlockedStickers/${GardenStickerCatalog.all.length} '
      'stiker dan memasang $placedStickers di Taman.',
    );
  }

  // 5. Titik berhenti terakhir (dari StorySession, tanpa isi jawaban anak).
  final session = appState.activeSession;
  if (session != null) {
    lines.add(
      'Terakhir berhenti di bagian ${_episodeDisplayTitle(session.episodeId)} '
      'pada ${formatIndonesianDate(session.updatedAt, now: now)}.',
    );
  }

  return lines.isEmpty
      ? const <String>['Belum ada aktivitas tercatat.']
      : List<String>.unmodifiable(lines);
}

/// Kartu **"Jejak Aktivitas (di perangkat ini)"** yang deskriptif, netral, dan
/// 100% *read-only* untuk Ruang Pendamping (Area Orang Tua & Area Guru).
///
/// Seluruh baris diturunkan langsung dari data lokal yang sudah ada tanpa
/// menambah kolom persisten baru, tanpa skor, dan tanpa penilaian sifat anak.
class ActivityTrailCard extends StatelessWidget {
  /// Membuat kartu Jejak Aktivitas berdasarkan snapshot [appState] dan acuan
  /// waktu opsional [now].
  const ActivityTrailCard({
    super.key,
    required this.appState,
    this.accentColor = StageColors.primaryBlue,
    this.now,
  });

  final AppState? appState;
  final Color accentColor;
  final DateTime? now;

  /// Membangun kartu deskriptif bertipografi Fredoka & Nunito dengan latar
  /// putih lembut serta daftar fakta aktivitas lokal.
  @override
  Widget build(BuildContext context) {
    final lines = buildActivityTrailLines(appState, now: now);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: StageColors.cardWhite,
        borderRadius: BorderRadius.circular(StageRadii.r24),
        border: Border.all(
          color: accentColor.withValues(alpha: 0.35),
          width: 1.8,
        ),
        boxShadow: StageShadows.soft,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: accentColor.withValues(alpha: 0.30),
                    width: 1.4,
                  ),
                ),
                child: Icon(
                  Icons.history_edu_rounded,
                  size: 22,
                  color: accentColor,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Jejak Aktivitas (di perangkat ini)',
                      style: StageTypography.headline(fontSize: 18),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Ringkasan lokal deskriptif tanpa skor atau penilaian.',
                      style: StageTypography.body(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Divider(
            height: 1,
            thickness: 1.2,
            color: StageColors.cardShadowTint.withValues(alpha: 0.8),
          ),
          const SizedBox(height: 12),
          for (var i = 0; i < lines.length; i++) ...[
            if (i > 0) const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Container(
                    width: 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: accentColor,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    lines[i],
                    style: StageTypography.body(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      color: StageColors.ink,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
