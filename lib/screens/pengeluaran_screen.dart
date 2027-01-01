import 'package:flutter/material.dart';
import '../database/database_helper.dart';
import '../models/blok.dart';
import '../models/catatan.dart';
import '../models/kategori.dart';
import '../models/saringan.dart';
import '../theme/tema.dart';
import '../theme/warna.dart';
import '../utils/angka.dart';
import '../utils/ikut_data.dart';
import '../utils/tanggal.dart';
import '../widgets/halaman.dart';
import '../widgets/hiasan.dart';
import '../widgets/ikon.dart';
import '../widgets/saring.dart';
import '../widgets/tombol.dart';
import '../widgets/transaksi_card.dart';
import 'cari_screen.dart';
import 'catat_screen.dart';

/// Tab Pengeluaran: total, cincin tiap kategori, lalu semua pengeluaran per tanggal.
class PengeluaranScreen extends StatefulWidget {
  const PengeluaranScreen({super.key});

  @override
  State<PengeluaranScreen> createState() => _PengeluaranScreenState();
}

class _PengeluaranScreenState extends State<PengeluaranScreen> with IkutData {
  List<Catatan>? _semua;
  List<Blok> _blok = [];

  @override
  Listenable get ikut => saringanPengeluaran;

  @override
  Future<void> muat() async {
    final semua = await DatabaseHelper.instance.getCatatan(panen: false);
    final blok = await DatabaseHelper.instance.getAllBlok();
    if (!mounted) return;
    setState(() {
      _semua = semua;
      _blok = blok;
    });
  }

  void _saring() => bukaSaring(context, saringan: saringanPengeluaran, semua: _semua!, blok: _blok, pengeluaran: true);

  void _pilihKategori(String? kategori) {
    final s = saringanPengeluaran.value;
    saringanPengeluaran.value = Saringan(blok: s.blok, kategori: kategori, urutan: s.urutan);
  }

  @override
  Widget build(BuildContext context) {
    final w = context.warna;
    final semua = _semua;
    if (semua == null) return ColoredBox(color: w.lembaran, child: const SizedBox.expand());
    if (semua.isEmpty) {
      return DuaLapis(
        terbalik: true,
        kepala: const KepalaTab('Pengeluaran'),
        atas: const SizedBox(height: 20),
        jarak: const EdgeInsets.fromLTRB(28, 0, 28, 28),
        bawah: Hampa(
          ikon: Gambar.dompet,
          rona: Rona.kuning,
          judul: 'Belum ada pengeluaran',
          isi: 'Catat pupuk, upah, atau BBM supaya laba yang tampil tidak meleset.',
          aksi: 'Catat pengeluaran',
          onAksi: () => catatBaru(context, pengeluaran: true),
        ),
      );
    }

    final saringan = saringanPengeluaran.value;
    // Cincin menghitung semua kategori di periode dan blok ini, apa pun kategori yang dipilih.
    final sebloknya = Saringan(blok: saringan.blok).terapkan(semua.where((c) => periodeAktif.value.memuat(c.tanggal)));
    final perKategori = <String, double>{};
    for (final c in sebloknya) {
      perKategori.update(c.pengeluaran!.kategori, (v) => v + c.nilai, ifAbsent: () => c.nilai);
    }
    final urut = perKategori.keys.toList()..sort((a, b) => perKategori[b]!.compareTo(perKategori[a]!));
    final kategori = saringan.kategori;
    if (kategori != null && !urut.contains(kategori)) urut.add(kategori);

    final isi = saringan.terapkan(sebloknya);
    return DuaLapis(
      terbalik: true,
      kepala: KepalaTab(
        'Pengeluaran',
        aksi: [
          TombolIkon(Gambar.cari, label: 'Cari catatan', onTap: () => bukaCari(context)),
          TombolIkon(Gambar.saring, label: 'Saring dan urutkan', onTap: _saring),
        ],
      ),
      atas: Padding(
        padding: const EdgeInsets.fromLTRB(0, 14, 0, 22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 18,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: PilSaringan(saringan: saringan, blok: _blok, onSaring: _saring),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AngkaBesar(formatRupiah(isi.fold(0.0, (j, c) => j + c.nilai)), ukuran: 38),
                  Text(
                    '${isi.length} catatan${kategori != null
                        ? ' $kategori'
                        : urut.length > 1
                        ? ', paling besar untuk ${kategoriSingkat(urut.first)}'
                        : ''}',
                    style: huruf(15, warna: w.redup),
                  ),
                ],
              ),
            ),
            if (urut.isNotEmpty)
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _cincin(null, sebloknya.fold(0.0, (j, c) => j + c.nilai), 1),
                    for (final k in urut)
                      _cincin(
                        k,
                        perKategori[k] ?? 0,
                        (perKategori[k] ?? 0) / perKategori.values.fold(0, (a, b) => a + b),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
      jarak: isi.isEmpty ? const EdgeInsets.fromLTRB(28, 0, 28, 28) : const EdgeInsets.fromLTRB(20, 0, 20, 16),
      bawah: isi.isEmpty ? TidakCocok('pengeluaran', saringan: saringanPengeluaran) : null,
      daftar: isi.isEmpty
          ? null
          : saringan.urutan.perTanggal
          ? perTanggal(
              isi,
              judul: (t, _) => '${namaHari[t.weekday - 1]}, ${judulTanggal(t)}',
              baris: (c) => _baris(c, [c.namaBlok, c.keterangan]),
            )
          : [
              const SizedBox(height: 8),
              for (final c in isi) _baris(c, [tanggalRingkas(c.tanggal), c.namaBlok, c.keterangan]),
            ],
    );
  }

  Widget _baris(Catatan c, List<String> ket) => TransaksiCard(
    ikon: IkonCatatan(c),
    judul: c.pengeluaran!.kategori,
    ket: ket.where((t) => t.isNotEmpty).join(', '),
    nominal: formatRupiah(c.nilai),
    onTap: () => ubahCatatan(context, c),
  );

  /// [kategori] kosong: cincin "Semua".
  Widget _cincin(String? kategori, double total, double bagian) {
    final w = context.warna;
    final aktif = saringanPengeluaran.value.kategori == kategori;
    final (gambar, rona) = kategori == null ? (Gambar.dompet, Rona.netral) : gayaKategori(kategori);
    final (latar, isi) = w.rona(rona);
    return Ketuk(
      onTap: () => _pilihKategori(kategori),
      dipilih: aktif,
      sudut: 20,
      child: Container(
        width: 80,
        padding: const EdgeInsets.fromLTRB(2, 4, 2, 2),
        child: Column(
          children: [
            Cincin(
              ukuran: 60,
              tebal: 3.5,
              bagian: bagian,
              latar: latar,
              warna: aktif ? w.tinta : w.isi,
              child: Ikon(gambar, ukuran: 25, warna: isi),
            ),
            const SizedBox(height: 6),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                kategori == null ? 'Semua' : kategoriSingkat(kategori),
                style: huruf(13, berat: aktif ? tebal : FontWeight.w400, warna: w.tinta),
              ),
            ),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(formatRupiahRingkas(total).substring(3), style: huruf(13, warna: w.redup)),
            ),
          ],
        ),
      ),
    );
  }
}
