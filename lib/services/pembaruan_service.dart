import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Hanya APK dari sini yang diunduh. Android juga menolak APK yang kunci tanda tangannya berbeda.
const alamatUnduh = 'https://github.com/Arjuanto/nyawit/releases/download/';

/// Rilis yang lebih baru dari aplikasi ini.
class Rilis {
  const Rilis._(this.versi, this.url, this.ukuran);

  final String versi;
  final String url;

  /// "55 MB"
  final String ukuran;

  /// Membaca jawaban GitHub. Kosong bila tidak lebih baru dari [sekarang] atau tidak ada APK-nya.
  static Rilis? baca(Map<String, dynamic> json, String sekarang) {
    final versi = RegExp(r'^v(\d+\.\d+\.\d+)$').firstMatch('${json['tag_name']}')?.group(1);
    if (versi == null || !_lebihBaru(versi, sekarang)) return null;
    for (final a in json['assets'] as List? ?? const []) {
      final url = '${a['browser_download_url']}';
      if (url.startsWith(alamatUnduh) && url.endsWith('.apk')) {
        return Rilis._(versi, url, '${((a['size'] as num) / 1e6).round()} MB');
      }
    }
    return null;
  }

  static bool _lebihBaru(String a, String b) {
    final x = a.split('.').map(int.parse).toList(), y = b.split('.').map(int.parse).toList();
    for (var i = 0; i < 3; i++) {
      if (x[i] != y[i]) return x[i] > y[i];
    }
    return false;
  }
}

enum Unduhan { belum, jalan, siap }

/// Yang perlu dilakukan berikutnya. [tunggu]: unduhan berjalan, atau terpasang sendiri saat aplikasi ditutup.
enum Langkah { mintaIzin, tanyaKuota, unduh, tunggu, tanyaPasang }

/// Keadaan HP untuk satu rilis.
class Keadaan {
  const Keadaan({required this.unduhan, required this.izin, required this.kuota, required this.tanpaKetuk});

  final Unduhan unduhan;

  /// Nyawit boleh memasang aplikasi.
  final bool izin;

  /// Sedang memakai internet berbayar per data.
  final bool kuota;

  /// Android mengizinkan pemasangan tanpa ketukan.
  final bool tanpaKetuk;

  Langkah get langkah => switch (unduhan) {
    Unduhan.jalan => Langkah.tunggu,
    _ when !izin => Langkah.mintaIzin,
    Unduhan.siap => tanpaKetuk ? Langkah.tunggu : Langkah.tanyaPasang,
    Unduhan.belum => kuota ? Langkah.tanyaKuota : Langkah.unduh,
  };
}

/// Mencari, mengunduh, dan memasang rilis baru dari GitHub. Bagian Android-nya di Pembaruan.kt.
class PembaruanService {
  PembaruanService._();
  static final instance = PembaruanService._();

  static const _kanal = MethodChannel('nyawit/pembaruan');
  static const _keyDicek = 'pembaruan_dicek';
  static const _keyRilis = 'pembaruan_rilis';
  static const _keyDitanya = 'pembaruan_ditanya';

  static String get _hariIni => DateTime.now().toIso8601String().substring(0, 10);

  /// Rilis yang lebih baru dari [sekarang]. GitHub ditanya paling sering sekali sehari;
  /// tanpa internet, jawaban terakhir yang dipakai.
  Future<Rilis?> terbaru(String sekarang) async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getString(_keyDicek) != _hariIni) {
      try {
        await prefs.setString(_keyRilis, await _tanyaGithub());
        await prefs.setString(_keyDicek, _hariIni);
      } on IOException catch (e) {
        debugPrint('Belum bisa mengecek pembaruan: $e');
      }
    }
    final jawaban = prefs.getString(_keyRilis);
    return jawaban == null ? null : Rilis.baca(jsonDecode(jawaban) as Map<String, dynamic>, sekarang);
  }

  Future<String> _tanyaGithub() async {
    final klien = HttpClient()..connectionTimeout = const Duration(seconds: 10);
    try {
      final minta = await klien.getUrl(Uri.parse('https://api.github.com/repos/Arjuanto/nyawit/releases/latest'));
      final jawab = await minta.close();
      if (jawab.statusCode != 200) throw HttpException('GitHub menjawab ${jawab.statusCode}');
      return await utf8.decodeStream(jawab);
    } finally {
      klien.close(force: true);
    }
  }

  /// Unduhan untuk versi selain [versi] dihapus, termasuk bekas pembaruan yang sudah terpasang.
  Future<Keadaan> keadaan(String? versi) async {
    final k = (await _kanal.invokeMapMethod<String, Object?>('keadaan', versi))!;
    return Keadaan(
      unduhan: Unduhan.values.byName(k['unduhan']! as String),
      izin: k['izin']! as bool,
      kuota: k['kuota']! as bool,
      tanpaKetuk: k['tanpaKetuk']! as bool,
    );
  }

  /// Membuka pengaturan izin, selesai setelah pemilik HP kembali ke aplikasi.
  Future<void> bukaIzin() => _kanal.invokeMethod('bukaIzin');

  /// Unduhan berjalan terus walau aplikasi ditutup. Tanpa [kuota], menunggu Wi-Fi.
  Future<void> unduh(Rilis r, {required bool kuota}) =>
      _kanal.invokeMethod('unduh', {'versi': r.versi, 'url': r.url, 'kuota': kuota});

  /// Memasang unduhan yang sudah siap, lalu aplikasi tertutup. Dengan [diam], hanya bila tanpa ketukan.
  Future<void> pasang({required bool diam}) => _kanal.invokeMethod('pasang', diam);

  /// Mencatat pertanyaan [langkah], supaya tidak muncul lebih dari sekali sehari.
  Future<bool> bolehTanya(Langkah langkah) async {
    final prefs = await SharedPreferences.getInstance();
    final kini = '${langkah.name} $_hariIni';
    if (prefs.getString(_keyDitanya) == kini) return false;
    return prefs.setString(_keyDitanya, kini);
  }
}
