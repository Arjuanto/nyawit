import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../database/database_helper.dart';
import '../models/blok.dart';
import '../theme/tema.dart';
import '../theme/warna.dart';
import '../utils/angka.dart';
import '../utils/galat.dart';
import '../widgets/foto_gallery.dart';
import '../widgets/foto_picker.dart';
import '../widgets/foto_preview.dart';
import '../widgets/halaman.dart';
import '../widgets/hiasan.dart';
import '../widgets/ikon.dart';
import '../widgets/isian.dart';
import '../widgets/lembar.dart';
import '../widgets/tombol.dart';

/// Menambah blok baru, atau mengubah [blok]. Setelah disimpan, layar ini ditutup dengan id bloknya.
class BlokFormScreen extends StatefulWidget {
  const BlokFormScreen({super.key, this.blok});
  final Blok? blok;

  @override
  State<BlokFormScreen> createState() => _BlokFormScreenState();
}

class _BlokFormScreenState extends State<BlokFormScreen> {
  late final _nama = TextEditingController(text: widget.blok?.namaBlok);
  late final _luas = TextEditingController(text: _tulisLuas(widget.blok?.luasHektar));
  late final _pohon = TextEditingController(
    text: widget.blok == null ? '' : formatAngka(widget.blok!.jumlahPohon.toDouble()),
  );
  late final _ket = TextEditingController(text: widget.blok?.keterangan);
  final _foto = FotoForm();

  /// Terisi setelah blok tersimpan, supaya "Simpan" yang diulang tidak membuat blok dobel.
  late int? _id = widget.blok?.id;

  /// Pesan di bawah kolom baru muncul setelah tombol simpan pernah ditekan.
  bool _periksa = false;
  bool _menyimpan = false;

  static String _tulisLuas(double? v) => v == null ? '' : '$v'.replaceFirst(RegExp(r'\.0$'), '').replaceFirst('.', ',');

  @override
  void initState() {
    super.initState();
    if (_id != null) _foto.muat('blok', _id!);
  }

  @override
  void dispose() {
    for (final c in [_nama, _luas, _pohon, _ket]) {
      c.dispose();
    }
    _foto.dispose();
    super.dispose();
  }

  String? get _galatNama => _nama.text.trim().isEmpty ? 'Nama blok wajib diisi' : null;

  String? get _galatLuas => switch (parseAngka(_luas.text)) {
    _ when _luas.text.trim().isEmpty => 'Luas wajib diisi',
    null => 'Masukkan angka yang valid',
    <= 0 => 'Luas harus lebih dari 0',
    _ => null,
  };

  String? get _galatPohon => switch (parseRupiah(_pohon.text)) {
    _ when _pohon.text.trim().isEmpty => 'Jumlah wajib diisi',
    null => 'Masukkan angka bulat',
    final n when n != n.roundToDouble() => 'Masukkan angka bulat',
    <= 0 => 'Jumlah harus lebih dari 0',
    _ => null,
  };

  Future<void> _simpan() async {
    if (_menyimpan) return;
    final lengkap = _galatNama == null && _galatLuas == null && _galatPohon == null;
    setState(() {
      _periksa = true;
      _menyimpan = lengkap;
    });
    if (!lengkap) return;
    final ket = _ket.text.trim();
    final blok = Blok(
      id: _id,
      namaBlok: _nama.text.trim(),
      luasHektar: parseAngka(_luas.text)!,
      jumlahPohon: parseRupiah(_pohon.text)!.round(),
      keterangan: ket.isEmpty ? null : ket,
    );
    try {
      final db = DatabaseHelper.instance;
      _id == null ? _id = await db.insertBlok(blok) : await db.updateBlok(blok);
      await _foto.simpan('blok', _id!);
      if (mounted) Navigator.pop(context, _id);
    } catch (e) {
      if (!mounted) return;
      setState(() => _menyimpan = false);
      pesan(context, 'Gagal menyimpan: ${pesanGalat(e)}', galat: true);
    }
  }

