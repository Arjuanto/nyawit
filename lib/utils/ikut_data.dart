import 'package:flutter/widgets.dart';
import '../database/database_helper.dart';
import '../models/saringan.dart';
import 'tanggal.dart';

/// Periode yang sedang dilihat, dipakai bersama oleh semua layar.
final periodeAktif = ValueNotifier<Periode>(Periode.bulan(DateTime.now().year, DateTime.now().month));

/// Tab yang sedang terbuka di layar utama.
final tabAktif = ValueNotifier<Halaman>(Halaman.beranda);

enum Halaman { beranda, blok, panen, pengeluaran }

final saringanPanen = ValueNotifier<Saringan>(const Saringan());
final saringanPengeluaran = ValueNotifier<Saringan>(const Saringan());

/// Bulan terakhir yang ada catatannya. Di awal bulan biasanya belum ada catatan,
/// jadi mulai dari bulan ini akan menampilkan beranda kosong.
Future<Periode> periodeMula({DateTime? sekarang}) async {
  final s = sekarang ?? DateTime.now();
  final lalu =
      (await DatabaseHelper.instance.getCatatan()).where((c) => !c.tanggal.isAfter(s)).firstOrNull?.tanggal ?? s;
  return Periode.bulan(lalu.year, lalu.month);
}

/// Memuat ulang layar setiap kali data atau periode berubah.
mixin IkutData<T extends StatefulWidget> on State<T> {
  late final Listenable _sumber = Listenable.merge([DatabaseHelper.instance.perubahan, periodeAktif, ?ikut]);

  /// Sumber lain yang juga membuat layar ini dimuat ulang.
  Listenable? get ikut => null;

  /// Membaca data lalu memanggil setState. Periksa `mounted` sebelum setState.
  Future<void> muat();

  @override
  void initState() {
    super.initState();
    _sumber.addListener(muat);
    muat();
  }

  @override
  void dispose() {
    _sumber.removeListener(muat);
    super.dispose();
  }
}
