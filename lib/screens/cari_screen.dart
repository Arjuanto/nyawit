import 'package:flutter/material.dart';
import '../database/database_helper.dart';
import '../models/catatan.dart';
import '../models/kategori.dart';
import '../models/ringkasan_blok.dart';
import '../theme/tema.dart';
import '../theme/warna.dart';
import '../utils/angka.dart';
import '../utils/ikut_data.dart';
import '../utils/tanggal.dart';
import '../widgets/hiasan.dart';
import '../widgets/ikon.dart';
import '../widgets/tombol.dart';
import '../widgets/transaksi_card.dart';
import 'catat_screen.dart';

void bukaCari(BuildContext context) => Navigator.push(context, MaterialPageRoute(builder: (_) => const CariScreen()));

/// Mencari di semua panen dan pengeluaran, dari segala waktu.
class CariScreen extends StatefulWidget {
  const CariScreen({super.key});

  @override
  State<CariScreen> createState() => _CariScreenState();
}

class _CariScreenState extends State<CariScreen> with IkutData {
  final _kueri = TextEditingController();
  final _fokus = FocusNode();
  List<Catatan> _semua = [];
  List<String> _saran = [];

  @override
  Future<void> muat() async {
    final semua = await DatabaseHelper.instance.getCatatan();
    if (!mounted) return;
    setState(() {
      _semua = semua;
      _saran = _buatSaran(semua);
    });
  }

  @override
  void dispose() {
    _kueri.dispose();
    _fokus.dispose();
    super.dispose();
  }

  /// Blok dan kategori yang paling sering dicatat.
  static List<String> _buatSaran(List<Catatan> semua) {
    List<String> tersering(Iterable<String> nama, int maks) {
      final jumlah = <String, int>{};
      for (final n in nama) {
        jumlah.update(n, (v) => v + 1, ifAbsent: () => 1);
      }
      return (jumlah.keys.toList()..sort((a, b) => jumlah[b]!.compareTo(jumlah[a]!))).take(maks).toList();
    }

    return [
      ...tersering([
        for (final c in semua)
          if (c.blokId != null) blokSingkat(c.namaBlok),
      ], 3),
      if (semua.any((c) => c.panen != null)) 'Panen',
      ...tersering([
        for (final c in semua)
          if (c.pengeluaran case final p?) kategoriSingkat(p.kategori),
      ], 3),
    ];
  }

  void _cari(String kueri) => setState(() {
    _kueri.value = TextEditingValue(
      text: kueri,
      selection: TextSelection.collapsed(offset: kueri.length),
    );
  });

  @override
  Widget build(BuildContext context) {
    final w = context.warna;
    final kueri = _kueri.text.trim();
    final hasil = _semua.where((c) => c.cocok(kueri)).toList();
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 20, 0),
              child: Row(
                spacing: 4,
                children: [
                  TombolIkon(Gambar.kembali, label: 'Kembali', onTap: () => Navigator.pop(context)),
                  Expanded(
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 52),
                      padding: const EdgeInsets.only(left: 16, right: 4),
                      decoration: BoxDecoration(color: w.kolom, borderRadius: BorderRadius.circular(26)),
                      child: Row(
                        children: [
                          Ikon(Gambar.cari, ukuran: 20, warna: w.redup, tebal: 2),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextField(
                              controller: _kueri,
                              focusNode: _fokus,
                              autofocus: true,
                              textInputAction: TextInputAction.search,
                              style: huruf(17, warna: w.tinta),
                              decoration: InputDecoration.collapsed(
                                hintText: 'Blok, kategori, atau angka',
                                hintStyle: huruf(17, warna: w.redup),
                              ),
                              onChanged: (_) => setState(() {}),
                            ),
                          ),
                          if (_kueri.text.isNotEmpty)
                            TombolIkon(
                              Gambar.tutup,
                              label: 'Kosongkan',
                              onTap: () {
                                _cari('');
                                _fokus.requestFocus();
                              },
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
              child: Row(
                spacing: 8,
                children: [
                  for (final s in _saran) Cip(s, aktif: kueri.toLowerCase() == s.toLowerCase(), onTap: () => _cari(s)),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
              child: Semantics(
                liveRegion: true,
                child: Text('${hasil.length} catatan', style: huruf(15, warna: w.redup)),
              ),
            ),
            Expanded(child: hasil.isEmpty && kueri.isNotEmpty ? const _Nihil() : _daftar(hasil)),
          ],
        ),
      ),
    );
  }

  Widget _daftar(List<Catatan> hasil) {
    final baris = <Widget>[];
    DateTime? bulan;
    for (final c in hasil) {
      final b = DateTime(c.tanggal.year, c.tanggal.month);
      if (b != bulan) baris.add(PemisahTanggal('${namaBulan[b.month - 1]} ${b.year}'));
      bulan = b;
      baris.add(
        BarisCatatan(
          c,
          ket: '${c.namaBlok}, ${tanggalSingkat(c.tanggal)}',
          ketNominal: c.panen != null ? '${formatAngka(c.panen!.beratKg)} kg' : c.keterangan,
          onTap: () => ubahCatatan(context, c),
        ),
      );
    }
    return ListView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.paddingOf(context).bottom),
      children: baris,
    );
  }
}

class _Nihil extends StatelessWidget {
  const _Nihil();

  @override
  Widget build(BuildContext context) {
    final w = context.warna;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(40, 56, 40, 24),
      child: Column(
        children: [
          const BulatIkon(Gambar.cari, rona: Rona.netral, ukuran: 84),
          const SizedBox(height: 20),
          Text(
            'Tidak ada yang cocok',
            textAlign: TextAlign.center,
            style: huruf(21, berat: tebal, warna: w.tinta),
          ),
          const SizedBox(height: 10),
          Text(
            'Coba kata lain, misalnya pupuk, upah, atau nama blok.',
            textAlign: TextAlign.center,
            style: huruf(16, warna: w.redup, tinggi: 1.5),
          ),
        ],
      ),
    );
  }
}
