/// Jalur kelas target konten Sahabat Cilik (sesuai segmentasi Piaget).
enum GradeTrack {
  grade13('grade_1_3'),
  grade46('grade_4_6');

  const GradeTrack(this.wireValue);

  /// Nilai serialisasi baku pada JSON konten dan penyimpanan lokal.
  final String wireValue;

  /// Mengonversi nilai string JSON ke [GradeTrack] berbasis allowlist ketat.
  static GradeTrack? tryParse(Object? value) {
    if (value is! String) return null;
    for (final track in GradeTrack.values) {
      if (track.wireValue == value) return track;
    }
    return null;
  }
}
