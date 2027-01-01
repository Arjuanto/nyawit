import 'package:flutter/material.dart';
import '../theme/tema.dart';
import '../theme/warna.dart';
import '../utils/tanggal.dart';
import 'ikon.dart';
import 'lembar.dart';
import 'tombol.dart';

/// Membuka pemilih jam dengan langkah lima menit. Hasilnya kosong bila ditutup tanpa memilih.
Future<TimeOfDay?> pilihJam(BuildContext context, String judul, TimeOfDay awal) =>
    bukaLembar(context, (_) => _PilihJam(judul: judul, awal: awal));

class _PilihJam extends StatefulWidget {
  const _PilihJam({required this.judul, required this.awal});

  final String judul;
  final TimeOfDay awal;

  @override
  State<_PilihJam> createState() => _PilihJamState();
}

class _PilihJamState extends State<_PilihJam> {
  static const _cepat = [
    TimeOfDay(hour: 5, minute: 30),
    TimeOfDay(hour: 6, minute: 30),
    TimeOfDay(hour: 12, minute: 0),
    TimeOfDay(hour: 19, minute: 0),
  ];

  late TimeOfDay _jam = widget.awal;

  void _geserJam(int n) => setState(() => _jam = _jam.replacing(hour: (_jam.hour + n) % 24));

  /// Ke kelipatan lima berikutnya, juga dari menit seperti 07:03.
  void _geserMenit(int n) => setState(() {
    final m = n > 0 ? (_jam.minute ~/ 5 + 1) * 5 : ((_jam.minute + 4) ~/ 5 - 1) * 5;
    _jam = _jam.replacing(minute: m % 60);
  });

  @override
  Widget build(BuildContext context) {
    final w = context.warna;
    return IsiLembar(
      anak: [
        JudulLembar(widget.judul),
        MediaQuery.withNoTextScaling(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _putar('jam', _jam.hour, _geserJam),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 0, 18, 8),
                child: ExcludeSemantics(
                  child: Text(
                    ':',
                    style: huruf(54, berat: tebal, warna: w.tinta, tinggi: 1),
                  ),
                ),
              ),
              _putar('menit', _jam.minute, _geserMenit),
            ],
          ),
        ),
        Row(
          spacing: 8,
          children: [
            for (final j in _cepat)
              Expanded(
                child: Cip(
                  jamMenit(j.hour, j.minute),
                  padat: true,
                  aktif: j == _jam,
                  onTap: () => setState(() => _jam = j),
                ),
              ),
          ],
        ),
      ],
      kaki: [Tombol('Pakai ${jamMenit(_jam.hour, _jam.minute)}', onTap: () => Navigator.pop(context, _jam))],
    );
  }

  Widget _putar(String satuan, int nilai, ValueChanged<int> onGeser) {
    final w = context.warna;
    Widget panah(Gambar gambar, String label, int n) => Ketuk(
      onTap: () => onGeser(n),
      label: label,
      latar: w.lembaran,
      sudut: 20,
      child: SizedBox(width: 84, height: 50, child: Center(child: Ikon(gambar, tebal: 2))),
    );
    return Column(
      spacing: 6,
      children: [
        panah(Gambar.atas, 'Tambah $satuan', 1),
        SizedBox(
          width: 84,
          child: Text(
            nilai.toString().padLeft(2, '0'),
            textAlign: TextAlign.center,
            style: huruf(62, berat: tebal, warna: w.tinta, tinggi: 1.15),
          ),
        ),
        panah(Gambar.bawah, 'Kurangi $satuan', -1),
      ],
    );
  }
}
