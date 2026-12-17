import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/providers/app_providers.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/theme/stage_tokens.dart';
import '../../../core/widgets/child_illustrations.dart';
import '../../../core/widgets/game_ui.dart';
import '../../../core/widgets/responsive_container.dart';
import '../../../core/widgets/safe_back_button.dart';
import '../../../core/widgets/stage/chunky_button.dart';
import '../../../data/local_storage/local_storage_models.dart';
import '../../../game_engine/models/grade_track.dart';
import '../../../game_engine/models/story_node.dart';
import '../../shared/widgets/adult_gate_dialog.dart';
import '../../shared/widgets/companion_bottom_sheet.dart';

/// Warna bayangan bawah hangat untuk tombol Bantuan agar kontras teks putih
/// tetap memenuhi standar WCAG AA (`> 6:1`) tanpa menyaingi CTA utama coral.
const Color _kHelpButtonDark = Color(0xFF6E3600);

/// Spesifikasi episode aktif yang ditampilkan pada kartu petualangan utama.
@immutable
final class _FeaturedEpisodeSpec {
  /// Membuat data ringkas episode unggulan meliputi [episodeId], [title],
  /// [locationLabel], [assetId], [status], dan label tombol [ctaLabel].
  const _FeaturedEpisodeSpec({
    required this.episodeId,
    required this.title,
    required this.locationLabel,
    required this.assetId,
    required this.status,
    required this.ctaLabel,
  });

  final String episodeId;
  final String title;
  final String locationLabel;
  final String assetId;
  final EpisodeStatus status;
  final String ctaLabel;
}

/// Beranda Anak *Full-Bleed* yang rapi, hidup, dan ramah anak berbasis
/// `StageColors`, `StageRadii`, `StageShadows`, serta `StageTypography`.
///
/// Hierarki layar dari atas ke bawah:
/// 1. Top HUD mengambang (`FloatingBackHudButton`, pil `"Beranda Anak"`, dan
///    pintasan Pengaturan `>= 64 dp`),
/// 2. Kartu Profil + Panduan karakter (nama panggilan hanya tampil satu kali di
///    profil; pesan pemandu kontekstual `<= 8` kata; tombol panduan kompak),
/// 3. Kartu Petualangan Utama dengan **satu** hero CTA raksasa dominan yang
///    otomatis beralih dari Episode 01 ke Episode 02 saat Ep01 selesai,
/// 4. Ringkasan sekunder (Taman Sahabatku, Progres & Lencana, Bantuan),
/// 5. Baris navigasi bawah (Pengaturan & Area Guru/Orang Tua melalui gerbang
///    perkalian dewasa).
class ChildHomePage extends ConsumerWidget {
  /// Membuat halaman Beranda Anak.
  const ChildHomePage({super.key});

  /// Menampilkan gerbang perkalian dewasa sebelum membuka lembar navigasi
  /// Ruang Pendamping (`/teacher`, `/parent`, `/about`) dengan penjaga
  /// `context.mounted` yang identik dengan halaman Beranda Utama.
  Future<void> _openCompanionViaGate(BuildContext context) async {
    final passed = await showAdultMultiplicationGate(context);
    if (passed && context.mounted) {
      showCompanionBottomSheet(context);
    }
  }

  /// Menentukan episode yang ditonjolkan pada kartu petualangan utama secara
  /// dinamis berdasarkan sesi aktif dan progres lokal pada [track].
  _FeaturedEpisodeSpec _resolveFeaturedEpisode(
    AppState appState,
    GradeTrack track,
  ) {
    final ep01Status = appState.statusForEpisode('ep01', track);
    final ep02Status = appState.statusForEpisode('ep02', track);
    final hasUnfinished = appState.hasUnfinishedSessionForCurrentTrack;
    final unfinishedEpisodeId = hasUnfinished
        ? appState.activeSession?.episodeId
        : null;

    if (unfinishedEpisodeId == 'ep02') {
      return const _FeaturedEpisodeSpec(
        episodeId: 'ep02',
        title: 'Episode 02: Taman Bermain',
        locationLabel: 'Taman Bermain Sekolah',
        assetId: 'bg_taman_bermain',
        status: EpisodeStatus.inProgress,
        ctaLabel: 'Lanjutkan Episode 02',
      );
    }

    if (unfinishedEpisodeId == 'ep01') {
      return const _FeaturedEpisodeSpec(
        episodeId: 'ep01',
        title: 'Episode 01: Sepatu Baru Bima',
        locationLabel: 'Halaman & Koridor Sekolah',
        assetId: 'bg_school_yard',
        status: EpisodeStatus.inProgress,
        ctaLabel: 'Lanjutkan Episode 01',
      );
    }

    if (ep01Status == EpisodeStatus.completed) {
      final ctaLabel = switch (ep02Status) {
        EpisodeStatus.inProgress => 'Lanjutkan Episode 02',
        EpisodeStatus.completed => 'Mainkan Lagi Episode 02',
        EpisodeStatus.available || EpisodeStatus.locked => 'Mulai Episode 02',
      };
      return _FeaturedEpisodeSpec(
        episodeId: 'ep02',
        title: 'Episode 02: Taman Bermain',
        locationLabel: 'Taman Bermain Sekolah',
        assetId: 'bg_taman_bermain',
        status: ep02Status == EpisodeStatus.locked
            ? EpisodeStatus.available
            : ep02Status,
        ctaLabel: ctaLabel,
      );
    }

    final ep01CtaLabel = ep01Status == EpisodeStatus.inProgress
        ? 'Lanjutkan Episode 01'
        : 'Mulai Episode 01';
    return _FeaturedEpisodeSpec(
      episodeId: 'ep01',
      title: 'Episode 01: Sepatu Baru Bima',
      locationLabel: 'Halaman & Koridor Sekolah',
      assetId: 'bg_school_yard',
      status: ep01Status,
      ctaLabel: ep01CtaLabel,
    );
  }

