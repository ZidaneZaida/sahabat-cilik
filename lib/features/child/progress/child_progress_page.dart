import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/providers/app_providers.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/theme/stage_tokens.dart';
import '../../../core/widgets/child_illustrations.dart';
import '../../../core/widgets/responsive_container.dart';
import '../../../core/widgets/safe_back_button.dart';
import '../../../core/widgets/stage/chunky_button.dart';
import '../../../core/widgets/stage/speech_bubble.dart';
import '../../../data/local_storage/local_storage_models.dart';
import '../../../game_engine/models/grade_track.dart';
import '../../shared/widgets/activity_trail_card.dart';
import '../home/child_home_page.dart';

/// Halaman **Progres & Lencana Hidup** untuk anak SD (tanpa skor, peringkat,
/// maupun kompetisi) berbasis token `StageColors`, `StageRadii`,
/// `StageShadows`, dan `StageTypography`.
///
/// Susunan layar:
/// 1. Top HUD mengambang tetap (`FloatingBackHudButton` + pil `"Progres & Lencana"`),
/// 2. Kartu ringkasan profil anak (avatar, sapaan, jalur, episode/stiker/lencana),
/// 3. Seksi **"Jejak Ceritamu"** yang dapat diketuk untuk melihat ringkasan
///    belajar atau ajakan singkat `<= 8 kata`,
/// 4. Seksi **"Lencanamu"** (Living Badges) — lencana didapat dapat diketuk
///    untuk membuka modal apresiasi karakter pendamping + [SpeechBubble] TTS,
/// 5. Seksi **"Koleksi Stiker Taman Sahabatku"** + pintasan `/child/garden`,
/// 6. Tombol **"Kembali ke Beranda"** (`>= 64 dp`).
class ChildProgressPage extends ConsumerWidget {
  /// Membuat halaman Progres & Lencana Anak.
  const ChildProgressPage({super.key});

  /// Mengembalikan nama tampilan ramah anak untuk satu entri [entry] lencana.
  static String _badgeTitle(RewardLedgerEntry entry) {
    return switch (entry.sourceEpisodeId) {
      'ep02' => 'Lencana Sahabat Bermain',
      'ep03' => 'Lencana Sahabat Perpustakaan',
      _ => 'Lencana Sahabat Peduli',
    };
  }

  /// Mengembalikan karakter pendamping dan kalimat apresiasi spesifik
  /// (`<= 8 kata`, hangat, memuji usaha) untuk lencana [entry].
  static (StoryCharacterId, String) _badgeAppreciation(
    RewardLedgerEntry entry,
  ) {
    if (entry.sourceEpisodeId == 'ep03') {
      return (StoryCharacterId.bima, 'Kamu jujur dan adil membela teman!');
    }
    if (entry.sourceEpisodeId == 'ep02') {
      return (
        StoryCharacterId.lala,
        'Kamu berani mengajak teman bermain bersama!',
      );
    }
    if (entry.gradeTrack == GradeTrack.grade46) {
      return (
        StoryCharacterId.buSari,
        'Kamu peka melihat perasaan teman. Keren!',
      );
    }
    return (
      StoryCharacterId.buSari,
      'Kamu berani minta tolong Bu Sari. Hebat!',
    );
  }

