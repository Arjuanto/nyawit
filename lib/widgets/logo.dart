import 'package:flutter/material.dart';
import 'ikon.dart';

/// Lambang Nyawit: pohon sawit dengan tiga buah. Digambar langsung supaya tajam di semua ukuran.
class LogoNyawit extends StatelessWidget {
  const LogoNyawit({super.key, this.ukuran = 44, this.alas});

  final double ukuran;

  /// Warna di belakang lambang. Dipakai sebagai garis pemisah antar buah.
  final Color? alas;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Logo Nyawit',
    image: true,
    child: CustomPaint(
      size: Size.square(ukuran),
      painter: PelukisLogo(alas: alas ?? alasLogo),
    ),
  );
}

/// Lambang di dalam lingkaran hijau tua, untuk kepala layar.
class LogoBulat extends StatelessWidget {
  const LogoBulat({super.key, this.ukuran = 44});
  final double ukuran;

  @override
  Widget build(BuildContext context) => Container(
    width: ukuran,
    height: ukuran,
    alignment: Alignment.center,
    decoration: const BoxDecoration(color: alasLogo, shape: BoxShape.circle),
    child: LogoNyawit(ukuran: ukuran * 0.68),
  );
}

const alasLogo = Color(0xFF17452A);

const _pelepah = [
  'M64 58C67 38 57 17 37 9C46 23 51 41 64 58Z',
  'M64 58C55 33 30 24 9 42C29 39 48 44 64 58Z',
  'M64 58C44 47 19 54 13 82C26 67 44 60 64 58Z',
];

/// Melukis keenam pelepah lambang, pada bidang 128 x 128.
void lukisPelepah(Canvas canvas, Color warna) {
  final cat = Paint()..color = warna;
  void separuh() {
    for (final p in _pelepah) {
      canvas.drawPath(pathSvg(p), cat);
    }
  }

  separuh();
  canvas
    ..save()
    ..translate(128, 0)
    ..scale(-1, 1);
  separuh();
  canvas.restore();
}

class PelukisLogo extends CustomPainter {
  const PelukisLogo({
    this.daun = const Color(0xFF8FD07C),
    this.batang = const Color(0xFFF1F5EF),
    this.buah = const Color(0xFFF08A24),
    this.alas = alasLogo,
  });

  final Color daun, batang, buah, alas;

  static const _letakBuah = [Offset(53, 66), Offset(75, 66), Offset(64, 83)];

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 128);
    canvas.drawPath(pathSvg('M58 78L55 121H73L70 78Z'), Paint()..color = batang);
    lukisPelepah(canvas, daun);
    for (final o in _letakBuah) {
      canvas.drawCircle(o, 11, Paint()..color = buah);
      canvas.drawCircle(
        o,
        11,
        Paint()
          ..color = alas
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4,
      );
    }
  }

  @override
  bool shouldRepaint(PelukisLogo lama) =>
      lama.daun != daun || lama.batang != batang || lama.buah != buah || lama.alas != alas;
}
