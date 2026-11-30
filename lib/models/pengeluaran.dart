class Pengeluaran {
  final int? id;
  final int? blokId;
  final DateTime tanggal;
  final String kategori;
  final double jumlah;
  final String? keterangan;

  Pengeluaran({
    this.id,
    this.blokId,
    required this.tanggal,
    required this.kategori,
    required this.jumlah,
    this.keterangan,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'blok_id': blokId,
      'tanggal': tanggal.toIso8601String(),
      'kategori': kategori,
      'jumlah': jumlah,
      'keterangan': keterangan,
    };
  }

  factory Pengeluaran.fromMap(Map<String, dynamic> map) {
    return Pengeluaran(
      id: map['id'] as int?,
      blokId: map['blok_id'] as int?,
      tanggal: DateTime.parse(map['tanggal'] as String),
      kategori: map['kategori'] as String,
      jumlah: (map['jumlah'] as num).toDouble(),
      keterangan: map['keterangan'] as String?,
    );
  }
}
