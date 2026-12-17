import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers/app_providers.dart';
import '../../app/theme/app_theme.dart';
import '../../core/assets/app_assets.dart';
import '../../core/widgets/child_illustrations.dart';
import '../../core/widgets/game_ui.dart';
import '../../core/widgets/responsive_container.dart';
import '../../game_engine/models/story_node.dart';

/// Layar Judul Game Anak *Full-Bleed* **Sahabat Cilik** (tanpa `AppBar` kotak kaku)
/// dengan latar penuh `bg_halaman_sekolah.jpg`, atmosfer Cuaca Hati + *scrim* WCAG AA,
/// Floating HUD pendamping, panggung penyambut **Bima & Lala**, tombol 3D taktil
/// *"Ayo Main!" / "Lanjutkan Petualangan"*, tombol **Aku Butuh Bantuan**,
/// serta akses pendamping **Panduan Guru & Orang Tua**.
class HomeAreaPage extends ConsumerStatefulWidget {
  const HomeAreaPage({super.key});

  @override
  ConsumerState<HomeAreaPage> createState() => _HomeAreaPageState();
}

class _HomeAreaPageState extends ConsumerState<HomeAreaPage> {
  bool _precached = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_precached) {
      _precached = true;
      AppAssets.precacheHomeHero(context);
    }
  }

  /// Membuka lembar bawah navigasi pendamping dewasa (Area Guru, Area Orang
  /// Tua, dan Tentang & Privasi) setelah gerbang dewasa selesai ditahan.
  void _openCompanionGuideSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppMetrics.radiusLg),
        ),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Panduan Guru & Orang Tua',
                  style: Theme.of(sheetContext).textTheme.titleLarge,
                ),
                const SizedBox(height: 4),
                Text(
                  'Panduan pendampingan tambahan tanpa login untuk mendampingi anak bermain dan berdiskusi.',
                  style: Theme.of(sheetContext).textTheme.bodyMedium,
                ),
                const SizedBox(height: 16),
                _CompanionSheetTile(
                  key: const Key('companion_sheet_teacher'),
                  icon: Icons.school_rounded,
                  accentColor: AppColors.secondary,
                  title: 'Teacher Corner — Area Guru',
                  subtitle:
                      'Materi dasar perundungan, diskusi Cuaca Hati & 3 petunjuk Episode 01, dan panduan fasilitasi.',
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    context.push('/teacher');
                  },
                ),
                const SizedBox(height: 10),
                _CompanionSheetTile(
                  key: const Key('companion_sheet_parent'),
                  icon: Icons.family_restroom_rounded,
                  accentColor: AppColors.helpAccent,
                  title: 'Parent Corner — Area Orang Tua',
                  subtitle:
                      'Obrolan hangat di rumah tentang Bima & Cuaca Hati, panduan tanpa menghakimi, dan arahan bantuan.',
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    context.push('/parent');
                  },
                ),
                const SizedBox(height: 10),
                _CompanionSheetTile(
                  key: const Key('companion_sheet_about'),
                  icon: Icons.info_outline_rounded,
                  accentColor: AppColors.primary,
                  title: 'Tentang & Kebijakan Privasi',
                  subtitle:
                      'Informasi penyimpanan 100% lokal, batasan non-klinis, dan status validasi konten.',
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    context.push('/about');
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final asyncState = ref.watch(appStateProvider);
    final reducedMotion =
        asyncState.value?.settings.reducedMotion ?? false;

    return Scaffold(
      body: AtmosphericStageLayer(
        backgroundAssetId: 'bg_school_yard',
        heartWeather: HeartWeather.partlySunny,
        reducedMotion: reducedMotion,
        child: SafeArea(
          child: Column(
            children: [
              // Floating Tactile HUD (tanpa AppBar kotak kaku).
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: AppMetrics.maxDashboardWidth,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.surface.withValues(alpha: 0.94),
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: AppColors.goldText,
                                width: 1.8,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: AppColors.goldText
                                      .withValues(alpha: 0.30),
                                  offset: const Offset(0, 3),
                                  blurRadius: 0,
                                ),
                              ],
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.stars_rounded,
                                  color: AppColors.goldText,
                                  size: 20,
                                ),
                                SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    'Sahabat Cilik',
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: AppColors.textPrimary,
                                      fontWeight: FontWeight.w900,
                                      fontSize: 15,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        FloatingHudButton(
                          key: const Key('home_companion_appbar_button'),
                          icon: Icons.groups_rounded,
                          tooltip: 'Panduan Guru & Orang Tua',
                          foregroundColor: AppColors.primary,
                          borderColor: AppColors.primary,
                          onPressed: () => _openCompanionGuideSheet(context),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Expanded(
                child: asyncState.when(
                  loading: () => Center(
                    child: GameCard(
                      backgroundColor:
                          AppColors.surface.withValues(alpha: 0.94),
                      borderColor: AppColors.primary,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 20,
                      ),
                      child: const Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          CircularProgressIndicator(),
                          SizedBox(height: 14),
                          Text(
                            'Menyiapkan Sahabat Cilik...',
                            style: TextStyle(
                              color: AppColors.textPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  error: (_, _) => ResponsiveReadingContainer(
                    child: GameCard(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.sentiment_satisfied_alt_rounded,
                            size: 48,
                            color: AppColors.primary,
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'Aplikasi perlu dimuat ulang sebentar.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 16),
                          GameButton(
                            label: 'Coba Lagi',
                            icon: Icons.refresh_rounded,
                            onPressed: () => ref.invalidate(appStateProvider),
                          ),
                        ],
                      ),
                    ),
                  ),
                  data: (appState) {
                    final profile = appState.profile;
                    final hasProfile = profile != null;

                    return SingleChildScrollView(
                      child: ResponsiveReadingContainer(
                        maxWidth: AppMetrics.maxDashboardWidth,
                        padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (appState.storageNotice != null) ...[
                              _NoticeBanner(message: appState.storageNotice!),
                              const SizedBox(height: 14),
                            ],

                            // Panggung Halaman Sekolah & Karakter Penyambut Bima & Lala.
                            SceneIllustrationCard(
                              assetId: 'bg_school_yard',
                              heartWeather: HeartWeather.partlySunny,
                              actors: const <StageActor>[
                                StageActor(
                                  character: StoryCharacterId.bima,
                                  expression: CharacterExpression.senang,
                                ),
                                StageActor(
                                  character: StoryCharacterId.lala,
                                  expression: CharacterExpression.senang,
                                  isSpeaking: true,
                                ),
                              ],
                              reducedMotion: appState.settings.reducedMotion,
                            ),
                            const SizedBox(height: 16),

                            // Kartu Sambutan Utama + Tombol 3D Taktil Dominan.
                            GameCard(
                              backgroundColor:
                                  AppColors.surface.withValues(alpha: 0.96),
                              borderColor: AppColors.primary,
                              shadowColor: AppColors.primary,
                              padding: const EdgeInsets.all(22),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  if (hasProfile) ...[
                                    Row(
                                      children: [
                                        AvatarBadge(
                                          avatarId: profile.avatarId,
                                          size: 54,
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                'Hai, ${profile.nickname ?? 'Sahabat Cilik'}!',
                                                style: Theme.of(context)
                                                    .textTheme
                                                    .titleLarge,
                                              ),
                                              const SizedBox(height: 2),
                                              Text(
                                                'Siap melanjutkan petualanganmu di sekolah?',
                                                style: Theme.of(context)
                                                    .textTheme
                                                    .bodyMedium,
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ] else ...[
                                    Text(
                                      'Bermain, Belajar, Peduli Sesama!',
                                      textAlign: TextAlign.center,
                                      style: Theme.of(context)
                                          .textTheme
                                          .headlineMedium,
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      'Yuk temani Bima, Lala, dan Bu Sari lalu pilih langkah aman di sekolah!',
                                      textAlign: TextAlign.center,
                                      style:
                                          Theme.of(context).textTheme.bodyLarge,
                                    ),
                                  ],
                                  const SizedBox(height: 20),
                                  GameButton(
                                    key: const Key('home_play_cta'),
                                    label: hasProfile
                                        ? 'Lanjutkan Petualangan'
                                        : 'Ayo Main!',
                                    icon: hasProfile
                                        ? Icons.play_circle_filled_rounded
                                        : Icons.rocket_launch_rounded,
                                    variant: GameButtonVariant.primary,
                                    minHeight: 60,
                                    fontSize: 18,
                                    reducedMotion:
                                        appState.settings.reducedMotion,
                                    onPressed: () {
                                      if (hasProfile) {
                                        context.push('/child');
                                      } else {
                                        context.push('/child/onboarding');
                                      }
                                    },
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 14),

                            // Tombol Bantuan Anak yang jelas & mudah ditemukan.
                            GameButton(
                              key: const Key('home_help_button'),
                              label: 'Aku Butuh Bantuan',
                              icon: Icons.support_rounded,
                              variant: GameButtonVariant.help,
                              minHeight: 54,
                              fontSize: 16,
                              reducedMotion: appState.settings.reducedMotion,
                              onPressed: () => context.push('/child/help'),
                            ),
                            const SizedBox(height: 18),

                            // Area Pendamping Guru & Orang Tua yang rapi & tidak mendominasi.
                            GameCard(
                              backgroundColor:
                                  AppColors.surface.withValues(alpha: 0.90),
                              borderColor: AppColors.border,
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Untuk Pendamping Anak',
                                    style:
                                        Theme.of(context).textTheme.titleMedium,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Area panduan pendampingan tambahan bagi guru dan orang tua (tanpa login).',
                                    style:
                                        Theme.of(context).textTheme.bodyMedium,
                                  ),
                                  const SizedBox(height: 12),
                                  HoldToEnterButton(
                                    key: const Key(
                                      'home_companion_guide_button',
                                    ),
                                    label: 'Tahan untuk Orang Tua / Guru',
                                    holdDuration: const Duration(seconds: 2),
                                    reducedMotion:
                                        appState.settings.reducedMotion,
                                    onUnlocked: () =>
                                        _openCompanionGuideSheet(context),
                                  ),
                                ],
                              ),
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

class _CompanionSheetTile extends StatelessWidget {
  const _CompanionSheetTile({
    super.key,
    required this.icon,
    required this.accentColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final Color accentColor;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: AppMetrics.minTouchTarget),
      decoration: BoxDecoration(
        color: AppColors.surfaceSoft,
        borderRadius: BorderRadius.circular(AppMetrics.radiusMd),
        border: Border.all(color: AppColors.border, width: 1.2),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(AppMetrics.radiusMd),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppMetrics.radiusMd),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  radius: 20,
                  backgroundColor: accentColor.withValues(alpha: 0.14),
                  child: Icon(icon, color: accentColor, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        subtitle,
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 13,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.textSecondary,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NoticeBanner extends StatelessWidget {
  const _NoticeBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.helpSoft,
        borderRadius: BorderRadius.circular(AppMetrics.radiusMd),
        border: Border.all(color: AppColors.helpAccent),
      ),
      child: Row(
        children: [
          const Icon(Icons.info_rounded, color: AppColors.helpAccent),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
