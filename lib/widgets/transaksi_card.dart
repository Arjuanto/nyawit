import 'package:flutter/material.dart';
import '../models/catatan.dart';
import '../models/kategori.dart';
import '../theme/tema.dart';
import '../theme/warna.dart';
import '../utils/angka.dart';
import 'hiasan.dart';
import 'ikon.dart';
import 'tombol.dart';

/// Satu baris: ikon, dua baris teks, dan angka di kanan.
class TransaksiCard extends StatelessWidget {
  const TransaksiCard({
    super.key,
    required this.ikon,
    required this.judul,
    required this.ket,
    required this.nominal,
    this.ketNominal = '',
    this.masuk = false,
    this.onTap,
  });

  final Widget ikon;
  final String judul;
  final String ket;
  final String nominal;
  final String ketNominal;

  /// Uang masuk, angkanya hijau.
  final bool masuk;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final w = context.warna;
    // Dua baris, supaya tanggal tidak hilang di HP kecil atau saat huruf diperbesar.
    Widget teks(String isi, TextStyle gaya, {int baris = 2}) =>
        Text(isi, maxLines: baris, overflow: TextOverflow.ellipsis, style: gaya);
    final baris = Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(
        children: [
          ikon,
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                teks(judul, huruf(16, berat: sedang, warna: w.tinta)),
                if (ket.isNotEmpty) teks(ket, huruf(14, warna: w.redup)),
              ],
            ),
          ),
          const SizedBox(width: 10),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 150),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    nominal,
                    style: huruf(16, berat: sedang, warna: masuk ? w.hijau : w.tinta),
                  ),
                ),
                if (ketNominal.isNotEmpty) teks(ketNominal, huruf(14, warna: w.redup), baris: 1),
              ],
            ),
          ),
        ],
      ),
    );
    return onTap == null ? baris : Ketuk(onTap: onTap, sudut: 20, child: baris);
  }
}

/// Ikon tandan untuk panen, atau ikon kategori untuk pengeluaran.
class IkonCatatan extends StatelessWidget {
  const IkonCatatan(this.catatan, {super.key});
  final Catatan catatan;

  @override
  Widget build(BuildContext context) {
    final kategori = catatan.pengeluaran?.kategori;
    final (gambar, rona) = kategori == null ? (Gambar.panen, Rona.hijau) : gayaKategori(kategori);
    return BulatIkon(gambar, rona: rona);
  }
}

/// Baris sebuah [Catatan] di daftar yang memuat panen dan pengeluaran: "Panen +Rp ..." atau "Pupuk −Rp ...".
class BarisCatatan extends StatelessWidget {
  const BarisCatatan(this.catatan, {super.key, required this.ket, this.ketNominal = '', this.onTap});

  final Catatan catatan;
  final String ket;
  final String ketNominal;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final masuk = catatan.panen != null;
    return TransaksiCard(
      ikon: IkonCatatan(catatan),
      judul: catatan.pengeluaran?.kategori ?? 'Panen',
      ket: ket,
      nominal: '${masuk ? '+' : minus}${formatRupiah(catatan.nilai)}',
      ketNominal: ketNominal,
      masuk: masuk,
      onTap: onTap,
    );
  }
}

/// Keterangan tanggal di tengah, di atas kelompok catatan.
class PemisahTanggal extends StatelessWidget {
  const PemisahTanggal(this.teks, {super.key});
  final String teks;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 12, bottom: 2),
    child: Text(
      teks,
      textAlign: TextAlign.center,
      style: huruf(14, warna: context.warna.redup),
    ),
  );
}

/// Catatan berurutan dikelompokkan per tanggal, diselingi [PemisahTanggal].
List<Widget> perTanggal(
  List<Catatan> catatan, {
  required String Function(DateTime tanggal, List<Catatan> isi) judul,
  required Widget Function(Catatan) baris,
}) {
  final kelompok = <DateTime, List<Catatan>>{};
  for (final c in catatan) {
    (kelompok[c.tanggal] ??= []).add(c);
  }
  return [
    for (final MapEntry(key: tanggal, value: isi) in kelompok.entries) ...[
      PemisahTanggal(judul(tanggal, isi)),
      for (final c in isi) baris(c),
    ],
  ];
}