  /// Membangun layar Beranda Anak dengan panggung atmosfer penuh, HUD tetap di
  /// atas, dan tata letak responsif bebas overflow pada `360×640` hingga desktop.
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncState = ref.watch(appStateProvider);
    final reducedMotion = asyncState.value?.settings.reducedMotion ?? false;

    return Scaffold(
      body: AtmosphericStageLayer(
        backgroundAssetId: 'bg_school_yard',
        heartWeather: HeartWeather.partlySunny,
        reducedMotion: reducedMotion,
        child: SafeArea(
          child: Column(
            children: [
              _ChildHomeTopHud(
                onOpenSettings: () => context.push('/child/settings'),
              ),
              Expanded(
                child: asyncState.when(
                  loading: () => Center(
                    child: GameCard(
                      backgroundColor: StageColors.cardWhite.withValues(
                        alpha: 0.96,
                      ),
                      borderColor: StageColors.primaryBlue,
                      padding: const EdgeInsets.all(20),
                      child: const CircularProgressIndicator(),
                    ),
                  ),
                  error: (_, _) => Center(
                    child: ChunkyButton(
                      label: 'Muat Ulang',
                      leadingIcon: Icons.refresh_rounded,
                      reducedMotion: reducedMotion,
                      onPressed: () => ref.invalidate(appStateProvider),
                    ),
                  ),
                  data: (appState) {
                    final profile = appState.profile;
                    if (profile == null) {
                      return Center(
                        child: ResponsiveReadingContainer(
                          maxWidth: 520,
                          child: _EmptyProfilePromptCard(
                            reducedMotion: reducedMotion,
                            onSetupProfile: () =>
                                context.go('/child/onboarding'),
                          ),
                        ),
                      );
                    }

                    final track = profile.gradeTrack;
                    final featured = _resolveFeaturedEpisode(appState, track);
                    final badgeCount = appState.rewardLedger.length;
                    final unlockedStickers =
                        appState.gardenState.unlockedStickerIds.length;
                    final totalStickers = GardenStickerCatalog.all.length;
                    final hasPlayedBefore =
                        appState.progressList.isNotEmpty ||
                        appState.activeSession != null;

                    void openPrimaryEpisode() {
                      context.push('/child/play/${featured.episodeId}');
                    }

                    return SingleChildScrollView(
                      padding: const EdgeInsets.only(bottom: 24),
                      child: ResponsiveReadingContainer(
                        maxWidth: 960,
                        padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (appState.storageNotice != null) ...[
                              _StorageNoticeBanner(
                                message: appState.storageNotice!,
                              ),
                              const SizedBox(height: 14),
                            ],
                            _HeroProfileAndGuideCard(
                              profile: profile,
                              badgeCount: badgeCount,
                              hasPlayedBefore: hasPlayedBefore,
                              reducedMotion: reducedMotion,
                              onQuickPlay: openPrimaryEpisode,
                            ),
                            const SizedBox(height: 16),
                            _PrimaryAdventureHeroCard(
                              featured: featured,
                              reducedMotion: reducedMotion,
                              onStartFeatured: openPrimaryEpisode,
                              onOpenEpisodeMap: () =>
                                  context.push('/child/episodes'),
                            ),
                            const SizedBox(height: 16),
                            _SecondaryHubSection(
                              unlockedStickerIds:
                                  appState.gardenState.unlockedStickerIds,
                              unlockedStickers: unlockedStickers,
                              totalStickers: totalStickers,
                              badgeCount: badgeCount,
                              reducedMotion: reducedMotion,
                              onOpenGarden: () => context.push('/child/garden'),
                              onOpenProgress: () =>
                                  context.push('/child/progress'),
                              onOpenHelp: () => context.push('/child/help'),
                            ),
                            const SizedBox(height: 16),
                            _BottomNavigationSection(
                              onOpenSettings: () =>
                                  context.push('/child/settings'),
                              onOpenCompanion: () =>
                                  _openCompanionViaGate(context),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Bilah HUD atas yang selalu diam di puncak layar agar tombol Kembali dan
/// pintasan Pengaturan tetap mudah dijangkau dari posisi gulir mana pun.
class _ChildHomeTopHud extends StatelessWidget {
  /// Membuat HUD atas dengan aksi pintasan pengaturan [onOpenSettings].
  const _ChildHomeTopHud({required this.onOpenSettings});

  final VoidCallback onOpenSettings;

  /// Membangun baris HUD berisi tombol kembali, pil judul, dan ikon pengaturan.
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 4),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 960),
          child: Row(
            children: [
              const FloatingBackHudButton(fallbackRoute: '/'),
              const SizedBox(width: 10),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 11,
                  ),
                  decoration: BoxDecoration(
                    color: StageColors.cardWhite.withValues(alpha: 0.96),
                    borderRadius: BorderRadius.circular(StageRadii.pill),
                    border: Border.all(
                      color: StageColors.cardShadowTint,
                      width: 1.8,
                    ),
                    boxShadow: StageShadows.pill(StageColors.cardShadowTint),
                  ),
                  child: Text(
                    'Beranda Anak',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: StageTypography.headline(fontSize: 16),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              FloatingHudButton(
                icon: Icons.settings_rounded,
                tooltip: 'Pengaturan',
                foregroundColor: StageColors.primaryBlue,
                borderColor: StageColors.primaryBlue,
                onPressed: onOpenSettings,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Kartu ajakan hangat bila profil lokal anak belum disiapkan.
class _EmptyProfilePromptCard extends StatelessWidget {
  /// Membuat kartu penyiapan profil dengan aksi [onSetupProfile].
  const _EmptyProfilePromptCard({
    required this.reducedMotion,
    required this.onSetupProfile,
  });

  final bool reducedMotion;
  final VoidCallback onSetupProfile;

  /// Membangun kartu sambutan sederhana untuk mengarahkan anak ke onboarding.
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: StageColors.cardWhite,
        borderRadius: BorderRadius.circular(StageRadii.r28),
        border: Border.all(color: StageColors.cardShadowTint, width: 2),
        boxShadow: StageShadows.soft,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Yuk siapkan profil petualanganmu dulu!',
            textAlign: TextAlign.center,
            style: StageTypography.headline(fontSize: 20),
          ),
          const SizedBox(height: 16),
          ChunkyButton(
            label: 'Pilih Jalur Kelas',
            leadingIcon: Icons.school_rounded,
            expand: true,
            reducedMotion: reducedMotion,
            onPressed: onSetupProfile,
          ),
        ],
      ),
    );
  }
}

/// Spanduk informasi singkat saat penyimpanan lokal memulihkan data rusak.
class _StorageNoticeBanner extends StatelessWidget {
  /// Membuat spanduk pemberitahuan penyimpanan dengan isi [message].
  const _StorageNoticeBanner({required this.message});

  final String message;

  /// Membangun kartu notifikasi lembut bernuansa krem hangat.
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: StageColors.pageCream,
        borderRadius: BorderRadius.circular(StageRadii.r20),
        border: Border.all(
          color: StageColors.sunYellowD.withValues(alpha: 0.65),
          width: 1.6,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.info_outline_rounded,
            color: AppColors.helpAccent,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: StageTypography.body(
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Kartu gabungan **Hero Profil Anak** dan **Pemandu Karakter** yang ringkas:
/// - Nama panggilan tampil menonjol **hanya** di area profil (`Halo, [Nama]!`),
/// - Karakter pemandu (Bima/Lala) memberi semangat singkat `<= 8` kata tanpa
///   mengulang nama anak,
/// - Tombol `child_home_guided_play_cta` bersifat sekunder/kompak agar tidak
///   bersaing dengan hero CTA utama.
class _HeroProfileAndGuideCard extends StatelessWidget {
  /// Membuat kartu profil & pemandu untuk [profile] dengan jumlah lencana
  /// [badgeCount], status pernah bermain [hasPlayedBefore], dan pintasan
  /// [onQuickPlay].
  const _HeroProfileAndGuideCard({
    required this.profile,
    required this.badgeCount,
    required this.hasPlayedBefore,
    required this.reducedMotion,
    required this.onQuickPlay,
  });

  final LocalProfile profile;
  final int badgeCount;
  final bool hasPlayedBefore;
  final bool reducedMotion;
  final VoidCallback onQuickPlay;

  /// Memetakan kode hobi lokal menjadi label singkat ramah anak.
  static String? _interestLabel(String? id) {
    return switch (id) {
      'menggambar' => 'Menggambar',
      'membaca' => 'Membaca',
      'olahraga' => 'Olahraga',
      'musik' => 'Musik',
      'berkebun' => 'Berkebun',
      'sains' => 'Sains',
      'bermain' => 'Bermain',
      'hewan' => 'Hewan',
      _ => null,
    };
  }

  /// Menyusun pesan pemandu kontekstual `<= 8` kata tanpa mengulang nama anak.
  String _buildConciseGuideMessage() {
    final firstInterest = profile.interests.isNotEmpty
        ? _interestLabel(profile.interests.first)
        : null;
    final cleanDream = profile.dream?.trim();
    final dreamWordCount = cleanDream == null || cleanDream.isEmpty
        ? 0
        : cleanDream.split(RegExp(r'\s+')).length;

    if (hasPlayedBefore) {
      if (cleanDream != null && cleanDream.isNotEmpty && dreamWordCount <= 2) {
        return 'Calon $cleanDream hebat! Ayo lanjutkan ceritamu!';
      }
      return 'Kamu sudah hebat! Ayo lanjutkan petualanganmu!';
    }

    if (firstInterest != null) {
      return 'Suka $firstInterest? Ayo mulai petualangan pertamamu!';
    }
    return 'Aku Bima! Ayo mulai petualangan hari ini!';
  }

  /// Membangun area profil di atas dan kartu pemandu karakter di bawahnya.
  @override
  Widget build(BuildContext context) {
    final trimmedName = profile.nickname?.trim();
    final displayName = (trimmedName == null || trimmedName.isEmpty)
        ? 'Sahabat Cilik'
        : trimmedName;
    final cleanGrade = profile.grade?.trim();

    final trackLabel = profile.gradeTrack == GradeTrack.grade13
        ? 'Jalur Kelas 1–3 SD'
        : 'Jalur Kelas 4–6 SD';

    final guideCharacter = hasPlayedBefore
        ? StoryCharacterId.lala
        : StoryCharacterId.bima;
    final guideName = hasPlayedBefore ? 'Lala' : 'Bima';
    final guideAccent = hasPlayedBefore
        ? StageColors.tealD
        : StageColors.primaryBlue;
    final guideMessage = _buildConciseGuideMessage();

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: StageColors.cardWhite,
        borderRadius: BorderRadius.circular(StageRadii.r28),
        border: Border.all(color: StageColors.cardShadowTint, width: 2),
        boxShadow: StageShadows.soft,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 1. Area Profil Menonjol (satu-satunya tempat nama panggilan tampil).
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              AvatarBadge(avatarId: profile.avatarId, size: 76),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Halo, $displayName!',
                      style: StageTypography.headline(
                        fontSize: 24,
                        height: 1.15,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        _SoftInfoPill(
                          icon: Icons.school_rounded,
                          label: trackLabel,
                          backgroundColor: StageColors.inputFill,
                          borderColor: StageColors.inputBorder,
                          foregroundColor: StageColors.primaryBlueD,
                        ),
                        if (cleanGrade != null && cleanGrade.isNotEmpty)
                          _SoftInfoPill(
                            icon: Icons.bookmark_rounded,
                            label: 'Kelas $cleanGrade SD',
                            backgroundColor: StageColors.pageCream,
                            borderColor: StageColors.sunYellowD.withValues(
                              alpha: 0.45,
                            ),
                            foregroundColor: AppColors.helpAccent,
                          ),
                        _SoftInfoPill(
                          icon: Icons.workspace_premium_rounded,
                          label: '$badgeCount Lencana',
                          backgroundColor: const Color(0xFFFFF3C4),
                          borderColor: StageColors.sunYellowD.withValues(
                            alpha: 0.55,
                          ),
                          foregroundColor: AppColors.helpAccent,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Divider(
            height: 1,
            thickness: 1.2,
            color: StageColors.cardShadowTint.withValues(alpha: 0.8),
          ),
          const SizedBox(height: 14),
          // 2. Panduan Karakter Ringkas (mempertahankan 4 Key kontrak lama).
          Container(
            key: const Key('child_home_guided_companion_card'),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: StageColors.pageCream.withValues(alpha: 0.65),
              borderRadius: BorderRadius.circular(StageRadii.r20),
              border: Border.all(
                color: guideAccent.withValues(alpha: 0.28),
                width: 1.5,
              ),
            ),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isCompact = constraints.maxWidth < 480;
                final portrait = Container(
                  padding: const EdgeInsets.fromLTRB(6, 6, 6, 0),
                  decoration: BoxDecoration(
                    color: StageColors.cardWhite,
                    borderRadius: BorderRadius.circular(StageRadii.r20),
                    border: Border.all(
                      color: guideAccent.withValues(alpha: 0.35),
                      width: 1.5,
                    ),
                  ),
                  child: CartoonCharacterPortrait(
                    key: const Key('child_home_guide_character'),
                    character: guideCharacter,
                    expression: CharacterExpression.senang,
                    size: isCompact ? 82 : 96,
                    showLabel: false,
                    fullBodyStage: false,
                    reducedMotion: reducedMotion,
                  ),
                );

                final speechBubble = GuidedSpeechBubble(
                  key: const Key('child_home_guided_speech_bubble'),
                  guideName: guideName,
                  message: guideMessage,
                  accentColor: guideAccent,
                  paperTint: StageColors.cardWhite,
                  tailDirection: isCompact
                      ? GuidedBubbleTailDirection.top
                      : GuidedBubbleTailDirection.left,
                );

                final quickPlayButton = _FocusRingOutlinedButton(
                  key: const Key('child_home_guided_play_cta'),
                  label: 'Ayo Main',
                  icon: Icons.auto_stories_rounded,
                  accentColor: guideAccent,
                  backgroundColor: StageColors.cardWhite,
                  expand: isCompact,
                  onPressed: onQuickPlay,
                );

                if (isCompact) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(child: portrait),
                      const SizedBox(height: 10),
                      speechBubble,
                      const SizedBox(height: 12),
                      quickPlayButton,
                    ],
                  );
                }

                return Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    portrait,
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          speechBubble,
                          const SizedBox(height: 10),
                          quickPlayButton,
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// Kartu **Petualangan Utama** yang menonjolkan episode aktif/berikutnya secara
/// dinamis dengan **satu-satunya** tombol coral raksasa dominan di Beranda.
class _PrimaryAdventureHeroCard extends StatelessWidget {
  /// Membuat kartu petualangan utama untuk [featured] dengan callback
  /// [onStartFeatured] dan tautan peta [onOpenEpisodeMap].
  const _PrimaryAdventureHeroCard({
    required this.featured,
    required this.reducedMotion,
    required this.onStartFeatured,
    required this.onOpenEpisodeMap,
  });

  final _FeaturedEpisodeSpec featured;
  final bool reducedMotion;
  final VoidCallback onStartFeatured;
  final VoidCallback onOpenEpisodeMap;

  /// Membangun kartu pratinjau adegan, status episode, hero CTA coral raksasa,
  /// serta tautan ke Peta Episode Lengkap.
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: StageColors.cardWhite,
        borderRadius: BorderRadius.circular(StageRadii.r28),
        border: Border.all(
          color: StageColors.coral.withValues(alpha: 0.45),
          width: 2.2,
        ),
        boxShadow: StageShadows.soft,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 10,
            runSpacing: 8,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const _IconChip(
                    icon: Icons.explore_rounded,
                    backgroundColor: Color(0xFFFFEFEA),
                    foregroundColor: StageColors.coralD,
                  ),
                  const SizedBox(width: 10),
                  Flexible(
                    child: Text(
                      'Petualangan Sekarang',
                      style: StageTypography.headline(fontSize: 18),
                    ),
                  ),
                ],
              ),
              EpisodeStatusChip(status: featured.status),
            ],
          ),
          const SizedBox(height: 14),
          SceneIllustrationCard(
            assetId: featured.assetId,
            characters: const <String>['Bima', 'Lala', 'Riko'],
            heartWeather: HeartWeather.partlySunny,
            reducedMotion: reducedMotion,
            compact: true,
          ),
          const SizedBox(height: 14),
          Text(
            featured.title,
            style: StageTypography.headline(fontSize: 22, height: 1.2),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              const Icon(
                Icons.place_rounded,
                size: 18,
                color: StageColors.primaryBlue,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  featured.locationLabel,
                  style: StageTypography.body(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          // Satu-satunya tombol raksasa dominan (Hero CTA coral) di layar.
          ChunkyButton(
            key: const Key('child_home_primary_cta'),
            label: featured.ctaLabel,
            leadingIcon: Icons.play_arrow_rounded,
            color: StageColors.coral,
            darkColor: StageColors.coralD,
            isGiant: true,
            expand: true,
            minHeight: 68,
            reducedMotion: reducedMotion,
            onPressed: onStartFeatured,
          ),
          const SizedBox(height: 12),
          _FocusRingOutlinedButton(
            label: 'Lihat Peta Episode Lengkap',
            icon: Icons.map_rounded,
            accentColor: StageColors.primaryBlue,
            backgroundColor: StageColors.inputFill,
            expand: true,
            onPressed: onOpenEpisodeMap,
          ),
        ],
      ),
    );
  }
}

/// Seksi ringkasan sekunder yang padat dan responsif:
/// - Kartu Taman Sahabatku dengan pratinjau seluruh stiker katalog,
/// - Kartu Progres & Lencana dan Kartu Aku Butuh Bantuan (2 kolom pada layar
///   lebar, bertumpuk rapi pada `360 dp`).
class _SecondaryHubSection extends StatelessWidget {
  /// Membuat seksi kartu sekunder untuk Taman, Progres, dan Bantuan.
  const _SecondaryHubSection({
    required this.unlockedStickerIds,
    required this.unlockedStickers,
    required this.totalStickers,
    required this.badgeCount,
    required this.reducedMotion,
    required this.onOpenGarden,
    required this.onOpenProgress,
    required this.onOpenHelp,
  });

  final Set<String> unlockedStickerIds;
  final int unlockedStickers;
  final int totalStickers;
  final int badgeCount;
  final bool reducedMotion;
  final VoidCallback onOpenGarden;
  final VoidCallback onOpenProgress;
  final VoidCallback onOpenHelp;

  /// Membangun kartu Taman Sahabatku dan grid 2 kolom/tumpukan untuk Progres &
  /// Bantuan.
  @override
  Widget build(BuildContext context) {
    final progressCard = _SecondaryFeatureCard(
      icon: Icons.emoji_events_rounded,
      iconBg: const Color(0xFFFFF3C4),
      iconFg: AppColors.helpAccent,
      borderColor: StageColors.sunYellowD.withValues(alpha: 0.45),
      title: 'Koleksi Lencana',
      subtitle: 'Lihat koleksi lencana belajarmu.',
      action: _FocusRingOutlinedButton(
        key: const Key('child_home_progress_button'),
        label: 'Progres & Lencana ($badgeCount)',
        icon: Icons.workspace_premium_rounded,
        accentColor: StageColors.primaryBlue,
        backgroundColor: StageColors.inputFill,
        expand: true,
        onPressed: onOpenProgress,
      ),
    );

    final helpCard = _SecondaryFeatureCard(
      icon: Icons.favorite_rounded,
      iconBg: const Color(0xFFFFF0DB),
      iconFg: AppColors.helpAccent,
      borderColor: AppColors.helpAccent.withValues(alpha: 0.40),
      title: 'Ruang Aman',
      subtitle: 'Butuh teman cerita? Buka panduan.',
      action: ChunkyButton(
        key: const Key('child_home_help_button'),
        label: 'Aku Butuh Bantuan',
        leadingIcon: Icons.support_agent_rounded,
        color: AppColors.helpAccent,
        darkColor: _kHelpButtonDark,
        isGiant: false,
        expand: true,
        minHeight: 64,
        fontSize: 17,
        reducedMotion: reducedMotion,
        onPressed: onOpenHelp,
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Kartu Taman Sahabatku + pratinjau katalog stiker.
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: StageColors.cardWhite,
            borderRadius: BorderRadius.circular(StageRadii.r24),
            border: Border.all(
              color: StageColors.teal.withValues(alpha: 0.40),
              width: 2,
            ),
            boxShadow: StageShadows.soft,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 10,
                runSpacing: 8,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const _IconChip(
                        icon: Icons.park_rounded,
                        backgroundColor: Color(0xFFE4F8F2),
                        foregroundColor: StageColors.tealD,
                      ),
                      const SizedBox(width: 10),
                      Flexible(
                        child: Text(
                          'Taman Sahabatku',
                          style: StageTypography.headline(fontSize: 19),
                        ),
                      ),
                    ],
                  ),
                  _SoftInfoPill(
                    icon: Icons.auto_awesome_rounded,
                    label: '$unlockedStickers/$totalStickers Stiker',
                    backgroundColor: const Color(0xFFE4F8F2),
                    borderColor: StageColors.teal.withValues(alpha: 0.45),
                    foregroundColor: StageColors.tealD,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                'Hias taman dengan stiker dari ceritamu.',
                style: StageTypography.body(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final sticker in GardenStickerCatalog.all)
                    _StickerPreviewBadge(
                      sticker: sticker,
                      unlocked: unlockedStickerIds.contains(sticker.id),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              ChunkyButton(
                key: const Key('child_home_garden_cta'),
                label: 'Buka Taman Sahabatku',
                leadingIcon: Icons.yard_rounded,
                color: StageColors.teal,
                darkColor: StageColors.tealD,
                isGiant: false,
                expand: true,
                minHeight: 64,
                fontSize: 18,
                reducedMotion: reducedMotion,
                onPressed: onOpenGarden,
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth >= 600) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: progressCard),
                  const SizedBox(width: 14),
                  Expanded(child: helpCard),
                ],
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [progressCard, const SizedBox(height: 14), helpCard],
            );
          },
        ),
      ],
    );
  }
}

/// Kartu ringkas generik untuk fitur sekunder (Progres & Bantuan).
class _SecondaryFeatureCard extends StatelessWidget {
  /// Membuat kartu sekunder dengan ikon chip, judul, deskripsi singkat, dan
  /// tombol aksi [action].
  const _SecondaryFeatureCard({
    required this.icon,
    required this.iconBg,
    required this.iconFg,
    required this.borderColor,
    required this.title,
    required this.subtitle,
    required this.action,
  });

  final IconData icon;
  final Color iconBg;
  final Color iconFg;
  final Color borderColor;
  final String title;
  final String subtitle;
  final Widget action;

  /// Membangun wadah kartu pastel dengan judul Fredoka dan tombol aksi `>= 64 dp`.
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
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
              _IconChip(
                icon: icon,
                backgroundColor: iconBg,
                foregroundColor: iconFg,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: StageTypography.headline(fontSize: 18),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            subtitle,
            style: StageTypography.body(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 14),
          action,
        ],
      ),
    );
  }
}

