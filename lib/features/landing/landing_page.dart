import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers/app_providers.dart';
import '../../core/assets/app_assets.dart';
import '../../core/audio/app_audio_assets.dart';
import '../../core/theme/stage_tokens.dart';
import '../../core/widgets/game_ui.dart';
import '../../core/widgets/stage/character_stage.dart';
import '../../core/widgets/stage/chunky_button.dart';
import '../../core/widgets/stage/speech_bubble.dart';
import '../../core/widgets/stage/stage_shell.dart';
import '../shared/widgets/adult_gate_dialog.dart';
import '../shared/widgets/companion_bottom_sheet.dart';

/// Halaman Beranda (`#land`) persis referensi visual **Sahabat Cilik**:
/// - Panggung [StageShell] berlatar halaman sekolah dengan *parallax* halus,
/// - Tombol bisu bulat kuning di kiri atas (target `64×64 dp`) & pil bergembok
///   `'Untuk Guru & Orang Tua'` di kanan atas (target min. `64 dp`),
/// - Judul warna-warni `'Sahabat Cilik'` bergaris tepi putih tebal `9 px`
///   dengan animasi loncat bergantian (*hop*),
/// - Karakter [CharacterStage] **Lala** bertepi stiker putih + [SpeechBubble]
///   `'Halo! Mau main sama aku?'` dengan tombol dengarkan kuning,
/// - Tombol raksasa [ChunkyButton] `'MAIN YUK!'` + lencana privasi offline,
/// - Gerbang perkalian dewasa (`.gate`) sebelum membuka ruang pendamping.
class LandingPage extends ConsumerStatefulWidget {
  /// Membuat halaman Beranda Sahabat Cilik.
  const LandingPage({super.key});

  /// Membuat state pengelola *precaching* aset lokal halaman Beranda.
  @override
  ConsumerState<LandingPage> createState() => _LandingPageState();
}

/// State internal [LandingPage] yang memuat aset latar & karakter Lala di awal.
class _LandingPageState extends ConsumerState<LandingPage> {
  bool _precached = false;

