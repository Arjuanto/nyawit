import 'catatan.dart';

/// Cara mengurutkan daftar catatan.
enum Urutan {
  terbaru,
  terlama,
  beratTurun,
  beratNaik,
  nilaiTurun,
  nilaiNaik,
  kategori;

  /// Urutan waktu ditampilkan berkelompok per tanggal, yang lain tidak.
  bool get perTanggal => this == terbaru || this == terlama;

  int bandingkan(Catatan a, Catatan b) {
    final beda = switch (this) {
      terbaru => 0,
      terlama => a.tanggal.compareTo(b.tanggal),
      beratTurun => b.panen!.beratKg.compareTo(a.panen!.beratKg),
      beratNaik => a.panen!.beratKg.compareTo(b.panen!.beratKg),
      nilaiTurun => b.nilai.compareTo(a.nilai),
      nilaiNaik => a.nilai.compareTo(b.nilai),
      kategori => a.pengeluaran!.kategori.compareTo(b.pengeluaran!.kategori),
    };
    return beda != 0 ? beda : Catatan.terbaru(a, b);
  }
}

const urutanPanen = {
  'Terbaru': Urutan.terbaru,
  'Terlama': Urutan.terlama,
  'Berat terbanyak': Urutan.beratTurun,
  'Berat tersedikit': Urutan.beratNaik,
  'Total tertinggi': Urutan.nilaiTurun,
  'Total terendah': Urutan.nilaiNaik,
};

const urutanPengeluaran = {
  'Terbaru': Urutan.terbaru,
  'Terlama': Urutan.terlama,
  'Jumlah terbesar': Urutan.nilaiTurun,
  'Jumlah terkecil': Urutan.nilaiNaik,
  'Kategori A-Z': Urutan.kategori,
};

/// Saringan daftar panen atau pengeluaran, di luar periode.
class Saringan {
  const Saringan({this.blok, this.kategori, this.urutan = Urutan.terbaru});

  /// Kosong: semua blok. `(null,)`: pengeluaran umum. `(3,)`: blok dengan id 3.
  final (int?,)? blok;
  final String? kategori;
  final Urutan urutan;

  /// Ada yang disembunyikan oleh saringan ini.
  bool get aktif => blok != null || kategori != null;

  bool cocok(Catatan c) =>
      (blok == null || blok!.$1 == c.blokId) && (kategori == null || kategori == c.pengeluaran?.kategori);

  List<Catatan> terapkan(Iterable<Catatan> semua) => semua.where(cocok).toList()..sort(urutan.bandingkan);
}
