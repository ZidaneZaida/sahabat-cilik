import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers/app_providers.dart';
import '../../app/theme/app_theme.dart';
import '../../core/theme/stage_tokens.dart';
import '../../core/widgets/game_ui.dart';
import '../../core/widgets/safe_back_button.dart';
import '../../core/widgets/stage/companion_stage_frame.dart';
import '../shared/widgets/activity_trail_card.dart';

/// Data satu slide pada **Papan Diskusi Proyektor** layar penuh untuk kelas.
@immutable
class _ProjectorSlideData {
  /// Membuat data slide proyektor dengan label tahap [tag], pertanyaan besar
  /// [headline], dan catatan fasilitator singkat [promptHint].
  const _ProjectorSlideData({
    required this.tag,
    required this.headline,
    required this.promptHint,
  });

  final String tag;
  final String headline;
  final String promptHint;
}

/// Halaman Area Guru (*Teacher Corner*) bergaya **Editorial Warm Hybrid**
/// tanpa akun (`FR-TEA-001`–`FR-TEA-005`).
///
/// Menyajikan 3 kartu aksi utama ("Papan Diskusi Proyektor", "Mode Kelas 15
/// Menit", dan "Panduan Fasilitasi") sehingga body utama tetap ringkas dan
/// praktis bagi guru, sementara jargon akademis (`LO-01`–`LO-08`, Bandura,
/// Piaget, Hoffman & Selman, Salmivalli) hanya berada di dalam Bottom Sheet
/// "Panduan Fasilitasi".
class TeacherCornerPage extends ConsumerWidget {
  /// Membuat halaman Area Guru bergaya *Hybrid Layout*.
  const TeacherCornerPage({super.key});

  /// Daftar 3 slide kontras tinggi untuk ditampilkan di proyektor kelas.
  static const List<_ProjectorSlideData> _projectorSlides =
      <_ProjectorSlideData>[
    _ProjectorSlideData(
      tag: 'DISKUSI 1 · CUACA HATI BIMA',
      headline:
          'Kapan Cuaca Hati Bima mulai hujan, dan apa yang membuatnya kembali cerah?',
      promptHint:
          'Ajak murid menyebutkan perubahan perasaan Bima tanpa meminta mereka menceritakan aib pribadi di depan kelas.',
    ),
    _ProjectorSlideData(
      tag: 'DISKUSI 2 · BERCANDA VS MENYAKITI',
      headline:
          'Bagaimana kita tahu ejekan itu bukan bercanda biasa? Cek 3 petunjuk: wajah teman, berulang, dan tawa kelompok.',
      promptHint:
          'Tegaskan bahwa candaan sehat membuat semua orang merasa nyaman, bukan hanya satu pihak.',
    ),
    _ProjectorSlideData(
      tag: 'DISKUSI 3 · KALIMAT BERANI KITA',
      headline:
          '"Bu/Pak Guru, tolong. Ada teman yang diejek." — atau untuk membela teman: "Stop, itu tidak lucu."',
      promptHint:
          'Latih bersama secara klasikal dan ingatkan guru/petugas sekolah mana yang bisa dihubungi murid.',
    ),
  ];

