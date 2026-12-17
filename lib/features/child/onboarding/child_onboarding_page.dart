import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/providers/app_providers.dart';
import '../../../core/assets/app_assets.dart';
import '../../../core/audio/app_audio_assets.dart';
import '../../../core/theme/stage_tokens.dart';
import '../../../core/widgets/game_ui.dart';
import '../../../core/widgets/safe_back_button.dart';
import '../../../core/widgets/stage/balloon_button.dart';
import '../../../core/widgets/stage/character_stage.dart';
import '../../../core/widgets/stage/chunky_button.dart';
import '../../../core/widgets/stage/speech_bubble.dart';
import '../../../core/widgets/stage/stage_shell.dart';
import '../../../core/widgets/stage/sticky_card.dart';
import '../../../data/local_storage/local_storage_models.dart';
import '../../../game_engine/models/grade_track.dart';

/// Definisi warna dan nomor balon kelas 1–6 SD pada layar Kenalan.
@immutable
class _GradeBalloonSpec {
  /// Membuat spesifikasi balon untuk kelas [grade] (1..6) dengan warna utama
  /// [color] dan bayangan gelap [darkColor].
  const _GradeBalloonSpec({
    required this.grade,
    required this.color,
    required this.darkColor,
  });

  final int grade;
  final Color color;
  final Color darkColor;
}

/// Halaman Kenalan (`#ob`) 1 layar persis referensi visual **Sahabat Cilik**
/// untuk seluruh siswa **SD Kelas 1–6**:
/// - Latar koridor sekolah dalam [StageShell],
/// - Karakter **Bu Sari** ([CharacterStage]) + [SpeechBubble]
///   `'Halo! Aku Bu Sari. Siapa panggilanmu?'` dengan tombol suara kuning,
/// - Kartu kertas tempel [StickyCard] berisi:
///   1. Input nama panggilan (`#F4F8FF`, border `#BFD3F2`, maks. 15 huruf),
///   2. Pertanyaan `'Kamu kelas berapa?'` + grid **2×3 simetris** untuk
///      **6 [BalloonButton] (Kelas 1–6)** yang memetakan `1–3 → GradeTrack.grade13`
///      dan `4–6 → GradeTrack.grade46`,
/// - Baris bawah simetris selebar kartu: tautan `'Kembali'` (`>= 64 dp`) di
///   kiri dan tombol [ChunkyButton] `'Lanjut'` di kanan (nonaktif hingga kelas
///   dipilih).
///
/// Seluruh penyimpanan profil tetap menggunakan `appStateProvider` dan
/// `localStorageRepositoryProvider` yang sudah ada (100% lokal, tanpa akun,
/// tanpa menyimpan gender).
class ChildOnboardingPage extends ConsumerStatefulWidget {
  /// Membuat halaman Kenalan 1 layar untuk anak SD kelas 1–6.
  const ChildOnboardingPage({super.key});

  /// Membuat state pengelola input nama panggilan, pilihan kelas 1–6, dan simpan.
  @override
  ConsumerState<ChildOnboardingPage> createState() =>
      _ChildOnboardingPageState();
}

/// State internal [ChildOnboardingPage].
class _ChildOnboardingPageState extends ConsumerState<ChildOnboardingPage> {
  static const List<_GradeBalloonSpec> _gradeBalloons = <_GradeBalloonSpec>[
    _GradeBalloonSpec(
      grade: 1,
      color: StageColors.coral,
      darkColor: StageColors.coralD,
    ),
    _GradeBalloonSpec(
      grade: 2,
      color: StageColors.sunYellow,
      darkColor: StageColors.sunYellowD,
    ),
    _GradeBalloonSpec(
      grade: 3,
      color: StageColors.teal,
      darkColor: StageColors.tealD,
    ),
    _GradeBalloonSpec(
      grade: 4,
      color: StageColors.primaryBlue,
      darkColor: StageColors.primaryBlueD,
    ),
    _GradeBalloonSpec(
      grade: 5,
      color: StageColors.purple,
      darkColor: Color(0xFF6B47D6),
    ),
    _GradeBalloonSpec(
      grade: 6,
      color: Color(0xFFFF9F43),
      darkColor: Color(0xFFD97706),
    ),
  ];

  final TextEditingController _nicknameController = TextEditingController();
  int? _selectedGrade;
  bool _isSaving = false;
  bool _precached = false;