/// Lencana pratinjau satu stiker katalog di kartu Taman Sahabatku.
class _StickerPreviewBadge extends StatelessWidget {
  /// Membuat pratinjau visual stiker [sticker] sesuai status [unlocked].
  const _StickerPreviewBadge({required this.sticker, required this.unlocked});

  final GardenStickerInfo sticker;
  final bool unlocked;

  /// Membangun lingkaran pratinjau stiker terbuka atau slot hangat belum terbuka.
  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: unlocked
          ? 'Stiker ${sticker.title} sudah terbuka'
          : 'Slot stiker ${sticker.title} menunggu terbuka',
      child: Container(
        width: 52,
        height: 52,
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: unlocked ? StageColors.pageCream : StageColors.inputFill,
          shape: BoxShape.circle,
          border: Border.all(
            color: unlocked
                ? sticker.accentColor.withValues(alpha: 0.7)
                : StageColors.inputBorder,
            width: 1.8,
          ),
        ),
        child: unlocked
            ? Image.asset(
                sticker.assetPath,
                fit: BoxFit.contain,
                errorBuilder: (_, _, _) => Icon(
                  sticker.fallbackIcon,
                  color: sticker.accentColor,
                  size: 24,
                ),
              )
            : Icon(
                Icons.auto_awesome_outlined,
                color: StageColors.balloonString,
                size: 22,
              ),
      ),
    );
  }
}

