import 'package:flutter/material.dart';
import 'package:path_parsing/path_parsing.dart';

/// Ikon garis Nyawit. Isinya path SVG pada kotak 24 x 24.
enum Gambar {
  kembali('M20 12H5M11 5l-7 7 7 7'),
  tambah('M12 5v14M5 12h14'),
  kanan('M9 5l7 7-7 7'),
  kiri('M15 5l-7 7 7 7'),
  bawah('M5 9l7 7 7-7'),
  atas('M5 15l7-7 7 7'),
  cari('M4.5 11a6.5 6.5 0 1 0 13 0a6.5 6.5 0 1 0 -13 0M16 16l4.5 4.5'),
  saring('M4 7h10M18 7h2M4 17h2M10 17h10M14 7a2 2 0 1 0 4 0a2 2 0 1 0 -4 0M6 17a2 2 0 1 0 4 0a2 2 0 1 0 -4 0'),
  kalender('M4 6h16v14H4zM4 10.5h16M8 3.5V7M16 3.5V7'),
  foto('M4 8h4l1.5-2.5h5L16 8h4v11H4zM8.8 13a3.2 3.2 0 1 0 6.4 0a3.2 3.2 0 1 0 -6.4 0'),
  galeri('M4 5h16v14H4zM4 16l5-5 4 4 2.5-2.5L20 17M14.2 9a1.3 1.3 0 1 0 2.6 0a1.3 1.3 0 1 0 -2.6 0'),
  ubah('M4 20l1-4L16 5l3 3L8 19z'),
  centang('M5 12.5l4.5 4.5L19 7.5'),
  grafik('M5 19v-8M12 19V5M19 19v-6'),
  banding('M4 6h12M4 12h16M4 18h7'),
  bel('M6 16v-5a6 6 0 0 1 12 0v5l1.5 2h-15zM10 21h4'),
  awan('M7 18a4.5 4.5 0 0 1 0-9 5.5 5.5 0 0 1 10.5 1.5A3.8 3.8 0 0 1 17 18M12 20v-8M9 14.5l3-3 3 3'),
  bulan('M19 14.5A8 8 0 0 1 9.5 5 8 8 0 1 0 19 14.5z'),
  hapus('M5 7h14M9 7V4h6v3M7 7l1 13h8l1-13'),
  bagikan('M12 15V4M8 7.5L12 4l4 3.5M6 11H5v9h14v-9h-1'),
  unduh('M12 4v11M8 11.5l4 3.5 4-3.5M5 20h14'),
  pupuk('M12 20v-9M12 13c-5 0-7-3-7-7 5 0 7 3 7 7zM12 11c0-3 2-5 6-5 0 4-2 6-6 6'),
  hama(
    'M7.5 13.5a4.5 6 0 1 0 9 0a4.5 6 0 1 0 -9 0M12 8v11M9.5 8a2.5 2.5 0 0 1 5 0M7.5 11L4 9M7.5 14h-4M8 17l-3.5 2M16.5 11L20 9M16.5 14h4M16 17l3.5 2',
  ),
  orang(
    'M5.5 8a3.5 3.5 0 1 0 7 0a3.5 3.5 0 1 0 -7 0M3 20c0-4 2.5-6.5 6-6.5s6 2.5 6 6.5M15.5 4.8a3.5 3.5 0 0 1 0 6.4M17.5 14c2.3.8 3.5 3 3.5 6',
  ),
  truk('M3 6h11v10H3zM14 10h4l3 3v3h-7M5 18a2 2 0 1 0 4 0a2 2 0 1 0 -4 0M15 18a2 2 0 1 0 4 0a2 2 0 1 0 -4 0'),
  alat('M14 4L4 7l1 3 9-2zM11 9l3 11'),
  bibit('M7 20h10l1-6H6zM12 14V7M12 9c-3 0-4.5-1.5-4.5-4C10.5 5 12 6.5 12 9zM12 8c0-2.5 1.5-4 4.5-4 0 2.5-1.5 4-4.5 4'),
  bbm('M5 20V5h9v15zM5 11h9M14 9h2.5v7a1.5 1.5 0 0 0 3 0V8L17 5.5'),
  rawat('M14.5 6.5a4 4 0 0 1 5-1l-3 3 1 2h2l1-1.5a4 4 0 0 1-5.5 4L8 20l-3-3 7-7a4 4 0 0 1 2.5-3.5z'),
  lain(
    'M4.6 12a0.9 0.9 0 1 0 1.8 0a0.9 0.9 0 1 0 -1.8 0M11.1 12a0.9 0.9 0 1 0 1.8 0a0.9 0.9 0 1 0 -1.8 0M17.6 12a0.9 0.9 0 1 0 1.8 0a0.9 0.9 0 1 0 -1.8 0',
  ),
  panen(
    'M8.8 8a3.2 3.2 0 1 0 6.4 0a3.2 3.2 0 1 0 -6.4 0M4.8 14a3.2 3.2 0 1 0 6.4 0a3.2 3.2 0 1 0 -6.4 0M12.8 14a3.2 3.2 0 1 0 6.4 0a3.2 3.2 0 1 0 -6.4 0M12 4.8V2.5M12 17v4',
  ),
  menu('M4 7h16M4 12h16M4 17h10'),
  rumah('M4 11l8-7 8 7v9h-5v-6H9v6H4z'),
  peta('M4 5h9v7H4zM13 5h7v11h-7zM4 12h9v7H4z'),
  dompet('M4 7h14a2 2 0 0 1 2 2v9a2 2 0 0 1-2 2H6a2 2 0 0 1-2-2zM4 7l11-3v3M16 13.5h.5'),
  naik('M12 19V5M6 11l6-6 6 6'),
  turun('M12 5v14M6 13l6 6 6-6'),
  lampu('M9 17h6M10 20.5h4M8.5 14a6 6 0 1 1 7 0c-.6.6-.8 1.5-.8 3H9.3c0-1.5-.2-2.4-.8-3z'),
  jam('M4 12a8 8 0 1 0 16 0a8 8 0 1 0 -16 0M12 7.5V12l3 2'),
  awas('M12 4l9 16H3zM12 10v4.5M12 17.2v.1'),
  urungkan('M8 5L4 9l4 4M4 9h10a5.5 5.5 0 0 1 0 11H9'),
  mundur('M9 6h11v12H9l-6-6zM12.5 9.5l5 5M17.5 9.5l-5 5'),
  tutup('M6 6l12 12M18 6L6 18'),
  berkas('M6 3h8l4 4v14H6zM14 3v4h4'),
  harga('M4 12V4h8l8 8-8 8zM8 8h.01');

