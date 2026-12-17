import 'package:flutter/material.dart';

/// Menampilkan dialog konfirmasi ramah anak ketika anak mencoba keluar saat
/// sesi cerita masih berlangsung.
///
/// Mengembalikan `true` jika anak memilih kembali ke beranda, `false` jika
/// anak memilih lanjut bermain, atau `null` jika dialog ditutup lewat area
/// latar atau tombol kembali sistem. Penghentian audio dan navigasi tetap
/// menjadi tanggung jawab orkestrator pemanggil.
Future<bool?> showStoryExitDialog(BuildContext context) {
  return showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      scrollable: true,
      title: const Text('Keluar dari cerita?'),
      content: const Text(
        'Kemajuan ceritamu sudah disimpan sampai bagian ini. '
        'Kamu bisa melanjutkannya lagi nanti dari Beranda Anak.',
      ),
      actions: [
        OutlinedButton(
          key: const Key('exit_dialog_continue_button'),
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: const Text('Lanjut Bermain'),
        ),
        FilledButton(
          key: const Key('exit_dialog_confirm_exit_button'),
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: const Text('Kembali ke Beranda'),
        ),
      ],
    ),
  );
}
