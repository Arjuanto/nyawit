/// Hasil satu blok dalam satu periode, dari `DatabaseHelper.getRingkasanPerBlok`.
class RingkasanBlok {
  RingkasanBlok(Map<String, dynamic> r)
    : id = r['id'] as int,
      nama = r['nama_blok'] as String,
      luas = (r['luas_hektar'] as num).toDouble(),
      pohon = r['jumlah_pohon'] as int,
      berat = (r['total_berat'] as num).toDouble(),
      masuk = (r['total_pendapatan'] as num).toDouble(),
      keluar = (r['total_pengeluaran'] as num).toDouble();

  final int id;
  final String nama;
  final double luas;
  final int pohon;
  final double berat;
  final double masuk;
  final double keluar;

  double get laba => masuk - keluar;
  double get perHektar => luas > 0 ? berat / luas : 0;
}

/// Nama tanpa kata "Blok" di depan, untuk tempat sempit: "Blok Sungai" jadi "Sungai".
String blokSingkat(String nama) {
  final pendek = nama.replaceFirst(RegExp(r'^blok\s+', caseSensitive: false), '');
  return pendek.isEmpty ? nama : pendek;
}
