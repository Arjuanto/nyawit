import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../database/database_helper.dart';
import '../models/catatan.dart';
import '../models/ringkasan_blok.dart';
import '../theme/tema.dart';
import '../theme/warna.dart';
import '../utils/angka.dart';
import '../utils/ikut_data.dart';
import '../utils/tanggal.dart';
import '../utils/tren.dart';
import '../widgets/halaman.dart';
import '../widgets/hiasan.dart';
import '../widgets/ikon.dart';
import '../widgets/kalender.dart';
import '../widgets/logo.dart';
import '../widgets/tombol.dart';
import '../widgets/transaksi_card.dart';
import 'backup_screen.dart';
import 'blok_form_screen.dart';
import 'cari_screen.dart';
import 'catat_screen.dart';
import 'detail_blok_screen.dart';
import 'grafik_blok_screen.dart';
import 'lainnya_screen.dart';
import 'tren_screen.dart';

typedef _Isi = ({double masuk, double keluar, List<RingkasanBlok> blok, List<BulanTren> tren, List<Catatan> catatan});

/// Tab Beranda: laba, tren singkat, panen tiap blok, dan catatan terbaru.
class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> with IkutData {
  _Isi? _isi;

  @override
  Future<void> muat() async {
    final db = DatabaseHelper.instance;
    final p = periodeAktif.value;
    final isi = (
      masuk: await db.getTotalPendapatan(dari: p.batasDari, sampai: p.batasSampai),
      keluar: await db.getTotalPengeluaran(dari: p.batasDari, sampai: p.batasSampai),
      blok: (await db.getRingkasanPerBlok(dari: p.batasDari, sampai: p.batasSampai)).map(RingkasanBlok.new).toList(),
      tren: [for (final r in await db.getPendapatanPengeluaranBulanan(6)) BulanTren.dari(r)],
      catatan: await db.getCatatan(),
    );
    if (mounted) setState(() => _isi = isi);
  }

  void _buka(Widget layar) => Navigator.push(context, MaterialPageRoute(builder: (_) => layar));

  @override
  Widget build(BuildContext context) => switch (_isi) {
    null => ColoredBox(color: context.warna.dasar, child: const SizedBox.expand()),
    final isi when isi.catatan.isEmpty => _mulai(adaBlok: isi.blok.isNotEmpty),
    final isi => _ringkasan(isi),
  };

