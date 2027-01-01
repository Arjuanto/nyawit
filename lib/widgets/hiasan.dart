import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import '../theme/warna.dart';
import 'ikon.dart';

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

/// Pola titik seperti jarak tanam sawit (selang-seling), dipotong mengikuti bentuk induknya.
class PolaTitik extends StatelessWidget {
  const PolaTitik({
    super.key,
    this.alas = Warna.hutan,
    this.titik = Warna.titikHutan,
    this.jari = 3,
    this.jarak = const Size(16, 28),
    this.child,
  });

  final Color alas;
  final Color titik;
  final double jari;

  /// Jarak antar titik: mendatar dan menurun (dua baris).
  final Size jarak;
  final Widget? child;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(painter: _PelukisTitik(alas, titik, jari, jarak), child: child ?? const SizedBox.expand());
}

class _PelukisTitik extends CustomPainter {
  const _PelukisTitik(this.alas, this.titik, this.jari, this.jarak);

  final Color alas, titik;
  final double jari;
  final Size jarak;

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..clipRect(Offset.zero & size)
      ..drawRect(Offset.zero & size, Paint()..color = alas);
    final letak = <Offset>[];
    for (var baris = 0; baris * jarak.height / 2 <= size.height + jari; baris++) {
      final geser = baris.isOdd ? jarak.width / 2 : 0.0;
      for (var x = geser; x <= size.width + jari; x += jarak.width) {
        letak.add(Offset(x, baris * jarak.height / 2));
      }
    }
    canvas.drawPoints(
      ui.PointMode.points,
      letak,
      Paint()
        ..color = titik
        ..strokeWidth = jari * 2
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_PelukisTitik lama) =>
      lama.alas != alas || lama.titik != titik || lama.jari != jari || lama.jarak != jarak;
}

/// Lingkaran berpola milik sebuah blok.
class BulatBlok extends StatelessWidget {
  const BulatBlok(this.blokId, {super.key, this.ukuran = 46});

  final int? blokId;
  final double ukuran;

  @override
  Widget build(BuildContext context) {
    final (alas, titik) = polaBlok(blokId);
    return ClipOval(
      child: SizedBox.square(
        dimension: ukuran,
        child: PolaTitik(alas: alas, titik: titik, jari: 2.4, jarak: const Size(12, 20)),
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
