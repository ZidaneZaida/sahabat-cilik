import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_theme.dart';
import '../../../core/theme/stage_tokens.dart';

/// Membuka lembar bawah navigasi Ruang Pendamping yang sudah ada
/// (`/teacher`, `/parent`, `/about`) tanpa mengubah rute pusat.
Future<void> showCompanionBottomSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    backgroundColor: AppColors.background,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(StageRadii.r28),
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
                'MODE PENDAMPING · TANPA LOGIN',
                style: StageTypography.body(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: StageColors.tealD,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Pilih Ruang Pendamping',
                style: StageTypography.headline(fontSize: 26),
              ),
              const SizedBox(height: 6),
              Text(
                'Akses panduan fasilitasi kelas, tips mendampingi anak di rumah, dan informasi privasi lokal.',
                style: StageTypography.body(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: StageColors.ink.withValues(alpha: 0.76),
                ),
              ),
              const SizedBox(height: 16),
              CompanionDestinationTile(
                key: const Key('companion_sheet_teacher'),
                icon: Icons.school_rounded,
                accentColor: StageColors.teal,
                tintColor: const Color(0xFFE6F6F0),
                title: 'Teacher Corner — Area Guru',
                subtitle:
                    'Papan diskusi proyektor, mode kelas 15 menit, dan panduan fasilitasi.',
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  context.push('/teacher');
                },
              ),
              const SizedBox(height: 10),
              CompanionDestinationTile(
                key: const Key('companion_sheet_parent'),
                icon: Icons.family_restroom_rounded,
                accentColor: StageColors.sunYellowD,
                tintColor: const Color(0xFFFFF6DE),
                title: 'Parent Corner — Area Orang Tua',
                subtitle:
                    'Kartu obrolan 5 menit di rumah, panduan kalimat aman, dan jejak belajar lokal.',
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  context.push('/parent');
                },
              ),
              const SizedBox(height: 10),
              CompanionDestinationTile(
                key: const Key('companion_sheet_about'),
                icon: Icons.info_outline_rounded,
                accentColor: StageColors.primaryBlue,
                tintColor: const Color(0xFFEAF2FE),
                title: 'Tentang & Kebijakan Privasi',
                subtitle:
                    'Penyimpanan 100% lokal di perangkat tanpa akun dan tanpa iklan.',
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

/// Kartu tujuan navigasi di dalam lembar bawah Ruang Pendamping.
class CompanionDestinationTile extends StatelessWidget {
  /// Membuat satu baris pilihan tujuan Ruang Pendamping.
  const CompanionDestinationTile({
    super.key,
    required this.icon,
    required this.accentColor,
    required this.tintColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  /// Ikon penanda kategori ruang pendamping.
  final IconData icon;

  /// Warna aksen ikon utama pada kotak lencana.
  final Color accentColor;

  /// Warna latar lembut di balik ikon kategori.
  final Color tintColor;

  /// Judul utama tujuan Ruang Pendamping.
  final String title;

  /// Ringkasan singkat fungsi halaman tujuan.
  final String subtitle;

  /// Aksi yang dijalankan saat kartu tujuan diketuk.
  final VoidCallback onTap;

  /// Membangun kartu pilihan tujuan dengan target sentuh minimal `64 dp`.
  @override
  Widget build(BuildContext context) {
    return Material(
      color: StageColors.cardWhite,
      borderRadius: BorderRadius.circular(StageRadii.r20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(StageRadii.r20),
        child: Container(
          constraints: const BoxConstraints(
            minHeight: StageRadii.minTouchTarget,
          ),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(StageRadii.r20),
            border: Border.all(color: const Color(0xFFCFE8DF), width: 2.5),
          ),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: tintColor,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: accentColor, size: 26),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: StageTypography.headline(fontSize: 18),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: StageTypography.body(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: StageColors.ink.withValues(alpha: 0.74),
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                color: StageColors.ink.withValues(alpha: 0.7),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
