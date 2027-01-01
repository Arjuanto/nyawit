import 'package:flutter/material.dart';
import '../database/database_helper.dart';
import '../models/blok.dart';
import '../models/catatan.dart';
import '../models/ringkasan_blok.dart';
import '../theme/tema.dart';
import '../theme/warna.dart';
import '../utils/angka.dart';
import '../utils/galat.dart';
import '../utils/ikut_data.dart';
import '../utils/tanggal.dart';
import '../widgets/foto_gallery.dart';
import '../widgets/foto_picker.dart';
import '../widgets/foto_preview.dart';
import '../widgets/halaman.dart';
import '../widgets/hiasan.dart';
import '../widgets/ikon.dart';
import '../widgets/kalender.dart';
import '../widgets/lembar.dart';
import '../widgets/tombol.dart';
import '../widgets/transaksi_card.dart';
import 'blok_form_screen.dart';
import 'catat_screen.dart';

void bukaDetailBlok(BuildContext context, int id) =>
    Navigator.push(context, MaterialPageRoute(builder: (_) => DetailBlokScreen(id)));

/// Satu blok: laba dan hasilnya di periode yang dilihat, lalu seluruh riwayat catatannya.
class DetailBlokScreen extends StatefulWidget {
  const DetailBlokScreen(this.id, {super.key});
  final int id;

  @override
  State<DetailBlokScreen> createState() => _DetailBlokScreenState();
}

class _DetailBlokScreenState extends State<DetailBlokScreen> with IkutData {
  static const _tab = ['Semua', 'Panen', 'Pengeluaran', 'Foto'];

  Blok? _blok;
  RingkasanBlok? _ringkasan;
  double _beratSemua = 0;
  List<Catatan> _catatan = [];
  final _foto = FotoForm();
  int _aktif = 0;

  @override
  Future<void> muat() async {
    final db = DatabaseHelper.instance;
    final p = periodeAktif.value;
    final blok = await db.getBlokById(widget.id);
    if (blok == null) return; // baru saja dihapus; layar ini sedang ditutup
    final ringkasan = (await db.getRingkasanPerBlok(
      dari: p.batasDari,
      sampai: p.batasSampai,
    )).map(RingkasanBlok.new).toList();
    final catatan = (await db.getCatatan()).where((c) => c.blokId == widget.id).toList();
    await _foto.muat('blok', widget.id);
    if (!mounted) return;
    setState(() {
      _blok = blok;
      _ringkasan = ringkasan.where((r) => r.id == widget.id).firstOrNull;
      _beratSemua = ringkasan.fold(0.0, (j, r) => j + r.berat);
      _catatan = catatan;
    });
  }

  @override
  void dispose() {
    _foto.dispose();
    super.dispose();
  }

  Future<void> _simpanFoto() async {
    try {
      await _foto.simpan('blok', widget.id);
    } catch (e) {
      if (mounted) pesan(context, 'Gagal menyimpan foto: ${pesanGalat(e)}', galat: true);
    }
  }