/// Baris navigasi bawah berisi pintasan **Pengaturan & Ganti Kelas** serta
/// **Area Guru & Orang Tua** (mempertahankan Key unik dan target `>= 64 dp`).
class _BottomNavigationSection extends StatelessWidget {
  /// Membuat baris navigasi bawah dengan callback [onOpenSettings] dan
  /// [onOpenCompanion].
  const _BottomNavigationSection({
    required this.onOpenSettings,
    required this.onOpenCompanion,
  });

  final VoidCallback onOpenSettings;
  final VoidCallback onOpenCompanion;

  /// Membangun kartu navigasi bawah 2 kolom di layar lebar atau bertumpuk di
  /// layar sempit agar bebas overflow pada skala teks `1.5×`.
  @override
  Widget build(BuildContext context) {
    final settingsBtn = _FocusRingOutlinedButton(
      key: const Key('child_home_settings_button'),
      label: 'Pengaturan & Ganti Kelas',
      icon: Icons.tune_rounded,
      accentColor: StageColors.primaryBlue,
      backgroundColor: StageColors.inputFill,
      expand: true,
      onPressed: onOpenSettings,
    );

    final companionBtn = _FocusRingOutlinedButton(
      key: const Key('child_home_companion_switch'),
      label: 'Area Guru & Orang Tua',
      icon: Icons.groups_rounded,
      accentColor: StageColors.ink,
      backgroundColor: StageColors.pageCream,
      expand: true,
      onPressed: onOpenCompanion,
    );

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: StageColors.cardWhite.withValues(alpha: 0.96),
        borderRadius: BorderRadius.circular(StageRadii.r24),
        border: Border.all(color: StageColors.cardShadowTint, width: 1.8),
        boxShadow: StageShadows.soft,
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth >= 560) {
            return Row(
              children: [
                Expanded(child: settingsBtn),
                const SizedBox(width: 12),
                Expanded(child: companionBtn),
              ],
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [settingsBtn, const SizedBox(height: 10), companionBtn],
          );
        },
      ),
    );
  }
}

