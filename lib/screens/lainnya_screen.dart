import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../database/database_helper.dart';
import '../main.dart';
import '../services/notification_service.dart';
import '../theme/tema.dart';
import '../theme/warna.dart';
import '../utils/tanggal.dart';
import '../widgets/halaman.dart';
import '../widgets/hiasan.dart';
import '../widgets/ikon.dart';
import '../widgets/logo.dart';
import '../widgets/tombol.dart';
import 'backup_screen.dart';
import 'grafik_blok_screen.dart';
import 'laporan_screen.dart';
import 'notifikasi_screen.dart';
import 'tren_screen.dart';

/// Sama dengan `version` di pubspec.yaml; dijaga oleh test/versi_test.dart.
const versiNyawit = '2.0.0';

/// Pintu ke semua layar di luar empat tab utama.
class LainnyaScreen extends StatefulWidget {
  const LainnyaScreen({super.key});

  @override
  State<LainnyaScreen> createState() => _LainnyaScreenState();
}

class _LainnyaScreenState extends State<LainnyaScreen> {
  String _pengingat = '';
  String _backup = '';

  @override
  void initState() {
    super.initState();
    _muat();
  }

  Future<void> _muat() async {
    final prefs = await SharedPreferences.getInstance();
    final terakhir = (await DatabaseHelper.instance.daftarBackup().onError((_, _) => [])).firstOrNull;
    final waktu = terakhir == null ? null : DatabaseHelper.waktuBackup(terakhir);
    final gagal = await DatabaseHelper.instance.galatBackupOtomatis() != null;
    final pengingat = [
      if (prefs.getBool(NotificationService.keyPanenEnabled) ?? false)
        'panen tiap ${prefs.getInt(NotificationService.keyPanenInterval) ?? 14} hari',
      if (prefs.getBool(NotificationService.keyPengeluaranEnabled) ?? false)
        'pengeluaran tiap tanggal ${prefs.getInt(NotificationService.keyPengeluaranDay) ?? 1}',
    ].join(', ');
    if (!mounted) return;
    setState(() {
      _pengingat = pengingat.isEmpty ? 'Mati' : pengingat[0].toUpperCase() + pengingat.substring(1);
      _backup = gagal
          ? 'Backup otomatis terakhir gagal'
          : waktu == null
          ? 'Belum ada backup'
          : 'Terakhir ${waktuLengkap(waktu)}';
    });
  }

  Future<void> _buka(Widget layar) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => layar));
    await _muat();
  }

  @override
  Widget build(BuildContext context) {
    final w = context.warna;
    final gelap = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      appBar: kepalaLayar(context, 'Lainnya'),
      body: DuaLapis(
        atas: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
          child: Row(
            spacing: 16,
            children: [
              const LogoBulat(ukuran: 68),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Nyawit $versiNyawit',
                      style: huruf(21, berat: tebal, warna: w.tinta),
                    ),
                    Text('Data tersimpan di HP ini, tanpa internet', style: huruf(15, warna: w.redup)),
                  ],
                ),
              ),
            ],
          ),
        ),
        jarak: const EdgeInsets.fromLTRB(16, 22, 16, 26),
        bawah: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _judul('Lihat data'),
            _Kotak([
              _Menu(
                Gambar.grafik,
                Rona.hijau,
                'Tren 6 bulan',
                ket: 'Pendapatan dan pengeluaran',
                onTap: () => _buka(const TrenScreen()),
              ),
              _Menu(
                Gambar.banding,
                Rona.toska,
                'Bandingkan blok',
                ket: 'Laba dan hasil per hektar',
                onTap: () => _buka(const GrafikBlokScreen()),
              ),
              _Menu(
                Gambar.berkas,
                Rona.biru,
                'Laporan PDF',
                ket: 'Bagikan lewat WhatsApp atau cetak',
                onTap: () => _buka(const LaporanScreen()),
              ),
            ]),
            const SizedBox(height: 20),
            _judul('Pengaturan'),
            _Kotak([
              _Menu(
                Gambar.bel,
                Rona.kuning,
                'Pengingat',
                ket: _pengingat,
                onTap: () => _buka(const NotifikasiScreen()),
              ),
              _Menu(Gambar.awan, Rona.ungu, 'Backup & Export', ket: _backup, onTap: () => _buka(const BackupScreen())),
              Semantics(
                toggled: gelap,
                child: _Menu(
                  Gambar.bulan,
                  Rona.netral,
                  'Mode gelap',
                  kanan: GambarSakelar(nyala: gelap),
                  onTap: () => MyApp.of(context)?.toggleTheme(),
                ),
              ),
            ]),
          ],
        ),
      ),
    );
  }

  Widget _judul(String teks) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 0, 4, 12),
    child: Semantics(
      header: true,
      child: Text(
        teks,
        style: huruf(16, berat: tebal, warna: context.warna.tinta),
      ),
    ),
  );
}

class _Kotak extends StatelessWidget {
  const _Kotak(this.isi);
  final List<Widget> isi;

  @override
  Widget build(BuildContext context) => Material(
    color: context.warna.kartu,
    borderRadius: BorderRadius.circular(26),
    clipBehavior: Clip.antiAlias,
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Column(children: isi),
    ),
  );
}

class _Menu extends StatelessWidget {
  const _Menu(this.ikon, this.rona, this.judul, {this.ket = '', this.kanan, required this.onTap});

  final Gambar ikon;
  final Rona rona;
  final String judul;
  final String ket;

  /// Kosong: panah ke kanan.
  final Widget? kanan;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final w = context.warna;
    return Ketuk(
      onTap: onTap,
      sudut: 0,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        child: Row(
          spacing: 14,
          children: [
            BulatIkon(ikon, rona: rona),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    judul,
                    style: huruf(17, berat: sedang, warna: w.tinta),
                  ),
                  if (ket.isNotEmpty) Text(ket, style: huruf(14, warna: w.redup)),
                ],
              ),
            ),
            kanan ?? Ikon(Gambar.kanan, ukuran: 20, warna: w.redup, tebal: 2),
          ],
        ),
      ),
    );
  }
}
