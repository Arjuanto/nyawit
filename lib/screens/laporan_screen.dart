import 'package:flutter/material.dart';
import 'package:printing/printing.dart';
import '../services/pdf_service.dart';
import '../theme/tema.dart';
import '../theme/warna.dart';
import '../utils/galat.dart';
import '../utils/tanggal.dart';
import '../widgets/halaman.dart';
import '../widgets/hiasan.dart';
import '../widgets/ikon.dart';
import '../widgets/isian.dart';
import '../widgets/kalender.dart';
import '../widgets/lembar.dart';
import '../widgets/logo.dart';
import '../widgets/tombol.dart';

enum _Jenis {
  ringkasan('Ringkasan', 'Pendapatan, pengeluaran, dan laba tiap blok.', Gambar.berkas, Rona.biru, Color(0xFFCFE2F3)),
  panen('Panen', 'Semua hasil panen per tanggal dan blok.', Gambar.panen, Rona.hijau, Color(0xFFCDEBDB)),
  pengeluaran('Pengeluaran', 'Semua pengeluaran per kategori dan blok.', Gambar.dompet, Rona.kuning, Color(0xFFF8E3B8));

  const _Jenis(this.judul, this.ket, this.ikon, this.rona, this.kertas);
  final String judul;
  final String ket;
  final Gambar ikon;
  final Rona rona;

  /// Warna kotak di gambar contohnya.
  final Color kertas;
}

/// Membuat laporan PDF untuk satu rentang tanggal, lalu membagikannya.
class LaporanScreen extends StatefulWidget {
  const LaporanScreen({super.key});

  @override
  State<LaporanScreen> createState() => _LaporanScreenState();
}

class _LaporanScreenState extends State<LaporanScreen> {
  final _hariIni = hanyaTanggal(DateTime.now());
  late final _pilihan = {
    'Bulan ini': Periode.rentang(DateTime(_hariIni.year, _hariIni.month), _hariIni),
    'Bulan lalu': Periode.bulan(_hariIni.year, _hariIni.month - 1),
    'Tahun ini': Periode.rentang(DateTime(_hariIni.year), _hariIni),
  };
  late Periode _periode = _pilihan['Bulan ini']!;

  /// Pilihan yang menyala, atau -1 untuk tanggal pilihan sendiri. Dicatat terpisah dari
  /// [_periode] karena di bulan Januari "Bulan ini" dan "Tahun ini" sama persis.
  int _ruas = 0;
  _Jenis _jenis = _Jenis.ringkasan;

  DateTime get _dari => _periode.dari!;
  DateTime get _sampai => _periode.sampai!;

  Future<void> _pilihDari() async {
    final t = await pilihTanggal(context, _dari, aksi: 'Mulai');
    if (t != null) _pakai(Periode.rentang(t, t.isAfter(_sampai) ? t : _sampai));
  }

  Future<void> _pilihSampai() async {
    final t = await pilihTanggal(context, _sampai, aksi: 'Sampai');
    if (t != null) _pakai(Periode.rentang(t.isBefore(_dari) ? t : _dari, t));
  }

  void _pakai(Periode periode, {int ruas = -1}) => setState(() {
    _periode = periode;
    _ruas = ruas;
  });

