import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../models/blok.dart';
import '../models/catatan.dart';
import '../models/kategori.dart';
import '../models/ringkasan_blok.dart';
import '../models/saringan.dart';
import '../theme/tema.dart';
import '../theme/warna.dart';
import '../utils/ikut_data.dart';
import '../utils/tanggal.dart';
import 'halaman.dart';
import 'ikon.dart';
import 'isian.dart';
import 'kalender.dart';
import 'lembar.dart';
import 'tombol.dart';

/// Pil bulan dan pil blok di atas daftar panen dan pengeluaran.
class PilSaringan extends StatelessWidget {
  const PilSaringan({super.key, required this.saringan, required this.blok, required this.onSaring});

  final Saringan saringan;
  final List<Blok> blok;
  final VoidCallback onSaring;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    runSpacing: 8,
    children: [
      Pil(periodeAktif.value.label, onTap: () => pilihPeriode(context)),
      Pil(switch (saringan.blok) {
        null => 'Semua blok',
        (null,) => 'Umum',
        (final id,) => blok.where((b) => b.id == id).firstOrNull?.namaBlok ?? 'Blok ?',
      }, onTap: onSaring),
    ],
  );
}

/// Membuka lembar saringan. [semua] catatan dari segala waktu, untuk menghitung yang cocok.
Future<void> bukaSaring(
  BuildContext context, {
  required ValueNotifier<Saringan> saringan,
  required List<Catatan> semua,
  required List<Blok> blok,
  required bool pengeluaran,
}) async {
  final hasil = await bukaLembar<(Saringan, Periode)>(
    context,
    (_) => _Saring(awal: saringan.value, semua: semua, blok: blok, pengeluaran: pengeluaran),
  );
  if (hasil == null) return;
  saringan.value = hasil.$1;
  periodeAktif.value = hasil.$2;
}

class _Saring extends StatefulWidget {
  const _Saring({required this.awal, required this.semua, required this.blok, required this.pengeluaran});

  final Saringan awal;
  final List<Catatan> semua;
  final List<Blok> blok;
  final bool pengeluaran;

  @override
  State<_Saring> createState() => _SaringState();
}

class _SaringState extends State<_Saring> {
  late (int?,)? _blok = widget.awal.blok;
  late String? _kategori = widget.awal.kategori;
  late Urutan _urutan = widget.awal.urutan;
  Periode _periode = periodeAktif.value;

  final _hariIni = hanyaTanggal(DateTime.now());

  Saringan get _saringan => Saringan(blok: _blok, kategori: _kategori, urutan: _urutan);

  /// "Semua waktu" ditulis sebagai catatan pertama sampai hari ini.
  DateTime get _dari => _periode.dari ?? widget.semua.lastOrNull?.tanggal ?? _hariIni;
  DateTime get _sampai {
    final s = _periode.sampai;
    return s == null || s.isAfter(_hariIni) ? _hariIni : s;
  }

  Future<void> _pilihDari() async {
    final t = await pilihTanggal(context, _dari, aksi: 'Mulai');
    if (t != null) setState(() => _periode = Periode.rentang(t, t.isAfter(_sampai) ? t : _sampai));
  }

  Future<void> _pilihSampai() async {
    final t = await pilihTanggal(context, _sampai, aksi: 'Sampai');
    if (t != null) setState(() => _periode = Periode.rentang(t.isBefore(_dari) ? t : _dari, t));
  }

  Future<void> _hapus() async {
    final mula = await periodeMula();
    if (!mounted) return;
    setState(() {
      _blok = null;
      _kategori = null;
      _urutan = Urutan.terbaru;
      _periode = mula;
    });
  }

  @override
  Widget build(BuildContext context) {
    final jumlah = widget.semua.where((c) => _periode.memuat(c.tanggal) && _saringan.cocok(c)).length;
    return IsiLembar(
      anak: [
        JudulLembar('Saring dan urutkan', kanan: TombolTeks('Hapus saringan', onTap: _hapus)),
        _bagian('Blok', [
          _cip('Semua', _blok == null, () => _blok = null),
          if (widget.pengeluaran) _cip('Umum', _blok == (null,), () => _blok = (null,)),
          for (final b in widget.blok) _cip(blokSingkat(b.namaBlok), _blok == (b.id,), () => _blok = (b.id,)),
        ]),
        if (widget.pengeluaran)
          _bagian('Kategori', [
            _cip('Semua', _kategori == null, () => _kategori = null),
            for (final k in kategoriPengeluaran) _cip(k, _kategori == k, () => _kategori = k),
          ]),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 10,
          children: [
            _judul('Tanggal'),
            KotakRentang(
              dari: tanggalPendek(_dari),
              sampai: tanggalPendek(_sampai),
              onDari: _pilihDari,
              onSampai: _pilihSampai,
            ),
          ],
        ),
        _bagian('Urutkan', [
          for (final MapEntry(key: label, value: u) in (widget.pengeluaran ? urutanPengeluaran : urutanPanen).entries)
            _cip(label, _urutan == u, () => _urutan = u),
        ]),
      ],
      kaki: [Tombol('Lihat $jumlah catatan', onTap: () => Navigator.pop(context, (_saringan, _periode)))],
    );
  }

  Widget _judul(String teks) => Semantics(
    header: true,
    child: Text(
      teks,
      style: huruf(16, berat: tebal, warna: context.warna.tinta),
    ),
  );

  Widget _bagian(String judul, List<Widget> cip) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 10,
    children: [
      _judul(judul),
      Wrap(spacing: 8, runSpacing: 8, children: cip),
    ],
  );

  Widget _cip(String teks, bool aktif, VoidCallback pilih) => ConstrainedBox(
    constraints: BoxConstraints(maxWidth: math.max(0, MediaQuery.sizeOf(context).width - 40)),
    child: Cip(teks, aktif: aktif, onTap: () => setState(pilih)),
  );
}

/// Saat periode atau saringan tidak memuat satu catatan pun, padahal catatannya ada.
class TidakCocok extends StatelessWidget {
  const TidakCocok(this.jenis, {super.key, required this.saringan});

  final String jenis;
  final ValueNotifier<Saringan> saringan;

  @override
  Widget build(BuildContext context) => Hampa(
    ikon: Gambar.cari,
    rona: Rona.netral,
    judul: saringan.value.aktif ? 'Tidak ada yang cocok' : 'Belum ada $jenis',
    isi: 'Tidak ada $jenis${saringan.value.aktif ? ' yang sesuai saringan' : ''} di ${periodeAktif.value.kalimat}.',
    aksi: 'Lihat semua $jenis',
    ikonAksi: null,
    onAksi: () {
      saringan.value = const Saringan();
      periodeAktif.value = const Periode.semua();
    },
  );
}
