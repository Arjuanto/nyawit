import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../database/database_helper.dart';
import '../models/saringan.dart';
import '../theme/tema.dart';
import '../theme/warna.dart';
import '../utils/galat.dart';
import '../utils/ikut_data.dart';
import '../utils/tanggal.dart';
import '../widgets/halaman.dart';
import '../widgets/hiasan.dart';
import '../widgets/ikon.dart';
import '../widgets/lembar.dart';
import '../widgets/tombol.dart';

/// Memilih file backup dari HP atau Drive, lalu memulihkannya setelah ditanya.
Future<void> pulihkanDariFile(BuildContext context) async {
  final String? path;
  try {
    path = (await FilePicker.platform.pickFiles())?.files.single.path;
  } on PlatformException {
    // Misalnya file Drive yang belum terunduh saat tidak ada internet.
    if (context.mounted) pesan(context, 'File tidak bisa dibuka. Unduh dulu ke HP, lalu pilih lagi.', galat: true);
    return;
  }
  if (path != null && context.mounted) await _pulihkan(context, path, 'file ${p.basename(path)}');
}

Future<void> _pulihkan(BuildContext context, String path, String sebutan) async {
  final yakin = await tanya(
    context,
    judul: 'Pulihkan data dari backup ini?',
    isi: 'Data sekarang diganti dengan isi $sebutan. Kalau salah file, restore bisa dibatalkan dari layar Backup.',
    aksi: 'Pulihkan data',
    ikon: Gambar.urungkan,
    rona: Rona.biru,
    jenis: JenisTombol.utama,
  );
  if (!yakin || !context.mounted) return;
  final berhasil = await tunggu(context, 'Gagal restore', () async {
    await DatabaseHelper.instance.restoreFrom(path);
    await _ikutiDataBaru();
    return true;
  });
  if (berhasil == true && context.mounted) pesan(context, 'Data berhasil dipulihkan');
}

/// Periode dan saringan yang dipilih untuk data lama belum tentu cocok dengan data yang baru dipulihkan.
Future<void> _ikutiDataBaru() async {
  saringanPanen.value = const Saringan();
  saringanPengeluaran.value = const Saringan();
  periodeAktif.value = await periodeMula();
}

/// Backup, restore, dan export CSV.
class BackupScreen extends StatefulWidget {
  const BackupScreen({super.key});

  @override
  State<BackupScreen> createState() => _BackupScreenState();
}

class _BackupScreenState extends State<BackupScreen> with IkutData {
  final _db = DatabaseHelper.instance;

  List<File>? _backup;
  String? _galat;
  int _simpan = 5;
  int _otomatis = 0;

  /// Kapan restore terakhir dijalankan, selama masih bisa dibatalkan.
  DateTime? _restore;

  @override
  Future<void> muat() async {
    // Folder backup bisa gagal dibuat saat penyimpanan penuh. Layar ini tetap harus terbuka.
    final backup = await _db.daftarBackup().onError((_, _) => []);
    final galat = await _db.galatBackupOtomatis();
    final simpan = await _db.jumlahBackupDisimpan();
    final otomatis = await _db.intervalBackupOtomatis();
    final restore = await _db.waktuCadanganRestore();
    if (!mounted) return;
    setState(() {
      _backup = backup;
      _galat = galat;
      _simpan = simpan;
      _otomatis = otomatis;
      _restore = restore;
    });
  }

  Future<void> _buatBackup() async {
    final path = await tunggu(context, 'Gagal backup', _db.createBackupFile);
    await muat();
    if (path != null) await Share.shareXFiles([XFile(path)], text: 'Backup Nyawit');
  }

  Future<void> _ubahOtomatis(int hari) async {
    await _db.setIntervalBackupOtomatis(hari);
    await muat();
  }

  Future<void> _ubahSimpan(int jumlah) async {
    final terhapus = _backup!.length - jumlah;
    if (terhapus > 0) {
      final yakin = await tanya(
        context,
        judul: 'Simpan $jumlah backup saja?',
        isi: '$terhapus backup terlama akan dihapus dari HP.',
        aksi: 'Hapus $terhapus backup',
      );
      if (!yakin) return;
    }
    await _db.setJumlahBackupDisimpan(jumlah);
    await muat();
  }