  Widget _kepala({required bool denganPeriode}) {
    final w = context.warna;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 12, 0),
      child: Row(
        children: [
          const LogoBulat(),
          const SizedBox(width: 12),
          Expanded(
            child: Semantics(
              header: true,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  'Nyawit',
                  style: huruf(18, berat: tebal, warna: w.tinta),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          if (denganPeriode)
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.5),
              child: Pil(periodeAktif.value.label, latar: w.lembaran, onTap: () => pilihPeriode(context)),
            ),
          const SizedBox(width: 8),
          TombolIkon(Gambar.menu, label: 'Menu lainnya', onTap: () => _buka(const LainnyaScreen())),
        ],
      ),
    );
  }

  /// Sebelum ada satu catatan pun: langkah memulai, bukan angka nol di mana-mana.
  Widget _mulai({required bool adaBlok}) {
    final w = context.warna;
    return DuaLapis(
      kepala: _kepala(denganPeriode: false),
      atas: Padding(
        padding: const EdgeInsets.fromLTRB(20, 22, 20, 26),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Laba bersih', style: huruf(15, warna: w.redup)),
            const AngkaBesar('Rp 0', ukuran: 44),
            const SizedBox(height: 10),
            Text(
              'Angkanya terisi sendiri setelah kamu mencatat panen dan pengeluaran.',
              style: huruf(16, warna: w.redup, tinggi: 1.5),
            ),
          ],
        ),
      ),
      jarak: const EdgeInsets.fromLTRB(16, 24, 16, 20),
      bawah: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Semantics(
              header: true,
              child: Text(
                'Mulai dari sini',
                style: huruf(19, berat: tebal, warna: w.tinta),
              ),
            ),
          ),
          const SizedBox(height: 16),
          _Langkah(
            nomor: 1,
            judul: 'Tambah blok',
            ket: 'Nama, luas, dan jumlah pohon',
            sekarang: !adaBlok,
            selesai: adaBlok,
            onTap: () => _buka(const BlokFormScreen()),
          ),
          _Langkah(
            nomor: 2,
            judul: 'Catat panen',
            ket: adaBlok ? 'Berat dan harga, langsung terhitung' : 'Bisa setelah ada satu blok',
            sekarang: adaBlok,
            onTap: adaBlok ? () => catatBaru(context) : null,
          ),
          _Langkah(
            nomor: 3,
            judul: 'Catat pengeluaran',
            ket: 'Pupuk, upah, BBM, dan lainnya',
            onTap: () => catatBaru(context, pengeluaran: true),
          ),
          const SizedBox(height: 8),
          Tombol(
            'Pulihkan data dari HP lama',
            jenis: JenisTombol.kartu,
            ikon: Gambar.urungkan,
            onTap: () => pulihkanDariFile(context),
          ),
        ],
      ),
    );
  }

  Widget _ringkasan(_Isi isi) {
    final w = context.warna;
    final p = periodeAktif.value;
    final laba = isi.masuk - isi.keluar;
    final berat = isi.blok.fold(0.0, (j, b) => j + b.berat);
    return DuaLapis(
      kepala: _kepala(denganPeriode: true),
      atas: Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(laba < 0 ? 'Rugi bersih' : 'Laba bersih', style: huruf(15, warna: w.redup)),
            Align(
              alignment: Alignment.centerLeft,
              child: AngkaBesar(formatRupiah(laba.abs()), ukuran: 44, warna: laba < 0 ? w.merah : null),
            ),
            const SizedBox(height: 18),
            _trenSingkat(isi),
            const SizedBox(height: 18),
            _kartuPanen(berat),
          ],
        ),
      ),
      jarak: EdgeInsets.zero,
      bawah: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _panenTiapBlok(isi.blok, berat),
          Expanded(
            child: Container(
              padding: const EdgeInsets.fromLTRB(20, 10, 8, 14), // kanan 8: ikon cari rata dengan tepi baris
              decoration: lembaranPutih(w),
              child: _terbaru(isi.catatan.where((c) => p.memuat(c.tanggal)).take(4).toList()),
            ),
          ),
        ],
      ),
    );
  }

  Widget _trenSingkat(_Isi isi) {
    final w = context.warna;
    final puncak = isi.tren.fold(1.0, (m, b) => math.max(m, math.max(b.masuk, b.keluar)));
    Widget jumlah(Gambar ikon, Color warna, double nilai) => Row(
      spacing: 8,
      children: [
        Ikon(ikon, ukuran: 18, warna: warna, tebal: 2.4),
        Flexible(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              formatRupiah(nilai),
              style: huruf(16, berat: sedang, warna: w.tinta),
            ),
          ),
        ),
      ],
    );
    Widget batang(double nilai, Color warna) => Container(
      width: 5,
      height: math.max(5, nilai / puncak * 58),
      decoration: BoxDecoration(color: nilai > 0 ? warna : w.mati, borderRadius: BorderRadius.circular(3)),
    );
    return Ketuk(
      onTap: () => _buka(const TrenScreen()),
      label: 'Masuk ${formatRupiah(isi.masuk)}, keluar ${formatRupiah(isi.keluar)}. Lihat tren 6 bulan',
      sudut: 14,
      child: SizedBox(
        height: 60,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                spacing: 8,
                children: [
                  Flexible(child: jumlah(Gambar.naik, w.hijau, isi.masuk)),
                  Flexible(child: jumlah(Gambar.turun, w.merah, isi.keluar)),
                ],
              ),
            ),
            const SizedBox(width: 16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              spacing: 10,
              children: [
                for (final b in isi.tren)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    spacing: 2,
                    children: [batang(b.masuk, w.isi), batang(b.keluar, w.keluar)],
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _kartuPanen(double berat) {
    final p = periodeAktif.value;
    return Ketuk(
      onTap: () => tabAktif.value = Halaman.panen,
      sudut: 22,
      potong: true,
      child: HiasPelepah(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Container(
              padding: const EdgeInsets.fromLTRB(14, 8, 14, 10),
              decoration: BoxDecoration(color: Warna.hutan, borderRadius: BorderRadius.circular(14)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    p.bulanIni() ? 'Panen bulan ini' : 'Panen ${p.kalimat}',
                    style: huruf(14, warna: Warna.teksHutan),
                  ),
                  AngkaBesar('${formatAngka(berat)} kg', ukuran: 26, warna: Colors.white),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _panenTiapBlok(List<RingkasanBlok> blok, double berat) {
    final w = context.warna;
    final urut = [...blok]..sort((a, b) => b.berat.compareTo(a.berat));
    // Lima cincin selebar layar. Blok yang lebih banyak bisa digeser.
    final lebar = math.max(66.0, (MediaQuery.sizeOf(context).width - 28) / 5);
    Widget kolom({required VoidCallback onTap, required String label, required Widget gambar, required String teks}) =>
        SizedBox(
          width: lebar,
          child: Ketuk(
            onTap: onTap,
            label: label,
            sudut: 18,
            child: Column(
              spacing: 7,
              children: [
                gambar,
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: Text(
                    teks,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.15),
                    style: huruf(13, warna: w.tinta),
                  ),
                ),
              ],
            ),
          ),
        );
    return Padding(
      padding: const EdgeInsets.only(top: 20, bottom: 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 14,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 20, right: 12),
            child: JudulBagian(
              'Panen tiap blok',
              ket: berat > 0
                  ? 'Bagian dari ${formatAngka(berat)} kg'
                  : 'Belum ada panen di ${periodeAktif.value.kalimat}',
              kanan: TombolTeks('Bandingkan', onTap: () => _buka(const GrafikBlokScreen())),
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final b in urut)
                  kolom(
                    onTap: () => bukaDetailBlok(context, b.id),
                    label: '${b.nama}, ${berat > 0 ? (b.berat / berat * 100).round() : 0}% dari panen',
                    gambar: Cincin(
                      ukuran: 58,
                      tebal: 4,
                      bagian: berat > 0 ? b.berat / berat : 0,
                      child: Text(
                        '${berat > 0 ? (b.berat / berat * 100).round() : 0}%',
                        textScaler: TextScaler.noScaling,
                        style: huruf(15, berat: tebal, warna: w.tinta),
                      ),
                    ),
                    teks: blokSingkat(b.nama),
                  ),
                kolom(
                  onTap: () => _buka(const BlokFormScreen()),
                  label: 'Tambah blok',
                  gambar: Container(
                    width: 58,
                    height: 58,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: w.kartu, shape: BoxShape.circle),
                    child: Ikon(Gambar.tambah, ukuran: 26, warna: w.hijau, tebal: 2.2),
                  ),
                  teks: 'Tambah',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _terbaru(List<Catatan> catatan) {
    final w = context.warna;
    final p = periodeAktif.value;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Padding(padding: EdgeInsets.only(right: 12), child: Gagang()),
        JudulBagian(
          'Catatan terbaru',
          kanan: TombolIkon(Gambar.cari, label: 'Cari catatan', onTap: () => bukaCari(context)),
        ),
        if (catatan.isEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(0, 24, 12, 24),
            child: Text(
              'Belum ada catatan di ${p.kalimat}.',
              textAlign: TextAlign.center,
              style: huruf(16, warna: w.redup),
            ),
          ),
        for (final c in catatan)
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: BarisCatatan(
              c,
              ket: '${c.namaBlok}, ${p.satuBulan ? tanggalSingkat(c.tanggal) : tanggalRingkas(c.tanggal)}',
              ketNominal: c.panen != null ? '${formatAngka(c.panen!.beratKg)} kg' : '',
              onTap: () => ubahCatatan(context, c),
            ),
          ),
      ],
    );
  }
}

/// Satu langkah memulai. Tidak bisa diketuk bila [onTap] kosong.
class _Langkah extends StatelessWidget {
  const _Langkah({
    required this.nomor,
    required this.judul,
    required this.ket,
    required this.onTap,
    this.sekarang = false,
    this.selesai = false,
  });

  final int nomor;
  final String judul;
  final String ket;
  final VoidCallback? onTap;
  final bool sekarang;
  final bool selesai;

  @override
  Widget build(BuildContext context) {
    final w = context.warna;
    final (latarSelesai, isiSelesai) = w.rona(Rona.hijau);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Ketuk(
        onTap: onTap,
        latar: w.kartu,
        sudut: 22,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
          child: Row(
            spacing: 14,
            children: [
              Container(
                width: 46,
                height: 46,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: selesai
                      ? latarSelesai
                      : sekarang
                      ? w.isi
                      : w.kolom,
                  shape: BoxShape.circle,
                ),
                child: selesai
                    ? Ikon(Gambar.centang, ukuran: 22, warna: isiSelesai, tebal: 2.2)
                    : Text(
                        '$nomor',
                        style: huruf(18, berat: tebal, warna: sekarang ? w.diIsi : w.redup),
                      ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      judul,
                      style: huruf(17, berat: sedang, warna: w.tinta),
                    ),
                    Text(ket, style: huruf(14, warna: w.redup)),
                  ],
                ),
              ),
              if (onTap != null) Ikon(Gambar.kanan, ukuran: 20, warna: w.redup, tebal: 2),
            ],
          ),
        ),
      ),
    );
  }
}
