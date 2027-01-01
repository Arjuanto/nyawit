import 'package:flutter/material.dart';

/// Pasangan warna lembut untuk lingkaran ikon: latar dan isinya.
enum Rona { hijau, merah, kuning, biru, ungu, lemon, toska, cokelat, netral }

/// Semua warna Nyawit, untuk mode terang dan gelap. Ambil lewat `context.warna`.
@immutable
class Warna {
  const Warna._({
    required this.dasar,
    required this.lembaran,
    required this.kartu,
    required this.tinta,
    required this.redup,
    required this.hijau,
    required this.isi,
    required this.diIsi,
    required this.merah,
    required this.diMerah,
    required this.garis,
    required this.kolom,
    required this.rel,
    required this.mati,
    required this.matiMuda,
    required this.keluar,
    required this.gagang,
    required this.pilih,
    required this.diPilih,
    required this.tirai,
    required Map<Rona, (Color, Color)> rona,
  }) : _rona = rona;

  /// Latar layar.
  final Color dasar;

  /// Latar abu lembut di bawah kartu.
  final Color lembaran;

  /// Kartu di atas lembaran.
  final Color kartu;

  /// Teks utama.
  final Color tinta;

  /// Teks pendukung.
  final Color redup;

  /// Teks dan ikon hijau.
  final Color hijau;

  /// Tombol utama, cincin, batang.
  final Color isi;

  /// Teks di atas [isi].
  final Color diIsi;

  /// Teks merah, tombol hapus.
  final Color merah;

  /// Teks di atas [merah].
  final Color diMerah;

  /// Garis tipis.
  final Color garis;

  /// Latar kolom isian.
  final Color kolom;

  /// Sisa cincin yang belum terisi.
  final Color rel;

  /// Yang tidak bisa dipilih, batang yang tidak dipilih.
  final Color mati;

  /// Tombol yang belum bisa ditekan.
  final Color matiMuda;

  /// Batang pengeluaran.
  final Color keluar;

  /// Garis kecil di atas lembar.
  final Color gagang;

  /// Pilihan yang aktif.
  final Color pilih;

  /// Teks di atas [pilih].
  final Color diPilih;

  /// Bayangan di belakang lembar.
  final Color tirai;

  final Map<Rona, (Color, Color)> _rona;

  /// Latar dan isi lingkaran ikon.
  (Color, Color) rona(Rona r) => _rona[r]!;

  /// Hijau tua berpelepah (kartu panen, layar pembuka), sama di kedua mode.
  static const hutan = Color(0xFF0E4A34);
  static const daunHutan = Color(0xFF1D6448);
  static const teksHutan = Color(0xFFBFE3D0);

  static const terang = Warna._(
    dasar: Color(0xFFFFFFFF),
    lembaran: Color(0xFFF2F5F3),
    kartu: Color(0xFFFFFFFF),
    tinta: Color(0xFF10201A),
    redup: Color(0xFF5A6761),
    hijau: Color(0xFF0B7A4B),
    isi: Color(0xFF0B7A4B),
    diIsi: Color(0xFFFFFFFF),
    merah: Color(0xFFBF3A22),
    diMerah: Color(0xFFFFFFFF),
    garis: Color(0xFFE3E9E5),
    kolom: Color(0xFFEAF0EC),
    rel: Color(0xFFDDF3E7),
    mati: Color(0xFFD5DCD8),
    matiMuda: Color(0xFFE3E8E5),
    keluar: Color(0xFFE2634A),
    gagang: Color(0xFFCBD5CF),
    pilih: Color(0xFF10201A),
    diPilih: Color(0xFFFFFFFF),
    tirai: Color(0x9410201A),
    rona: {
      Rona.hijau: (Color(0xFFDDF3E7), Color(0xFF0B7A4B)),
      Rona.merah: (Color(0xFFFBE6E1), Color(0xFFBF3A22)),
      Rona.kuning: (Color(0xFFFCEFD3), Color(0xFF8A5A00)),
      Rona.biru: (Color(0xFFE1EEF8), Color(0xFF1F5F8F)),
      Rona.ungu: (Color(0xFFECE6F7), Color(0xFF5B3E96)),
      Rona.lemon: (Color(0xFFEDF4D2), Color(0xFF56680C)),
      Rona.toska: (Color(0xFFDCF1F1), Color(0xFF1A6468)),
      Rona.cokelat: (Color(0xFFF4E9E0), Color(0xFF7C4A28)),
      Rona.netral: (Color(0xFFEAF0EC), Color(0xFF10201A)),
    },
  );

  static const gelap = Warna._(
    dasar: Color(0xFF141F1A),
    lembaran: Color(0xFF0B1310),
    kartu: Color(0xFF1A2721),
    tinta: Color(0xFFEDF4F0),
    redup: Color(0xFF9DB0A7),
    hijau: Color(0xFF62D39B),
    isi: Color(0xFF62D39B),
    diIsi: Color(0xFF0B1F15),
    merah: Color(0xFFFF9D8A),
    diMerah: Color(0xFF3A0F06),
    garis: Color(0xFF26332D),
    kolom: Color(0xFF22302A),
    rel: Color(0xFF20392E),
    mati: Color(0xFF3B4A43),
    matiMuda: Color(0xFF2B3831),
    keluar: Color(0xFFF0775E),
    gagang: Color(0xFF44544C),
    pilih: Color(0xFFEDF4F0),
    diPilih: Color(0xFF10201A),
    tirai: Color(0xA3000000),
    rona: {
      Rona.hijau: (Color(0xFF173A2A), Color(0xFF62D39B)),
      Rona.merah: (Color(0xFF45231C), Color(0xFFFF9D8A)),
      Rona.kuning: (Color(0xFF40330F), Color(0xFFF4C95F)),
      Rona.biru: (Color(0xFF16334A), Color(0xFF8CC6F2)),
      Rona.ungu: (Color(0xFF31274A), Color(0xFFC6B2F5)),
      Rona.lemon: (Color(0xFF2F3A10), Color(0xFFC8DD6A)),
      Rona.toska: (Color(0xFF123A3C), Color(0xFF7FD6DA)),
      Rona.cokelat: (Color(0xFF40291A), Color(0xFFE8B48E)),
      Rona.netral: (Color(0xFF22302A), Color(0xFFEDF4F0)),
    },
  );
}

extension WarnaContext on BuildContext {
  Warna get warna => Theme.of(this).brightness == Brightness.dark ? Warna.gelap : Warna.terang;
}

/// Warna alas dan daun tiap blok, supaya mudah dikenali di semua layar. Tetap sama walau daftar blok berubah.
(Color, Color) warnaBlok(int? id) => _warnaBlok[((id ?? 1) - 1) % _warnaBlok.length];

const _warnaBlok = [
  (Color(0xFF0E4A34), Color(0xFF5DB98C)),
  (Color(0xFF0B7A4B), Color(0xFF8FDDB6)),
  (Color(0xFF3F9A6E), Color(0xFFD3F1E1)),
  (Color(0xFFB3640F), Color(0xFFFFDFA8)),
  (Color(0xFF1A6468), Color(0xFF8FD6DA)),
  (Color(0xFF6B7F1A), Color(0xFFDCEB9A)),
];