  Future<void> _hapusBackup(File file) async {
    final waktu = DatabaseHelper.waktuBackup(file);
    final yakin = await tanya(
      context,
      judul: 'Hapus backup ${waktu == null ? 'ini' : tanggalSingkat(waktu)}?',
      isi: 'Data di aplikasi tidak berubah. Salinan di Drive atau WhatsApp juga tidak ikut terhapus.',
      aksi: 'Hapus backup',
    );
    if (!yakin) return;
    try {
      await file.delete();
    } catch (e) {
      if (mounted) pesan(context, 'Gagal menghapus backup: ${pesanGalat(e)}', galat: true);
    }
    await muat();
  }

  Future<void> _batalkanRestore() async {
    final yakin = await tanya(
      context,
      judul: 'Kembali ke data sebelum restore?',
      isi:
          'Data hasil restore akan diganti. Kalau berubah pikiran, data itu masih bisa dipulihkan lagi dari file backup-nya.',
      aksi: 'Kembalikan data lama',
      ikon: Gambar.urungkan,
      rona: Rona.kuning,
      jenis: JenisTombol.utama,
    );
    if (!yakin || !mounted) return;
    final berhasil = await tunggu(context, 'Gagal mengembalikan data', () async {
      await _db.batalkanRestore();
      await _ikutiDataBaru();
      return true;
    });
    if (berhasil == true && mounted) pesan(context, 'Data sebelum restore berhasil dikembalikan');
  }

  Future<void> _export(String nama, String teks, Future<String> Function() isi) async {
    final path = await tunggu(context, 'Gagal export', () async {
      final file = File('${(await getTemporaryDirectory()).path}/$nama');
      await file.writeAsString(await isi());
      return file.path;
    });
    if (path != null) await Share.shareXFiles([XFile(path)], text: teks);
  }

  static String _waktu(File f) {
    final t = DatabaseHelper.waktuBackup(f);
    return t == null ? 'Backup' : waktuLengkap(t);
  }

  static String _ukuran(File f) {
    final mb = f.lengthSync() / (1024 * 1024);
    return mb < 1 ? '${(mb * 1024).toStringAsFixed(0)} KB' : '${mb.toStringAsFixed(1).replaceAll('.', ',')} MB';
  }

  @override
  Widget build(BuildContext context) {
    final backup = _backup;
    return Scaffold(
      appBar: kepalaLayar(context, 'Backup & Export'),
      body: backup == null
          ? null
          : DuaLapis(
              atas: _atas(backup.firstOrNull),
              jarak: const EdgeInsets.fromLTRB(16, 22, 16, 28),
              bawah: _bawah(backup),
            ),
    );
  }

