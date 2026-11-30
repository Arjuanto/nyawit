class HasilPanen {
  final int? id;
  final int blokId;
  final DateTime tanggalPanen;
  final double beratKg;
  final double hargaPerKg;
  final String? keterangan;

  HasilPanen({
    this.id,
    required this.blokId,
    required this.tanggalPanen,
    required this.beratKg,
    required this.hargaPerKg,
    this.keterangan,
  });

  double get totalPendapatan => beratKg * hargaPerKg;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'blok_id': blokId,
      'tanggal_panen': tanggalPanen.toIso8601String(),
      'berat_kg': beratKg,
      'harga_per_kg': hargaPerKg,
      'keterangan': keterangan,
    };
  }

  factory HasilPanen.fromMap(Map<String, dynamic> map) {
    return HasilPanen(
      id: map['id'] as int?,
      blokId: map['blok_id'] as int,
      tanggalPanen: DateTime.parse(map['tanggal_panen'] as String),
      beratKg: (map['berat_kg'] as num).toDouble(),
      hargaPerKg: (map['harga_per_kg'] as num).toDouble(),
      keterangan: map['keterangan'] as String?,
    );
  }
}