  const Gambar(this.path);
  final String path;
}

class Ikon extends StatelessWidget {
  const Ikon(this.gambar, {super.key, this.ukuran = 24, this.warna, this.tebal = 1.8});

  final Gambar gambar;
  final double ukuran;

  /// Kosong: ikut warna ikon di sekitarnya, misalnya warna teks tombol.
  final Color? warna;
  final double tebal;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size.square(ukuran),
    painter: _PelukisIkon(gambar, warna ?? IconTheme.of(context).color ?? const Color(0xFF10201A), tebal),
  );
}

class _PelukisIkon extends CustomPainter {
  const _PelukisIkon(this.gambar, this.warna, this.tebal);

  final Gambar gambar;
  final Color warna;
  final double tebal;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24);
    canvas.drawPath(
      pathSvg(gambar.path),
      Paint()
        ..color = warna
        ..style = PaintingStyle.stroke
        ..strokeWidth = tebal
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_PelukisIkon lama) => lama.gambar != gambar || lama.warna != warna || lama.tebal != tebal;
}

final _tersimpan = <String, Path>{};

/// Mengubah path SVG menjadi [Path]. Hasilnya disimpan, jadi tiap path hanya dibaca sekali.
Path pathSvg(String d) => _tersimpan.putIfAbsent(d, () {
  final path = Path();
  writeSvgPathDataToPath(d, _KePath(path));
  return path;
});

class _KePath extends PathProxy {
  _KePath(this.path);
  final Path path;

  @override
  void moveTo(double x, double y) => path.moveTo(x, y);
  @override
  void lineTo(double x, double y) => path.lineTo(x, y);
  @override
  void cubicTo(double x1, double y1, double x2, double y2, double x3, double y3) =>
      path.cubicTo(x1, y1, x2, y2, x3, y3);
  @override
  void close() => path.close();
}