  /// Membuka lembar bawah ringkasan langkah cerita saat anak mengetuk salah
  /// satu episode pada **"Jejak Ceritamu"**.
  void _showTrailDetailSheet(
    BuildContext context, {
    required String episodeTitle,
    required bool isCompleted,
    required DateTime? completedAt,
    required String completedSummary,
    required bool reducedMotion,
  }) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: StageColors.cardWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(StageRadii.r28),
        ),
      ),
      builder: (sheetContext) {
        return SafeArea(
          top: false,
          child: SingleChildScrollView(
            key: const Key('progress_trail_detail_sheet'),
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  episodeTitle,
                  style: StageTypography.headline(fontSize: 21),
                ),
                if (isCompleted && completedAt != null) ...[
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: _ProgressInfoChip(
                      icon: Icons.event_available_rounded,
                      label: 'Selesai: ${formatIndonesianDate(completedAt)}',
                      backgroundColor: const Color(0xFFE4F8F2),
                      borderColor: StageColors.teal.withValues(alpha: 0.45),
                      foregroundColor: StageColors.tealD,
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: StageColors.pageCream,
                    borderRadius: BorderRadius.circular(StageRadii.r20),
                    border: Border.all(
                      color: StageColors.sunYellowD.withValues(alpha: 0.45),
                      width: 1.6,
                    ),
                  ),
                  child: Text(
                    isCompleted ? completedSummary : 'Ayo selesaikan dulu ya!',
                    key: const Key('progress_trail_summary_text'),
                    style: StageTypography.headline(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: StageColors.ink,
                      height: 1.35,
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                ChunkyButton(
                  key: const Key('progress_trail_sheet_close_button'),
                  label: 'Tutup',
                  leadingIcon: Icons.check_rounded,
                  color: StageColors.primaryBlue,
                  darkColor: StageColors.primaryBlueD,
                  expand: true,
                  minHeight: 64,
                  reducedMotion: reducedMotion,
                  onPressed: () => Navigator.of(sheetContext).pop(),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  /// Membuka modal apresiasi hidup ketika anak mengetuk lencana yang sudah
  /// didapatkan, menampilkan karakter pendamping + [SpeechBubble] TTS dan
  /// tombol Tutup minimal `64 dp`.
  void _showLivingBadgeModal(
    BuildContext context, {
    required RewardLedgerEntry entry,
    required bool reducedMotion,
  }) {
    final (character, message) = _badgeAppreciation(entry);
    final title = _badgeTitle(entry);
    final trackLabel = entry.gradeTrack == GradeTrack.grade13
        ? 'Jalur Kelas 1–3 SD'
        : 'Jalur Kelas 4–6 SD';

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: StageColors.pageCream,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(StageRadii.r28),
        ),
      ),
      builder: (sheetContext) {
        return SafeArea(
          top: false,
          child: SingleChildScrollView(
            key: const Key('living_badge_modal'),
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: RewardBadgeImage(
                    badgeId: entry.rewardId,
                    size: 72,
                    excludeSemantics: true,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: StageTypography.headline(fontSize: 22),
                ),
                const SizedBox(height: 4),
                Text(
                  '$trackLabel • ${formatIndonesianDate(entry.awardedAt)}',
                  textAlign: TextAlign.center,
                  style: StageTypography.body(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 16),
                Center(
                  child: SpeechBubble(
                    text: message,
                    tailSide: SpeechTailSide.bottom,
                    fontSize: 18,
                    maxWidth: 420,
                  ),
                ),
                const SizedBox(height: 12),
                Center(
                  child: CartoonCharacterPortrait(
                    character: character,
                    expression: CharacterExpression.suportif,
                    size: 112,
                    showLabel: true,
                    fullBodyStage: false,
                    reducedMotion: reducedMotion,
                  ),
                ),
                const SizedBox(height: 18),
                ChunkyButton(
                  key: const Key('living_badge_close_button'),
                  label: 'Tutup',
                  leadingIcon: Icons.check_circle_rounded,
                  color: StageColors.teal,
                  darkColor: StageColors.tealD,
                  expand: true,
                  minHeight: 64,
                  reducedMotion: reducedMotion,
                  onPressed: () => Navigator.of(sheetContext).pop(),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  /// Mencari tanggal penyelesaian terbaru pada [progressList] untuk
  /// [episodeId].
  DateTime? _latestCompletedDate(
    List<EpisodeProgress> progressList,
    String episodeId,
  ) {
    final completed = progressList
        .where(
          (p) =>
              p.episodeId == episodeId && p.status == EpisodeStatus.completed,
        )
        .toList();
    if (completed.isEmpty) return null;
    completed.sort((a, b) {
      final da = a.completedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      final db = b.completedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      return db.compareTo(da);
    });
    return completed.first.completedAt;
  }

  /// Membangun layar Progres & Lencana Hidup dengan HUD tetap di atas serta
  /// konten responsif bebas overflow pada `360×640` hingga `1280×900`.
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appState = ref.watch(appStateProvider).value ?? const AppState();
    final reducedMotion = appState.settings.reducedMotion;
    final ambientEnabled = ref.watch(ambientAnimationsEnabledProvider);
    final profile = appState.profile;
    final activeTrack = profile?.gradeTrack ?? GradeTrack.grade13;

    final ep01Status13 = appState.statusForEpisode('ep01', GradeTrack.grade13);
    final ep01Status46 = appState.statusForEpisode('ep01', GradeTrack.grade46);
    final ep01AnyCompleted =
        ep01Status13 == EpisodeStatus.completed ||
        ep01Status46 == EpisodeStatus.completed;
    final ep01ActiveCompleted =
        appState.statusForEpisode('ep01', activeTrack) ==
        EpisodeStatus.completed;

    final ep02RawStatus = appState.statusForEpisode('ep02', activeTrack);
    final ep02DisplayStatus = ep01ActiveCompleted
        ? ep02RawStatus
        : EpisodeStatus.locked;
    final ep02ActiveCompleted = ep02RawStatus == EpisodeStatus.completed;
    final ep02AnyCompleted =
        appState.statusForEpisode('ep02', GradeTrack.grade13) ==
            EpisodeStatus.completed ||
        appState.statusForEpisode('ep02', GradeTrack.grade46) ==
            EpisodeStatus.completed;

    final ep03RawStatus = appState.statusForEpisode('ep03', activeTrack);
    final ep03DisplayStatus = ep02ActiveCompleted
        ? ep03RawStatus
        : EpisodeStatus.locked;
    final ep03AnyCompleted =
        appState.statusForEpisode('ep03', GradeTrack.grade13) ==
            EpisodeStatus.completed ||
        appState.statusForEpisode('ep03', GradeTrack.grade46) ==
            EpisodeStatus.completed;

    const totalEpisodes = 3;
    final completedDistinctEpisodes =
        (ep01AnyCompleted ? 1 : 0) +
        (ep02AnyCompleted ? 1 : 0) +
        (ep03AnyCompleted ? 1 : 0);
    final unlockedStickers = appState.gardenState.unlockedStickerIds.length;
    final totalStickers = GardenStickerCatalog.all.length;
    final badgeCount = appState.rewardLedger.length;

    final hasEp01Badge = appState.rewardLedger.any(
      (r) => r.sourceEpisodeId == 'ep01',
    );
    final hasEp02Badge = appState.rewardLedger.any(
      (r) => r.sourceEpisodeId == 'ep02',
    );
    final hasEp03Badge = appState.rewardLedger.any(
      (r) => r.sourceEpisodeId == 'ep03',
    );

    final trimmedName = profile?.nickname?.trim();
    final displayName = (trimmedName == null || trimmedName.isEmpty)
        ? 'Sahabat Cilik'
        : trimmedName;
    final cleanGrade = profile?.grade?.trim();
    final trackLabel = activeTrack == GradeTrack.grade13
        ? 'Jalur Kelas 1–3 SD'
        : 'Jalur Kelas 4–6 SD';

    return Scaffold(
      backgroundColor: StageColors.pageCream,
      body: SafeArea(
        child: Column(
          children: [
            const _ProgressTopHud(),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.only(bottom: 24),
                child: ResponsiveReadingContainer(
                  maxWidth: 960,
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // 1. Kartu Ringkasan Profil & Koleksi.
                      Container(
                        key: const Key('progress_summary_card'),
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: StageColors.cardWhite,
                          borderRadius: BorderRadius.circular(StageRadii.r28),
                          border: Border.all(
                            color: StageColors.cardShadowTint,
                            width: 2,
                          ),
                          boxShadow: StageShadows.soft,
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            AvatarBadge(
                              avatarId: profile?.avatarId ?? 'avatar_01',
                              size: 72,
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Halo, $displayName!',
                                    style: StageTypography.headline(
                                      fontSize: 22,
                                      height: 1.15,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 6,
                                    children: [
                                      _ProgressInfoChip(
                                        icon: Icons.school_rounded,
                                        label: trackLabel,
                                        backgroundColor: StageColors.inputFill,
                                        borderColor: StageColors.inputBorder,
                                        foregroundColor:
                                            StageColors.primaryBlueD,
                                      ),
                                      if (cleanGrade != null &&
                                          cleanGrade.isNotEmpty)
                                        _ProgressInfoChip(
                                          icon: Icons.bookmark_rounded,
                                          label: 'Kelas $cleanGrade SD',
                                          backgroundColor:
                                              StageColors.pageCream,
                                          borderColor: StageColors.sunYellowD
                                              .withValues(alpha: 0.45),
                                          foregroundColor: AppColors.helpAccent,
                                        ),
                                      _ProgressInfoChip(
                                        icon: Icons.auto_stories_rounded,
                                        label:
                                            '$completedDistinctEpisodes/$totalEpisodes Episode',
                                        backgroundColor: const Color(
                                          0xFFE4F8F2,
                                        ),
                                        borderColor: StageColors.teal
                                            .withValues(alpha: 0.45),
                                        foregroundColor: StageColors.tealD,
                                      ),
                                      _ProgressInfoChip(
                                        icon: Icons.auto_awesome_rounded,
                                        label:
                                            '$unlockedStickers/$totalStickers Stiker',
                                        backgroundColor: const Color(
                                          0xFFE4F8F2,
                                        ),
                                        borderColor: StageColors.teal
                                            .withValues(alpha: 0.45),
                                        foregroundColor: StageColors.tealD,
                                      ),
                                      _ProgressInfoChip(
                                        icon: Icons.workspace_premium_rounded,
                                        label: '$badgeCount Lencana',
                                        backgroundColor: const Color(
                                          0xFFFFF3C4,
                                        ),
                                        borderColor: StageColors.sunYellowD
                                            .withValues(alpha: 0.55),
                                        foregroundColor: AppColors.helpAccent,
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // 2. Seksi "Jejak Ceritamu" (Peta Jejak Interaktif).
                      _SectionCard(
                        key: const Key('progress_story_trail_section'),
                        icon: Icons.route_rounded,
                        iconBg: StageColors.inputFill,
                        iconFg: StageColors.primaryBlue,
                        borderColor: StageColors.inputBorder,
                        title: 'Jejak Ceritamu',
                        subtitle: 'Ketuk langkah cerita untuk melihat kisahmu.',
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _StoryTrailStepTile(
                              key: const Key('progress_trail_step_ep01'),
                              stepNumber: '1',
                              title: 'Episode 01: Sepatu Baru Bima',
                              accentColor: StageColors.primaryBlue,
                              completed: ep01AnyCompleted,
                              onTap: () => _showTrailDetailSheet(
                                context,
                                episodeTitle: 'Episode 01: Sepatu Baru Bima',
                                isCompleted: ep01AnyCompleted,
                                completedAt: _latestCompletedDate(
                                  appState.progressList,
                                  'ep01',
                                ),
                                completedSummary: 'Kamu belajar peduli dan berani minta tolong.',
                                reducedMotion: reducedMotion,
                              ),
                              trailingBadges: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  _TrackStatusRow(
                                    label: 'Jalur Kelas 1–3 SD',
                                    status: ep01Status13,
                                  ),
                                  const SizedBox(height: 6),
                                  _TrackStatusRow(
                                    label: 'Jalur Kelas 4–6 SD',
                                    status: ep01Status46,
                                  ),
                                ],
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.only(
                                left: 26,
                                top: 4,
                                bottom: 4,
                              ),
                              child: Align(
                                alignment: Alignment.centerLeft,
                                child: Container(
                                  width: 4,
                                  height: 18,
                                  decoration: BoxDecoration(
                                    color: StageColors.inputBorder,
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                ),
                              ),
                            ),
                            _StoryTrailStepTile(
                              key: const Key('progress_trail_step_ep02'),
                              stepNumber: '2',
                              title: 'Episode 02: Taman Bermain',
                              accentColor: StageColors.tealD,
                              completed: ep02AnyCompleted,
                              onTap: () => _showTrailDetailSheet(
                                context,
                                episodeTitle: 'Episode 02: Taman Bermain',
                                isCompleted: ep02AnyCompleted,
                                completedAt: _latestCompletedDate(
                                  appState.progressList,
                                  'ep02',
                                ),
                                completedSummary:
                                    'Kamu belajar berbagi dan membela teman.',
                                reducedMotion: reducedMotion,
                              ),
                              trailingBadges: _TrackStatusRow(
                                label: trackLabel,
                                status: ep02DisplayStatus,
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.only(
                                left: 26,
                                top: 4,
                                bottom: 4,
                              ),
                              child: Align(
                                alignment: Alignment.centerLeft,
                                child: Container(
                                  width: 4,
                                  height: 18,
                                  decoration: BoxDecoration(
                                    color: StageColors.inputBorder,
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                ),
                              ),
                            ),
                            _StoryTrailStepTile(
                              key: const Key('progress_trail_step_ep03'),
                              stepNumber: '3',
                              title: 'Episode 03: Perpustakaan Sekolah',
                              accentColor: AppColors.helpAccent,
                              completed: ep03AnyCompleted,
                              onTap: () => _showTrailDetailSheet(
                                context,
                                episodeTitle:
                                    'Episode 03: Perpustakaan Sekolah',
                                isCompleted: ep03AnyCompleted,
                                completedAt: _latestCompletedDate(
                                  appState.progressList,
                                  'ep03',
                                ),
                                completedSummary:
                                    'Kamu cek fakta dan membela teman.',
                                reducedMotion: reducedMotion,
                              ),
                              trailingBadges: _TrackStatusRow(
                                label: trackLabel,
                                status: ep03DisplayStatus,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // 3. Seksi "Lencanamu" (Living Badges).
                      _SectionCard(
                        key: const Key('progress_living_badges_section'),
                        icon: Icons.workspace_premium_rounded,
                        iconBg: const Color(0xFFFFF3C4),
                        iconFg: AppColors.helpAccent,
                        borderColor: StageColors.sunYellowD.withValues(
                          alpha: 0.45,
                        ),
                        title: 'Lencanamu',
                        subtitle:
                            'Ketuk lencana terbuka untuk mendengar pujian.',
                        child: LayoutBuilder(
                          builder: (context, constraints) {
                            final isWide = constraints.maxWidth >= 560;
                            final badgeCards = <Widget>[
                              for (final entry in appState.rewardLedger)
                                _LivingEarnedBadgeTile(
                                  key: Key(
                                    'progress_earned_badge_${entry.gradeTrack.wireValue}_${entry.rewardId}',
                                  ),
                                  entry: entry,
                                  title: _badgeTitle(entry),
                                  animatePop: !reducedMotion && ambientEnabled,
                                  onTap: () => _showLivingBadgeModal(
                                    context,
                                    entry: entry,
                                    reducedMotion: reducedMotion,
                                  ),
                                ),
                              if (!hasEp01Badge)
                                const _LockedBadgeTile(
                                  key: Key('progress_locked_badge_ep01'),
                                  title: 'Lencana Sahabat Peduli',
                                ),
                              if (!hasEp02Badge)
                                const _LockedBadgeTile(
                                  key: Key('progress_locked_badge_ep02'),
                                  title: 'Lencana Sahabat Bermain',
                                ),
                              if (!hasEp03Badge)
                                const _LockedBadgeTile(
                                  key: Key('progress_locked_badge_ep03'),
                                  title: 'Lencana Sahabat Perpustakaan',
                                ),
                            ];

                            if (isWide) {
                              final tileWidth = (constraints.maxWidth - 12) / 2;
                              return Wrap(
                                spacing: 12,
                                runSpacing: 12,
                                children: badgeCards
                                    .map(
                                      (card) => SizedBox(
                                        width: tileWidth,
                                        child: card,
                                      ),
                                    )
                                    .toList(growable: false),
                              );
                            }

                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                for (var i = 0; i < badgeCards.length; i++) ...[
                                  if (i > 0) const SizedBox(height: 10),
                                  badgeCards[i],
                                ],
                              ],
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 16),

                      // 4. Seksi "Koleksi Stiker Taman Sahabatku" (pertahankan teks kontrak).
                      _SectionCard(
                        icon: Icons.park_rounded,
                        iconBg: const Color(0xFFE4F8F2),
                        iconFg: StageColors.tealD,
                        borderColor: StageColors.teal.withValues(alpha: 0.40),
                        title:
                            'Koleksi Stiker Taman Sahabatku ($unlockedStickers/$totalStickers)',
                        subtitle: 'Pasang stikermu di Taman Sahabatku.',
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Wrap(
                              spacing: 10,
                              runSpacing: 10,
                              children: [
                                for (final sticker in GardenStickerCatalog.all)
                                  _StickerCollectionPill(
                                    sticker: sticker,
                                    unlocked: appState.gardenState.isUnlocked(
                                      sticker.id,
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            ChunkyButton(
                              key: const Key('progress_open_garden_button'),
                              label: 'Buka Taman Sahabatku',
                              leadingIcon: Icons.yard_rounded,
                              color: StageColors.teal,
                              darkColor: StageColors.tealD,
                              expand: true,
                              minHeight: 64,
                              reducedMotion: reducedMotion,
                              onPressed: () => context.push('/child/garden'),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // 5. Tombol Kembali ke Beranda (>= 64 dp).
                      _ProgressOutlinedButton(
                        key: const Key('progress_back_to_home_button'),
                        label: 'Kembali ke Beranda',
                        icon: Icons.home_rounded,
                        onPressed: () => popOrGo(context, '/child'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Bilah HUD atas tetap untuk halaman Progres & Lencana.
class _ProgressTopHud extends StatelessWidget {
  /// Membuat HUD atas dengan tombol kembali dan pil judul `"Progres & Lencana"`.
  const _ProgressTopHud();

  /// Membangun baris HUD atas yang tetap terlihat di puncak layar.
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 4),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 960),
          child: Row(
            children: [
              const FloatingBackHudButton(fallbackRoute: '/child'),
              const SizedBox(width: 10),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 11,
                  ),
                  decoration: BoxDecoration(
                    color: StageColors.cardWhite,
                    borderRadius: BorderRadius.circular(StageRadii.pill),
                    border: Border.all(
                      color: StageColors.cardShadowTint,
                      width: 1.8,
                    ),
                    boxShadow: StageShadows.pill(StageColors.cardShadowTint),
                  ),
                  child: Text(
                    'Progres & Lencana',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: StageTypography.headline(fontSize: 16),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Kartu seksi terkelompok bergaya `StageTokens` dengan ikon chip dan judul.
class _SectionCard extends StatelessWidget {
  /// Membuat kartu seksi dengan ikon [icon], judul [title], subjudul
  /// [subtitle], dan konten [child].
  const _SectionCard({
    super.key,
    required this.icon,
    required this.iconBg,
    required this.iconFg,
    required this.borderColor,
    required this.title,
    required this.subtitle,
    required this.child,
  });

  final IconData icon;
  final Color iconBg;
  final Color iconFg;
  final Color borderColor;
  final String title;
  final String subtitle;
  final Widget child;

  /// Membangun wadah putih berbayangan lembut untuk satu seksi Progres & Lencana.
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: StageColors.cardWhite,
        borderRadius: BorderRadius.circular(StageRadii.r24),
        border: Border.all(color: borderColor, width: 1.8),
        boxShadow: StageShadows.soft,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: iconFg.withValues(alpha: 0.25),
                    width: 1.4,
                  ),
                ),
                child: Icon(icon, size: 22, color: iconFg),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: StageTypography.headline(fontSize: 19)),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: StageTypography.body(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }
}

/// Satu langkah episode yang dapat diketuk pada peta **"Jejak Ceritamu"**
/// dengan target sentuh minimal `64 dp` dan cincin fokus ungu `4 dp`.
class _StoryTrailStepTile extends StatefulWidget {
  /// Membuat kartu langkah jejak cerita bernomor [stepNumber] dan berjudul
  /// [title].
  const _StoryTrailStepTile({
    super.key,
    required this.stepNumber,
    required this.title,
    required this.accentColor,
    required this.completed,
    required this.trailingBadges,
    required this.onTap,
  });

  final String stepNumber;
  final String title;
  final Color accentColor;
  final bool completed;
  final Widget trailingBadges;
  final VoidCallback onTap;

  /// Membuat state pengelola fokus keyboard langkah jejak cerita.
  @override
  State<_StoryTrailStepTile> createState() => _StoryTrailStepTileState();
}

/// State internal [_StoryTrailStepTile].
class _StoryTrailStepTileState extends State<_StoryTrailStepTile> {
  bool _focused = false;

  /// Membangun kartu langkah interaktif berlatar lembut dan target `>= 64 dp`.
  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '${widget.title}. Ketuk untuk melihat ringkasan.',
      child: Container(
        decoration: BoxDecoration(
          color: widget.completed
              ? const Color(0xFFF2FBF8)
              : StageColors.inputFill.withValues(alpha: 0.65),
          borderRadius: BorderRadius.circular(StageRadii.r20),
          border: Border.all(
            color: _focused
                ? StageColors.focusPurple
                : widget.accentColor.withValues(alpha: 0.35),
            width: _focused ? 4.0 : 1.6,
          ),
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(StageRadii.r20),
          child: InkWell(
            onTap: widget.onTap,
            onFocusChange: (f) {
              if (_focused != f) setState(() => _focused = f);
            },
            borderRadius: BorderRadius.circular(StageRadii.r20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: StageRadii.minTouchTarget,
              ),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: widget.completed
                                ? StageColors.teal
                                : widget.accentColor,
                            shape: BoxShape.circle,
                          ),
                          child: Center(
                            child: widget.completed
                                ? const Icon(
                                    Icons.check_rounded,
                                    color: StageColors.cardWhite,
                                    size: 20,
                                  )
                                : Text(
                                    widget.stepNumber,
                                    style: StageTypography.headline(
                                      fontSize: 16,
                                      color: StageColors.cardWhite,
                                    ),
                                  ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            widget.title,
                            style: StageTypography.headline(fontSize: 17),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Icon(
                          Icons.chevron_right_rounded,
                          size: 22,
                          color: widget.accentColor,
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    widget.trailingBadges,
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Baris kecil penampil jalur kelas beserta [EpisodeStatusChip].
class _TrackStatusRow extends StatelessWidget {
  /// Membuat baris status jalur [label] dengan [status].
  const _TrackStatusRow({required this.label, required this.status});

  final String label;
  final EpisodeStatus status;

  /// Membangun baris responsif antara label jalur dan chip status episode.
  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 8,
      runSpacing: 4,
      children: [
        Text(
          label,
          style: StageTypography.body(
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
            color: AppColors.textSecondary,
          ),
        ),
        EpisodeStatusChip(status: status),
      ],
    );
  }
}

/// Kartu lencana hidup yang sudah didapatkan anak, dapat diketuk untuk membuka
/// modal apresiasi karakter pendamping serta mendukung animasi *pop* halus
/// saat `reducedMotion` tidak aktif.
class _LivingEarnedBadgeTile extends StatefulWidget {
  /// Membuat kartu lencana didapat untuk [entry] dengan judul [title], opsi
  /// animasi *pop* [animatePop], dan aksi ketuk [onTap].
  const _LivingEarnedBadgeTile({
    super.key,
    required this.entry,
    required this.title,
    required this.animatePop,
    required this.onTap,
  });

  final RewardLedgerEntry entry;
  final String title;
  final bool animatePop;
  final VoidCallback onTap;

  /// Membuat state pengelola fokus keyboard & animasi pop satu kali.
  @override
  State<_LivingEarnedBadgeTile> createState() => _LivingEarnedBadgeTileState();
}

/// State internal [_LivingEarnedBadgeTile].
class _LivingEarnedBadgeTileState extends State<_LivingEarnedBadgeTile>
    with SingleTickerProviderStateMixin {
  late final AnimationController _popController;
  late final Animation<double> _scaleAnim;
  bool _focused = false;

  /// Menginisialisasi animasi *pop* lembut satu kali bila gerak diizinkan.
  @override
  void initState() {
    super.initState();
    _popController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 360),
    );
    _scaleAnim = Tween<double>(
      begin: 0.94,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _popController, curve: kBouncy));
    if (widget.animatePop) {
      _popController.forward();
    } else {
      _popController.value = 1.0;
    }
  }

  /// Menyelaraskan status animasi bila preferensi `reducedMotion` berubah.
  @override
  void didUpdateWidget(covariant _LivingEarnedBadgeTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.animatePop) {
      _popController.value = 1.0;
    }
  }

  /// Melepaskan controller animasi saat widget dihapus.
  @override
  void dispose() {
    _popController.dispose();
    super.dispose();
  }

  /// Membangun kartu lencana hidup bertarget sentuh minimal `64 dp`.
  @override
  Widget build(BuildContext context) {
    final trackLabel = widget.entry.gradeTrack == GradeTrack.grade13
        ? 'Kelas 1–3 SD'
        : 'Kelas 4–6 SD';

    final card = Semantics(
      button: true,
      label: '${widget.title} $trackLabel. Ketuk untuk dengar apresiasi.',
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFFFFFAEB),
          borderRadius: BorderRadius.circular(StageRadii.r20),
          border: Border.all(
            color: _focused
                ? StageColors.focusPurple
                : StageColors.sunYellowD.withValues(alpha: 0.65),
            width: _focused ? 4.0 : 1.8,
          ),
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(StageRadii.r20),
          child: InkWell(
            onTap: widget.onTap,
            onFocusChange: (f) {
              if (_focused != f) setState(() => _focused = f);
            },
            borderRadius: BorderRadius.circular(StageRadii.r20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: StageRadii.minTouchTarget,
              ),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    RewardBadgeImage(
                      key: Key(
                        'progress_reward_badge_${widget.entry.gradeTrack.wireValue}_${widget.entry.rewardId}',
                      ),
                      badgeId: widget.entry.rewardId,
                      size: 56,
                      excludeSemantics: true,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.title,
                            style: StageTypography.headline(fontSize: 16),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '$trackLabel • Ketuk yuk!',
                            style: StageTypography.body(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AppColors.helpAccent,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.auto_awesome_rounded,
                      color: StageColors.sunYellowD,
                      size: 20,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );

    if (!widget.animatePop) {
      return card;
    }
    return ScaleTransition(scale: _scaleAnim, child: card);
  }
}

/// Kartu lencana yang belum didapat (tampil abu-abu tenang dengan label
/// `"Belum ada"`, tidak memicu modal hadiah saat diketuk).
class _LockedBadgeTile extends StatelessWidget {
  /// Membuat kartu lencana belum terbuka dengan nama [title].
  const _LockedBadgeTile({super.key, required this.title});

  final String title;

  /// Membangun kartu netral non-interaktif dengan `Semantics` aksesibel.
  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '$title belum ada',
      child: Container(
        constraints: const BoxConstraints(minHeight: StageRadii.minTouchTarget),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: StageColors.inputFill.withValues(alpha: 0.7),
          borderRadius: BorderRadius.circular(StageRadii.r20),
          border: Border.all(color: StageColors.inputBorder, width: 1.4),
        ),
        child: Row(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: StageColors.cardWhite,
                shape: BoxShape.circle,
                border: Border.all(color: StageColors.inputBorder, width: 1.4),
              ),
              child: const Icon(
                Icons.workspace_premium_outlined,
                color: StageColors.balloonString,
                size: 26,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: StageTypography.headline(
                      fontSize: 15.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    'Belum ada',
                    style: StageTypography.body(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: StageColors.balloonString,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Kartu kecil satu stiker katalog di seksi Taman Sahabatku.
class _StickerCollectionPill extends StatelessWidget {
  /// Membuat pil pratinjau [sticker] sesuai status [unlocked].
  const _StickerCollectionPill({required this.sticker, required this.unlocked});

  final GardenStickerInfo sticker;
  final bool unlocked;

  /// Membangun pil stiker ramah anak dengan fallback ikon lokal aman.
  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: unlocked
          ? 'Stiker ${sticker.title} terbuka'
          : 'Stiker ${sticker.title} belum ada',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: unlocked ? StageColors.pageCream : StageColors.inputFill,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: unlocked
                ? sticker.accentColor.withValues(alpha: 0.55)
                : StageColors.inputBorder,
            width: 1.5,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 34,
              height: 34,
              child: unlocked
                  ? Image.asset(
                      sticker.assetPath,
                      fit: BoxFit.contain,
                      excludeFromSemantics: true,
                      errorBuilder: (_, _, _) => Icon(
                        sticker.fallbackIcon,
                        color: sticker.accentColor,
                        size: 22,
                      ),
                    )
                  : const Icon(
                      Icons.auto_awesome_outlined,
                      color: StageColors.balloonString,
                      size: 20,
                    ),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    sticker.title,
                    style: StageTypography.body(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color: unlocked
                          ? StageColors.ink
                          : AppColors.textSecondary,
                    ),
                  ),
                  Text(
                    unlocked ? 'Terbuka' : 'Belum ada',
                    style: StageTypography.body(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: unlocked
                          ? StageColors.tealD
                          : StageColors.balloonString,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Pil informasi ringkas di kartu ringkasan profil.
class _ProgressInfoChip extends StatelessWidget {
  /// Membuat pil informasi berikon [icon] dan berlabel [label].
  const _ProgressInfoChip({
    required this.icon,
    required this.label,
    required this.backgroundColor,
    required this.borderColor,
    required this.foregroundColor,
  });

  final IconData icon;
  final String label;
  final Color backgroundColor;
  final Color borderColor;
  final Color foregroundColor;

  /// Membangun pil informasi membulat dengan kontras tinggi.
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(StageRadii.pill),
        border: Border.all(color: borderColor, width: 1.4),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: foregroundColor),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              style: StageTypography.body(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: foregroundColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Tombol kembali bergaris tepi lembut setinggi minimal `64 dp` dengan cincin
/// fokus keyboard ungu `4 dp`.
class _ProgressOutlinedButton extends StatefulWidget {
  /// Membuat tombol aksi sekunder dengan [label], [icon], dan [onPressed].
  const _ProgressOutlinedButton({
    super.key,
    required this.label,
    required this.icon,
    required this.onPressed,
  });

  final String label;
  final IconData icon;
  final VoidCallback onPressed;

  /// Membuat state fokus keyboard tombol.
  @override
  State<_ProgressOutlinedButton> createState() =>
      _ProgressOutlinedButtonState();
}

/// State internal [_ProgressOutlinedButton].
class _ProgressOutlinedButtonState extends State<_ProgressOutlinedButton> {
  bool _focused = false;

  /// Membangun tombol `OutlinedButton` berlatar putih opaque dengan target
  /// sentuh `>= 64 dp` dan cincin fokus `StageColors.focusPurple`.
  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: widget.label,
      child: Container(
        decoration: BoxDecoration(
          color: StageColors.cardWhite,
          borderRadius: BorderRadius.circular(StageRadii.r20),
          border: Border.all(
            color: _focused
                ? StageColors.focusPurple
                : StageColors.primaryBlue.withValues(alpha: 0.45),
            width: _focused ? 4.0 : 1.8,
          ),
          boxShadow: StageShadows.soft,
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(StageRadii.r20),
          child: InkWell(
            onTap: widget.onPressed,
            onFocusChange: (f) {
              if (_focused != f) setState(() => _focused = f);
            },
            borderRadius: BorderRadius.circular(StageRadii.r20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: StageRadii.minTouchTarget,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 14,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(widget.icon, size: 22, color: StageColors.primaryBlue),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        widget.label,
                        textAlign: TextAlign.center,
                        style: StageTypography.headline(
                          fontSize: 16,
                          color: StageColors.primaryBlue,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
