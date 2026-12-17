import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers/app_providers.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/audio/audio_service.dart';
import '../../../core/widgets/child_illustrations.dart';
import '../../../core/widgets/game_ui.dart';
import '../../../core/widgets/responsive_container.dart';
import '../../../core/widgets/safe_back_button.dart';
import '../../../game_engine/models/grade_track.dart';

/// Data satu **Kartu Kalimat Berani** di halaman Buku Saku Bantuan Anak.
@immutable
class _BraveSentenceCardData {
  /// Membuat data kartu kalimat berani yang mencakup kunci unik [cardKey],
  /// kunci tombol dengarkan [listenKey], label kategori [badge], kalimat utama
  /// [sentence], tips praktik singkat [practiceTip], warna aksen [accentColor],
  /// serta karakter ilustrasi [character] dan ekspresinya [expression].
  const _BraveSentenceCardData({
    required this.cardKey,
    required this.listenKey,
    required this.badge,
    required this.sentence,
    required this.practiceTip,
    required this.accentColor,
    required this.paperColor,
    required this.character,
    required this.expression,
  });

  final String cardKey;
  final String listenKey;
  final String badge;
  final String sentence;
  final String practiceTip;
  final Color accentColor;
  final Color paperColor;
  final StoryCharacterId character;
  final CharacterExpression expression;
}

/// Halaman "Aku Butuh Bantuan" (`FR-HELP-001` s.d. `FR-HELP-005`) bergaya
/// **"Buku Saku Kalimat Berani"** dengan estetika kertas lipat (*papercraft*).
///
/// Dapat diakses dari Layar Judul, Beranda Anak, maupun Floating HUD Story
/// Player tanpa formulir curhat (`0 TextField`), tetap mematuhi kontrak
/// stop-VO P1-B2b saat masuk/keluar halaman, serta menyesuaikan kartu kalimat
/// berani untuk jalur Kelas 1–3 (`2` kartu besar) dan Kelas 4–6 (`3` kartu
/// termasuk kartu *Bystander* "Membela Teman").
class HelpPage extends ConsumerStatefulWidget {
  /// Membuat halaman Buku Saku Bantuan Anak.
  const HelpPage({super.key});

  /// Membuat state internal pengelola pemilihan kartu kalimat berani dan
  /// kontrak penghentian narasi (*voice-over*) saat masuk maupun keluar.
  @override
  ConsumerState<HelpPage> createState() => _HelpPageState();
}

/// State internal [HelpPage] yang mengelola kartu yang sedang dipilih anak
/// untuk dilatih serta menjamin kontrak penghentian VO P1-B2b.
class _HelpPageState extends ConsumerState<HelpPage> {
  AudioService? _audioService;
  String? _selectedCardKey;

  /// Daftar 2 kartu besar ramah baca untuk anak Kelas 1–3 SD.
  static const List<_BraveSentenceCardData> _grade13Cards =
      <_BraveSentenceCardData>[
    _BraveSentenceCardData(
      cardKey: 'brave_card_g13_1',
      listenKey: 'brave_listen_g13_1',
      badge: 'Minta Tolong untuk Teman · Kelas 1–3',
      sentence: '"Bu/Pak Guru, tolong. Ada teman yang diejek."',
      practiceTip:
          'Ajak guru mendekat atau tunjuk tempat temanmu berada agar segera dibantu.',
      accentColor: AppColors.primary,
      paperColor: AppColors.surface,
      character: StoryCharacterId.bima,
      expression: CharacterExpression.lega,
    ),
    _BraveSentenceCardData(
      cardKey: 'brave_card_g13_2',
      listenKey: 'brave_listen_g13_2',
      badge: 'Untuk Dirimu Sendiri · Kelas 1–3',
      sentence:
          '"Aku mau cerita. Ada hal di sekolah yang membuatku tidak nyaman. Bisa dengarkan aku?"',
      practiceTip:
          'Bicaralah pelan-pelan kepada ayah, ibu, atau guru yang paling kamu percaya.',
      accentColor: AppColors.secondary,
      paperColor: AppColors.surface,
      character: StoryCharacterId.lala,
      expression: CharacterExpression.suportif,
    ),
  ];