  Future<void> _hapus() async {
    final blok = widget.blok!;
    final yakin = await tanya(
      context,
      judul: 'Hapus ${blok.namaBlok}?',
      isi: 'Semua data panen di blok ini ikut terhapus. Pengeluarannya dipindah ke Umum.',
      aksi: 'Hapus blok',
    );
    if (!yakin) return;
    try {
      await DatabaseHelper.instance.deleteFotoByRef('blok', blok.id!);
      await DatabaseHelper.instance.deleteBlok(blok.id!);
    } catch (e) {
      if (mounted) pesan(context, 'Gagal menghapus: ${pesanGalat(e)}', galat: true);
      return;
    }
    // Layar detail blok ini ikut ditutup.
    if (mounted) Navigator.popUntil(context, (r) => r.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    final w = context.warna;
    final ubah = widget.blok != null;
    String? galat(String? pesan) => _periksa ? pesan : null;
    return PopScope(
      canPop: !_menyimpan, // jangan terputus di tengah penyimpanan
      child: Scaffold(
        appBar: kepalaLayar(
          context,
          ubah ? 'Ubah blok' : 'Tambah blok',
          aksi: ubah ? TombolIkon(Gambar.hapus, label: 'Hapus blok', warna: w.merah, onTap: _hapus) : null,
        ),
        body: SafeArea(
          top: false,
          child: CustomScrollView(
            slivers: [
              SliverFillRemaining(
                hasScrollBody: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _kerapatan(),
                      const SizedBox(height: 14),
                      Isian(
                        'Nama blok',
                        isi: _nama,
                        contoh: 'Contoh: Blok Sungai',
                        galat: galat(_galatNama),
                        onUbah: () => setState(() {}),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 12,
                        children: [
                          Expanded(
                            child: Isian(
                              'Luas',
                              isi: _luas,
                              contoh: '0',
                              satuan: 'ha',
                              jenis: const TextInputType.numberWithOptions(decimal: true),
                              galat: galat(_galatLuas),
                              onUbah: () => setState(() {}),
                            ),
                          ),
                          Expanded(
                            child: Isian(
                              'Jumlah pohon',
                              isi: _pohon,
                              contoh: '0',
                              jenis: TextInputType.number,
                              formatter: RupiahInputFormatter(),
                              galat: galat(_galatPohon),
                              onUbah: () => setState(() {}),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Isian('Keterangan, boleh kosong', isi: _ket, contoh: 'Letak atau tahun tanam'),
                      const SizedBox(height: 18),
                      Text(
                        'Foto',
                        style: huruf(15, berat: sedang, warna: w.tinta),
                      ),
                      const SizedBox(height: 10),
                      ListenableBuilder(
                        listenable: _foto,
                        builder: (context, _) => SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            spacing: 10,
                            children: [
                              for (final (i, path) in _foto.paths.indexed)
                                FotoKotak(
                                  path,
                                  ukuran: 92,
                                  nomor: i + 1,
                                  onTap: () => FotoPreview.buka(context, _foto, awal: i),
                                ),
                              TambahFoto(foto: _foto, ukuran: 92),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                      const Spacer(),
                      Tombol(ubah ? 'Simpan perubahan' : 'Simpan blok', sibuk: _menyimpan, onTap: _simpan),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Pola titik yang makin rapat bila pohonnya makin banyak per hektar.
  Widget _kerapatan() {
    final luas = parseAngka(_luas.text) ?? 0, pohon = parseRupiah(_pohon.text) ?? 0;
    final rapat = luas > 0 && pohon > 0 ? pohon / luas : 0.0;
    final jarak = rapat == 0 ? 16.0 : (16 * math.sqrt(136 / rapat)).clamp(11.0, 30.0);
    return ClipRRect(
      borderRadius: BorderRadius.circular(26),
      child: PolaTitik(
        jarak: Size(jarak, jarak * 1.75),
        child: Container(
          constraints: const BoxConstraints(minHeight: 132),
          padding: const EdgeInsets.all(14),
          alignment: Alignment.bottomLeft,
          child: Container(
            padding: const EdgeInsets.fromLTRB(14, 8, 14, 9),
            decoration: BoxDecoration(color: Warna.hutan, borderRadius: BorderRadius.circular(14)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                AngkaBesar(
                  rapat == 0 ? 'Belum terhitung' : '${formatAngka(rapat.roundToDouble())} pohon',
                  ukuran: 22,
                  warna: Colors.white,
                ),
                Text(rapat == 0 ? 'Isi luas dan jumlah pohon' : 'per hektar', style: huruf(14, warna: Warna.teksHutan)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
