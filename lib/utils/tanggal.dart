import 'package:flutter/foundation.dart';

const namaBulan = [
  'Januari',
  'Februari',
  'Maret',
  'April',
  'Mei',
  'Juni',
  'Juli',
  'Agustus',
  'September',
  'Oktober',
  'November',
  'Desember',
];
const namaHari = ['Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu'];

/// "Des"
String bulanSingkat(int bulan) => namaBulan[bulan - 1].substring(0, 3);

/// "18 Des"
String tanggalSingkat(DateTime t) => '${t.day} ${bulanSingkat(t.month)}';

/// "18 Des 2026"
String tanggalPendek(DateTime t) => '${tanggalSingkat(t)} ${t.year}';

/// "18 Desember 2026"
String tanggalPanjang(DateTime t) => '${t.day} ${namaBulan[t.month - 1]} ${t.year}';

/// "Jumat, 18 Des 2026"
String tanggalHari(DateTime t) => '${namaHari[t.weekday - 1]}, ${tanggalPendek(t)}';

/// "06:30"
String jamMenit(int jam, int menit) => '${jam.toString().padLeft(2, '0')}:${menit.toString().padLeft(2, '0')}';

/// "22 Des 2026, 19:12"
String waktuLengkap(DateTime t) => '${tanggalPendek(t)}, ${jamMenit(t.hour, t.minute)}';

/// Tanggal tanpa jam.
DateTime hanyaTanggal(DateTime t) => DateTime(t.year, t.month, t.day);

/// "18 Des" bila tahun ini, selain itu dengan tahunnya.
String tanggalRingkas(DateTime t, {DateTime? sekarang}) =>
    t.year == (sekarang ?? DateTime.now()).year ? tanggalSingkat(t) : tanggalPendek(t);

/// "18 Desember" bila tahun ini, selain itu dengan tahunnya.
String judulTanggal(DateTime t, {DateTime? sekarang}) =>
    t.year == (sekarang ?? DateTime.now()).year ? '${t.day} ${namaBulan[t.month - 1]}' : tanggalPanjang(t);

/// Rentang tanggal yang sedang dilihat: satu bulan, semua waktu, atau rentang pilihan sendiri.
@immutable
class Periode {
  /// Rentang bebas, kedua ujungnya ikut dihitung.
  Periode.rentang(DateTime dari, DateTime sampai) : dari = hanyaTanggal(dari), sampai = hanyaTanggal(sampai);

  Periode.bulan(int tahun, int bulan) : dari = DateTime(tahun, bulan), sampai = DateTime(tahun, bulan + 1, 0);

  const Periode.semua() : dari = null, sampai = null;

  final DateTime? dari;
  final DateTime? sampai;

  bool get semuaWaktu => dari == null;

  /// Tepat satu bulan kalender.
  bool get satuBulan => dari != null && dari!.day == 1 && sampai == DateTime(dari!.year, dari!.month + 1, 0);

  bool bulanIni({DateTime? sekarang}) {
    final s = sekarang ?? DateTime.now();
    return satuBulan && dari!.year == s.year && dari!.month == s.month;
  }

  bool memuat(DateTime t) => semuaWaktu || (!t.isBefore(dari!) && t.isBefore(_sesudah!));

  // Hari setelah [sampai]; lewat DateTime supaya aman di pergantian bulan dan tahun.
  DateTime? get _sesudah => sampai == null ? null : DateTime(sampai!.year, sampai!.month, sampai!.day + 1);

  /// Batas untuk kueri basis data: `tanggal >= batasDari AND tanggal < batasSampai`.
  String? get batasDari => dari?.toIso8601String();
  String? get batasSampai => _sesudah?.toIso8601String();

  /// "Des 2026", "Semua waktu", "1 - 10 Des 2026"
  String get label {
    if (semuaWaktu) return 'Semua waktu';
    if (satuBulan) return '${bulanSingkat(dari!.month)} ${dari!.year}';
    if (dari == sampai) return tanggalPendek(dari!);
    if (dari!.year != sampai!.year) return '${tanggalPendek(dari!)} - ${tanggalPendek(sampai!)}';
    if (dari!.month != sampai!.month) return '${tanggalSingkat(dari!)} - ${tanggalPendek(sampai!)}';
    return '${dari!.day} - ${tanggalPendek(sampai!)}';
  }

  /// "Desember 2026", "semua waktu", untuk dipakai di tengah kalimat.
  String get kalimat {
    if (semuaWaktu) return 'semua waktu';
    return satuBulan ? '${namaBulan[dari!.month - 1]} ${dari!.year}' : label;
  }

  @override
  bool operator ==(Object other) => other is Periode && other.dari == dari && other.sampai == sampai;

  @override
  int get hashCode => Object.hash(dari, sampai);
}
