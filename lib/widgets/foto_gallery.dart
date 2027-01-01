import 'dart:io';
import 'package:flutter/material.dart';
import '../theme/tema.dart';
import '../theme/warna.dart';
import 'foto_picker.dart';
import 'foto_preview.dart';
import 'ikon.dart';
import 'tombol.dart';

/// Foto kecil berbentuk kotak.
class FotoKotak extends StatelessWidget {
  const FotoKotak(this.path, {super.key, required this.ukuran, this.nomor = 1, this.onTap});

  final String path;
  final double ukuran;

  /// Urutan foto, untuk pembaca layar.
  final int nomor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final (latar, isi) = context.warna.rona(Rona.hijau);
    return Ketuk(
      onTap: onTap,
      label: 'Lihat foto $nomor',
      latar: latar,
      sudut: 22,
      potong: true,
      child: Ink(
        width: ukuran,
        height: ukuran,
        child: Image.file(
          File(path),
          fit: BoxFit.cover,
          // Foto aslinya jauh lebih besar dari kotaknya; cukup dibaca sebesar yang perlu.
          cacheWidth: (ukuran * 1.4 * MediaQuery.devicePixelRatioOf(context)).round(),
          errorBuilder: (_, _, _) => Center(
            child: Text(
              'Foto tidak ada',
              textAlign: TextAlign.center,
              style: huruf(13, warna: isi),
            ),
          ),
        ),
      ),
    );
  }
}

/// Kotak bergaris putus-putus untuk menambah foto.
class TambahFoto extends StatelessWidget {
  const TambahFoto({super.key, required this.foto, required this.ukuran, this.sesudah});

  final FotoForm foto;
  final double ukuran;

  /// Dipanggil setelah foto dipilih atau batal.
  final VoidCallback? sesudah;

  @override
  Widget build(BuildContext context) {
    final w = context.warna;
    return CustomPaint(
      foregroundPainter: _GarisPutus(w.redup),
      child: Ketuk(
        onTap: () async {
          await tambahFoto(context, foto);
          sesudah?.call();
        },
        label: 'Tambah foto',
        sudut: 22,
        child: SizedBox.square(
          dimension: ukuran,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: 5,
            children: [
              Ikon(Gambar.foto, warna: w.tinta),
              FittedBox(
                child: Text(
                  'Tambah',
                  style: huruf(14, berat: sedang, warna: w.tinta),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GarisPutus extends CustomPainter {
  const _GarisPutus(this.warna);
  final Color warna;

  @override
  void paint(Canvas canvas, Size size) {
    final cat = Paint()
      ..color = warna
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final tepi = Path()
      ..addRRect(RRect.fromRectAndRadius((Offset.zero & size).deflate(0.75), const Radius.circular(21.25)));
    for (final garis in tepi.computeMetrics()) {
      for (var d = 0.0; d < garis.length; d += 9) {
        canvas.drawPath(garis.extractPath(d, d + 5), cat);
      }
    }
  }

  @override
  bool shouldRepaint(_GarisPutus lama) => lama.warna != warna;
}

/// Kartu kecil di layar ubah: foto pertama, jumlahnya, dan tombol Lihat.
class KartuFoto extends StatelessWidget {
  const KartuFoto(this.judul, {super.key, required this.foto, required this.ket, required this.subket});

  final String judul;
  final FotoForm foto;

  /// Keterangan di bawah foto saat dilihat penuh.
  final String ket;
  final String subket;

  @override
  Widget build(BuildContext context) {
    final w = context.warna;
    void buka() => FotoPreview.buka(context, foto, ket: ket, subket: subket);
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 10, 6, 10),
      decoration: BoxDecoration(color: w.lembaran, borderRadius: BorderRadius.circular(26)),
      child: Row(
        children: [
          FotoKotak(foto.paths.first, ukuran: 64, onTap: buka),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  judul,
                  style: huruf(16, berat: sedang, warna: w.tinta),
                ),
                Text('${foto.jumlah} foto menempel', style: huruf(14, warna: w.redup)),
              ],
            ),
          ),
          TombolTeks('Lihat', onTap: buka),
        ],
      ),
    );
  }
}