  /// Melakukan *precaching* gambar latar halaman sekolah dan karakter Lala
  /// agar transisi ke Beranda mulus tanpa kedipan putih.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_precached) {
      _precached = true;
      precacheImage(const AssetImage(AppAssets.bgHalamanSekolah), context);
      precacheImage(const AssetImage(AppAssets.charLalaSenang), context);
    }
  }

  /// Memutar efek ketuk offline ketika suara aktif.
  void _playTapSfx() {
    ref.read(audioServiceProvider).playSfx(SoundEffect.buttonTap);
  }

  /// Membalik status suara aplikasi (narasi + efek suara) melalui
  /// [appStateProvider] yang sudah ada tanpa mengubah struktur penyimpanan.
  Future<void> _toggleSound() async {
    final settings = ref.read(appStateProvider).value?.settings;
    if (settings == null) return;
    final currentlyOn = settings.sfxEnabled || settings.narrationEnabled;
    final nextOn = !currentlyOn;
    HapticFeedback.lightImpact();
    await ref.read(appStateProvider.notifier).updateSettings(
          settings.copyWith(
            sfxEnabled: nextOn,
            narrationEnabled: nextOn,
          ),
        );
    if (nextOn) {
      _playTapSfx();
    }
  }

  /// Menavigasikan anak ke Beranda Anak (`/child`) apabila profil lokal sudah
  /// tersimpan, atau ke layar Kenalan (`/child/onboarding`) bila belum ada.
  void _enterChildMode(BuildContext context, {required bool hasProfile}) {
    if (hasProfile) {
      context.push('/child');
    } else {
      context.push('/child/onboarding');
    }
  }

  /// Menampilkan gerbang perkalian dewasa (`.gate`) sebelum membuka panel
  /// navigasi Ruang Pendamping (Area Guru, Area Orang Tua, Tentang & Privasi).
  Future<void> _openAdultGate(BuildContext context) async {
    _playTapSfx();
    final passed = await showAdultMultiplicationGate(context);
    if (passed && context.mounted) {
      showCompanionBottomSheet(context);
    }
  }

  /// Membangun layar Beranda responsif (tata letak samping pada `>= 700 dp`
  /// dan tata letak susun aman pada `< 700 dp`).
  @override
  Widget build(BuildContext context) {
    final appState = ref.watch(appStateProvider).value;
    final hasProfile = appState?.hasProfile ?? false;
    final settings = appState?.settings;
    final isMuted = settings != null &&
        !settings.sfxEnabled &&
        !settings.narrationEnabled;
    final settingsReduced = settings?.reducedMotion ?? false;
    final ambientEnabled = ref.watch(ambientAnimationsEnabledProvider);
    final reducedMotion = shouldReduceMotion(
      context,
      reducedMotion: settingsReduced || !ambientEnabled,
    );

    return Scaffold(
      key: const Key('landing_page_scaffold'),
      backgroundColor: StageColors.pageCream,
      body: StageShell(
        backgroundAsset: AppAssets.bgHalamanSekolah,
        reducedMotion: reducedMotion,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth >= 700;
            if (isWide) {
              return _buildWideLayout(
                context,
                constraints: constraints,
                hasProfile: hasProfile,
                isMuted: isMuted,
                reducedMotion: reducedMotion,
              );
            }
            return _buildCompactLayout(
              context,
              constraints: constraints,
              hasProfile: hasProfile,
              isMuted: isMuted,
              reducedMotion: reducedMotion,
            );
          },
        ),
      ),
    );
  }

  /// Tata letak desktop/tablet (`>= 700 dp`) persis `#land` di referensi HTML.
  Widget _buildWideLayout(
    BuildContext context, {
    required BoxConstraints constraints,
    required bool hasProfile,
    required bool isMuted,
    required bool reducedMotion,
  }) {
    final w = constraints.maxWidth;
    final h = constraints.maxHeight;
    final titleSize = (w * 0.076).clamp(48.0, 84.0);
    final lalaHeight = (h * 0.76).clamp(280.0, 540.0);

    return Stack(
      children: [
        // Karakter Lala di kanan bawah menempel tepi panggung.
        Positioned(
          right: w * 0.03,
          bottom: 0,
          child: CharacterStage(
            key: const Key('landing_lala_character'),
            role: CharacterRole.lala,
            semanticsLabel: 'Lala melambai',
            height: lalaHeight,
            reducedMotion: reducedMotion,
          ),
        ),
        // Balon ucapan Lala dengan ekor ke kanan.
        Positioned(
          right: w * 0.30,
          top: h * 0.36,
          child: SpeechBubble(
            key: const Key('landing_lala_bubble'),
            text: 'Halo! Mau main sama aku?',
            tailSide: SpeechTailSide.right,
            fontSize: (w * 0.025).clamp(22.0, 26.0),
            maxWidth: 300,
          ),
        ),
        // Judul Sahabat Cilik warna-warni simetris di puncak tengah.
        Positioned(
          top: 20,
          left: 100,
          right: 250,
          child: Center(
            child: _RainbowHopTitle(
              fontSize: titleSize,
              reducedMotion: reducedMotion,
            ),
          ),
        ),
        // Tombol bisu bulat kuning di kiri atas (64x64 dp).
        Positioned(
          top: 16,
          left: 16,
          child: _MuteCircleButton(
            key: const Key('landing_mute_button'),
            isMuted: isMuted,
            onTap: _toggleSound,
          ),
        ),
        // Pil bergembok Ruang Pendamping di kanan atas (min 64 dp).
        Positioned(
          top: 16,
          right: 16,
          child: _CompanionGatePill(
            key: const Key('landing_companion_mode_button'),
            compact: false,
            onTap: () => _openAdultGate(context),
          ),
        ),
        // Kaki panggung kiri-bawah (.land-foot): CTA raksasa + lencana offline.
        Positioned(
          left: 20,
          bottom: 24,
          width: w * 0.62,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ChunkyButton(
                key: const Key('landing_child_mode_button'),
                label: 'MAIN YUK!',
                leadingIcon: Icons.play_arrow_rounded,
                color: StageColors.coral,
                darkColor: StageColors.coralD,
                isGiant: true,
                fontSize: (w * 0.038).clamp(28.0, 40.0),
                reducedMotion: reducedMotion,
                onPressed: () =>
                    _enterChildMode(context, hasProfile: hasProfile),
              ),
              const SizedBox(height: 14),
              const _OfflineTrustBadge(),
            ],
          ),
        ),
      ],
    );
  }

  /// Tata letak ponsel (`< 700 dp`) yang tersusun vertikal tanpa tumpang tindih
  /// serta aman hingga ukuran teks `1.5×` pada viewport `360×640`.
  Widget _buildCompactLayout(
    BuildContext context, {
    required BoxConstraints constraints,
    required bool hasProfile,
    required bool isMuted,
    required bool reducedMotion,
  }) {
    final lalaHeight = (constraints.maxHeight * 0.30).clamp(150.0, 220.0);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 18),
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: constraints.maxHeight - 32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            // Baris kontrol atas: tombol bisu & pil Ruang Pendamping.
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _MuteCircleButton(
                  key: const Key('landing_mute_button'),
                  isMuted: isMuted,
                  onTap: _toggleSound,
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: _CompanionGatePill(
                    key: const Key('landing_companion_mode_button'),
                    compact: true,
                    onTap: () => _openAdultGate(context),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            // Judul warna-warni (>= 40 sp).
            _RainbowHopTitle(
              fontSize: 42,
              reducedMotion: reducedMotion,
            ),
            const SizedBox(height: 8),
            // Lala menempel rapi tepat di atas tombol MAIN YUK! agar potongan
            // bawah karakter tidak melayang terpotong di tengah layar.
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SpeechBubble(
                  key: const Key('landing_lala_bubble'),
                  text: 'Halo! Mau main sama aku?',
                  tailSide: SpeechTailSide.bottom,
                  fontSize: 21,
                  maxWidth: constraints.maxWidth - 28,
                ),
                const SizedBox(height: 8),
                CharacterStage(
                  key: const Key('landing_lala_character'),
                  role: CharacterRole.lala,
                  semanticsLabel: 'Lala melambai',
                  height: lalaHeight,
                  reducedMotion: reducedMotion,
                ),
                // CTA raksasa tepat di bawah dasar karakter + lencana privasi.
                ChunkyButton(
                  key: const Key('landing_child_mode_button'),
                  label: 'MAIN YUK!',
                  leadingIcon: Icons.play_arrow_rounded,
                  color: StageColors.coral,
                  darkColor: StageColors.coralD,
                  isGiant: true,
                  expand: true,
                  fontSize: 28,
                  reducedMotion: reducedMotion,
                  onPressed: () =>
                      _enterChildMode(context, hasProfile: hasProfile),
                ),
                const SizedBox(height: 12),
                const _OfflineTrustBadge(),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Judul `'Sahabat Cilik'` warna-warni bergaris tepi putih `9 px` dengan
/// bayangan biru lembut dan animasi loncat bergantian (*hop* `2.6 s`, jeda
/// `120 ms` antar huruf).
class _RainbowHopTitle extends StatefulWidget {
  /// Membuat judul melompat warna-warni dengan ukuran [fontSize] dan
  /// preferensi [reducedMotion].
  const _RainbowHopTitle({
    required this.fontSize,
    required this.reducedMotion,
  });

  final double fontSize;
  final bool reducedMotion;

  /// Membuat state pengelola siklus animasi *hop* judul.
  @override
  State<_RainbowHopTitle> createState() => _RainbowHopTitleState();
}

/// State internal [_RainbowHopTitle] yang menggerakkan huruf satu per satu.
class _RainbowHopTitleState extends State<_RainbowHopTitle>
    with SingleTickerProviderStateMixin {
  static const List<String> _words = ['Sahabat', 'Cilik'];
  late final AnimationController _controller;

  /// Menginisialisasi controller *hop* berdurasi `2.6 s`.
  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2600),
    );
  }

  /// Menyelaraskan status animasi dengan [widget.reducedMotion].
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncAnimation();
  }

  /// Memperbarui status animasi ketika properti [widget.reducedMotion] berubah.
  @override
  void didUpdateWidget(covariant _RainbowHopTitle oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.reducedMotion != widget.reducedMotion) {
      _syncAnimation();
    }
  }

  /// Menjalankan atau menghentikan loop *hop* sesuai preferensi gerak.
  void _syncAnimation() {
    if (widget.reducedMotion) {
      if (_controller.isAnimating) _controller.stop();
      _controller.value = 0.0;
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  /// Melepaskan controller animasi judul saat widget dihapus.
  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Membangun satu huruf warna [color] bergaris tepi putih `9 px` dan
  /// bayangan biru jatuh `Offset(0, 6)`.
  Widget _buildLetter(String char, Color color, int letterIndex) {
    final baseStyle = StageTypography.headline(
      fontSize: widget.fontSize,
      color: color,
      height: 1.05,
    );
    final letterWidget = Stack(
      children: [
        // Bayangan jatuh biru di belakang stroke.
        Transform.translate(
          offset: const Offset(0, 6),
          child: Text(
            char,
            style: baseStyle.copyWith(
              foreground: Paint()
                ..style = PaintingStyle.stroke
                ..strokeWidth = 9
                ..strokeJoin = StrokeJoin.round
                ..color = const Color(0x661659AC),
            ),
          ),
        ),
        // Garis tepi putih tebal 9 px ala stiker.
        Text(
          char,
          style: baseStyle.copyWith(
            foreground: Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 9
              ..strokeJoin = StrokeJoin.round
              ..color = Colors.white,
          ),
        ),
        // Isi huruf warna cerah.
        Text(char, style: baseStyle),
      ],
    );

    if (widget.reducedMotion) return letterWidget;

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        // Menggeser fase setiap huruf sebesar 120 ms / 2600 ms.
        final phase = (_controller.value - (letterIndex * 0.12 / 2.6)) % 1.0;
        double dy = 0.0;
        double rot = 0.0;
        double sx = 1.0;
        double sy = 1.0;
        if (phase >= 0.70 && phase < 0.80) {
          final p = (phase - 0.70) / 0.10;
          dy = -14.0 * p;
          rot = -0.07 * p;
        } else if (phase >= 0.80 && phase < 0.90) {
          final p = (phase - 0.80) / 0.10;
          dy = -14.0 * (1.0 - p);
          rot = -0.07 * (1.0 - p);
          sx = 1.0 + 0.06 * p;
          sy = 1.0 - 0.06 * p;
        } else if (phase >= 0.90) {
          final p = (phase - 0.90) / 0.10;
          sx = 1.06 - 0.06 * p;
          sy = 0.94 + 0.06 * p;
        }
        return Transform(
          alignment: Alignment.bottomCenter,
          transform: Matrix4.identity()
            ..translateByDouble(0.0, dy, 0.0, 1.0)
            ..rotateZ(rot)
            ..scaleByDouble(sx, sy, 1.0, 1.0),
          child: child,
        );
      },
      child: letterWidget,
    );
  }

  /// Membangun judul `'Sahabat Cilik'` dengan semantik header tunggal.
  @override
  Widget build(BuildContext context) {
    var paletteIndex = 0;
    const palette = StageColors.titleAndConfettiPalette;

    return Semantics(
      header: true,
      label: 'Sahabat Cilik',
      child: ExcludeSemantics(
        child: Wrap(
          alignment: WrapAlignment.center,
          spacing: widget.fontSize * 0.24,
          runSpacing: 4,
          children: [
            for (final word in _words)
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (final rune in word.runes)
                      Builder(
                        builder: (context) {
                          final idx = paletteIndex++;
                          return _buildLetter(
                            String.fromCharCode(rune),
                            palette[idx % palette.length],
                            idx,
                          );
                        },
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

/// Tombol bisu bulat kuning (`.mute`) di kiri atas Beranda dengan target
/// sentuh `64×64 dp` dan cincin fokus ungu untuk keyboard.
class _MuteCircleButton extends StatefulWidget {
  /// Membuat tombol bisu dengan status [isMuted] dan callback [onTap].
  const _MuteCircleButton({
    super.key,
    required this.isMuted,
    required this.onTap,
  });

  final bool isMuted;
  final VoidCallback onTap;

  /// Membuat state pengelola fokus keyboard pada tombol bisu.
  @override
  State<_MuteCircleButton> createState() => _MuteCircleButtonState();
}

/// State internal [_MuteCircleButton].
class _MuteCircleButtonState extends State<_MuteCircleButton> {
  bool _focused = false;

  /// Membangun tombol bulat kuning `64×64 dp` dengan ikon Material offline.
  @override
  Widget build(BuildContext context) {
    final label = widget.isMuted
        ? 'Suara mati, ketuk untuk nyalakan'
        : 'Suara menyala, ketuk untuk bisukan';

    return Semantics(
      button: true,
      label: label,
      child: FocusableActionDetector(
        onShowFocusHighlight: (v) => setState(() => _focused = v),
        actions: <Type, Action<Intent>>{
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              widget.onTap();
              return null;
            },
          ),
        },
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: widget.onTap,
            customBorder: const CircleBorder(),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 120),
              width: StageRadii.minTouchTarget,
              height: StageRadii.minTouchTarget,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: StageColors.sunYellow,
                border: Border.all(
                  color: _focused ? StageColors.purple : StageColors.cardWhite,
                  width: _focused ? 4 : 3,
                ),
                boxShadow: StageShadows.pill(StageColors.sunYellowD),
              ),
              child: Icon(
                widget.isMuted
                    ? Icons.volume_off_rounded
                    : Icons.volume_up_rounded,
                color: StageColors.ink,
                size: 28,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Pil putih bergembok (`.pill`) di kanan atas Beranda untuk membuka gerbang
/// Ruang Pendamping dengan tinggi minimal `64 dp`.
class _CompanionGatePill extends StatefulWidget {
  /// Membuat pil gerbang pendamping dengan opsi padat [compact] dan aksi
  /// [onTap].
  const _CompanionGatePill({
    super.key,
    required this.compact,
    required this.onTap,
  });

  final bool compact;
  final VoidCallback onTap;

  /// Membuat state pengelola fokus keyboard pada pil pendamping.
  @override
  State<_CompanionGatePill> createState() => _CompanionGatePillState();
}

/// State internal [_CompanionGatePill].
class _CompanionGatePillState extends State<_CompanionGatePill> {
  bool _focused = false;

  /// Membangun pil putih berbingkai teal dengan ikon gembok dan teks jelas.
  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Untuk Guru dan Orang Tua',
      child: FocusableActionDetector(
        onShowFocusHighlight: (v) => setState(() => _focused = v),
        actions: <Type, Action<Intent>>{
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              widget.onTap();
              return null;
            },
          ),
        },
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: widget.onTap,
            borderRadius: BorderRadius.circular(StageRadii.pill),
            child: Container(
              constraints: const BoxConstraints(
                minHeight: StageRadii.minTouchTarget,
              ),
              padding: EdgeInsets.symmetric(
                horizontal: widget.compact ? 14 : 18,
                vertical: 10,
              ),
              decoration: BoxDecoration(
                color: StageColors.cardWhite,
                borderRadius: BorderRadius.circular(StageRadii.pill),
                border: Border.all(
                  color: _focused ? StageColors.purple : StageColors.teal,
                  width: _focused ? 4 : 3,
                ),
                boxShadow: StageShadows.pill(StageColors.tealD),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.lock_rounded,
                    size: 18,
                    color: StageColors.tealD,
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      'Untuk Guru & Orang Tua',
                      overflow: TextOverflow.ellipsis,
                      style: StageTypography.body(
                        fontSize: widget.compact ? 14 : 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Lencana privasi offline (`.badge`) di bawah tombol utama Beranda.
class _OfflineTrustBadge extends StatelessWidget {
  /// Membuat lencana privasi `'100% offline · tanpa akun · tanpa iklan'`.
  const _OfflineTrustBadge();

  /// Membangun pil putih lembut dengan ikon perisai Material offline.
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: StageColors.cardWhite,
        borderRadius: BorderRadius.circular(StageRadii.pill),
        boxShadow: const [
          BoxShadow(
            color: StageColors.cardShadowTint,
            offset: Offset(0, 3),
            blurRadius: 0,
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.verified_user_rounded,
            size: 18,
            color: StageColors.tealD,
          ),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              '100% offline · tanpa akun · tanpa iklan',
              textAlign: TextAlign.center,
              style: StageTypography.body(
                fontSize: 14,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
