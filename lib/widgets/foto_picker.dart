import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import '../database/database_helper.dart';
import '../theme/tema.dart';
import '../theme/warna.dart';
import '../utils/galat.dart';
import 'foto_gallery.dart';
import 'foto_preview.dart';
import 'hiasan.dart';
import 'ikon.dart';
import 'isian.dart';
import 'lembar.dart';
import 'tombol.dart';

/// Foto milik satu blok, panen, atau pengeluaran: yang sudah tersimpan dan yang baru dipilih.
/// Foto baru masuk ke basis data lewat [simpan], setelah catatannya sendiri tersimpan.
class FotoForm extends ChangeNotifier {
  // id kosong: foto baru, belum masuk basis data.
  final _isi = <({int? id, String path})>[];
  bool _selesai = false;

  /// Pesan bila foto terakhir gagal diambil.
  String? galat;

  List<String> get paths => [for (final f in _isi) f.path];
  int get jumlah => _isi.length;

  Future<void> muat(String tipe, int id) async {
    final tersimpan = await DatabaseHelper.instance.getFoto(tipe, id);
    if (_selesai) return;
    _isi
      ..removeWhere((f) => f.id != null)
      ..insertAll(0, [for (final f in tersimpan) (id: f['id'] as int, path: f['path'] as String)]);
    notifyListeners();
  }

  Future<void> ambil(ImageSource sumber) async {
    galat = null;
    try {
      final foto = await ImagePicker().pickImage(source: sumber, maxWidth: 1200, imageQuality: 80);
      if (foto == null) return;
      final path = await _salin(foto.path);
      _isi.add((id: null, path: path));
      if (_selesai) _buangBaru();
    } on PlatformException catch (e) {
      galat = e.code == 'camera_access_denied'
          ? 'Izin kamera ditolak. Aktifkan di pengaturan HP.'
          : 'Foto tidak bisa diambil: ${e.message ?? e.code}';
    } catch (e) {
      galat = 'Foto tidak bisa disimpan: ${pesanGalat(e)}';
    }
    if (!_selesai) notifyListeners();
  }

  /// Foto dari kamera dan galeri berada di folder sementara, jadi disalin ke folder aplikasi.
  Future<String> _salin(String sumber) async {
    final folder = Directory('${(await getApplicationDocumentsDirectory()).path}/nyawit_foto');
    await folder.create(recursive: true);
    final tujuan = '${folder.path}/${DateTime.now().millisecondsSinceEpoch}_${p.basename(sumber)}';
    await File(sumber).copy(tujuan);
    return tujuan;
  }

  Future<void> hapus(int i) async {
    final foto = _isi[i];
    if (foto.id == null) {
      File(foto.path).delete().ignore();
    } else {
      await DatabaseHelper.instance.deleteFoto(foto.id!);
    }
    _isi.remove(foto);
    if (!_selesai) notifyListeners();
  }

  Future<void> simpan(String tipe, int id) async {
    for (final foto in _isi.where((f) => f.id == null).toList()) {
      final idFoto = await DatabaseHelper.instance.insertFoto(tipe, id, foto.path);
      _isi[_isi.indexOf(foto)] = (id: idFoto, path: foto.path);
    }
  }

  /// Foto baru yang batal disimpan tidak ditinggal memenuhi HP.
  void _buangBaru() {
    for (final f in _isi.where((f) => f.id == null)) {
      File(f.path).delete().ignore();
    }
  }

  @override
  void dispose() {
    _selesai = true;
    _buangBaru();
    super.dispose();
  }
}

/// Menanyakan sumber foto (kamera atau galeri), lalu menambahkannya ke [foto].
Future<void> tambahFoto(BuildContext context, FotoForm foto) async {
  final sumber = await bukaLembar<ImageSource>(context, (context) {
    final w = context.warna;
    Widget pilihan(Gambar ikon, Rona rona, String teks, ImageSource sumber) => Expanded(
      child: Ketuk(
        onTap: () => Navigator.pop(context, sumber),
        latar: w.lembaran,
        sudut: 26,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 20, 8, 18),
          child: Column(
            spacing: 11,
            children: [
              BulatIkon(ikon, rona: rona, ukuran: 58),
              Text(
                teks,
                textAlign: TextAlign.center,
                style: huruf(16, berat: sedang, warna: w.tinta),
              ),
            ],
          ),
        ),
      ),
    );
    return IsiLembar(
      anak: [
        const JudulLembar('Tambah foto'),
        Row(
          spacing: 10,
          children: [
            pilihan(Gambar.foto, Rona.hijau, 'Ambil foto', ImageSource.camera),
            pilihan(Gambar.galeri, Rona.biru, 'Dari galeri', ImageSource.gallery),
          ],
        ),
      ],
      kaki: [Tombol('Batal', jenis: JenisTombol.lembut, onTap: () => Navigator.pop(context))],
    );
  });
  if (sumber == null) return;
  await foto.ambil(sumber);
  if (foto.galat != null && context.mounted) pesan(context, foto.galat!, galat: true);
}

/// Lembar untuk menempelkan foto dan menulis keterangan pada sebuah catatan.
Future<void> bukaFotoKeterangan(
  BuildContext context, {
  required FotoForm foto,
  required TextEditingController keterangan,
  required String contoh,
}) => bukaLembar(context, (context) {
  final w = context.warna;
  return ListenableBuilder(
    listenable: foto,
    builder: (context, _) => IsiLembar(
      anak: [
        const JudulLembar('Foto dan keterangan'),
        if (foto.jumlah > 0)
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              spacing: 11,
              children: [
                for (final (i, path) in foto.paths.indexed)
                  FotoKotak(
                    path,
                    ukuran: 109,
                    nomor: i + 1,
                    onTap: () => FotoPreview.buka(context, foto, awal: i),
                  ),
              ],
            ),
          ),
        Row(
          spacing: 10,
          children: [
            Expanded(
              child: TombolPendek(
                'Ambil foto',
                ikon: Gambar.foto,
                hijau: false,
                latar: w.lembaran,
                onTap: () => foto.ambil(ImageSource.camera),
              ),
            ),
            Expanded(
              child: TombolPendek(
                'Dari galeri',
                ikon: Gambar.galeri,
                hijau: false,
                latar: w.lembaran,
                onTap: () => foto.ambil(ImageSource.gallery),
              ),
            ),
          ],
        ),
        if (foto.galat != null) Text(foto.galat!, style: huruf(14, warna: w.merah)),
        Isian('Keterangan', isi: keterangan, contoh: contoh, baris: 3),
      ],
      kaki: [Tombol('Selesai', onTap: () => Navigator.pop(context))],
    ),
  );
});
