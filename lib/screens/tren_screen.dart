import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../database/database_helper.dart';
import '../models/kategori.dart';
import '../models/saringan.dart';
import '../theme/tema.dart';
import '../theme/warna.dart';
import '../utils/angka.dart';
import '../utils/ikut_data.dart';
import '../utils/tanggal.dart';
import '../utils/tren.dart';
import '../widgets/halaman.dart';
import '../widgets/hiasan.dart';
import '../widgets/ikon.dart';
import '../widgets/tombol.dart';
import 'grafik_blok_screen.dart';

/// Pemasukan dan pengeluaran enam bulan terakhir. Ketuk satu bulan untuk rinciannya.
class TrenScreen extends StatefulWidget {
  const TrenScreen({super.key});

  @override
  State<TrenScreen> createState() => _TrenScreenState();
}

class _TrenScreenState extends State<TrenScreen> with IkutData {
  List<BulanTren>? _bulan;

  /// Pengeluaran terbesar di tiap bulan, paling banyak tiga.
  List<List<(String, double)>> _terbesar = [];
  int? _pilih;

  @override
  Future<void> muat() async {
    final db = DatabaseHelper.instance;
    final bulan = [for (final r in await db.getPendapatanPengeluaranBulanan(6)) BulanTren.dari(r)];
    final terbesar = [
      for (final b in bulan)
        [
          for (final r in (await db.getPengeluaranPerKategori(
            dari: Periode.bulan(b.tahun, b.bulan).batasDari,
            sampai: Periode.bulan(b.tahun, b.bulan).batasSampai,
          )).take(3))
            (r['kategori'] as String, (r['total'] as num).toDouble()),
        ],
    ];
    if (!mounted) return;
    setState(() {
      _bulan = bulan;
      _terbesar = terbesar;
      // Mulai dari bulan yang sedang dilihat di layar lain.
      final aktif = bulan.indexWhere((b) => Periode.bulan(b.tahun, b.bulan) == periodeAktif.value);
      _pilih ??= aktif < 0 ? bulan.length - 1 : aktif;
    });
  }

  void _bukaKategori(BulanTren b, String kategori) {
    periodeAktif.value = Periode.bulan(b.tahun, b.bulan);
    saringanPengeluaran.value = Saringan(kategori: kategori);
    tabAktif.value = Halaman.pengeluaran;
    Navigator.popUntil(context, (r) => r.isFirst);
  }

  @override
  Widget build(BuildContext context) =>
      Scaffold(appBar: kepalaLayar(context, 'Tren 6 bulan'), body: _bulan == null ? null : _isi(_bulan!, _pilih!));