  /// Daftar 3 kartu lengkap untuk anak Kelas 4–6 SD, termasuk kartu
  /// *Bystander* "Membela Teman".
  static const List<_BraveSentenceCardData> _grade46Cards =
      <_BraveSentenceCardData>[
    _BraveSentenceCardData(
      cardKey: 'brave_card_g46_1',
      listenKey: 'brave_listen_g46_1',
      badge: 'Lapor ke Guru · Kelas 4–6',
      sentence:
          '"Bu/Pak Guru, boleh bicara sebentar? Temanku sudah sering diejek. Aku ingin minta bantuan."',
      practiceTip:
          'Ceritakan secara singkat apa yang terjadi dan di mana agar guru bisa langsung membantu.',
      accentColor: AppColors.primary,
      paperColor: AppColors.surface,
      character: StoryCharacterId.bima,
      expression: CharacterExpression.lega,
    ),
    _BraveSentenceCardData(
      cardKey: 'brave_card_g46_2',
      listenKey: 'brave_listen_g46_2',
      badge: 'Membela Teman (Bystander) · Kelas 4–6',
      sentence:
          'Temanmu sedang diejek? Kamu bisa bilang: \'Stop, itu tidak lucu.\'',
      practiceTip:
          'Ucapkan dengan suara tenang tanpa membalas mengejek, lalu ajak temanmu menjauh ke tempat aman.',
      accentColor: AppColors.helpAccent,
      paperColor: AppColors.helpSoft,
      character: StoryCharacterId.lala,
      expression: CharacterExpression.suportif,
    ),
    _BraveSentenceCardData(
      cardKey: 'brave_card_g46_3',
      listenKey: 'brave_listen_g46_3',
      badge: 'Untuk Dirimu Sendiri · Kelas 4–6',
      sentence:
          '"Aku mau cerita. Ada hal di sekolah yang membuatku tidak nyaman. Bisa dengarkan aku?"',
      practiceTip:
          'Kamu berhak merasa aman. Mintalah waktu bicara berdua dengan guru BK, wali kelas, atau orang tua.',
      accentColor: AppColors.secondary,
      paperColor: AppColors.surface,
      character: StoryCharacterId.buSari,
      expression: CharacterExpression.suportif,
    ),
  ];

  /// Daftar kartu ringkasan lintas kelas ketika anak belum memilih profil
  /// jalur kelas (misalnya dibuka langsung dari Layar Judul).
  static const List<_BraveSentenceCardData> _allTrackCards =
      <_BraveSentenceCardData>[
    _BraveSentenceCardData(
      cardKey: 'brave_card_all_1',
      listenKey: 'brave_listen_all_1',
      badge: 'Singkat (Kelas 1–3 SD)',
      sentence: '"Bu/Pak Guru, tolong. Ada teman yang diejek."',
      practiceTip:
          'Kalimat pendek yang mudah diingat untuk langsung meminta bantuan guru.',
      accentColor: AppColors.primary,
      paperColor: AppColors.surface,
      character: StoryCharacterId.bima,
      expression: CharacterExpression.lega,
    ),
    _BraveSentenceCardData(
      cardKey: 'brave_card_all_2',
      listenKey: 'brave_listen_all_2',
      badge: 'Lengkap (Kelas 4–6 SD)',
      sentence:
          '"Bu/Pak Guru, boleh bicara sebentar? Temanku sudah sering diejek. Aku ingin minta bantuan."',
      practiceTip:
          'Cocok saat kamu ingin menjelaskan kejadian yang berulang kepada guru atau orang tua.',
      accentColor: AppColors.helpAccent,
      paperColor: AppColors.helpSoft,
      character: StoryCharacterId.lala,
      expression: CharacterExpression.suportif,
    ),
    _BraveSentenceCardData(
      cardKey: 'brave_card_all_3',
      listenKey: 'brave_listen_all_3',
      badge: 'Untuk Dirimu Sendiri',
      sentence:
          '"Aku mau cerita. Ada hal di sekolah yang membuatku tidak nyaman. Bisa dengarkan aku?"',
      practiceTip:
          'Gunakan kalimat ini kapan pun hatimu merasa sedih, takut, atau tidak nyaman.',
      accentColor: AppColors.secondary,
      paperColor: AppColors.surface,
      character: StoryCharacterId.buSari,
      expression: CharacterExpression.suportif,
    ),
  ];

