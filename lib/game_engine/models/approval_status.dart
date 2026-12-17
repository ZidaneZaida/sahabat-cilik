/// Status persetujuan konten episode sebelum rilis (`FR-ENG-006`, `EC-034`).
enum ApprovalStatus {
  draft('draft'),
  review('review'),
  approved('approved');

  const ApprovalStatus(this.wireValue);

  /// Nilai serialisasi baku pada JSON konten episode.
  final String wireValue;

  /// Mengonversi nilai string JSON ke [ApprovalStatus] berbasis allowlist ketat.
  static ApprovalStatus? tryParse(Object? value) {
    if (value is! String) return null;
    for (final status in ApprovalStatus.values) {
      if (status.wireValue == value) return status;
    }
    return null;
  }
}
