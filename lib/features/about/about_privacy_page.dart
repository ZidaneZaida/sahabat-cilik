import 'package:flutter/material.dart';

import '../../app/theme/app_theme.dart';
import '../../core/widgets/responsive_container.dart';
import '../../core/widgets/safe_back_button.dart';

/// Halaman Tentang & Privasi (`FR-GEN-004` & `FR-GEN-005`) dengan pernyataan jujur
/// penyimpanan 100% lokal, batasan non-klinis, dan label status validasi konten aktual.
class AboutPrivacyPage extends StatelessWidget {
  const AboutPrivacyPage({super.key});

  static const String contentValidationStatusLabel =
      'Status Konten: Dalam Tinjauan Internal — Belum Divalidasi Ahli Eksternal';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: const SafeBackButton(fallbackRoute: '/'),
        title: const Text('Tentang & Kebijakan Privasi'),
      ),
      body: SingleChildScrollView(
        child: ResponsiveReadingContainer(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Label status validasi konten aktual (wajib transparan sesuai tinjauan subagents).
              Container(
                key: const Key('about_content_validation_banner'),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.helpSoft,
                  borderRadius: BorderRadius.circular(AppMetrics.radiusMd),
                  border: Border.all(color: AppColors.helpAccent, width: 1.5),
                ),
                child: const Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.fact_check_rounded, color: AppColors.helpAccent),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        contentValidationStatusLabel,
                        style: TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Tentang Sahabat Cilik',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Sahabat Cilik adalah platform edukasi interaktif berbasis cerita dan pilihan (story-choice) untuk membantu anak SD kelas 1–6 mengenali perilaku yang menyakiti, menumbuhkan empati, dan melatih langkah aman meminta bantuan orang dewasa tepercaya.',
                        style: Theme.of(context).textTheme.bodyLarge,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),

              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Privasi & Penyimpanan 100% Lokal',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 10),
                      const _PrivacyBullet(
                        'Tidak ada akun, login, cloud sync, iklan, pembelian dalam aplikasi, chat publik, maupun pelacakan pihak ketiga.',
                      ),
                      const _PrivacyBullet(
                        'Aplikasi tidak meminta nama lengkap, email, nomor telepon, tanggal lahir, nama sekolah, alamat, lokasi, foto, atau cerita pribadi anak. Nama panggilan bersifat opsional (maks. 15 karakter atau pilihan cepat) dan hanya disimpan di perangkat ini.',
                      ),
                      const _PrivacyBullet(
                        'Profil lokal, jalur kelas, kemajuan episode, lencana, koleksi stiker & hiasan Taman Sahabatku, serta pengaturan tampilan dan suara disimpan 100% secara lokal pada perangkat atau browser ini saja.',
                      ),
                      const _PrivacyBullet(
                        'Seluruh suara narasi cerita dan efek suara game tersimpan dan diputar 100% secara lokal (offline) dari perangkat ini tanpa koneksi internet atau layanan suara pihak ketiga.',
                      ),
                      const _PrivacyBullet(
                        'Jika data browser/aplikasi dihapus atau Anda membuka pada perangkat lain, kemajuan sebelumnya tidak tersedia. Anda dapat menghapus seluruh progres kapan saja melalui menu Pengaturan dengan konfirmasi dua langkah.',
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),

              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Batasan Non-Klinis & Non-Darurat',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 10),
                      const _PrivacyBullet(
                        'Sahabat Cilik adalah media edukasi proyek akademik, bukan layanan terapi klinis, intervensi psikologis medis, alat diagnosis, maupun nasihat hukum.',
                      ),
                      const _PrivacyBullet(
                        'Aplikasi ini tidak menggantikan peran orang tua/wali, guru, konselor, psikolog anak, maupun prosedur perlindungan sekolah.',
                      ),
                      const _PrivacyBullet(
                        'Aplikasi bukan layanan darurat dan tidak menerima atau memantau laporan kejadian secara langsung.',
                      ),
                    ],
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

class _PrivacyBullet extends StatelessWidget {
  const _PrivacyBullet(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.check_circle_outline_rounded,
            size: 18,
            color: AppColors.primary,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(text, style: Theme.of(context).textTheme.bodyLarge),
          ),
        ],
      ),
    );
  }
}