  void _catat({required bool pengeluaran}) => Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => CatatScreen(pengeluaran: pengeluaran, blokId: widget.id),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final w = context.warna;
    final blok = _blok, r = _ringkasan;
    return Scaffold(
      backgroundColor: w.lembaran,
      appBar: kepalaLayar(
        context,
        blok?.namaBlok ?? '',
        aksi: blok == null
            ? null
            : TombolIkon(
                Gambar.ubah,
                label: 'Ubah blok',
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => BlokFormScreen(blok: blok))),
              ),
      ),
      body: blok == null || r == null
          ? null
          : DuaLapis(
              terbalik: true,
              atas: _kepala(blok, r),
              jarak: const EdgeInsets.fromLTRB(20, 0, 20, 24),
              daftar: [
                const SizedBox(height: 14),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  clipBehavior: Clip.none,
                  child: Row(
                    spacing: 8,
                    children: [
                      for (final (i, t) in _tab.indexed)
                        Cip(t, aktif: i == _aktif, onTap: () => setState(() => _aktif = i)),
                    ],
                  ),
                ),
                if (_aktif == 3) _kisiFoto() else ..._riwayat(),
              ],
            ),
    );
  }

  Widget _kepala(Blok blok, RingkasanBlok r) {
    final w = context.warna;
    final bagian = _beratSemua > 0 ? r.berat / _beratSemua : 0.0;
    Widget angka(String nilai, String label) => Expanded(
      child: Column(
        children: [
          AngkaBesar(nilai, ukuran: 17),
          Text(label, style: huruf(14, warna: w.redup)),
        ],
      ),
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      child: Column(
        children: [
          Cincin(
            ukuran: 164,
            tebal: 9,
            bagian: bagian,
            child: MediaQuery.withClampedTextScaling(
              maxScaleFactor: 1.2,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${(bagian * 100).round()}%',
                    style: huruf(38, berat: tebal, warna: w.tinta, tinggi: 1.1),
                  ),
                  Text('dari panen', style: huruf(14, warna: w.redup)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          AngkaBesar(formatRupiah(r.laba.abs()), ukuran: 34, warna: r.laba < 0 ? w.merah : null),
          TeksPeriode(awalan: r.laba < 0 ? 'rugi ' : 'laba '),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 8,
            children: [
              angka('${formatAngka(blok.luasHektar)} ha', 'luas'),
              angka(formatAngka(blok.jumlahPohon.toDouble()), 'pohon'),
              angka('${formatAngka(r.perHektar.roundToDouble())} kg', 'per hektar'),
            ],
          ),
          if (blok.keterangan?.isNotEmpty ?? false) ...[
            const SizedBox(height: 14),
            Text(
              blok.keterangan!,
              textAlign: TextAlign.center,
              style: huruf(15, warna: w.redup),
            ),
          ],
          const SizedBox(height: 16),
          Row(
            spacing: 10,
            children: [
              Expanded(
                child: TombolPendek('Panen', ikon: Gambar.tambah, onTap: () => _catat(pengeluaran: false)),
              ),
              Expanded(
                child: TombolPendek('Pengeluaran', ikon: Gambar.tambah, onTap: () => _catat(pengeluaran: true)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  List<Widget> _riwayat() {
    final isi = switch (_aktif) {
      1 => _catatan.where((c) => c.panen != null),
      2 => _catatan.where((c) => c.pengeluaran != null),
      _ => _catatan,
    };
    if (isi.isEmpty) {
      final apa = _aktif == 0 ? 'catatan' : _tab[_aktif].toLowerCase();
      return [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 40),
          child: Text(
            'Belum ada $apa di blok ini.',
            textAlign: TextAlign.center,
            style: huruf(16, warna: context.warna.redup),
          ),
        ),
      ];
    }
    return perTanggal(
      isi.toList(),
      judul: (t, _) => tanggalPanjang(t),
      baris: (c) => BarisCatatan(
        c,
        ket: c.panen != null ? '${formatRupiah(c.panen!.hargaPerKg)}/kg' : c.keterangan,
        ketNominal: c.panen != null ? '${formatAngka(c.panen!.beratKg)} kg' : '',
        onTap: () => ubahCatatan(context, c),
      ),
    );
  }

  Widget _kisiFoto() => Padding(
    padding: const EdgeInsets.only(top: 20),
    child: ListenableBuilder(
      listenable: _foto,
      builder: (context, _) => Wrap(
        spacing: 12,
        runSpacing: 12,
        children: [
          for (final (i, path) in _foto.paths.indexed)
            FotoKotak(
              path,
              ukuran: 108,
              nomor: i + 1,
              onTap: () => FotoPreview.buka(context, _foto, awal: i, ket: _blok!.namaBlok),
            ),
          TambahFoto(foto: _foto, ukuran: 108, sesudah: _simpanFoto),
        ],
      ),
    ),
  );
}
