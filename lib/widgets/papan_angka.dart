import 'package:flutter/material.dart';
import '../theme/tema.dart';
import '../theme/warna.dart';
import '../utils/angka.dart';
import 'ikon.dart';
import 'tombol.dart';

/// Papan angka besar. Mengirim "0" sampai "9", "000" atau ",", dan [hapusAngka].
class PapanAngka extends StatelessWidget {
  const PapanAngka({super.key, required this.onTombol, this.desimal = false, this.tinggi = 52});

  final ValueChanged<String> onTombol;

  /// Tombol kiri bawah berisi koma, bukan "000".
  final bool desimal;

  /// Tinggi tiap tombol.
  final double tinggi;

  @override
  Widget build(BuildContext context) {
    final w = context.warna;
    final tombol = ['1', '2', '3', '4', '5', '6', '7', '8', '9', desimal ? ',' : '000', '0', hapusAngka];
    return MediaQuery.withNoTextScaling(
      child: Column(
        spacing: 8,
        children: [
          for (var baris = 0; baris < 4; baris++)
            Row(
              spacing: 8,
              children: [
                for (final t in tombol.skip(baris * 3).take(3))
                  Expanded(
                    child: Ketuk(
                      onTap: () => onTombol(t),
                      label: switch (t) {
                        hapusAngka => 'Hapus angka',
                        ',' => 'Koma',
                        _ => t,
                      },
                      latar: w.kartu,
                      sudut: 18,
                      child: SizedBox(
                        height: tinggi,
                        child: Center(
                          child: t == hapusAngka
                              ? Ikon(Gambar.mundur, ukuran: 26, warna: w.tinta)
                              : Text(
                                  t,
                                  style: huruf(24, berat: sedang, warna: w.tinta),
                                ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}