  /// Builds the PDF and opens the system share sheet (save to Files/Drive, WhatsApp, print).
  /// Writing to /storage/emulated/0/Download directly fails on Android 11+.
  Future<void> _buat() async {
    String kode(DateTime t) => t.toIso8601String().substring(0, 10).replaceAll('-', '');
    final bytes = await tunggu(context, 'Gagal membuat laporan', () async {
      final pdf = PdfService.instance;
      final doc = await switch (_jenis) {
        _Jenis.ringkasan => pdf.generateLaporanRingkasan(dari: _dari, sampai: _sampai),
        _Jenis.panen => pdf.generateLaporanPanen(dari: _dari, sampai: _sampai),
        _Jenis.pengeluaran => pdf.generateLaporanPengeluaran(dari: _dari, sampai: _sampai),
      };
      return doc.save();
    });
    if (bytes == null) return;
    try {
      await Printing.sharePdf(bytes: bytes, filename: 'laporan_${_jenis.name}_${kode(_dari)}-${kode(_sampai)}.pdf');
    } catch (e) {
      if (mounted) pesan(context, 'Gagal membagikan laporan: ${pesanGalat(e)}', galat: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final w = context.warna;
    return Scaffold(
      appBar: kepalaLayar(context, 'Laporan PDF'),
      body: DuaLapis(
        atas: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 22),
          child: Column(
            spacing: 14,
            children: [
              Ruas(
                pilihan: _pilihan.keys.toList(),
                aktif: _ruas,
                ukuranHuruf: 15,
                onPilih: (i) => _pakai(_pilihan.values.elementAt(i), ruas: i),
              ),
              KotakRentang(
                dari: tanggalPendek(_dari),
                sampai: tanggalPendek(_sampai),
                onDari: _pilihDari,
                onSampai: _pilihSampai,
              ),
            ],
          ),
        ),
        bawah: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const JudulBagian('Isi laporan'),
            const SizedBox(height: 16),
            Row(spacing: 10, children: [for (final j in _Jenis.values) Expanded(child: _pilihJenis(j))]),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: w.kartu, borderRadius: BorderRadius.circular(24)),
              child: Row(
                spacing: 18,
                children: [
                  _Kertas(_jenis.kertas),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 6,
                      children: [
                        Text(
                          'Laporan ${_jenis.judul}',
                          style: huruf(18, berat: tebal, warna: w.tinta, tinggi: 1.3),
                        ),
                        Text(_jenis.ket, style: huruf(15, warna: w.redup, tinggi: 1.45)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            const Spacer(),
            Tombol('Buat dan bagikan PDF', ikon: Gambar.bagikan, onTap: _buat),
            const SizedBox(height: 10),
            Text(
              'Bisa disimpan, dicetak, atau dikirim lewat WhatsApp',
              textAlign: TextAlign.center,
              style: huruf(14, warna: w.redup),
            ),
          ],
        ),
      ),
    );
  }

  Widget _pilihJenis(_Jenis j) {
    final w = context.warna;
    return Ketuk(
      onTap: () => setState(() => _jenis = j),
      dipilih: j == _jenis,
      latar: w.kartu,
      garis: BorderSide(color: j == _jenis ? w.isi : Colors.transparent, width: 2.5),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(6, 17, 6, 16),
        child: Column(
          spacing: 9,
          children: [
            BulatIkon(j.ikon, rona: j.rona, ukuran: 50),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                j.judul,
                style: huruf(15, berat: sedang, warna: w.tinta),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Gambar kecil selembar laporan. Kertas selalu putih, juga di mode gelap.
class _Kertas extends StatelessWidget {
  const _Kertas(this.warna);
  final Color warna;

  static const _garis = [(5, 2), (4, 3), (6, 2), (5, 3), (4, 2)];

  @override
  Widget build(BuildContext context) {
    Widget blok(double tinggi, double sudut, Color warna, {double? lebar}) => Container(
      width: lebar,
      height: tinggi,
      decoration: BoxDecoration(color: warna, borderRadius: BorderRadius.circular(sudut)),
    );
    const tinta = Color(0xFF10201A);
    return ExcludeSemantics(
      child: Container(
        width: 130,
        height: 184,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
          boxShadow: const [BoxShadow(color: Color(0x2E10201A), blurRadius: 14, offset: Offset(0, 3))],
        ),
        child: Column(
          spacing: 11,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                blok(8, 4, tinta, lebar: 46),
                const CustomPaint(
                  size: Size.square(18),
                  painter: PelukisLogo(daun: Color(0xFF0B7A4B), batang: tinta, alas: Colors.white),
                ),
              ],
            ),
            Row(spacing: 5, children: [for (var i = 0; i < 3; i++) Expanded(child: blok(20, 4, warna))]),
            for (final (kiri, kanan) in _garis)
              Row(
                spacing: 6,
                children: [
                  Expanded(flex: kiri, child: blok(5, 3, const Color(0xFFDCE3DF))),
                  Expanded(flex: kanan, child: blok(5, 3, const Color(0xFFDCE3DF))),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
