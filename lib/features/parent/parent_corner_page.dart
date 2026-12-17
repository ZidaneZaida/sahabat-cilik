import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers/app_providers.dart';
import '../../app/theme/app_theme.dart';
import '../../core/theme/stage_tokens.dart';
import '../../core/widgets/game_ui.dart';
import '../../core/widgets/safe_back_button.dart';
import '../../core/widgets/stage/companion_stage_frame.dart';
import '../../data/local_storage/local_storage_models.dart';
import '../../game_engine/models/grade_track.dart';
import '../shared/widgets/activity_trail_card.dart';

/// Halaman Area Orang Tua (*Parent Corner*) bergaya **Editorial Warm Hybrid**
/// tanpa akun (`FR-PAR-001`–`FR-PAR-005`).
///
/// Menyajikan 3 kartu aksi utama yang ringkas di halaman depan ("Kartu Obrolan
/// 5 Menit", "Katakan Ini / Hindari Ini", dan "Jejak Belajar Lokal") dengan
/// panduan lengkap di dalam `showModalBottomSheet` bergulir serta ringkasan
/// privasi menuju `/about` di bagian bawah.
class ParentCornerPage extends ConsumerWidget {
  /// Membuat halaman Area Orang Tua bergaya *Hybrid Layout*.
  const ParentCornerPage({super.key});

  /// Membuka lembar panduan bawah bergulir ([DraggableScrollableSheet]) untuk
  /// topik pendampingan orang tua dengan judul [title], subjudul [subtitle],
  /// warna aksen [accentColor], dan daftar bagian konten [sections].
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
          initialChildSize: 0.78,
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

  /// Membuka lembar bawah **"Kartu Obrolan 5 Menit"** berisi pemantik diskusi
  /// hangat di rumah tentang adegan Bima, Cuaca Hati, dan latihan kalimat berani.
  void _openChat5MinSheet(BuildContext context) {
    _openGuideSheet(
      context,
      sheetKey: 'parent_sheet_chat_5min',
      eyebrow: 'OBROLAN HANGAT DI RUMAH · 5 MENIT',
      title: 'Kartu Obrolan 5 Menit',
      subtitle:
          'Gunakan 3 pertanyaan santai ini sepulang sekolah atau sebelum tidur untuk membahas adegan Bima & Cuaca Hati.',
      accentColor: AppColors.helpAccent,
      sections: const <Widget>[
        _EditorialPromptTile(
          stepNumber: '01',
          accentColor: AppColors.helpAccent,
          title: 'Buka Percakapan dari Cerita Bima',
          body:
              '"Tadi waktu main cerita Bima, kapan Cuaca Hati Bima mulai hujan? Apa yang bikin hatinya kembali cerah?"',
        ),
        SizedBox(height: 12),
        _EditorialPromptTile(
          stepNumber: '02',
          accentColor: AppColors.primary,
          title: 'Latih Kalimat Berani Bersama',
          body:
              '"Kalimat berani apa yang tadi kamu rakit? Yuk coba latih bersama untuk bicara ke Ayah/Ibu atau guru: \'Ayah/Ibu/Bu Guru, tolong. Ada teman yang diejek.\' (Kelas 1–3) atau \'Boleh bicara sebentar? Temanku sudah sering diejek. Aku ingin minta bantuan.\' (Kelas 4–6)."',
        ),
        SizedBox(height: 12),
        _EditorialPromptTile(
          stepNumber: '03',
          accentColor: AppColors.secondary,
          title: 'Tutup dengan Rasa Aman Tanpa Syarat',
          body:
              '"Kalau suatu hari Cuaca Hatimu sendiri sedang mendung atau hujan karena kejadian di sekolah, Ayah/Ibu selalu siap mendengarkan tanpa memarahi, ya."',
        ),
      ],
    );
  }