  /// Menghentikan narasi *voice-over* yang mungkin masih aktif saat halaman
  /// bantuan dibuka agar kontrak stop-VO P1-B2b selalu terjaga.
  @override
  void initState() {
    super.initState();
    try {
      _audioService = ref.read(audioServiceProvider);
      unawaited(_audioService!.stopVoiceOver());
    } catch (_) {
      // Aman bila widget diuji secara terisolasi tanpa override audio.
    }
  }

  /// Memastikan tidak ada narasi yang tertinggal saat keluar dari halaman
  /// bantuan tanpa memutar ulang audio secara otomatis.
  @override
  void dispose() {
    if (_audioService != null) {
      unawaited(_audioService!.stopVoiceOver());
    }
    super.dispose();
  }

  /// Mengubah kartu kalimat berani yang sedang disorot anak untuk latihan.
  void _toggleSelectedCard(String cardKey) {
    setState(() {
      _selectedCardKey = _selectedCardKey == cardKey ? null : cardKey;
    });
  }

  /// Menampilkan pemberitahuan hangat ketika tombol visual "Dengarkan"
  /// ditekan (aset suara khusus halaman bantuan disiapkan pada tahap aset).
  void _handleListenPlaceholderTap() {
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text('Fitur suara segera hadir!'),
          duration: Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  /// Memilih daftar Kartu Kalimat Berani sesuai [gradeTrack] profil aktif.
  List<_BraveSentenceCardData> _cardsForTrack(GradeTrack? gradeTrack) {
    return switch (gradeTrack) {
      GradeTrack.grade13 => _grade13Cards,
      GradeTrack.grade46 => _grade46Cards,
      null => _allTrackCards,
    };
  }

  /// Menghasilkan label edisi buku saku berdasarkan [gradeTrack] aktif.
  String _trackEditionLabel(GradeTrack? gradeTrack) {
    return switch (gradeTrack) {
      GradeTrack.grade13 => 'Edisi Buku Saku · Kelas 1–3 SD',
      GradeTrack.grade46 => 'Edisi Buku Saku · Kelas 4–6 SD',
      null => 'Edisi Buku Saku · Kelas 1–6 SD',
    };
  }

  /// Membangun halaman "Aku Butuh Bantuan" lengkap dengan header ekspresif,
  /// Buku Saku Kalimat Berani adaptif jalur kelas, daftar orang dewasa
  /// tepercaya, kartu situasi tidak aman, dan penegasan non-darurat tanpa form.
  @override
  Widget build(BuildContext context) {
    final appState = ref.watch(appStateProvider).value;
    final gradeTrack = appState?.profile?.gradeTrack;
    final reducedMotion = appState?.settings.reducedMotion ?? false;
    final cards = _cardsForTrack(gradeTrack);
    final isLargeCardMode = gradeTrack == GradeTrack.grade13;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        surfaceTintColor: Colors.transparent,
        leading: const SafeBackButton(fallbackRoute: '/'),
        title: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.menu_book_rounded,
              color: AppColors.helpAccent,
              size: 22,
            ),
            SizedBox(width: 8),
            Flexible(
              child: Text(
                'Aku Butuh Bantuan',
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
      body: SingleChildScrollView(
        child: ResponsiveReadingContainer(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 1. Header ekspresif "Buku Saku Jagoan Anak".
              _HelpHeroBanner(
                editionLabel: _trackEditionLabel(gradeTrack),
                reducedMotion: reducedMotion,
              ),
              const SizedBox(height: 20),

              // 2. Bagian utama: Buku Saku Kalimat Berani (adaptif Kelas 1–3 vs 4–6).
              _SectionHeading(
                icon: Icons.auto_stories_rounded,
                accentColor: AppColors.primary,
                title: 'Buku Saku Kalimat Berani',
                subtitle: isLargeCardMode
                    ? 'Ketuk kartu besar di bawah ini untuk melatih kata-kata berani.'
                    : 'Ketuk kartu di bawah ini untuk memilih kalimat yang ingin kamu latih.',
              ),
              const SizedBox(height: 12),
              for (var i = 0; i < cards.length; i++) ...[
                _BraveSentencePocketCard(
                  data: cards[i],
                  isLargeLayout: isLargeCardMode,
                  isSelected: _selectedCardKey == cards[i].cardKey,
                  reducedMotion: reducedMotion,
                  onToggleSelect: () => _toggleSelectedCard(cards[i].cardKey),
                  onTapListen: _handleListenPlaceholderTap,
                ),
                if (i < cards.length - 1) const SizedBox(height: 14),
              ],
              const SizedBox(height: 22),

              // 3. Daftar orang dewasa tepercaya (`FR-HELP-002`).
              PapercraftPocketCard(
                accentColor: AppColors.secondary,
                paperColor: AppColors.surface,
                padding: const EdgeInsets.all(18),
                reducedMotion: reducedMotion,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: AppColors.secondarySoft,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: AppColors.secondary.withValues(alpha: 0.35),
                            ),
                          ),
                          child: const Icon(
                            Icons.diversity_1_rounded,
                            color: AppColors.secondary,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Siapa Orang Dewasa yang Bisa Kamu Ajak Bicara?',
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    const _TrustedAdultRow(
                      icon: Icons.family_restroom_rounded,
                      text: 'Orang tua, ayah, ibu, atau wali di rumah',
                    ),
                    const _TrustedAdultRow(
                      icon: Icons.school_rounded,
                      text: 'Guru kelas atau guru yang kamu percaya di sekolah',
                    ),
                    const _TrustedAdultRow(
                      icon: Icons.support_agent_rounded,
                      text: 'Guru BK / konselor atau petugas sekolah tepercaya',
                    ),
                    const _TrustedAdultRow(
                      icon: Icons.people_rounded,
                      text: 'Anggota keluarga dewasa lain yang kamu percaya',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // 4. Blok "Situasi Tidak Aman" (`FR-HELP-004`) dengan kontras tinggi.
              Container(
                key: const Key('help_unsafe_situation_card'),
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: AppColors.dangerSoft,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.danger, width: 1.8),
                  boxShadow: <BoxShadow>[
                    BoxShadow(
                      color: AppColors.danger.withValues(alpha: 0.14),
                      offset: const Offset(0, 4),
                      blurRadius: 10,
                      spreadRadius: -2,
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.shield_rounded,
                          color: AppColors.danger,
                          size: 26,
                        ),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Jika Kamu Sedang Merasa Tidak Aman Sekarang',
                            style: TextStyle(
                              color: AppColors.danger,
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              height: 1.3,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Segera menjauh ke tempat yang lebih aman (seperti ruang guru atau dekat orang dewasa) dan minta bantuan orang dewasa di sekitarmu sekarang juga.',
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w500,
                          ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // 5. Pernyataan jelas bukan layanan darurat & privasi (`FR-HELP-005`).
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.surfaceSoft,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppColors.border, width: 1.3),
                ),
                child: const Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.info_outline_rounded,
                      color: AppColors.textSecondary,
                      size: 22,
                    ),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Aplikasi Sahabat Cilik adalah panduan edukasi, bukan layanan darurat dan tidak memantau laporan secara langsung. '
                        'Aplikasi ini tidak meminta maupun mengirim cerita pribadimu.',
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 14,
                          height: 1.45,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Banner pembuka ekspresif di bagian atas [HelpPage] yang menenangkan anak
/// dengan gaya sampul buku saku hangat dan ilustrasi karakter Lala.
class _HelpHeroBanner extends StatelessWidget {
  /// Membuat banner pembuka halaman bantuan dengan label edisi [editionLabel]
  /// dan preferensi [reducedMotion].
  const _HelpHeroBanner({
    required this.editionLabel,
    required this.reducedMotion,
  });

  final String editionLabel;
  final bool reducedMotion;

  /// Membangun sampul buku saku berbingkai ganda hangat dengan teks penenang
  /// rata kiri dan potret bulat karakter Lala.
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: AppColors.helpAccent, width: 2.0),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: AppColors.helpAccent.withValues(alpha: 0.16),
            offset: const Offset(0, 6),
            blurRadius: 14,
            spreadRadius: -3,
          ),
          BoxShadow(
            color: AppColors.helpAccent.withValues(alpha: 0.18),
            offset: const Offset(0, 3),
            blurRadius: 0,
          ),
        ],
      ),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: AppColors.helpSoft,
          borderRadius: BorderRadius.circular(21),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: AppColors.helpAccent.withValues(alpha: 0.5),
                      width: 1.3,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.bookmark_rounded,
                        size: 15,
                        color: AppColors.helpAccent,
                      ),
                      const SizedBox(width: 5),
                      Flexible(
                        child: Text(
                          editionLabel,
                          style: const TextStyle(
                            color: AppColors.helpAccent,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Kamu tidak harus menghadapi ini sendirian.',
                        style: Theme.of(context)
                            .textTheme
                            .headlineSmall
                            ?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary,
                            ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Kamu tidak sendirian. Pilih kartu di bawah ini kalau kamu butuh kata-kata untuk bicara kepada orang dewasa yang kamu percaya.',
                        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                              color: AppColors.textPrimary,
                            ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                ExcludeSemantics(
                  child: CartoonCharacterPortrait(
                    character: StoryCharacterId.lala,
                    expression: CharacterExpression.suportif,
                    fullBodyStage: false,
                    size: 62,
                    showLabel: false,
                    reducedMotion: reducedMotion,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Judul bagian halaman dengan ikon berbingkai dan subjudul singkat rata kiri.
class _SectionHeading extends StatelessWidget {
  /// Membuat judul bagian dengan [icon], [accentColor], [title], dan [subtitle].
  const _SectionHeading({
    required this.icon,
    required this.accentColor,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final Color accentColor;
  final String title;
  final String subtitle;

  /// Membangun blok judul bagian berhierarki tegas di atas kelompok kartu.
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, color: accentColor, size: 22),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                title,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          subtitle,
          style: Theme.of(context).textTheme.bodyMedium,
        ),
      ],
    );
  }
}

/// Satu kartu interaktif "Kalimat Berani" bergaya kertas lipat (*papercraft*)
/// dengan ilustrasi karakter, teks kalimat kontras tinggi, tips latihan saat
/// diketuk, dan tombol visual "Dengarkan" bertarget sentuh minimal `48×48 dp`.
class _BraveSentencePocketCard extends StatelessWidget {
  /// Membuat kartu kalimat berani dari [data], ukuran tata letak
  /// [isLargeLayout], status terpilih [isSelected], preferensi [reducedMotion],
  /// serta callback [onToggleSelect] dan [onTapListen].
  const _BraveSentencePocketCard({
    required this.data,
    required this.isLargeLayout,
    required this.isSelected,
    required this.reducedMotion,
    required this.onToggleSelect,
    required this.onTapListen,
  });

  final _BraveSentenceCardData data;
  final bool isLargeLayout;
  final bool isSelected;
  final bool reducedMotion;
  final VoidCallback onToggleSelect;
  final VoidCallback onTapListen;

  /// Membangun kotak tips latihan singkat yang muncul ketika kartu kalimat
  /// berani diketuk anak.
  Widget _buildPracticeTipBox() {
    return Padding(
      key: ValueKey<String>('tip_${data.cardKey}'),
      padding: const EdgeInsets.only(top: 12),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: data.accentColor.withValues(alpha: 0.45),
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              Icons.lightbulb_outline_rounded,
              color: data.accentColor,
              size: 18,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                data.practiceTip,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  height: 1.45,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Membangun kartu lipat interaktif yang responsif terhadap skala teks `1,5×`
  /// dan mematikan animasi transisi ketika `reducedMotion` aktif.
  @override
  Widget build(BuildContext context) {
    final disableAnim =
        shouldReduceMotion(context, reducedMotion: reducedMotion);

    return PapercraftPocketCard(
      key: Key(data.cardKey),
      accentColor: data.accentColor,
      paperColor: data.paperColor,
      padding: EdgeInsets.all(isLargeLayout ? 18 : 16),
      selected: isSelected,
      reducedMotion: reducedMotion,
      onTap: onToggleSelect,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ExcludeSemantics(
                child: CartoonCharacterPortrait(
                  character: data.character,
                  expression: data.expression,
                  fullBodyStage: false,
                  size: isLargeLayout ? 64 : 56,
                  showLabel: false,
                  reducedMotion: reducedMotion,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: data.accentColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: data.accentColor.withValues(alpha: 0.40),
                        ),
                      ),
                      child: Text(
                        data.badge,
                        style: TextStyle(
                          color: data.accentColor,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      data.sentence,
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: isLargeLayout ? 17.5 : 16,
                        fontWeight: FontWeight.w800,
                        height: 1.45,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (disableAnim) ...[
            if (isSelected) _buildPracticeTipBox(),
          ] else
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 180),
              child: isSelected
                  ? _buildPracticeTipBox()
                  : const SizedBox.shrink(),
            ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 8,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    isSelected
                        ? Icons.check_circle_rounded
                        : Icons.touch_app_rounded,
                    size: 16,
                    color: isSelected
                        ? data.accentColor
                        : AppColors.textSecondary,
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      isSelected
                          ? 'Dipilih untuk dilatih'
                          : 'Ketuk kartu untuk tips',
                      style: TextStyle(
                        color: isSelected
                            ? data.accentColor
                            : AppColors.textSecondary,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              _PocketListenButton(
                buttonKey: Key(data.listenKey),
                accentColor: data.accentColor,
                onPressed: onTapListen,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Tombol visual "Dengarkan" pada setiap Kartu Kalimat Berani dengan target
/// sentuh minimal `48×48 dp` dan tooltip *"Fitur suara segera hadir!"* (belum
/// memutar aset audio baru pada tahap A-2).
class _PocketListenButton extends StatelessWidget {
  /// Membuat tombol visual dengarkan dengan kunci [buttonKey], warna aksen
  /// [accentColor], dan callback [onPressed].
  const _PocketListenButton({
    required this.buttonKey,
    required this.accentColor,
    required this.onPressed,
  });

  final Key buttonKey;
  final Color accentColor;
  final VoidCallback onPressed;

  /// Membangun tombol dengarkan bertarget sentuh `>= 48×48 dp` beserta
  /// tooltip aksesibel *"Fitur suara segera hadir!"*.
  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'Fitur suara segera hadir!',
      child: OutlinedButton.icon(
        key: buttonKey,
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          foregroundColor: accentColor,
          backgroundColor: AppColors.surface,
          side: BorderSide(color: accentColor, width: 1.5),
          minimumSize: const Size(
            AppMetrics.minTouchTarget,
            AppMetrics.minTouchTarget,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(999),
          ),
        ),
        icon: const Icon(Icons.volume_up_rounded, size: 18),
        label: const Text(
          'Dengarkan',
          style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
        ),
      ),
    );
  }
}

/// Satu baris daftar orang dewasa tepercaya pada halaman bantuan anak.
class _TrustedAdultRow extends StatelessWidget {
  /// Membuat baris orang dewasa tepercaya dengan [icon] dan deskripsi [text].
  const _TrustedAdultRow({required this.icon, required this.text});

  final IconData icon;
  final String text;

  /// Membangun baris ikon dan teks rata kiri yang nyaman dibaca anak SD.
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.secondary, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Text(text, style: Theme.of(context).textTheme.bodyLarge),
          ),
        ],
      ),
    );
  }
}
