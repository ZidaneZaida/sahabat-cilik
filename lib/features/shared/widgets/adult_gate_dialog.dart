import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme/stage_tokens.dart';
import '../../../core/widgets/stage/chunky_button.dart';
import '../../../core/widgets/stage/sticky_card.dart';

/// Menampilkan dialog gerbang perkalian dewasa [AdultMultiplicationGateDialog]
/// dan mengembalikan `true` hanya jika orang dewasa berhasil memilih jawaban
/// yang benar (mengembalikan `false` bila dibatalkan atau ditutup dari luar).
Future<bool> showAdultMultiplicationGate(BuildContext context) async {
  final passed = await showDialog<bool>(
    context: context,
    barrierColor: StageColors.gateBarrier,
    builder: (_) => const AdultMultiplicationGateDialog(),
  );
  return passed == true;
}

/// Dialog gerbang soal perkalian dewasa (`.gate`) persis referensi HTML:
/// soal `a × b = ?` (`a` 3..9, `b` 6..11) dengan 3 pilihan tombol 3D.
/// Jawaban salah memunculkan `'Belum tepat. Coba soal baru ya.'` dan mengganti
/// soal secara otomatis; jawaban benar mengembalikan `true`.
class AdultMultiplicationGateDialog extends StatefulWidget {
  /// Membuat dialog gerbang perkalian dewasa.
  const AdultMultiplicationGateDialog({super.key});

  /// Membuat state pengelola soal perkalian acak dan umpan balik hangat.
  @override
  State<AdultMultiplicationGateDialog> createState() =>
      _AdultMultiplicationGateDialogState();
}

/// State internal [AdultMultiplicationGateDialog].
class _AdultMultiplicationGateDialogState
    extends State<AdultMultiplicationGateDialog> {
  final math.Random _random = math.Random();
  late int _a;
  late int _b;
  late int _answer;
  late List<int> _options;
  String _prompt = 'Soal ini untuk orang dewasa ya.';

  /// Menginisialisasi soal perkalian pertama saat dialog dibuka.
  @override
  void initState() {
    super.initState();
    _generateQuestion();
  }

  /// Menghasilkan soal perkalian baru `a × b` beserta 3 pilihan acak
  /// (`r`, `r + a`, `r - b`) persis fungsi `newQ()` di referensi HTML.
  void _generateQuestion() {
    _a = 3 + _random.nextInt(7);
    _b = 6 + _random.nextInt(6);
    _answer = _a * _b;
    final list = <int>[_answer, _answer + _a, _answer - _b];
    list.shuffle(_random);
    _options = list;
  }

  /// Memeriksa pilihan pengguna: benar → tutup dialog (`true`), salah → tampil
  /// pesan hangat dan acak soal baru.
  void _onPickOption(int value) {
    if (value == _answer) {
      Navigator.of(context).pop(true);
      return;
    }
    setState(() {
      _prompt = 'Belum tepat. Coba soal baru ya.';
      _generateQuestion();
    });
  }

  /// Membangun dialog [StickyCard] tanpa kemiringan dengan 3 tombol jawaban
  /// yang dapat digulir secara vertikal hanya saat tinggi layar atau skala teks
  /// melebihi ruang tersedia.
  @override
  Widget build(BuildContext context) {
    return Dialog(
      key: const Key('adult_gate_dialog'),
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(20),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: StickyCard(
          tiltRadians: 0,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.lock_rounded,
                      color: StageColors.tealD,
                      size: 24,
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        'Area Guru & Orang Tua',
                        textAlign: TextAlign.center,
                        style: StageTypography.headline(fontSize: 22),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  _prompt,
                  key: const Key('adult_gate_message'),
                  textAlign: TextAlign.center,
                  style: StageTypography.body(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  '$_a × $_b = ?',
                  key: const Key('adult_gate_question'),
                  textAlign: TextAlign.center,
                  style: StageTypography.headline(fontSize: 36),
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  alignment: WrapAlignment.center,
                  children: [
                    for (final opt in _options)
                      SizedBox(
                        width: 104,
                        child: ChunkyButton(
                          key: ValueKey<String>('adult_gate_option_$opt'),
                          label: '$opt',
                          expand: true,
                          minHeight: StageRadii.minTouchTarget,
                          fontSize: 22,
                          onPressed: () => _onPickOption(opt),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                TextButton(
                  key: const Key('adult_gate_cancel'),
                  onPressed: () => Navigator.of(context).pop(false),
                  style: TextButton.styleFrom(
                    minimumSize: const Size(120, StageRadii.minTouchTarget),
                    foregroundColor: StageColors.primaryBlueD,
                  ),
                  child: Text(
                    'Batal',
                    style: StageTypography.body(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: StageColors.primaryBlueD,
                      decoration: TextDecoration.underline,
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