  /// Membuka lembar bawah **"Katakan Ini / Hindari Ini"** berisi prinsip
  /// pendampingan tanpa menghakimi dan panduan mencari bantuan lebih lanjut.
  void _openSayAvoidSheet(BuildContext context) {
    _openGuideSheet(
      context,
      sheetKey: 'parent_sheet_say_avoid',
      eyebrow: 'PENDAMPINGAN TANPA MENGHAKIMI',
      title: 'Katakan Ini / Hindari Ini',
      subtitle:
          'Respon awal orang tua sangat menentukan apakah anak merasa aman untuk terus bercerita di kemudian hari.',
      accentColor: AppColors.secondary,
      sections: const <Widget>[
        _ComparisonEditorialBlock(
          isPositive: true,
          title: 'Katakan Ini (Menguatkan Anak)',
          bullets: <String>[
            '"Terima kasih sudah berani cerita. Meminta bantuan orang dewasa itu tanda keberanian, bukan kelemahan."',
            '"Ayo kita lihat bersama pilihan mana yang paling aman untuk Bima dan teman-temannya."',
            'Dengarkan pendapat anak dengan tenang tanpa langsung memarahi bila ia sempat mencoba pilihan cerita yang kurang tepat.',
          ],
        ),
        SizedBox(height: 14),
        _ComparisonEditorialBlock(
          isPositive: false,
          title: 'Hindari Ini (Membuat Anak Menutup Diri)',
          bullets: <String>[
            '"Kok kamu cuma diam saja? Seharusnya balas saja!" — membalas kekerasan dapat memperbesar risiko cedera maupun konflik.',
            '"Ah, paling cuma bercanda, jangan terlalu sensitif." — mengecilkan perasaan anak membuat ia enggan melapor lagi.',
            'Menyalahkan anak jika suatu saat ia bercerita mengalami perlakuan tidak menyenangkan di sekolah.',
          ],
        ),
        SizedBox(height: 14),
        _EditorialSectionBox(
          icon: Icons.support_rounded,
          accentColor: AppColors.helpAccent,
          title: 'Panduan Mencari Bantuan Lebih Lanjut',
          bullets: <String>[
            'Perhatikan tanda anak membutuhkan dukungan tambahan (misalnya tiba-tiba enggan ke sekolah atau tampak tertekan) tanpa mendiagnosis sendiri.',
            'Komunikasikan secara tenang dengan wali kelas, guru BK/konselor sekolah, atau tenaga profesional anak yang sesuai apabila ditemukan indikasi perundungan nyata.',
          ],
        ),
      ],
    );
  }

  /// Membuka lembar bawah **"Jejak Belajar Lokal"** yang merangkum progres
  /// perangkat secara lokal (tanpa server/akun) serta Manfaat & Batasan Aplikasi.
  void _openLocalTrailSheet(BuildContext context, AppState? appState) {
    final profile = appState?.profile;
    final completedCount = appState?.progressList
            .where((p) => p.status == EpisodeStatus.completed)
            .length ??
        0;
    final unlockedStickers = appState?.gardenState.unlockedStickerIds.length ?? 0;
    final trackLabel = switch (profile?.gradeTrack) {
      GradeTrack.grade13 => 'Kelas 1–3 SD',
      GradeTrack.grade46 => 'Kelas 4–6 SD',
      null => 'Belum dipilih',
    };

    _openGuideSheet(
      context,
      sheetKey: 'parent_sheet_local_trail',
      eyebrow: 'RINGKASAN PERANGKAT · 100% LOKAL',
      title: 'Jejak Belajar Lokal',
      subtitle:
          'Seluruh catatan ini hanya tersimpan di perangkat Anda (SharedPreferences) dan tidak dikirim ke server mana pun.',
      accentColor: AppColors.primary,
      sections: <Widget>[
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.border, width: 1.4),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _LocalMetricRow(
                icon: Icons.school_rounded,
                label: 'Jalur Kelas Aktif',
                value: trackLabel,
              ),
              const Divider(height: 18, color: AppColors.border),
              _LocalMetricRow(
                icon: Icons.auto_stories_rounded,
                label: 'Episode Diselesaikan',
                value: '$completedCount episode',
              ),
              const Divider(height: 18, color: AppColors.border),
              _LocalMetricRow(
                icon: Icons.local_florist_rounded,
                label: 'Stiker Taman Sahabatku',
                value: '$unlockedStickers terbuka',
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        const _EditorialSectionBox(
          icon: Icons.info_outline_rounded,
          accentColor: AppColors.primary,
          title: 'Manfaat & Batasan Aplikasi',
          bullets: <String>[
            'Dirancang sebagai sarana latihan percakapan dan refleksi awal anak tentang pertemanan aman dan pencegahan perundungan.',
            'Bukan layanan konseling, terapi klinis, diagnosis psikologis, maupun layanan darurat.',
            'Menyelesaikan cerita tidak menjamin perubahan perilaku otomatis tanpa pendampingan hangat dari orang tua dan sekolah.',
          ],
        ),
      ],
    );
  }

