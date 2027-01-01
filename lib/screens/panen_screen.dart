import 'package:flutter/material.dart';
import '../database/database_helper.dart';
import '../models/blok.dart';
import '../models/catatan.dart';
import '../theme/warna.dart';
import '../utils/angka.dart';
import '../utils/ikut_data.dart';
import '../utils/tanggal.dart';
import '../widgets/halaman.dart';
import '../widgets/ikon.dart';
import '../widgets/saring.dart';
import '../widgets/tombol.dart';
import '../widgets/transaksi_card.dart';
import 'cari_screen.dart';
import 'catat_screen.dart';

/// Tab Panen: total berat dan pendapatan, lalu semua panen per tanggal.
class PanenScreen extends StatefulWidget {
  const PanenScreen({super.key});

  @override
  State<PanenScreen> createState() => _PanenScreenState();
}

class _PanenScreenState extends State<PanenScreen> with IkutData {
  List<Catatan>? _semua;
  List<Blok> _blok = [];

  @override
  Listenable get ikut => saringanPanen;

  @override
  Future<void> muat() async {
    final semua = await DatabaseHelper.instance.getCatatan(pengeluaran: false);
    final blok = await DatabaseHelper.instance.getAllBlok();
    if (!mounted) return;
    setState(() {
      _semua = semua;
      _blok = blok;
    });
  }

  void _saring() => bukaSaring(context, saringan: saringanPanen, semua: _semua!, blok: _blok, pengeluaran: false);

  @override
  Widget build(BuildContext context) {
    final w = context.warna;
    final semua = _semua;
    if (semua == null) return ColoredBox(color: w.lembaran, child: const SizedBox.expand());
    if (semua.isEmpty) {
      return DuaLapis(
        terbalik: true,
        kepala: const KepalaTab('Hasil Panen'),
        atas: const SizedBox(height: 20),
        jarak: const EdgeInsets.fromLTRB(28, 0, 28, 28),
        bawah: Hampa(
          ikon: Gambar.panen,
          judul: 'Belum ada panen',
          isi: 'Catat berat timbangannya, pendapatannya langsung terhitung.',
          aksi: 'Catat panen',
          onAksi: () => catatBaru(context),
        ),
      );
    }

    final saringan = saringanPanen.value;
    final panen = saringan.terapkan(semua.where((c) => periodeAktif.value.memuat(c.tanggal)));
    final berat = panen.fold(0.0, (j, c) => j + c.panen!.beratKg);
    return DuaLapis(
      terbalik: true,
      kepala: KepalaTab(
        'Hasil Panen',
        aksi: [
          TombolIkon(Gambar.cari, label: 'Cari catatan', onTap: () => bukaCari(context)),
          TombolIkon(Gambar.saring, label: 'Saring dan urutkan', onTap: _saring),
        ],
      ),
      atas: Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 18,
          children: [
            PilSaringan(saringan: saringan, blok: _blok, onSaring: _saring),
            DuaAngka(
              kiri: '${formatAngka(berat)} kg',
              ketKiri: '${panen.length} kali timbang',
              kanan: formatRupiah(panen.fold(0.0, (j, c) => j + c.nilai)),
              ketKanan: 'pendapatan',
              warnaKanan: w.hijau,
            ),
          ],
        ),
      ),
      jarak: panen.isEmpty ? const EdgeInsets.fromLTRB(28, 0, 28, 28) : const EdgeInsets.fromLTRB(20, 0, 20, 20),
      bawah: panen.isEmpty ? TidakCocok('panen', saringan: saringanPanen) : null,
      daftar: panen.isEmpty
          ? null
          : saringan.urutan.perTanggal
          ? perTanggal(panen, judul: _judulTanggal, baris: (c) => _baris(c, '${formatAngka(c.panen!.beratKg)} kg'))
          : [
              const SizedBox(height: 8),
              for (final c in panen) _baris(c, '${formatAngka(c.panen!.beratKg)} kg, ${tanggalRingkas(c.tanggal)}'),
            ],
    );
  }

  /// "18 Desember, 5.120 kg, Rp 2.900/kg". Harga ditulis bila sama untuk semua blok hari itu.
  static String _judulTanggal(DateTime tanggal, List<Catatan> isi) {
    final harga = {for (final c in isi) c.panen!.hargaPerKg};
    return [
      judulTanggal(tanggal),
      if (isi.length > 1) '${formatAngka(isi.fold(0.0, (j, c) => j + c.panen!.beratKg))} kg',
      if (harga.length == 1) '${formatRupiah(harga.first)}/kg',
    ].join(', ');
  }

  Widget _baris(Catatan c, String ket) => TransaksiCard(
    ikon: IkonCatatan(c),
    judul: c.namaBlok,
    ket: ket,
    nominal: '+${formatRupiah(c.nilai)}',
    masuk: true,
    onTap: () => ubahCatatan(context, c),
  );
}
