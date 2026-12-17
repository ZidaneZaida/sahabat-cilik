import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/providers/app_providers.dart';
import '../../../core/theme/stage_tokens.dart';
import '../../../core/widgets/child_illustrations.dart';
import '../../../core/widgets/game_ui.dart';
import '../../../core/widgets/safe_back_button.dart';
import '../../../core/widgets/stage/speech_bubble.dart';
import '../../../game_engine/models/grade_track.dart';

/// Halaman **Pengaturan Buku Cerita** yang tenang, terang, dan ramah anak
/// berbasis token `StageColors`, `StageRadii`, `StageShadows`, dan
/// `StageTypography`.
///
/// Seluruh kontrol, Key, alur pindah jalur (`EC-016`), penyimpanan
/// `AppSettings` (`sc_v1_app_settings`), serta alur mulai ulang 2 langkah
/// (`EC-031`/`EC-032`) dipertahankan identik tanpa mengubah logika inti.
class ChildSettingsPage extends ConsumerWidget {
  /// Membuat halaman pengaturan lokal anak.
  const ChildSettingsPage({super.key});

  /// Menampilkan dialog konfirmasi ramah anak sebelum memindahkan jalur kelas
  /// cerita ke [targetTrack] tanpa menghapus progres jalur sebelumnya.
  Future<void> _confirmSwitchTrack(
    BuildContext context,
    WidgetRef ref,
    GradeTrack targetTrack,
  ) async {
    final label = targetTrack == GradeTrack.grade13
        ? 'Kelas 1–3 SD'
        : 'Kelas 4–6 SD';
    final proceed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        scrollable: true,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(StageRadii.r24),
        ),
        title: Text(
          'Pindah ke Jalur $label?',
          style: StageTypography.headline(fontSize: 20),
        ),
        content: Text(
          'Versi cerita pada jalur ini akan berbeda. '
          'Tenang saja, kemajuan belajarmu pada jalur sebelumnya tetap tersimpan aman.',
          style: StageTypography.body(
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
        actions: [
          OutlinedButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            key: const Key('confirm_switch_track_button'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: StageColors.primaryBlue,
              foregroundColor: StageColors.cardWhite,
            ),
            child: const Text('Pindah Jalur'),
          ),
        ],
      ),
    );

    if (proceed == true && context.mounted) {
      await ref.read(appStateProvider.notifier).switchGradeTrack(targetTrack);
    }
  }

  /// Menjalankan dialog konfirmasi 2 langkah bernuansa coral lembut sebelum
  /// menghapus seluruh progres lokal (`EC-031`/`EC-032`), sambil tetap
  /// mempertahankan preferensi suara & layar (`AppSettings`).
  Future<void> _runTwoStepReset(BuildContext context, WidgetRef ref) async {
    // Langkah 1: Peringatan awal yang jelas dan ramah anak.
    final step1Confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        scrollable: true,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(StageRadii.r24),
        ),
        title: Text(
          'Mulai Ulang Petualangan? (Langkah 1 dari 2)',
          style: StageTypography.headline(fontSize: 19),
        ),
        content: Text(
          'Yakin mau menghapus semua cerita dan stiker? '
          '(Tindakan ini tidak bisa dibatalkan). '
          'Profil lokal, checkpoint cerita, progres episode, lencana, dan hiasan Taman Sahabatku '
          'akan dibersihkan, sedangkan pengaturan suara dan kenyamanan layar tetap disimpan.',
          style: StageTypography.body(
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
        actions: [
          OutlinedButton(
            key: const Key('reset_step1_cancel_button'),
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            key: const Key('reset_step1_continue_button'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: StageColors.coralD,
              foregroundColor: StageColors.cardWhite,
            ),
            child: const Text('Lanjutkan'),
          ),
        ],
      ),
    );

    if (step1Confirmed != true || !context.mounted) return;

    // Langkah 2: Konfirmasi final eksplisit.
    final step2Confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        scrollable: true,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(StageRadii.r24),
        ),
        title: Text(
          'Konfirmasi Akhir (Langkah 2 dari 2)',
          style: StageTypography.headline(fontSize: 19),
        ),
        content: Text(
          'Yakin mau menghapus semua cerita dan stiker? '
          '(Tindakan ini tidak bisa dibatalkan).',
          style: StageTypography.body(
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
        actions: [
          OutlinedButton(
            key: const Key('reset_step2_cancel_button'),
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            key: const Key('reset_step2_confirm_button'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: StageColors.coralD,
              foregroundColor: StageColors.cardWhite,
            ),
            child: const Text('Ya, Hapus Progres'),
          ),
        ],
      ),
    );

    if (step2Confirmed == true && context.mounted) {
      ref.read(storyPlayerProvider.notifier).resetPlayerMemory();
      final result = await ref
          .read(appStateProvider.notifier)
          .resetAllProgress();
      if (!context.mounted) return;
      if (result.success) {
        context.go('/child/onboarding');
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              result.userFriendlyMessage ?? 'Progres belum berhasil dihapus.',
            ),
          ),
        );
      }
    }
  }

  /// Membangun kanvas pengaturan terang (`StageColors.pageCream`, lebar maks.
  /// `700 dp`) dengan HUD atas, sapaan Bu Sari, kartu pengaturan terkelompok,
  /// pratinjau ukuran teks langsung, tombol Tentang Aplikasi, dan lencana
  /// offline.
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appState = ref.watch(appStateProvider).value ?? const AppState();
    final profile = appState.profile;
    final settings = appState.settings;
    final ambientEnabled = ref.watch(ambientAnimationsEnabledProvider);
    final reducedMotion = shouldReduceMotion(
      context,
      reducedMotion: settings.reducedMotion || !ambientEnabled,
    );

    return Scaffold(
      backgroundColor: StageColors.pageCream,
      body: SafeArea(
        child: Column(
          children: [
            // 1. Top HUD tetap terlihat di puncak (ramah anak & kompatibel tester.pageBack).
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 700),
                  child: const _SettingsTopHud(),
                ),
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 32),
                child: Center(
                  child: ConstrainedBox(
                    key: const Key('settings_book_frame'),
                    constraints: const BoxConstraints(maxWidth: 700),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // 2. Header pendamping tenang: Bu Sari + balon sapaan singkat.
                        _CompanionGreetingHeader(reducedMotion: reducedMotion),
                        const SizedBox(height: 20),

                        // Opsional: Jalur Kelas Cerita bila profil sudah ada.
                        if (profile != null) ...[
                          _SettingsGroupCard(
                            icon: Icons.auto_stories_rounded,
                            iconSemanticLabel: 'Ikon jalur kelas cerita',
                            accentColor: StageColors.primaryBlue,
                            chipBgColor: StageColors.inputFill,
                            title: 'Jalur Kelas Cerita',
                            subtitle: 'Ganti jalur tanpa hapus progres lama.',
                            child: Wrap(
                              spacing: 12,
                              runSpacing: 12,
                              children: [
                                _TrackPillTab(
                                  key: const Key('settings_track_1_3'),
                                  label: 'Kelas 1–3 SD',
                                  selected:
                                      profile.gradeTrack == GradeTrack.grade13,
                                  reducedMotion: reducedMotion,
                                  onTap: () {
                                    if (profile.gradeTrack !=
                                        GradeTrack.grade13) {
                                      _confirmSwitchTrack(
                                        context,
                                        ref,
                                        GradeTrack.grade13,
                                      );
                                    }
                                  },
                                ),
                                _TrackPillTab(
                                  key: const Key('settings_track_4_6'),
                                  label: 'Kelas 4–6 SD',
                                  selected:
                                      profile.gradeTrack == GradeTrack.grade46,
                                  reducedMotion: reducedMotion,
                                  onTap: () {
                                    if (profile.gradeTrack !=
                                        GradeTrack.grade46) {
                                      _confirmSwitchTrack(
                                        context,
                                        ref,
                                        GradeTrack.grade46,
                                      );
                                    }
                                  },
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 18),
                        ],

                        // 3. Kartu 1 — Suara & Cerita.
                        _SettingsGroupCard(
                          icon: Icons.volume_up_rounded,
                          iconSemanticLabel: 'Ikon suara dan cerita',
                          accentColor: StageColors.tealD,
                          chipBgColor: const Color(0xFFE5F7F1),
                          title: 'Suara & Cerita',
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _SettingControlHeader(
                                icon: Icons.record_voice_over_rounded,
                                iconSemanticLabel: 'Ikon narasi suara',
                                color: StageColors.tealD,
                                title: 'Suara Narasi Cerita',
                                subtitle:
                                    'Suara membacakan cerita secara lokal.',
                                statusText: settings.narrationEnabled
                                    ? 'Nyala'
                                    : 'Mati',
                              ),
                              const SizedBox(height: 8),
                              PapercraftSlider(
                                key: const Key('settings_narration_switch'),
                                value: settings.narrationEnabled ? 1.0 : 0.0,
                                min: 0.0,
                                max: 1.0,
                                divisions: 1,
                                activeColor: StageColors.teal,
                                semanticLabel: 'Suara Narasi Cerita',
                                stepLabels: const <String>['Mati', 'Nyala'],
                                reducedMotion: reducedMotion,
                                onChanged: (next) {
                                  ref
                                      .read(appStateProvider.notifier)
                                      .updateSettings(
                                        settings.copyWith(
                                          narrationEnabled: next >= 0.5,
                                        ),
                                      );
                                },
                              ),
                              const Divider(
                                height: 28,
                                thickness: 1.2,
                                color: StageColors.cardShadowTint,
                              ),
                              _SettingControlHeader(
                                icon: Icons.music_note_rounded,
                                iconSemanticLabel: 'Ikon efek suara',
                                color: StageColors.primaryBlueD,
                                title: 'Efek Suara Game',
                                subtitle: 'Bunyi tombol, stiker, dan hadiah.',
                                statusText: settings.sfxEnabled
                                    ? 'Nyala'
                                    : 'Mati',
                              ),
                              const SizedBox(height: 8),
                              PapercraftSlider(
                                key: const Key('settings_sfx_switch'),
                                value: settings.sfxEnabled ? 1.0 : 0.0,
                                min: 0.0,
                                max: 1.0,
                                divisions: 1,
                                activeColor: StageColors.primaryBlue,
                                semanticLabel: 'Efek Suara Game',
                                stepLabels: const <String>['Mati', 'Nyala'],
                                reducedMotion: reducedMotion,
                                onChanged: (next) {
                                  ref
                                      .read(appStateProvider.notifier)
                                      .updateSettings(
                                        settings.copyWith(
                                          sfxEnabled: next >= 0.5,
                                        ),
                                      );
                                },
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 18),

                        // 4. Kartu 2 — Kenyamanan Mata & Gerak.
                        _SettingsGroupCard(
                          icon: Icons.visibility_rounded,
                          iconSemanticLabel: 'Ikon kenyamanan mata dan gerak',
                          accentColor: StageColors.sunYellowD,
                          chipBgColor: const Color(0xFFFFF6D6),
                          title: 'Kenyamanan Mata & Gerak',
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _SettingControlHeader(
                                icon: Icons.format_size_rounded,
                                iconSemanticLabel: 'Ikon ukuran teks',
                                color: StageColors.sunYellowD,
                                title: 'Ukuran Teks',
                                subtitle:
                                    'Atur besar huruf agar nyaman dibaca.',
                                statusText: _textScaleLabel(settings.textScale),
                              ),
                              const SizedBox(height: 10),
                              // Pratinjau teks contoh yang membesar/mengecil langsung.
                              Container(
                                key: const Key('settings_text_scale_preview'),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 12,
                                ),
                                decoration: BoxDecoration(
                                  color: StageColors.pageCream,
                                  borderRadius: BorderRadius.circular(
                                    StageRadii.r20,
                                  ),
                                  border: Border.all(
                                    color: StageColors.inputBorder,
                                    width: 1.5,
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Contoh ukuran huruf',
                                      style: StageTypography.body(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w800,
                                        color: StageColors.primaryBlueD,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Halo sahabat! Yuk baca cerita bersama.',
                                      key: const Key(
                                        'settings_text_scale_preview_text',
                                      ),
                                      style: StageTypography.body(
                                        fontSize: 15.5 * settings.textScale,
                                        fontWeight: FontWeight.w700,
                                        color: StageColors.ink,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 10),
                              PapercraftSlider(
                                key: const Key('settings_text_scale_slider'),
                                value: settings.textScale.clamp(1.0, 1.3),
                                min: 1.0,
                                max: 1.3,
                                divisions: 2,
                                activeColor: StageColors.sunYellowD,
                                semanticLabel: 'Ukuran Teks',
                                stepLabels: const <String>[
                                  'Normal',
                                  'Besar',
                                  'Lebih Besar',
                                ],
                                reducedMotion: reducedMotion,
                                onChanged: (next) {
                                  final snapped = next < 1.075
                                      ? 1.0
                                      : (next < 1.225 ? 1.15 : 1.3);
                                  ref
                                      .read(appStateProvider.notifier)
                                      .updateSettings(
                                        settings.copyWith(textScale: snapped),
                                      );
                                },
                              ),
                              const Divider(
                                height: 28,
                                thickness: 1.2,
                                color: StageColors.cardShadowTint,
                              ),
                              // Baris Kurangi Gerak bertarget sentuh penuh >= 64 dp.
                              ConstrainedBox(
                                constraints: const BoxConstraints(
                                  minHeight: StageRadii.minTouchTarget,
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'Kurangi Gerak',
                                            style: StageTypography.headline(
                                              fontSize: 17,
                                              color: StageColors.ink,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            'Kurangi animasi bergerak di layar.',
                                            style: StageTypography.body(
                                              fontSize: 14,
                                              fontWeight: FontWeight.w600,
                                              color: const Color(0xFF4A5876),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    PapercraftSwitch(
                                      key: const Key(
                                        'settings_reduced_motion_switch',
                                      ),
                                      value: settings.reducedMotion,
                                      activeColor: StageColors.teal,
                                      semanticLabel: 'Kurangi Gerak',
                                      reducedMotion: reducedMotion,
                                      onChanged: (value) {
                                        ref
                                            .read(appStateProvider.notifier)
                                            .updateSettings(
                                              settings.copyWith(
                                                reducedMotion: value,
                                              ),
                                            );
                                      },
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 18),

                        // 5. Kartu 3 — Data di Perangkat (coral lembut, 2 langkah).
                        _SettingsGroupCard(
                          icon: Icons.cleaning_services_rounded,
                          iconSemanticLabel: 'Ikon data di perangkat',
                          accentColor: StageColors.coralD,
                          chipBgColor: const Color(0xFFFFEFEA),
                          borderColor: StageColors.coral.withValues(
                            alpha: 0.45,
                          ),
                          title: 'Data di Perangkat',
                          subtitle: 'Mulai ulang semua cerita dan stiker.',
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(
                              minHeight: StageRadii.minTouchTarget,
                            ),
                            child: StempelResetButton(
                              key: const Key('settings_reset_progress_button'),
                              label: 'Mulai Ulang Petualangan',
                              reducedMotion: reducedMotion,
                              onPressed: () => _runTwoStepReset(context, ref),
                            ),
                          ),
                        ),
                        const SizedBox(height: 18),

                        // Tautan Tentang Aplikasi menuju /about (>= 64 dp).
                        _AboutLinkButton(
                          key: const Key('settings_about_button'),
                          onPressed: () => context.push('/about'),
                        ),
                        const SizedBox(height: 14),

                        // 6. Footer ringkas offline (sudah ada pada halaman sebelumnya).
                        Center(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: StageColors.cardWhite.withValues(
                                alpha: 0.9,
                              ),
                              borderRadius: BorderRadius.circular(
                                StageRadii.pill,
                              ),
                              border: Border.all(
                                color: StageColors.cardShadowTint,
                                width: 1.3,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Semantics(
                                  label: 'Ikon aman offline',
                                  child: const Icon(
                                    Icons.verified_user_outlined,
                                    size: 16,
                                    color: StageColors.tealD,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    '100% offline · tanpa akun',
                                    style: StageTypography.body(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w800,
                                      color: StageColors.tealD,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Mengonversi nilai skala teks [scale] menjadi label ramah anak.
  static String _textScaleLabel(double scale) {
    if (scale >= 1.25) return 'Lebih Besar';
    if (scale >= 1.10) return 'Besar';
    return 'Normal';
  }
}

/// Baris HUD atas halaman Pengaturan berisi [FloatingBackHudButton] (`>= 64 dp`)
/// dan pil judul bergaya seragam dengan Beranda Anak.
class _SettingsTopHud extends StatelessWidget {
  /// Membuat HUD atas halaman pengaturan.
  const _SettingsTopHud();

  /// Membangun tombol kembali bundar dan pil judul `'Pengaturan Buku Cerita'`.
  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const FloatingBackHudButton(fallbackRoute: '/child'),
        const SizedBox(width: 12),
        Expanded(
          child: Container(
            constraints: const BoxConstraints(minHeight: 52),
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
            decoration: BoxDecoration(
              color: StageColors.cardWhite,
              borderRadius: BorderRadius.circular(StageRadii.pill),
              boxShadow: StageShadows.pill(StageColors.cardShadowTint),
            ),
            child: Center(
              child: Text(
                'Pengaturan Buku Cerita',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: StageTypography.headline(
                  fontSize: 18,
                  color: StageColors.ink,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Header pendamping berisi karakter **Bu Sari** ([CartoonCharacterPortrait])
/// dan balon sapaan ramah ([SpeechBubble]) yang adaptif terhadap lebar layar.
class _CompanionGreetingHeader extends StatelessWidget {
  /// Membuat header sapaan pendamping dengan kepatuhan [reducedMotion].
  const _CompanionGreetingHeader({required this.reducedMotion});

  final bool reducedMotion;

  /// Membangun susunan horizontal pada layar lebar dan vertikal pada layar
  /// sempit (`< 420 dp`) agar selalu bebas overflow hingga skala `1,5×`.
  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isCompact = constraints.maxWidth < 420;
        final portrait = CartoonCharacterPortrait(
          character: StoryCharacterId.buSari,
          expression: CharacterExpression.suportif,
          size: isCompact ? 96 : 112,
          showLabel: false,
          reducedMotion: reducedMotion,
        );

        if (isCompact) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              SpeechBubble(
                text: 'Atur suara dan kenyamananmu, yuk.',
                tailSide: SpeechTailSide.bottom,
                fontSize: 17,
                maxWidth: constraints.maxWidth,
              ),
              const SizedBox(height: 6),
              portrait,
            ],
          );
        }

        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Flexible(
              child: SpeechBubble(
                text: 'Atur suara dan kenyamananmu, yuk.',
                tailSide: SpeechTailSide.right,
                fontSize: 19,
                maxWidth: 420,
              ),
            ),
            const SizedBox(width: 8),
            portrait,
          ],
        );
      },
    );
  }
}

/// Kartu putih terkelompok bergaya tenang dengan chip ikon `44×44 dp`, judul
/// `Fredoka Bold`, keterangan singkat opsional, dan bayangan [StageShadows.soft].
class _SettingsGroupCard extends StatelessWidget {
  /// Membuat kartu seksi pengaturan dengan ikon [icon], label semantik
  /// [iconSemanticLabel], warna aksen [accentColor], warna latar chip
  /// [chipBgColor], judul [title], subjudul opsional [subtitle], warna bingkai
  /// opsional [borderColor], dan isi kontrol [child].
  const _SettingsGroupCard({
    required this.icon,
    required this.iconSemanticLabel,
    required this.accentColor,
    required this.chipBgColor,
    required this.title,
    required this.child,
    this.subtitle,
    this.borderColor,
  });

  final IconData icon;
  final String iconSemanticLabel;
  final Color accentColor;
  final Color chipBgColor;
  final String title;
  final String? subtitle;
  final Color? borderColor;
  final Widget child;

  /// Membangun kartu seksi putih membulat berjarak lega.
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: StageColors.cardWhite,
        borderRadius: BorderRadius.circular(StageRadii.r28),
        border: Border.all(
          color: borderColor ?? StageColors.cardShadowTint,
          width: 1.6,
        ),
        boxShadow: StageShadows.soft,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Semantics(
                label: iconSemanticLabel,
                child: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: chipBgColor,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(icon, color: accentColor, size: 24),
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
                        fontSize: 19,
                        color: StageColors.ink,
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitle!,
                        style: StageTypography.body(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF4A5876),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }
}

/// Baris judul, lencana status, dan deskripsi singkat untuk tiap kontrol
/// pengaturan agar tetap rapi pada skala teks hingga `1,5×`.
class _SettingControlHeader extends StatelessWidget {
  /// Membuat header baris kontrol dengan ikon [icon], label semantik
  /// [iconSemanticLabel], warna [color], judul [title], deskripsi [subtitle],
  /// dan lencana status [statusText].
  const _SettingControlHeader({
    required this.icon,
    required this.iconSemanticLabel,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.statusText,
  });

  final IconData icon;
  final String iconSemanticLabel;
  final Color color;
  final String title;
  final String subtitle;
  final String statusText;

  /// Membangun baris judul kontrol rata kiri dengan pil status kontras tinggi.
  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Semantics(
            label: iconSemanticLabel,
            child: Icon(icon, size: 22, color: color),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    title,
                    style: StageTypography.headline(
                      fontSize: 16.5,
                      color: StageColors.ink,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(StageRadii.pill),
                      border: Border.all(color: color.withValues(alpha: 0.45)),
                    ),
                    child: Text(
                      statusText,
                      style: StageTypography.body(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        color: color,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                style: StageTypography.body(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF4A5876),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Pil pemilih jalur kelas cerita bertarget sentuh `>= 64 dp` dengan cincin
/// fokus keyboard ungu `4 dp` ([StageColors.focusPurple]).
class _TrackPillTab extends StatefulWidget {
  /// Membuat tab pilihan jalur kelas dengan teks [label], status [selected],
  /// preferensi [reducedMotion], dan aksi ketuk [onTap].
  const _TrackPillTab({
    super.key,
    required this.label,
    required this.selected,
    required this.reducedMotion,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final bool reducedMotion;
  final VoidCallback onTap;

  /// Membuat state pengelola fokus keyboard untuk [_TrackPillTab].
  @override
  State<_TrackPillTab> createState() => _TrackPillTabState();
}

class _TrackPillTabState extends State<_TrackPillTab> {
  bool _focused = false;

  /// Membangun tab pil dengan target sentuh minimal `64 dp` dan cincin fokus.
  @override
  Widget build(BuildContext context) {
    final duration = widget.reducedMotion
        ? Duration.zero
        : const Duration(milliseconds: 140);

    return Semantics(
      button: true,
      selected: widget.selected,
      label: widget.label,
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(StageRadii.r20),
        child: InkWell(
          onTap: widget.onTap,
          onFocusChange: (f) {
            if (_focused != f) setState(() => _focused = f);
          },
          borderRadius: BorderRadius.circular(StageRadii.r20),
          child: AnimatedContainer(
            duration: duration,
            constraints: const BoxConstraints(
              minHeight: StageRadii.minTouchTarget,
              minWidth: 132,
            ),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: widget.selected
                  ? StageColors.inputFill
                  : StageColors.pageCream,
              borderRadius: BorderRadius.circular(StageRadii.r20),
              border: Border.all(
                color: _focused
                    ? StageColors.focusPurple
                    : (widget.selected
                          ? StageColors.primaryBlue
                          : StageColors.inputBorder),
                width: _focused ? 4.0 : (widget.selected ? 2.4 : 1.5),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (widget.selected) ...[
                  const Icon(
                    Icons.check_circle_rounded,
                    size: 20,
                    color: StageColors.primaryBlue,
                  ),
                  const SizedBox(width: 8),
                ],
                Flexible(
                  child: Text(
                    widget.label,
                    style: StageTypography.headline(
                      fontSize: 15.5,
                      color: widget.selected
                          ? StageColors.primaryBlueD
                          : StageColors.ink,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Tombol tautan menuju halaman Tentang Aplikasi (`/about`) bertarget sentuh
/// minimal `64 dp` dengan cincin fokus keyboard ungu `4 dp`.
class _AboutLinkButton extends StatefulWidget {
  /// Membuat tombol tautan Tentang Aplikasi dengan aksi [onPressed].
  const _AboutLinkButton({super.key, required this.onPressed});

  final VoidCallback onPressed;

  /// Membuat state fokus keyboard untuk [_AboutLinkButton].
  @override
  State<_AboutLinkButton> createState() => _AboutLinkButtonState();
}

class _AboutLinkButtonState extends State<_AboutLinkButton> {
  bool _focused = false;

  /// Membangun kartu tautan putih berbayangan lembut bertarget `>= 64 dp`.
  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Tentang Aplikasi dan Privasi Anak',
      child: Container(
        decoration: BoxDecoration(
          color: StageColors.cardWhite,
          borderRadius: BorderRadius.circular(StageRadii.r24),
          border: Border.all(
            color: _focused
                ? StageColors.focusPurple
                : StageColors.cardShadowTint,
            width: _focused ? 4.0 : 1.6,
          ),
          boxShadow: StageShadows.soft,
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(StageRadii.r24),
          child: InkWell(
            onTap: widget.onPressed,
            onFocusChange: (f) {
              if (_focused != f) setState(() => _focused = f);
            },
            borderRadius: BorderRadius.circular(StageRadii.r24),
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
                  children: [
                    Semantics(
                      label: 'Ikon informasi aplikasi',
                      child: const Icon(
                        Icons.info_outline_rounded,
                        size: 22,
                        color: StageColors.primaryBlue,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Tentang Aplikasi & Privasi Anak',
                        style: StageTypography.headline(
                          fontSize: 16,
                          color: StageColors.ink,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Icon(
                      Icons.chevron_right_rounded,
                      size: 22,
                      color: StageColors.primaryBlueD,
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