  /// Membuka tampilan layar penuh **Papan Diskusi Proyektor** berkontras tinggi
  /// dan bebas distraksi untuk dipakai 100% offline di proyektor ruang kelas.
  void _openProjectorBoard(BuildContext context, {required bool reducedMotion}) {
    showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (_) => _ProjectorBoardDialog(
        slides: _projectorSlides,
        reducedMotion: reducedMotion,
      ),
    );
  }

  /// Membuka lembar panduan bawah bergulir ([DraggableScrollableSheet]) untuk
  /// topik fasilitasi guru dengan judul [title], subjudul [subtitle], aksen
  /// [accentColor], dan daftar bagian [sections].
  void _openGuideSheet(
    BuildContext context, {
    required String sheetKey,
    required String eyebrow,
    required String title,
    required String subtitle,
    required Color accentColor,
    required List<Widget> sections,
  }) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: AppColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (sheetContext) {
        return DraggableScrollableSheet(
          key: Key(sheetKey),
          initialChildSize: 0.80,
          minChildSize: 0.50,
          maxChildSize: 0.94,
          expand: false,
          builder: (_, scrollController) {
            return SafeArea(
              top: false,
              child: SingleChildScrollView(
                controller: scrollController,
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      eyebrow,
                      style: TextStyle(
                        color: accentColor,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.8,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      title,
                      style: Theme.of(sheetContext)
                          .textTheme
                          .headlineSmall
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      subtitle,
                      style: Theme.of(sheetContext).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 18),
                    ...sections,
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  /// Membuka lembar bawah **"Mode Kelas 15 Menit"** berisi alur 3 langkah
  /// (Sebelum, Selama, Sesudah Bermain) dan pemantik diskusi kontekstual
  /// Episode 01 (Bima, Cuaca Hati, Stiker Emosi, & 3 Petunjuk Detektif).
  void _openClass15MinSheet(BuildContext context) {
    _openGuideSheet(
      context,
      sheetKey: 'teacher_sheet_class_15min',
      eyebrow: 'ALUR PRAKTIS DI KELAS · 15 MENIT',
      title: 'Mode Kelas 15 Menit',
      subtitle:
          'Rencana ringkas sebelum, selama, dan sesudah bermain Episode 01 agar diskusi berjalan aman tanpa menghakimi.',
      accentColor: AppColors.primary,
      sections: const <Widget>[
        _TeacherSheetSection(
          icon: Icons.checklist_rounded,
          accentColor: AppColors.primary,
          title: 'Alur Sebelum, Selama, & Sesudah Bermain',
          bullets: <String>[
            'Sebelum (3 menit): sampaikan bahwa game ini adalah latihan memilih langkah aman dan tidak ada nilai atau hukuman bila salah memilih.',
            'Selama (7 menit): beri anak waktu membaca tanpa terburu-buru; tekankan bahwa mereka tidak diminta menceritakan pengalaman pribadi di depan kelas.',
            'Sesudah (5 menit): bahas contoh kalimat meminta bantuan kepada guru/orang dewasa tepercaya dan jelaskan alur pelaporan aman yang berlaku di sekolah.',
          ],
        ),
        SizedBox(height: 14),
        _TeacherSheetSection(
          icon: Icons.forum_rounded,
          accentColor: AppColors.secondary,
          title: 'Diskusi Kontekstual Episode 01 (Adegan Bima)',
          bullets: <String>[
            'Tanyakan ke murid: "Kapan Cuaca Hati Bima mulai hujan, dan hal apa yang membuatnya kembali cerah hingga pelangi?"',
            'Kelas 1–3 (Stiker Emosi): "Stiker perasaan apa yang kalian tempel untuk Bima? Mengapa kita tahu Bima tidak sedang senang?"',
            'Kelas 4–6 (3 petunjuk Detektif): "Apa 3 petunjuk di halaman sekolah yang membuktikan ejekan Riko bukan candaan biasa?" (wajah Bima murung, diulang 3 kali, tawa kelompok).',
            'Latihan Kalimat Berani: Ajak murid mempraktikkan kalimat yang mereka rakit ke Bu Sari ("Bu Sari, tolong. Bima diejek Riko." atau "Bu Sari, boleh bicara sebentar? Bima sudah sering diejek. Aku ingin minta bantuan Ibu.").',
            'Refleksi Putar Ulang Momen: Tekankan bahwa mencoba pilihan lain lewat Putar Ulang Momen adalah cara aman untuk belajar tanpa rasa malu.',
          ],
        ),
      ],
    );
  }

  /// Membuka lembar bawah **"Panduan Fasilitasi"** yang memuat materi dasar
  /// perundungan, tujuan Episode 01 beserta landasan psikologi desain
  /// (`LO-01`–`LO-08`, Bandura, Piaget, Hoffman & Selman, Salmivalli), serta
  /// respons awal & prosedur perlindungan sekolah.
  void _openFacilitationGuideSheet(BuildContext context) {
    _openGuideSheet(
      context,
      sheetKey: 'teacher_sheet_facilitation_guide',
      eyebrow: 'REFERENSI MENDALAM GURU & KONSELOR',
      title: 'Panduan Fasilitasi',
      subtitle:
          'Landasan konsep perundungan, kerangka desain pembelajaran, dan protokol respons awal di sekolah.',
      accentColor: AppColors.helpAccent,
      sections: const <Widget>[
        _TeacherSheetSection(
          icon: Icons.menu_book_rounded,
          accentColor: AppColors.secondary,
          title: '1. Materi Dasar Konsep Perundungan',
          bullets: <String>[
            'Perundungan mencakup perilaku agresif atau tidak diinginkan yang melibatkan ketimpangan kekuatan dan terjadi berulang atau berpotensi berulang.',
            'Bentuknya meliputi fisik, verbal (julukan/ejekan menyakitkan), sosial/relasional (pengucilan), dan digital.',
            'Pembedaan penting: tidak setiap konflik tunggal otomatis perundungan, namun setiap perilaku yang menyakiti tetap perlu ditangani dengan serius dan tidak boleh disepelekan.',
          ],
        ),
        SizedBox(height: 14),
        _TeacherSheetSection(
          icon: Icons.psychology_alt_rounded,
          accentColor: AppColors.primary,
          title: '2. Tujuan Episode 01 & Landasan Psikologi Desain',
          bullets: <String>[
            'Episode 01 ("Apa yang Terjadi pada Bima?") menargetkan LO-01 (mengenali perilaku menyakiti), LO-02 (membedakan candaan sehat vs pola perundungan), LO-03 (empati), LO-04 (peran saksi aman / safe defender), LO-05 (cara meminta bantuan), dan LO-08 (efikasi diri / self-efficacy).',
            'Kerangka desain merujuk pada Bandura (Self-Efficacy melalui pilihan & feedback no shame), Piaget (2 jalur kelas: 1–3 konkret dan 4–6 kontekstual), Hoffman & Selman (empati & perspective-taking), serta Salmivalli (peran saksi menjadi safe defender).',
            'Batas klaim: landasan psikologi dipakai semata sebagai kerangka perancangan edukasi, bukan instrumen diagnosis atau terapi klinis.',
          ],
        ),
        SizedBox(height: 14),
        _TeacherSheetSection(
          icon: Icons.verified_user_rounded,
          accentColor: AppColors.helpAccent,
          title: '3. Respons Awal & Prosedur Sekolah',
          bullets: <String>[
            'Jika seorang murid menyampaikan pengalaman nyata setelah sesi bermain, dengarkan dengan tenang tanpa menyalahkan anak.',
            'Jangan menjanjikan kerahasiaan absolut bila menyangkut keselamatan anak; tindak lanjuti sesuai kebijakan dan prosedur perlindungan sekolah yang berlaku.',
          ],
        ),
      ],
    );
  }

  /// Membangun halaman Area Guru bergaya *Hybrid Layout* dengan 3 kartu aksi
  /// utama (termasuk pembuka **Papan Diskusi Proyektor** layar penuh) dan
  /// ringkasan privasi di bagian bawah menuju `/about`.
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appState = ref.watch(appStateProvider).value;
    final reducedMotion = appState?.settings.reducedMotion ?? false;

    return Scaffold(
      backgroundColor: StageColors.pageCream,
      appBar: AppBar(
        backgroundColor: StageColors.pageCream,
        surfaceTintColor: Colors.transparent,
        leading: const SafeBackButton(fallbackRoute: '/'),
        title: const Text('Teacher Corner — Area Guru'),
        actions: [
          Tooltip(
            message: 'Privasi & Batasan',
            child: TextButton(
              onPressed: () => context.push('/about'),
              child: const Text('Privasi'),
            ),
          ),
        ],
      ),
      body: CompanionStageFrame(
        reducedMotion: reducedMotion,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
              // 1. Header Editorial Warm untuk Guru (bebas jargon akademis).
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.secondarySoft,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: AppColors.secondary, width: 1.8),
                  boxShadow: <BoxShadow>[
                    BoxShadow(
                      color: AppColors.secondary.withValues(alpha: 0.14),
                      offset: const Offset(0, 5),
                      blurRadius: 12,
                      spreadRadius: -3,
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'BUKU PANDUAN GURU SD · 100% OFFLINE',
                      style: TextStyle(
                        color: AppColors.secondary,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.8,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Panduan Fasilitasi untuk Guru SD',
                      style: Theme.of(context)
                          .textTheme
                          .headlineSmall
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Sahabat Cilik dirancang sebagai media pendamping diskusi pendidikan karakter dan pencegahan perundungan — bukan pengganti kebijakan atau prosedur perlindungan sekolah.',
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // 2. Kartu Aksi #1 (Unggulan): Papan Diskusi Proyektor.
              PapercraftPocketCard(
                key: const Key('teacher_action_projector_board'),
                accentColor: AppColors.secondary,
                paperColor: AppColors.surface,
                selected: true,
                padding: const EdgeInsets.all(20),
                reducedMotion: reducedMotion,
                onTap: () => _openProjectorBoard(
                  context,
                  reducedMotion: reducedMotion,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppColors.secondarySoft,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: AppColors.secondary.withValues(alpha: 0.4),
                            ),
                          ),
                          child: const Icon(
                            Icons.present_to_all_rounded,
                            color: AppColors.secondary,
                            size: 26,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'MODE LAYAR PENUH · KONTRAS TINGGI',
                                style: TextStyle(
                                  color: AppColors.secondary,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.6,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                'Papan Diskusi Proyektor',
                                style: Theme.of(context)
                                    .textTheme
                                    .titleLarge
                                    ?.copyWith(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 20,
                                    ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Tampilkan 3 pertanyaan diskusi besar tanpa distraksi di layar proyektor kelas untuk mengajak murid berbicara bersama secara aman.',
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                    const SizedBox(height: 14),
                    FilledButton(
                      key: const Key('teacher_open_projector_button'),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.secondary,
                        foregroundColor: Colors.white,
                      ),
                      onPressed: () => _openProjectorBoard(
                        context,
                        reducedMotion: reducedMotion,
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.fullscreen_rounded, size: 20),
                          SizedBox(width: 8),
                          Flexible(
                            child: Text('Buka Papan Proyektor'),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // 3. Kartu Aksi #2: Mode Kelas 15 Menit.
              _TeacherActionCard(
                cardKey: const Key('teacher_action_class_15min'),
                icon: Icons.timer_outlined,
                eyebrow: 'LANGKAH PRAKTIS · 15 MENIT',
                title: 'Mode Kelas 15 Menit',
                subtitle:
                    'Panduan sebelum, selama, dan sesudah bermain Episode 01 beserta pertanyaan diskusi ramah kelas 1–6.',
                actionLabel: 'Buka Alur 15 Menit',
                accentColor: AppColors.primary,
                reducedMotion: reducedMotion,
                onTap: () => _openClass15MinSheet(context),
              ),
              const SizedBox(height: 14),

              // 4. Kartu Aksi #3: Panduan Fasilitasi (jargon akademis hanya di dalam sheet ini).
              _TeacherActionCard(
                cardKey: const Key('teacher_action_facilitation_guide'),
                icon: Icons.menu_book_rounded,
                eyebrow: 'REFERENSI PENDIDIK',
                title: 'Panduan Fasilitasi',
                subtitle:
                    'Konsep dasar perundungan, tujuan pembelajaran & landasan desain edukasi, serta respons awal prosedur sekolah.',
                actionLabel: 'Baca Panduan Lengkap',
                accentColor: AppColors.helpAccent,
                reducedMotion: reducedMotion,
                onTap: () => _openFacilitationGuideSheet(context),
              ),
              const SizedBox(height: 16),

              // 4a. Kartu Jejak Aktivitas deskriptif non-evaluatif (100% lokal).
              ActivityTrailCard(
                key: const Key('teacher_activity_trail_card'),
                appState: appState,
                accentColor: StageColors.tealD,
              ),
              const SizedBox(height: 16),

              // 4b. Pemantik kelas cepat (.par .tip) persis referensi HTML.
              const CompanionTipBox(
                key: Key('teacher_quick_tip_box'),
                text:
                    'Setelah sesi kelas selesai, ajak murid menjawab: “Kalau Lala jadi kamu, apa yang kamu rasakan?”',
              ),
              const SizedBox(height: 16),

              // 5. Ringkasan Bawah & tombol ke `/about`.
              Container(
                key: const Key('teacher_about_summary_card'),
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: AppColors.surfaceSoft,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.border, width: 1.4),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.shield_outlined,
                          color: AppColors.secondary,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Privasi & Batasan Non-Klinis',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Tidak memerlukan akun siswa, tidak mengumpulkan data pribadi ke server, dan selalu mengikuti prosedur perlindungan sekolah setempat.',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton(
                      key: const Key('teacher_open_about_button'),
                      onPressed: () => context.push('/about'),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.info_outline_rounded, size: 18),
                          SizedBox(width: 8),
                          Flexible(
                            child: Text('Buka Privasi & Batasan'),
                          ),
                        ],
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

/// Kartu aksi editorial ringkas untuk halaman guru yang membuka Bottom Sheet
/// panduan mendalam.
class _TeacherActionCard extends StatelessWidget {
  /// Membuat kartu aksi halaman guru dengan [cardKey], [icon], [eyebrow],
  /// [title], [subtitle], [actionLabel], [accentColor], [reducedMotion], dan
  /// [onTap].
  const _TeacherActionCard({
    required this.cardKey,
    required this.icon,
    required this.eyebrow,
    required this.title,
    required this.subtitle,
    required this.actionLabel,
    required this.accentColor,
    required this.reducedMotion,
    required this.onTap,
  });

  final Key cardKey;
  final IconData icon;
  final String eyebrow;
  final String title;
  final String subtitle;
  final String actionLabel;
  final Color accentColor;
  final bool reducedMotion;
  final VoidCallback onTap;

  /// Membangun kartu lipat editorial bertarget sentuh `>= 48 dp` yang aman
  /// terhadap skala teks `1,5×`.
  @override
  Widget build(BuildContext context) {
    return PapercraftPocketCard(
      key: cardKey,
      accentColor: accentColor,
      paperColor: AppColors.surface,
      padding: const EdgeInsets.all(16),
      reducedMotion: reducedMotion,
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: accentColor.withValues(alpha: 0.35),
                  ),
                ),
                child: Icon(icon, color: accentColor, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      eyebrow,
                      style: TextStyle(
                        color: accentColor,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.6,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      title,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                            fontSize: 18,
                          ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(subtitle, style: Theme.of(context).textTheme.bodyLarge),
          const SizedBox(height: 12),
          Row(
            children: [
              Flexible(
                child: Text(
                  actionLabel,
                  style: TextStyle(
                    color: accentColor,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Icon(Icons.arrow_forward_rounded, color: accentColor, size: 18),
            ],
          ),
        ],
      ),
    );
  }
}

/// Kotak bagian materi panduan di dalam Bottom Sheet halaman guru.
class _TeacherSheetSection extends StatelessWidget {
  /// Membuat bagian panduan guru dengan [icon], [accentColor], [title], dan
  /// daftar poin [bullets].
  const _TeacherSheetSection({
    required this.icon,
    required this.accentColor,
    required this.title,
    required this.bullets,
  });

  final IconData icon;
  final Color accentColor;
  final String title;
  final List<String> bullets;

  /// Membangun kartu bagian panduan berpoin rata kiri dengan tipografi nyaman.
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border, width: 1.4),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: accentColor, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          for (final item in bullets)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '• ',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: accentColor,
                    ),
                  ),
                  Expanded(
                    child: Text(
                      item,
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Dialog layar penuh **Papan Diskusi Proyektor** berkontras tinggi (`> 12:1`)
/// dengan latar papan biru tua `AppColors.textPrimary`, teks besar `headline`,
/// navigasi 3 slide diskusi, dan tombol tutup `>= 48 dp` tanpa distraksi.
class _ProjectorBoardDialog extends StatefulWidget {
  /// Membuat dialog proyektor kelas dari daftar [slides] dan preferensi
  /// [reducedMotion].
  const _ProjectorBoardDialog({
    required this.slides,
    required this.reducedMotion,
  });

  final List<_ProjectorSlideData> slides;
  final bool reducedMotion;

  /// Membuat state pengelola indeks slide aktif pada papan proyektor.
  @override
  State<_ProjectorBoardDialog> createState() => _ProjectorBoardDialogState();
}

/// State internal [_ProjectorBoardDialog] untuk berpindah antar slide diskusi.
class _ProjectorBoardDialogState extends State<_ProjectorBoardDialog> {
  int _index = 0;

  /// Berpindah ke slide sebelumnya bila tersedia.
  void _prevSlide() {
    if (_index > 0) setState(() => _index--);
  }

  /// Berpindah ke slide berikutnya bila tersedia.
  void _nextSlide() {
    if (_index < widget.slides.length - 1) setState(() => _index++);
  }

  /// Membangun papan proyektor layar penuh berkontras tinggi dengan teks besar
  /// dan tombol navigasi minimal `48 dp` yang aman pada skala teks `1,5×`.
  @override
  Widget build(BuildContext context) {
    final slide = widget.slides[_index];
    final isWide = MediaQuery.sizeOf(context).width >= 720;

    return Dialog.fullscreen(
      key: const Key('teacher_projector_dialog'),
      backgroundColor: AppColors.textPrimary,
      child: SafeArea(
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: isWide ? 48 : 20,
            vertical: 20,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Bar atas: indikator nomor slide + tombol tutup kontras tinggi.
              Wrap(
                spacing: 12,
                runSpacing: 8,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.goldBright.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: AppColors.goldBright,
                        width: 1.5,
                      ),
                    ),
                    child: Text(
                      'DISKUSI · ${_index + 1} / ${widget.slides.length}',
                      style: const TextStyle(
                        color: AppColors.goldBright,
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                  OutlinedButton.icon(
                    key: const Key('projector_close_button'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: const BorderSide(color: Colors.white, width: 1.6),
                      minimumSize: const Size(
                        AppMetrics.minTouchTarget,
                        AppMetrics.minTouchTarget,
                      ),
                    ),
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded, size: 20),
                    label: const Text('Tutup'),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // Area konten utama besar di tengah yang tetap dapat digulir bila skala teks 1,5x.
              Expanded(
                child: Center(
                  child: SingleChildScrollView(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 920),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            slide.tag,
                            style: const TextStyle(
                              color: AppColors.goldBright,
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.0,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            slide.headline,
                            key: const Key('projector_headline_text'),
                            style: Theme.of(context)
                                .textTheme
                                .headlineMedium
                                ?.copyWith(
                                  color: Colors.white,
                                  fontSize: isWide ? 34 : 26,
                                  fontWeight: FontWeight.w800,
                                  height: 1.35,
                                ),
                          ),
                          const SizedBox(height: 22),
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.24),
                              ),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Icon(
                                  Icons.tips_and_updates_rounded,
                                  color: AppColors.goldBright,
                                  size: 22,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    slide.promptHint,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 16,
                                      height: 1.5,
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
                ),
              ),
              const SizedBox(height: 20),

              // Navigasi slide bawah.
              Wrap(
                spacing: 12,
                runSpacing: 10,
                alignment: WrapAlignment.spaceBetween,
                children: [
                  OutlinedButton.icon(
                    key: const Key('projector_prev_button'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: BorderSide(
                        color: _index > 0
                            ? Colors.white
                            : Colors.white.withValues(alpha: 0.3),
                        width: 1.5,
                      ),
                      minimumSize: const Size(
                        AppMetrics.minTouchTarget,
                        AppMetrics.minTouchTarget,
                      ),
                    ),
                    onPressed: _index > 0 ? _prevSlide : null,
                    icon: const Icon(Icons.arrow_back_rounded, size: 20),
                    label: const Text('Sebelumnya'),
                  ),
                  FilledButton.icon(
                    key: const Key('projector_next_button'),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.goldBright,
                      foregroundColor: AppColors.textPrimary,
                      minimumSize: const Size(
                        AppMetrics.minTouchTarget,
                        AppMetrics.minTouchTarget,
                      ),
                    ),
                    onPressed:
                        _index < widget.slides.length - 1 ? _nextSlide : null,
                    icon: const Icon(Icons.arrow_forward_rounded, size: 20),
                    label: const Text('Berikutnya'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
