import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../database/database_helper.dart';
import '../models/ringkasan_blok.dart';
import '../theme/tema.dart';
import '../theme/warna.dart';
import '../utils/angka.dart';
import '../utils/ikut_data.dart';
import '../widgets/halaman.dart';
import '../widgets/hiasan.dart';
import '../widgets/ikon.dart';
import '../widgets/kalender.dart';
import '../widgets/pilih_blok.dart';
import '../widgets/tombol.dart';
import 'blok_form_screen.dart';
import 'detail_blok_screen.dart';

/// Yang dibandingkan antar blok.
enum _Ukuran {
  laba('Laba'),
  perHektar('Per hektar'),
  berat('Berat'),
  masuk('Masuk'),
  keluar('Keluar');

  const _Ukuran(this.label);
  final String label;

  double dari(RingkasanBlok b) => switch (this) {
    laba => b.laba,
    perHektar => b.perHektar,
    berat => b.berat,
    masuk => b.masuk,
    keluar => b.keluar,
  };

  String tulis(double v) =>
      this == perHektar || this == berat ? '${formatAngka(v.roundToDouble())} kg' : formatRupiah(v);
}

/// Membandingkan semua blok dalam satu periode.
class GrafikBlokScreen extends StatefulWidget {
  const GrafikBlokScreen({super.key});

  @override
  State<GrafikBlokScreen> createState() => _GrafikBlokScreenState();
}

class _GrafikBlokScreenState extends State<GrafikBlokScreen> with IkutData {
  List<RingkasanBlok>? _blok;

  /// Pengeluaran yang tidak terikat blok mana pun.
  double _umum = 0;
  _Ukuran _ukuran = _Ukuran.laba;
  int? _pilih;

  @override
  Future<void> muat() async {
    final db = DatabaseHelper.instance;
    final p = periodeAktif.value;
    final blok = (await db.getRingkasanPerBlok(
      dari: p.batasDari,
      sampai: p.batasSampai,
    )).map(RingkasanBlok.new).toList();
    final keluar = await db.getTotalPengeluaran(dari: p.batasDari, sampai: p.batasSampai);
    if (!mounted) return;
    setState(() {
      _blok = blok;
      _umum = keluar - blok.fold(0.0, (j, b) => j + b.keluar);
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: kepalaLayar(context, 'Bandingkan blok'),
    body: switch (_blok) {
      null => null,
      [] => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(28, 0, 28, 28),
          child: Hampa(
            ikon: Gambar.peta,
            judul: 'Belum ada blok',
            isi: 'Tambah blok kebunmu dulu, lalu hasilnya bisa dibandingkan di sini.',
            aksi: 'Tambah blok',
            onAksi: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const BlokFormScreen())),
          ),
        ),
      ),
      final blok => _isi(blok),
    },
  );

  Widget _isi(List<RingkasanBlok> blok) {
    final w = context.warna;
    final urut = [...blok]..sort((a, b) => _ukuran.dari(b).compareTo(_ukuran.dari(a)));
    final puncak = urut.fold(0.0, (m, b) => math.max(m, _ukuran.dari(b).abs()));
    final x = urut.where((b) => b.id == _pilih).firstOrNull ?? urut.first;
    return DuaLapis(
      atas: Padding(
        padding: const EdgeInsets.only(top: 14, bottom: 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                spacing: 8,
                children: [
                  for (final u in _Ukuran.values)
                    Cip(u.label, aktif: u == _ukuran, onTap: () => setState(() => _ukuran = u)),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final b in urut) _baris(b, puncak, dipilih: b == x),
                  const SizedBox(height: 6),
                  Text(_catatan, style: huruf(14, warna: w.redup)),
                  const Align(alignment: Alignment.centerLeft, child: TeksPeriode()),
                ],
              ),
            ),
          ],
        ),
      ),
      bawah: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            spacing: 12,
            children: [
              BulatBlok(x.id, ukuran: 50),
              Expanded(child: JudulBagian(x.nama, ket: ukuranBlok(x.luas, x.pohon))),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            spacing: 10,
            children: [
              _kotak('Masuk', formatRupiah(x.masuk), w.hijau),
              _kotak('Keluar', formatRupiah(x.keluar), w.merah),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            spacing: 10,
            children: [
              _kotak('Panen', '${formatAngka(x.berat)} kg', w.tinta),
              _kotak('Per hektar', '${formatAngka(x.perHektar.roundToDouble())} kg', w.tinta),
            ],
          ),
          const SizedBox(height: 18),
          const Spacer(),
          Tombol('Buka ${x.nama}', jenis: JenisTombol.kartu, onTap: () => bukaDetailBlok(context, x.id)),
        ],
      ),
    );
  }

  String get _catatan => switch (_ukuran) {
    _Ukuran.laba || _Ukuran.keluar when _umum > 0 => 'Biaya umum ${formatRupiah(_umum)} tidak dibagi ke blok.',
    _Ukuran.perHektar => 'Berat panen dibagi luas, jadi blok kecil bisa dibandingkan.',
    _ => 'Ketuk blok untuk melihat rinciannya.',
  };

  Widget _baris(RingkasanBlok b, double puncak, {required bool dipilih}) {
    final w = context.warna;
    final nilai = _ukuran.dari(b);
    final warna = !dipilih
        ? w.mati
        : nilai < 0 || _ukuran == _Ukuran.keluar
        ? w.keluar
        : w.isi;
    return Ketuk(
      onTap: () => setState(() => _pilih = b.id),
      dipilih: dipilih,
      sudut: 14,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 11),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 8,
          children: [
            Row(
              spacing: 12,
              children: [
                Expanded(
                  child: Text(
                    b.nama,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: huruf(16, berat: dipilih ? tebal : FontWeight.w400, warna: w.tinta),
                  ),
                ),
                Text(
                  _ukuran.tulis(nilai),
                  style: huruf(17, berat: tebal, warna: nilai < 0 ? w.merah : w.tinta),
                ),
              ],
            ),
            Container(
              height: 16,
              alignment: Alignment.centerLeft,
              decoration: BoxDecoration(color: w.lembaran, borderRadius: BorderRadius.circular(8)),
              child: FractionallySizedBox(
                widthFactor: nilai == 0 || puncak == 0 ? 0 : math.max(0.05, nilai.abs() / puncak),
                child: DecoratedBox(
                  decoration: BoxDecoration(color: warna, borderRadius: BorderRadius.circular(8)),
                  child: const SizedBox.expand(),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _kotak(String label, String nilai, Color warna) {
    final w = context.warna;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        decoration: BoxDecoration(color: w.kartu, borderRadius: BorderRadius.circular(20)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: huruf(14, warna: w.redup)),
            AngkaBesar(nilai, ukuran: 18, warna: warna),
          ],
        ),
      ),
    );
  }
}