/// Tombol sekunder bergaris tepi lembut dengan target sentuh minimal `64 dp`,
/// label `Semantics`, dan cincin fokus keyboard ungu `4 dp` (`StageColors.focusPurple`).
class _FocusRingOutlinedButton extends StatefulWidget {
  /// Membuat tombol sekunder aksesibel berlabel [label], berikon [icon],
  /// beraksen [accentColor], dan berwarna latar [backgroundColor].
  const _FocusRingOutlinedButton({
    super.key,
    required this.label,
    required this.icon,
    required this.accentColor,
    required this.backgroundColor,
    required this.onPressed,
    this.expand = false,
  });

  final String label;
  final IconData icon;
  final Color accentColor;
  final Color backgroundColor;
  final VoidCallback onPressed;
  final bool expand;

  /// Membuat state pengelola fokus keyboard untuk menampilkan cincin ungu `4 dp`.
  @override
  State<_FocusRingOutlinedButton> createState() =>
      _FocusRingOutlinedButtonState();
}

/// State internal [_FocusRingOutlinedButton] untuk melacak status fokus.
class _FocusRingOutlinedButtonState extends State<_FocusRingOutlinedButton> {
  bool _focused = false;

  /// Membangun tombol `OutlinedButton` setinggi minimal `64 dp` dengan cincin
  /// fokus `StageColors.focusPurple` setebal `4 dp`.
  @override
  Widget build(BuildContext context) {
    final button = Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(StageRadii.r20),
        boxShadow: _focused
            ? const <BoxShadow>[
                BoxShadow(
                  color: StageColors.focusPurple,
                  spreadRadius: 4,
                  blurRadius: 0,
                ),
              ]
            : null,
      ),
      child: OutlinedButton(
        onPressed: widget.onPressed,
        onFocusChange: (focused) {
          if (_focused != focused) {
            setState(() => _focused = focused);
          }
        },
        style: OutlinedButton.styleFrom(
          minimumSize: Size(
            widget.expand ? double.infinity : StageRadii.minTouchTarget,
            StageRadii.minTouchTarget,
          ),
          backgroundColor: widget.backgroundColor,
          foregroundColor: widget.accentColor,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          side: BorderSide(
            color: widget.accentColor.withValues(alpha: 0.45),
            width: 1.8,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(StageRadii.r20),
          ),
        ),
        child: Row(
          mainAxisSize: widget.expand ? MainAxisSize.max : MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(widget.icon, size: 22, color: widget.accentColor),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                widget.label,
                textAlign: TextAlign.center,
                style: StageTypography.headline(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: widget.accentColor,
                ),
              ),
            ),
          ],
        ),
      ),
    );

    return Semantics(button: true, label: widget.label, child: button);
  }
}