  Widget _atas(File? terakhir) {
    final w = context.warna;
    final galat = _galat;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 16,
        children: [
          if (galat != null)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: w.rona(Rona.merah).$1, borderRadius: BorderRadius.circular(24)),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 12,
                children: [
                  Ikon(Gambar.awas, warna: w.rona(Rona.merah).$2, tebal: 2),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 4,
                      children: [
                        Text(
                          'Backup otomatis terakhir gagal',
                          style: huruf(16, berat: tebal, warna: w.rona(Rona.merah).$2),
                        ),
                        Text(pesanGalat(galat), style: huruf(15, warna: w.tinta, tinggi: 1.45)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          Row(
            spacing: 16,
            children: [
              BulatIkon(
                galat != null
                    ? Gambar.awas
                    : terakhir == null
                    ? Gambar.awan
                    : Gambar.centang,
                rona: galat != null
                    ? Rona.merah
                    : terakhir == null
                    ? Rona.kuning
                    : Rona.hijau,
                ukuran: 68,
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Backup terakhir', style: huruf(15, warna: w.redup)),
                    AngkaBesar(terakhir == null ? 'Belum ada' : _waktu(terakhir), ukuran: 23),
                  ],
                ),
              ),
            ],
          ),
          Tombol(galat != null ? 'Coba backup lagi' : 'Backup sekarang', ikon: Gambar.awan, onTap: _buatBackup),
          Text(
            'Simpan juga di Drive atau kirim ke diri sendiri, supaya data aman kalau HP hilang atau rusak.',
            style: huruf(15, warna: w.redup, tinggi: 1.45),
          ),
        ],
      ),
    );
  }

  Widget _bawah(List<File> backup) {
    final w = context.warna;
    Widget judul(String teks, String ket) => Padding(
      padding: const EdgeInsets.fromLTRB(4, 22, 4, 14),
      child: JudulBagian(teks, ket: ket),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_restore != null) ...[
          Ketuk(
            onTap: _batalkanRestore,
            latar: w.kartu,
            sudut: 26,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
              child: Row(
                spacing: 14,
                children: [
                  const BulatIkon(Gambar.urungkan, rona: Rona.biru),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Batalkan restore terakhir',
                          style: huruf(16, berat: sedang, warna: w.tinta),
                        ),
                        Text('Ke data sebelum ${waktuLengkap(_restore!)}', style: huruf(14, warna: w.redup)),
                      ],
                    ),
                  ),
                  Ikon(Gambar.kanan, ukuran: 20, warna: w.redup, tebal: 2),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
        ],
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: w.kartu, borderRadius: BorderRadius.circular(26)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Backup otomatis',
                style: huruf(16, berat: sedang, warna: w.tinta),
              ),
              Text('Dibuat saat aplikasi dibuka', style: huruf(14, warna: w.redup)),
              const SizedBox(height: 10),
              KisiCip(pilihan: DatabaseHelper.pilihanBackupOtomatis, dipilih: _otomatis, onPilih: _ubahOtomatis),
              const SizedBox(height: 18),
              Text(
                'Jumlah disimpan di HP',
                style: huruf(16, berat: sedang, warna: w.tinta),
              ),
              const SizedBox(height: 10),
              KisiCip(
                pilihan: {for (final n in DatabaseHelper.pilihanJumlahBackup) n: '$n'},
                dipilih: _simpan,
                onPilih: _ubahSimpan,
              ),
            ],
          ),
        ),
        judul('Backup di HP ini', backup.isEmpty ? 'Belum ada' : 'Ketuk salah satu untuk memulihkan data'),
        if (backup.isNotEmpty) ...[
          Material(
            color: w.kartu,
            borderRadius: BorderRadius.circular(26),
            clipBehavior: Clip.antiAlias,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Column(children: [for (final (i, f) in backup.indexed) _barisBackup(f, terbaru: i == 0)]),
            ),
          ),
          const SizedBox(height: 14),
        ],
        Tombol(
          'Pilih file dari HP atau Drive',
          jenis: JenisTombol.kartu,
          ikon: Gambar.berkas,
          onTap: () => pulihkanDariFile(context),
        ),
        judul('Buka di Excel', 'Semua catatan dalam file CSV'),
        Row(
          spacing: 10,
          children: [
            Expanded(
              child: TombolPendek(
                'Panen',
                ikon: Gambar.unduh,
                onTap: () => _export('nyawit_panen.csv', 'Export Hasil Panen', _db.exportPanenCsv),
              ),
            ),
            Expanded(
              child: TombolPendek(
                'Pengeluaran',
                ikon: Gambar.unduh,
                onTap: () => _export('nyawit_pengeluaran.csv', 'Export Pengeluaran', _db.exportPengeluaranCsv),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _barisBackup(File f, {required bool terbaru}) {
    final w = context.warna;
    return Row(
      children: [
        Expanded(
          child: Ketuk(
            onTap: () => _pulihkan(context, f.path, 'backup ${_waktu(f)}'),
            sudut: 0,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 0, 10),
              child: Row(
                spacing: 14,
                children: [
                  const BulatIkon(Gambar.jam, rona: Rona.netral, ukuran: 44),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _waktu(f),
                          style: huruf(16, berat: sedang, warna: w.tinta),
                        ),
                        Text('${terbaru ? 'Terbaru, ' : ''}${_ukuran(f)}', style: huruf(14, warna: w.redup)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(right: 4),
          child: TombolIkon(
            Gambar.hapus,
            label: 'Hapus backup ${_waktu(f)}',
            warna: w.redup,
            onTap: () => _hapusBackup(f),
          ),
        ),
      ],
    );
  }
}