  Widget _isi(List<BulanTren> bulan, int pilih) {
    final w = context.warna;
    final b = bulan[pilih];
    return DuaLapis(
      atas: Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
        child: Column(
          spacing: 22,
          children: [
            Row(
              spacing: 12,
              children: [
                Expanded(child: _jumlah(Gambar.naik, Rona.hijau, 'Masuk', b.masuk, w.hijau)),
                Expanded(child: _jumlah(Gambar.turun, Rona.merah, 'Keluar', b.keluar, w.merah)),
              ],
            ),
            _grafik(bulan, pilih),
          ],
        ),
      ),
      bawah: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            spacing: 12,
            children: [
              Expanded(
                child: Text(
                  '${b.laba < 0 ? 'Rugi' : 'Laba'} ${b.nama}',
                  style: huruf(17, berat: tebal, warna: w.tinta),
                ),
              ),
              Text(
                formatRupiahRingkas(b.laba.abs()),
                style: huruf(20, berat: tebal, warna: b.laba < 0 ? w.merah : w.tinta),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(color: w.kartu, borderRadius: BorderRadius.circular(20)),
            child: Row(
              spacing: 12,
              children: [
                const BulatIkon(Gambar.lampu, rona: Rona.kuning, ukuran: 42),
                Expanded(
                  child: Text(kalimatTren(b, pilih == 0 ? null : bulan[pilih - 1]), style: huruf(15, warna: w.tinta)),
                ),
              ],
            ),
          ),
          if (_terbesar[pilih].isNotEmpty) ...[
            const SizedBox(height: 20),
            const JudulBagian('Pengeluaran terbesar'),
            const SizedBox(height: 16),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 10,
                children: [
                  for (final (k, total) in _terbesar[pilih]) Expanded(child: _kategori(b, k, total)),
                  // Kotak tidak melebar bila kategorinya kurang dari tiga.
                  for (var i = _terbesar[pilih].length; i < 3; i++) const Spacer(),
                ],
              ),
            ),
          ],
          const SizedBox(height: 20),
          const Spacer(),
          Tombol(
            'Bandingkan tiap blok',
            jenis: JenisTombol.kartu,
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const GrafikBlokScreen())),
          ),
        ],
      ),
    );
  }

  Widget _jumlah(Gambar ikon, Rona rona, String label, double nilai, Color warna) => Row(
    spacing: 10,
    children: [
      BulatIkon(ikon, rona: rona, ukuran: 42),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: huruf(14, warna: context.warna.redup)),
            AngkaBesar(formatRupiahRingkas(nilai), ukuran: 18, warna: warna),
          ],
        ),
      ),
    ],
  );

  Widget _grafik(List<BulanTren> bulan, int pilih) {
    final w = context.warna;
    const tinggi = 201.0;
    final puncak = bulan.fold(0.0, (m, b) => math.max(m, math.max(b.masuk, b.keluar)));
    Widget batang(double nilai, Color warna) => Container(
      width: 13,
      // Nilai kecil tetap terlihat sebagai titik.
      height: nilai <= 0 || puncak == 0 ? 0 : math.max(13, nilai / puncak * tinggi),
      decoration: BoxDecoration(color: warna, borderRadius: BorderRadius.circular(7)),
    );
    return CustomPaint(
      painter: _GarisDatar(w.garis),
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.2,
        child: Row(
          children: [
            for (final (i, b) in bulan.indexed)
              Expanded(
                child: Ketuk(
                  onTap: () => setState(() => _pilih = i),
                  dipilih: i == pilih,
                  label:
                      '${b.nama} ${b.tahun}, masuk ${formatRupiahRingkas(b.masuk)}, keluar ${formatRupiahRingkas(b.keluar)}',
                  sudut: 14,
                  child: SizedBox(
                    height: 250,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      spacing: 12,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          spacing: 3,
                          children: [
                            batang(b.masuk, i == pilih ? w.isi : w.mati),
                            batang(b.keluar, i == pilih ? w.keluar : w.matiMuda),
                          ],
                        ),
                        Text(
                          bulanSingkat(b.bulan),
                          style: huruf(
                            14,
                            berat: i == pilih ? tebal : FontWeight.w400,
                            warna: i == pilih ? w.tinta : w.redup,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _kategori(BulanTren b, String kategori, double total) {
    final w = context.warna;
    final (gambar, rona) = gayaKategori(kategori);
    return Ketuk(
      onTap: () => _bukaKategori(b, kategori),
      latar: w.kartu,
      sudut: 20,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 16),
        child: Column(
          children: [
            BulatIkon(gambar, rona: rona, ukuran: 48),
            const SizedBox(height: 8),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(kategoriSingkat(kategori), style: huruf(14, warna: w.redup)),
            ),
            AngkaBesar(formatRupiahRingkas(total).substring(3), ukuran: 16),
          ],
        ),
      ),
    );
  }
}

/// Garis tipis mendatar di belakang grafik.
class _GarisDatar extends CustomPainter {
  const _GarisDatar(this.warna);
  final Color warna;

  @override
  void paint(Canvas canvas, Size size) {
    final cat = Paint()..color = warna;
    for (var y = 0.0; y < size.height; y += 52) {
      canvas.drawRect(Rect.fromLTWH(0, y, size.width, 1), cat);
    }
  }

  @override
  bool shouldRepaint(_GarisDatar lama) => lama.warna != warna;
}