  /// Melakukan *precaching* latar koridor sekolah dan karakter Bu Sari.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_precached) {
      _precached = true;
      precacheImage(const AssetImage(AppAssets.bgKoridorSekolah), context);
      precacheImage(const AssetImage(AppAssets.charBuSariRamah), context);
    }
  }

  /// Melepaskan controller teks saat halaman ditutup.
  @override
  void dispose() {
    _nicknameController.dispose();
    super.dispose();
  }

  /// Memutar efek ketuk offline ketika suara aktif.
  void _playTapSfx() {
    ref.read(audioServiceProvider).playSfx(SoundEffect.buttonTap);
  }

  /// Memilih kelas `1`..`6` dan mengaktifkan tombol `'Lanjut'`.
  void _selectGrade(int grade) {
    setState(() => _selectedGrade = grade);
  }

  /// Menyimpan profil lokal anak melalui `appStateProvider` dan
  /// `localStorageRepositoryProvider` dengan jalur kelas otomatis (`1–3` atau
  /// `4–6`), lalu masuk ke layar anak (`/child`).
  Future<void> _submitProfile() async {
    if (_isSaving || _selectedGrade == null) return;
    setState(() => _isSaving = true);
    try {
      final rawNickname = _nicknameController.text.trim();
      final sanitized = rawNickname
          .replaceAll(RegExp(r'[^A-Za-z0-9 ]'), '')
          .trim();
      final nickname = sanitized.isEmpty ? null : sanitized;
      final track = _selectedGrade! <= 3
          ? GradeTrack.grade13
          : GradeTrack.grade46;

      await ref.read(appStateProvider.notifier).createProfile(
            gradeTrack: track,
            avatarId: AvatarPresets.allowed.first,
            nickname: nickname,
          );

      final repo = ref.read(localStorageRepositoryProvider);
      final latestState = await ref.read(appStateProvider.future);
      final createdProfile = latestState.profile;
      if (createdProfile != null) {
        await repo.saveProfile(
          createdProfile.copyWith(grade: '$_selectedGrade'),
        );
        ref.invalidate(appStateProvider);
        await ref.read(appStateProvider.future);
      }

      if (!mounted) return;
      context.go('/child');
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  /// Membangun satu baris 3 balon kelas yang sejajar & simetris penuh.
  Widget _buildBalloonRow(
    List<_GradeBalloonSpec> specs, {
    required double balloonWidth,
    required double stringHeight,
    required bool reducedMotion,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        for (final spec in specs)
          Expanded(
            child: Center(
              child: BalloonButton(
                key: Key('class_balloon_${spec.grade}'),
                gradeNumber: spec.grade,
                selected: _selectedGrade == spec.grade,
                color: spec.color,
                darkColor: spec.darkColor,
                index: spec.grade - 1,
                balloonWidth: balloonWidth,
                stringHeight: stringHeight,
                reducedMotion: reducedMotion,
                onTap: () => _selectGrade(spec.grade),
              ),
            ),
          ),
      ],
    );
  }

  /// Membangun isi kartu tempel [StickyCard]: input nama + 6 balon kelas 1–6
  /// tersusun simetris dalam 2 baris × 3 kolom.
  Widget _buildFormCard({
    required bool isCompact,
    required bool reducedMotion,
  }) {
    final balloonWidth = isCompact ? 64.0 : 68.0;
    final stringHeight = isCompact ? 10.0 : 12.0;

    return StickyCard(
      reducedMotion: reducedMotion,
      padding: EdgeInsets.fromLTRB(
        isCompact ? 14 : 20,
        isCompact ? 20 : 22,
        isCompact ? 14 : 20,
        isCompact ? 16 : 18,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Semantics(
            label: 'Nama panggilan',
            textField: true,
            child: TextField(
              key: const Key('onboarding_nickname_input'),
              controller: _nicknameController,
              maxLength: 15,
              textCapitalization: TextCapitalization.words,
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9 ]')),
              ],
              style: StageTypography.headline(fontSize: isCompact ? 20 : 23),
              decoration: InputDecoration(
                hintText: 'Ketik nama panggilan…',
                hintStyle: StageTypography.headline(
                  fontSize: isCompact ? 18 : 21,
                  color: StageColors.ink.withValues(alpha: 0.45),
                ),
                counterText: '',
                filled: true,
                fillColor: StageColors.inputFill,
                contentPadding: EdgeInsets.symmetric(
                  horizontal: isCompact ? 14 : 18,
                  vertical: isCompact ? 12 : 14,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(22),
                  borderSide: const BorderSide(
                    color: StageColors.inputBorder,
                    width: 4,
                  ),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(22),
                  borderSide: const BorderSide(
                    color: StageColors.purple,
                    width: 4,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'Kamu kelas berapa?',
            textAlign: TextAlign.center,
            style: StageTypography.headline(fontSize: isCompact ? 20 : 22),
          ),
          const SizedBox(height: 10),
          _buildBalloonRow(
            _gradeBalloons.sublist(0, 3),
            balloonWidth: balloonWidth,
            stringHeight: stringHeight,
            reducedMotion: reducedMotion,
          ),
          const SizedBox(height: 12),
          _buildBalloonRow(
            _gradeBalloons.sublist(3, 6),
            balloonWidth: balloonWidth,
            stringHeight: stringHeight,
            reducedMotion: reducedMotion,
          ),
        ],
      ),
    );
  }

  /// Membangun baris aksi bawah simetris selebar kartu: `'Kembali'` di kiri
  /// dan tombol 3D `'Lanjut'` di kanan.
  Widget _buildActionRow(
    BuildContext context, {
    required bool isCompact,
    required bool reducedMotion,
  }) {
    final canProceed = _selectedGrade != null && !_isSaving;
    final backBtn = TextButton.icon(
      key: const Key('onboarding_back_link'),
      onPressed: () {
        _playTapSfx();
        popOrGo(context, '/');
      },
      style: TextButton.styleFrom(
        minimumSize: const Size(116, StageRadii.minTouchTarget),
        backgroundColor: StageColors.cardWhite.withValues(alpha: 0.92),
        foregroundColor: StageColors.primaryBlueD,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(StageRadii.pill),
        ),
        padding: EdgeInsets.symmetric(
          horizontal: isCompact ? 12 : 18,
          vertical: 10,
        ),
      ),
      icon: const Icon(Icons.chevron_left_rounded, size: 26),
      label: Text(
        'Kembali',
        style: StageTypography.body(
          fontSize: isCompact ? 18 : 20,
          fontWeight: FontWeight.w800,
          color: StageColors.primaryBlueD,
          decoration: TextDecoration.underline,
        ),
      ),
    );

    final nextBtn = ChunkyButton(
      key: const Key('onboarding_submit_button'),
      label: _isSaving ? 'Menyimpan...' : 'Lanjut',
      trailingIcon: Icons.arrow_forward_rounded,
      color: StageColors.primaryBlue,
      darkColor: StageColors.primaryBlueD,
      fontSize: isCompact ? 20 : 24,
      minHeight: StageRadii.minTouchTarget,
      reducedMotion: reducedMotion,
      onPressed: canProceed ? _submitProfile : null,
    );

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(child: backBtn),
        const SizedBox(width: 12),
        Flexible(child: nextBtn),
      ],
    );
  }

  /// Membangun layar Kenalan responsif (`>= 700 dp` samping & `< 700 dp` susun)
  /// bebas terpotong dan simetris untuk Kelas 1–6.
  @override
  Widget build(BuildContext context) {
    final settingsReduced =
        ref.watch(appStateProvider).value?.settings.reducedMotion ?? false;
    final ambientEnabled = ref.watch(ambientAnimationsEnabledProvider);
    final reducedMotion = shouldReduceMotion(
      context,
      reducedMotion: settingsReduced || !ambientEnabled,
    );

    return Scaffold(
      key: const Key('child_onboarding_scaffold'),
      backgroundColor: StageColors.pageCream,
      body: StageShell(
        backgroundAsset: AppAssets.bgKoridorSekolah,
        reducedMotion: reducedMotion,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth >= 700;
            if (isWide) {
              final w = constraints.maxWidth;
              final h = constraints.maxHeight;
              final leftWidth = math.min(w * 0.48, 500.0);
              final sariHeight = (h * 0.74).clamp(280.0, 520.0);

              return Stack(
                children: [
                  // Bu Sari di kanan bawah menempel tepi panggung.
                  Positioned(
                    right: w * 0.02,
                    bottom: 0,
                    child: CharacterStage(
                      key: const Key('onboarding_busari_character'),
                      role: CharacterRole.buSari,
                      semanticsLabel: 'Bu Sari',
                      height: sariHeight,
                      reducedMotion: reducedMotion,
                    ),
                  ),
                  // Kolom kartu tempel & tombol aksi simetris di sisi kiri.
                  Positioned(
                    left: 24,
                    top: 16,
                    bottom: 16,
                    width: leftWidth,
                    child: Center(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _buildFormCard(
                              isCompact: false,
                              reducedMotion: reducedMotion,
                            ),
                            const SizedBox(height: 16),
                            _buildActionRow(
                              context,
                              isCompact: false,
                              reducedMotion: reducedMotion,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  // Balon ucapan Bu Sari di kanan atas (z-index di atas kartu).
                  Positioned(
                    right: w * 0.24,
                    top: h * 0.08,
                    child: SpeechBubble(
                      key: const Key('onboarding_busari_bubble'),
                      text: 'Halo! Aku Bu Sari. Siapa panggilanmu?',
                      tailSide: SpeechTailSide.right,
                      fontSize: (w * 0.022).clamp(21.0, 25.0),
                      maxWidth: 285,
                    ),
                  ),
                ],
              );
            }

            // Tata letak ponsel (< 700 dp) simetris dengan jarak bersih antara
            // Bu Sari, selotip kartu tempel, 6 balon 2x3, dan baris aksi.
            final sariHeight =
                (constraints.maxHeight * 0.22).clamp(115.0, 165.0);
            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: SpeechBubble(
                      key: const Key('onboarding_busari_bubble'),
                      text: 'Halo! Aku Bu Sari. Siapa panggilanmu?',
                      tailSide: SpeechTailSide.bottom,
                      fontSize: 20,
                      maxWidth: constraints.maxWidth - 28,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Center(
                    child: CharacterStage(
                      key: const Key('onboarding_busari_character'),
                      role: CharacterRole.buSari,
                      semanticsLabel: 'Bu Sari',
                      height: sariHeight,
                      reducedMotion: reducedMotion,
                    ),
                  ),
                  const SizedBox(height: 18),
                  _buildFormCard(
                    isCompact: true,
                    reducedMotion: reducedMotion,
                  ),
                  const SizedBox(height: 16),
                  _buildActionRow(
                    context,
                    isCompact: true,
                    reducedMotion: reducedMotion,
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
