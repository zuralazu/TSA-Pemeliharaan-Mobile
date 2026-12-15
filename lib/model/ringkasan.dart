class RingkasanJenis {
  final int total;
  final int baik;
  final int perluCek;

  RingkasanJenis({required this.total, required this.baik, required this.perluCek});

  factory RingkasanJenis.fromJson(Map<String, dynamic> json) {
    return RingkasanJenis(total: json['total'] ?? 0, baik: json['baik'] ?? 0, perluCek: json['perlu_cek'] ?? 0);
  }
}

class RingkasanDashboard {
  final int total;
  final int baik;
  final int perluCek;
  final RingkasanJenis? apar;
  final RingkasanJenis? hydrant;

  /// Unit yang tiketnya menunggu dikerjakan, sedang dikerjakan, dan tiket
  /// yang menunggu konfirmasi supervisor umum.
  final int perluTindakan;
  final int dalamPemeliharaan;
  final int menungguKonfirmasi;

  /// Unit yang laporannya sudah diterima tapi pemeliharaannya belum diajukan
  /// (sudah termasuk di [perluTindakan]).
  final int perluDiajukan;

  RingkasanDashboard({
    required this.total,
    required this.baik,
    required this.perluCek,
    this.apar,
    this.hydrant,
    this.perluTindakan = 0,
    this.dalamPemeliharaan = 0,
    this.menungguKonfirmasi = 0,
    this.perluDiajukan = 0,
  });

  factory RingkasanDashboard.fromJson(Map<String, dynamic> json) {
    return RingkasanDashboard(
      total: json['total'] ?? 0,
      baik: json['baik'] ?? 0,
      perluCek: json['perlu_cek'] ?? 0,
      apar: json['apar'] != null ? RingkasanJenis.fromJson(json['apar']) : null,
      hydrant: json['hydrant'] != null ? RingkasanJenis.fromJson(json['hydrant']) : null,
      perluTindakan: json['pemeliharaan']?['perlu_tindakan'] ?? 0,
      dalamPemeliharaan: json['pemeliharaan']?['dalam_pemeliharaan'] ?? 0,
      menungguKonfirmasi: json['pemeliharaan']?['menunggu_konfirmasi'] ?? 0,
      perluDiajukan: json['pemeliharaan']?['perlu_diajukan'] ?? 0,
    );
  }
}
