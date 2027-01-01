import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/warna.dart';
import 'ikon.dart';
import 'logo.dart';

/// Lingkaran lembut berisi ikon.
class BulatIkon extends StatelessWidget {
  const BulatIkon(this.gambar, {super.key, this.rona = Rona.hijau, this.ukuran = 46});

  final Gambar gambar;
  final Rona rona;
  final double ukuran;

  @override
  Widget build(BuildContext context) {
    final (latar, isi) = context.warna.rona(rona);
    return Container(
      width: ukuran,
      height: ukuran,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: latar, shape: BoxShape.circle),
      child: Ikon(gambar, ukuran: (ukuran * 0.48).roundToDouble(), warna: isi),
    );
  }
}

/// Bidang berwarna dengan pelepah sawit dari lambang, dipotong mengikuti bentuk induknya.
class HiasPelepah extends StatelessWidget {
  const HiasPelepah({
    super.key,
    this.alas = Warna.hutan,
    this.daun = Warna.daunHutan,
    this.besar = 1.9,
    this.letak = const Alignment(0.8, 0),
    this.child,
  });

  final Color alas;
  final Color daun;

  /// Lebar pelepah dibanding tinggi bidangnya. Di atas 1, ujung daunnya terpotong.
  final double besar;

  /// Letak tengah pelepah di dalam bidang.
  final Alignment letak;
  final Widget? child;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(painter: _PelukisPelepah(alas, daun, besar, letak), child: child ?? const SizedBox.expand());
}

class _PelukisPelepah extends CustomPainter {
  const _PelukisPelepah(this.alas, this.daun, this.besar, this.letak);

  final Color alas, daun;
  final double besar;
  final Alignment letak;

  @override
  void paint(Canvas canvas, Size size) {
    final tengah = letak.alongSize(size);
    canvas
      ..save()
      ..clipRect(Offset.zero & size)
      ..drawRect(Offset.zero & size, Paint()..color = alas)
      ..translate(tengah.dx, tengah.dy)
      ..scale(size.height * besar / 110) // pelepahnya selebar 110 dari 128
      ..translate(-64, -45.5); // tengah keenam pelepah
    lukisPelepah(canvas, daun);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_PelukisPelepah lama) =>
      lama.alas != alas || lama.daun != daun || lama.besar != besar || lama.letak != letak;
}

/// Lingkaran berpelepah milik sebuah blok.
class BulatBlok extends StatelessWidget {
  const BulatBlok(this.blokId, {super.key, this.ukuran = 46});

  final int? blokId;
  final double ukuran;

  @override
  Widget build(BuildContext context) {
    final (alas, daun) = warnaBlok(blokId);
    return ClipOval(
      child: SizedBox.square(
        dimension: ukuran,
        child: HiasPelepah(alas: alas, daun: daun, besar: 0.7, letak: Alignment.center),
      ),
    );
  }
}

/// Cincin kemajuan: [bagian] dari 0 sampai 1.
class Cincin extends StatelessWidget {
  const Cincin({
    super.key,
    required this.ukuran,
    required this.bagian,
    required this.tebal,
    this.latar,
    this.warna,
    this.child,
  });

  final double ukuran;
  final double bagian;
  final double tebal;
  final Color? latar;
  final Color? warna;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final w = context.warna;
    return CustomPaint(
      painter: _PelukisCincin(
        bagian.isFinite ? bagian.clamp(0, 1).toDouble() : 0,
        tebal,
        latar ?? w.kartu,
        w.rel,
        warna ?? w.isi,
      ),
      child: SizedBox.square(
        dimension: ukuran,
        child: Center(child: child),
      ),
    );
  }
}

class _PelukisCincin extends CustomPainter {
  const _PelukisCincin(this.bagian, this.tebal, this.latar, this.rel, this.warna);

  final double bagian, tebal;
  final Color latar, rel, warna;

  @override
  void paint(Canvas canvas, Size size) {
    final pusat = size.center(Offset.zero);
    final jari = (size.width - tebal) / 2;
    final garis = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = tebal
      ..strokeCap = StrokeCap.round;
    canvas
      ..drawCircle(pusat, jari, Paint()..color = latar)
      ..drawCircle(pusat, jari, garis..color = rel);
    if (bagian > 0) {
      canvas.drawArc(
        Rect.fromCircle(center: pusat, radius: jari),
        -math.pi / 2,
        2 * math.pi * bagian,
        false,
        garis..color = warna,
      );
    }
  }

  @override
  bool shouldRepaint(_PelukisCincin lama) =>
      lama.bagian != bagian || lama.tebal != tebal || lama.latar != latar || lama.rel != rel || lama.warna != warna;
}

/// Garis kecil di atas lembar.
class Gagang extends StatelessWidget {
  const Gagang({super.key});

  @override
  Widget build(BuildContext context) => Center(
    child: Container(
      width: 44,
      height: 4,
      decoration: BoxDecoration(color: context.warna.gagang, borderRadius: BorderRadius.circular(2)),
    ),
  );
}
