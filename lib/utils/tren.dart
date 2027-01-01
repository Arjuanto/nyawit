import 'angka.dart';
import 'tanggal.dart';

/// Pemasukan dan pengeluaran satu bulan, dari `DatabaseHelper.getPendapatanPengeluaranBulanan`.
class BulanTren {
  const BulanTren({required this.tahun, required this.bulan, required this.masuk, required this.keluar});

  BulanTren.dari(Map<String, dynamic> r)
    : tahun = r['tahun'] as int,
      bulan = r['bulan'] as int,
      masuk = r['pendapatan'] as double,
      keluar = r['pengeluaran'] as double;

  final int tahun;
  final int bulan;
  final double masuk;
  final double keluar;

  double get laba => masuk - keluar;
  bool get kosong => masuk == 0 && keluar == 0;
  String get nama => namaBulan[bulan - 1];
}

/// Satu kalimat tentang bulan [b], dibandingkan dengan bulan [lalu] bila ada catatannya.
String kalimatTren(BulanTren b, BulanTren? lalu) {
  if (b.kosong) return 'Belum ada catatan di ${b.nama}.';
  if (lalu != null && !lalu.kosong) {
    final beda = b.laba - lalu.laba;
    if (beda.abs() < 1000) return 'Hasilnya sama dengan ${lalu.nama}.';
    return 'Laba ${beda > 0 ? 'naik' : 'turun'} ${formatRupiahRingkas(beda.abs())} dari ${lalu.nama}.';
  }
  if (b.masuk == 0) return 'Belum ada panen di ${b.nama}.';
  if (b.laba <= 0) return 'Pengeluaran lebih besar dari hasil panen.';
  return 'Dari setiap Rp 100 yang masuk, Rp ${(b.laba / b.masuk * 100).round()} jadi laba.';
}
