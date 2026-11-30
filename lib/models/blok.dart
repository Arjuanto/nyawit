class Blok {
  final int? id;
  final String namaBlok;
  final double luasHektar;
  final int jumlahPohon;
  final String? keterangan;

  Blok({
    this.id,
    required this.namaBlok,
    required this.luasHektar,
    required this.jumlahPohon,
    this.keterangan,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'nama_blok': namaBlok,
      'luas_hektar': luasHektar,
      'jumlah_pohon': jumlahPohon,
      'keterangan': keterangan,
    };
  }

  factory Blok.fromMap(Map<String, dynamic> map) {
    return Blok(
      id: map['id'] as int?,
      namaBlok: map['nama_blok'] as String,
      luasHektar: (map['luas_hektar'] as num).toDouble(),
      jumlahPohon: map['jumlah_pohon'] as int,
      keterangan: map['keterangan'] as String?,
    );
  }
}
