import 'package:flutter/material.dart';
import '../database/database_helper.dart';
import '../models/blok.dart';
import '../screens/blok_form_screen.dart';
import '../theme/tema.dart';
import '../theme/warna.dart';
import '../utils/angka.dart';
import 'hiasan.dart';
import 'ikon.dart';
import 'lembar.dart';
import 'tombol.dart';

/// "2,5 ha, 340 pohon"
String ukuranBlok(double luas, int pohon) => '${formatAngka(luas)} ha, ${formatAngka(pohon.toDouble())} pohon';

/// Memilih satu blok. Hasilnya `(id,)`, `(null,)` untuk Umum, atau kosong bila batal.
/// [umum]: pilihan Umum ikut ditawarkan (pengeluaran).
Future<(int?,)?> pilihBlok(BuildContext context, {required int? awal, required bool umum}) =>
    bukaLembar(context, (_) => _PilihBlok(awal: awal, umum: umum));

class _PilihBlok extends StatefulWidget {
  const _PilihBlok({required this.awal, required this.umum});

  final int? awal;
  final bool umum;

  @override
  State<_PilihBlok> createState() => _PilihBlokState();
}

class _PilihBlokState extends State<_PilihBlok> {
  List<Blok> _blok = [];
  late int? _dipilih = widget.awal;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  Future<void> _muat() async {
    final blok = await DatabaseHelper.instance.getAllBlok();
    if (mounted) setState(() => _blok = blok);
  }

  Future<void> _tambah() async {
    final id = await Navigator.push<int>(context, MaterialPageRoute(builder: (_) => const BlokFormScreen()));
    if (id == null) return;
    await _muat();
    if (mounted) setState(() => _dipilih = id);
  }

  @override
  Widget build(BuildContext context) {
    final nama = _blok.where((b) => b.id == _dipilih).firstOrNull?.namaBlok ?? 'Umum';
    return IsiLembar(
      anak: [
        JudulLembar('Pilih blok', kanan: TombolTeks('Tambah blok', onTap: _tambah)),
        Column(
          spacing: 4,
          children: [
            if (widget.umum)
              _baris(null, const BulatIkon(Gambar.dompet, rona: Rona.netral), 'Umum', 'Tidak untuk blok tertentu'),
            for (final b in _blok) _baris(b.id, BulatBlok(b.id), b.namaBlok, ukuranBlok(b.luasHektar, b.jumlahPohon)),
          ],
        ),
      ],
      kaki: [Tombol('Pakai $nama', onTap: () => Navigator.pop(context, (_dipilih,)))],
    );
  }

  Widget _baris(int? id, Widget ikon, String nama, String ket) {
    final w = context.warna;
    final aktif = id == _dipilih;
    return Ketuk(
      onTap: () => setState(() => _dipilih = id),
      dipilih: aktif,
      latar: aktif ? w.lembaran : Colors.transparent,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
        child: Row(
          spacing: 14,
          children: [
            ikon,
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    nama,
                    style: huruf(17, berat: sedang, warna: w.tinta),
                  ),
                  Text(ket, style: huruf(14, warna: w.redup)),
                ],
              ),
            ),
            Container(
              width: 26,
              height: 26,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: aktif ? w.isi : w.redup, width: aktif ? 8 : 2),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