/// Chip ikon bulat pastel untuk kepala setiap kartu di Beranda Anak.
class _IconChip extends StatelessWidget {
  /// Membuat chip ikon [icon] dengan warna latar [backgroundColor] dan warna
  /// ikon [foregroundColor].
  const _IconChip({
    required this.icon,
    required this.backgroundColor,
    required this.foregroundColor,
  });

  final IconData icon;
  final Color backgroundColor;
  final Color foregroundColor;

  /// Membangun kotak ikon membulat `40×40 dp`.
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: foregroundColor.withValues(alpha: 0.25),
          width: 1.4,
        ),
      ),
      child: Icon(icon, size: 22, color: foregroundColor),
    );
  }
}

/// Pil informasi ringkas untuk jalur kelas, kelas aktif, jumlah lencana, dan
/// jumlah stiker taman.
class _SoftInfoPill extends StatelessWidget {
  /// Membuat pil informasi berikon [icon] dan berlabel [label].
  const _SoftInfoPill({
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

/// Chip status episode ramah anak tanpa warna ancaman/hukuman.
class EpisodeStatusChip extends StatelessWidget {
  /// Membuat chip status untuk [status] episode (`Tersedia`, `Sedang Dimainkan`,
  /// `Selesai`, atau `Segera Hadir`).
  const EpisodeStatusChip({super.key, required this.status});

  final EpisodeStatus status;

  /// Membangun pil status episode sesuai palet warna ramah anak.
  @override
  Widget build(BuildContext context) {
    final (label, bg, fg) = switch (status) {
      EpisodeStatus.available => (
        'Tersedia',
        StageColors.inputFill,
        StageColors.primaryBlueD,
      ),
      EpisodeStatus.inProgress => (
        'Sedang Dimainkan',
        const Color(0xFFFFF3C4),
        AppColors.helpAccent,
      ),
      EpisodeStatus.completed => (
        'Selesai',
        const Color(0xFFE4F8F2),
        StageColors.tealD,
      ),
      EpisodeStatus.locked => (
        'Segera Hadir',
        const Color(0xFFEFECE6),
        AppColors.textSecondary,
      ),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(StageRadii.pill),
        border: Border.all(color: fg.withValues(alpha: 0.35), width: 1.4),
      ),
      child: Text(
        label,
        style: StageTypography.body(
          fontSize: 13,
          fontWeight: FontWeight.w800,
          color: fg,
        ),
      ),
    );
  }
}