  /// Membangun halaman Area Orang Tua bergaya *Hybrid Layout* dengan header
  /// editorial hangat, 3 kartu aksi utama pembuka Bottom Sheet, dan ringkasan
  /// privasi di bagian bawah menuju `/about`.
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
        title: const Text('Parent Corner — Area Orang Tua'),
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
              // 1. Header Editorial Warm (ringkas, rata kiri, tegas).
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.helpSoft,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: AppColors.helpAccent, width: 1.8),
                  boxShadow: <BoxShadow>[
                    BoxShadow(
                      color: AppColors.helpAccent.withValues(alpha: 0.14),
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
                      'BUKU PANDUAN ORANG TUA · 100% OFFLINE',
                      style: TextStyle(
                        color: AppColors.helpAccent,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.8,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Panduan Pendampingan Orang Tua & Wali',
                      style: Theme.of(context)
                          .textTheme
                          .headlineSmall
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Pilih salah satu kartu di bawah untuk membuka panduan singkat pendampingan di rumah. Tanpa login, tanpa iklan, dan tanpa pengiriman data anak.',
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // 2. Kartu Aksi Utama #1 (Featured / Dominan).
              _EditorialActionCard(
                cardKey: const Key('parent_action_chat_5min'),
                icon: Icons.chat_rounded,
                eyebrow: 'MULAI DI SINI · 5 MENIT',
                title: 'Kartu Obrolan 5 Menit',
                subtitle:
                    '3 pemantik obrolan santai di rumah tentang adegan Bima, Cuaca Hati, dan latihan kalimat berani.',
                actionLabel: 'Buka Kartu Obrolan',
                accentColor: AppColors.helpAccent,
                paperColor: AppColors.surface,
                featured: true,
                reducedMotion: reducedMotion,
                onTap: () => _openChat5MinSheet(context),
              ),
              const SizedBox(height: 14),

              // 3. Kartu Aksi Utama #2.
              _EditorialActionCard(
                cardKey: const Key('parent_action_say_avoid'),
                icon: Icons.volunteer_activism_rounded,
                eyebrow: 'KOMUNIKASI HANGAT',
                title: 'Katakan Ini / Hindari Ini',
                subtitle:
                    'Contoh kalimat yang menguatkan anak tanpa menghakimi serta langkah mencari bantuan sekolah.',
                actionLabel: 'Lihat Panduan Respon',
                accentColor: AppColors.secondary,
                paperColor: AppColors.surface,
                featured: false,
                reducedMotion: reducedMotion,
                onTap: () => _openSayAvoidSheet(context),
              ),
              const SizedBox(height: 14),

              // 4. Kartu Aksi Utama #3.
              _EditorialActionCard(
                cardKey: const Key('parent_action_local_trail'),
                icon: Icons.auto_graph_rounded,
                eyebrow: 'CATATAN PERANGKAT',
                title: 'Jejak Belajar Lokal',
                subtitle:
                    'Lihat ringkasan progres cerita & stiker yang tersimpan lokal beserta manfaat dan batasan aplikasi.',
                actionLabel: 'Lihat Ringkasan Lokal',
                accentColor: AppColors.primary,
                paperColor: AppColors.surface,
                featured: false,
                reducedMotion: reducedMotion,
                onTap: () => _openLocalTrailSheet(context, appState),
              ),
              const SizedBox(height: 16),

              // 4a. Kartu Jejak Aktivitas deskriptif non-evaluatif (100% lokal).
              ActivityTrailCard(
                key: const Key('parent_activity_trail_card'),
                appState: appState,
                accentColor: StageColors.primaryBlue,
              ),
              const SizedBox(height: 16),

              // 4b. Pemantik obrolan cepat (.par .tip) persis referensi HTML.
              const CompanionTipBox(
                key: Key('parent_quick_tip_box'),
                text:
                    'Setelah anak bermain, coba tanyakan: “Kalau Lala jadi kamu, apa yang kamu rasakan?”',
              ),
              const SizedBox(height: 16),

              // 5. Ringkasan Bawah "Tentang Aplikasi" + tombol ke `/about`.
              Container(
                key: const Key('parent_about_summary_card'),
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
                          Icons.verified_user_outlined,
                          color: AppColors.primary,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Tentang Aplikasi & Privasi Anak',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Sahabat Cilik adalah media latihan empati non-klinis dan bukan layanan darurat. Seluruh data tersimpan 100% di perangkat ini.',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton(
                      key: const Key('parent_open_about_button'),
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

/// Kartu aksi editorial yang membungkus [PapercraftPocketCard] dengan hierarki
/// visual jelas (label atas, judul tegas, deskripsi singkat, dan petunjuk aksi).
class _EditorialActionCard extends StatelessWidget {
  /// Membuat kartu aksi editorial untuk halaman orang tua dengan kunci
  /// [cardKey], ikon [icon], label [eyebrow], judul [title], ringkasan
  /// [subtitle], teks aksi [actionLabel], warna [accentColor], latar
  /// [paperColor], status unggulan [featured], preferensi [reducedMotion], dan
  /// callback [onTap].
  const _EditorialActionCard({
    required this.cardKey,
    required this.icon,
    required this.eyebrow,
    required this.title,
    required this.subtitle,
    required this.actionLabel,
    required this.accentColor,
    required this.paperColor,
    required this.featured,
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
  final Color paperColor;
  final bool featured;
  final bool reducedMotion;
  final VoidCallback onTap;

  /// Membangun kartu aksi editorial yang ramah skala teks `1,5×` dan bertarget
  /// sentuh `>= 48 dp`.
  @override
  Widget build(BuildContext context) {
    return PapercraftPocketCard(
      key: cardKey,
      accentColor: accentColor,
      paperColor: paperColor,
      selected: featured,
      padding: EdgeInsets.all(featured ? 20 : 16),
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
                child: Icon(icon, color: accentColor, size: featured ? 26 : 22),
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
                            fontSize: featured ? 20 : 18,
                          ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            subtitle,
            style: Theme.of(context).textTheme.bodyLarge,
          ),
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

/// Kartu pemantik percakapan bernomor editorial di dalam Bottom Sheet obrolan.
class _EditorialPromptTile extends StatelessWidget {
  /// Membuat blok pemantik percakapan bernomor [stepNumber] dengan warna
  /// [accentColor], judul [title], dan isi pertanyaan [body].
  const _EditorialPromptTile({
    required this.stepNumber,
    required this.accentColor,
    required this.title,
    required this.body,
  });

  final String stepNumber;
  final Color accentColor;
  final String title;
  final String body;

  /// Membangun kartu pemantik obrolan bernomor dengan kontras tinggi.
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: accentColor.withValues(alpha: 0.5), width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                decoration: BoxDecoration(
                  color: accentColor,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  stepNumber,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(body, style: Theme.of(context).textTheme.bodyLarge),
        ],
      ),
    );
  }
}

/// Blok perbandingan editorial **"Katakan Ini"** vs **"Hindari Ini"** dengan
/// kode warna suportif/peringatan yang memenuhi kontras WCAG AA.
class _ComparisonEditorialBlock extends StatelessWidget {
  /// Membuat blok perbandingan bernada positif ([isPositive] `true`) atau
  /// hindari (`false`) beserta judul [title] dan daftar poin [bullets].
  const _ComparisonEditorialBlock({
    required this.isPositive,
    required this.title,
    required this.bullets,
  });

  final bool isPositive;
  final String title;
  final List<String> bullets;

  /// Membangun kartu perbandingan berikon dan berpoin rata kiri.
  @override
  Widget build(BuildContext context) {
    final bg = isPositive ? AppColors.supportiveBg : AppColors.dangerSoft;
    final border = isPositive ? AppColors.supportiveBorder : AppColors.danger;
    final icon =
        isPositive ? Icons.check_circle_rounded : Icons.do_not_disturb_on_rounded;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: border, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: border, size: 22),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    color: border,
                    fontSize: 16.5,
                    fontWeight: FontWeight.w800,
                  ),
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
                      color: border,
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

/// Kotak bagian panduan editorial di dalam Bottom Sheet orang tua.
class _EditorialSectionBox extends StatelessWidget {
  /// Membuat kotak bagian panduan dengan [icon], [accentColor], [title], dan
  /// daftar [bullets].
  const _EditorialSectionBox({
    required this.icon,
    required this.accentColor,
    required this.title,
    required this.bullets,
  });

  final IconData icon;
  final Color accentColor;
  final String title;
  final List<String> bullets;

  /// Membangun kotak panduan berikon dan daftar poin rata kiri.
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

/// Satu baris ringkasan metrik progres lokal di dalam Bottom Sheet Jejak Belajar.
class _LocalMetricRow extends StatelessWidget {
  /// Membuat baris metrik dengan [icon], label [label], dan nilai [value].
  const _LocalMetricRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  /// Membangun baris metrik lokal yang aman terhadap skala teks `1,5×`.
  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: AppColors.primary, size: 20),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            label,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
          ),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: const TextStyle(
              color: AppColors.primary,
              fontSize: 14.5,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    );
  }
}
