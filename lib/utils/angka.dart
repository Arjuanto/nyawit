import 'package:flutter/services.dart';

/// Parses user-typed numbers; accepts a comma as decimal separator ("1,5").
double? parseAngka(String? s) => double.tryParse((s ?? '').trim().replaceAll(',', '.'));

/// Parses rupiah: dots are thousand separators ("1.500.000"), comma is decimal.
/// shortcut: "2500.5" reads as 25005, fine because rupiah amounts are typed with dots as thousands.
double? parseRupiah(String? s) =>
    parseAngka((s ?? '').replaceAll(RegExp(r'Rp|\s|\.', caseSensitive: false), ''));

/// Indonesian number format ("1.500.000", "2.500,5"); also the inverse of [parseRupiah].
String formatAngka(double v) {
  final parts = v.toStringAsFixed(2).split('.');
  final ribuan = parts[0].replaceAllMapped(RegExp(r'\B(?=(\d{3})+$)'), (_) => '.');
  final desimal = parts[1].replaceAll(RegExp(r'0+$'), '');
  return desimal.isEmpty ? ribuan : '$ribuan,$desimal';
}

/// "Rp 1.500.000". Minus ditulis di depan: "−Rp 204.000".
String formatRupiah(double v) => '${v < 0 ? minus : ''}Rp ${formatAngka(v.abs().roundToDouble())}';

/// Tanda minus yang lebarnya sama dengan tanda plus.
const minus = '\u2212';

/// Adds thousand dots while typing ("1500000" -> "1.500.000"); one comma allowed for decimals.
class RupiahInputFormatter extends TextInputFormatter {
  // Digits plus the first comma; everything else (dots, letters) is dropped.
  static String _clean(String s) {
    final buf = StringBuffer();
    var comma = false;
    for (final ch in s.split('')) {
      if (RegExp(r'\d').hasMatch(ch)) {
        buf.write(ch);
      } else if (ch == ',' && !comma) {
        comma = true;
        buf.write(ch);
      }
    }
    return buf.toString();
  }

  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final cursor = newValue.selection.baseOffset.clamp(0, newValue.text.length);
    final clean = _clean(newValue.text);
    final parts = clean.split(',');
    final ribuan = parts[0].replaceAllMapped(RegExp(r'\B(?=(\d{3})+$)'), (_) => '.');
    final formatted = parts.length > 1 ? '$ribuan,${parts[1]}' : ribuan;

    // Keep the cursor after the same number of typed characters.
    var kept = _clean(newValue.text.substring(0, cursor)).length;
    var pos = 0;
    while (kept > 0 && pos < formatted.length) {
      if (formatted[pos] != '.') kept--;
      pos++;
    }
    return TextEditingValue(text: formatted, selection: TextSelection.collapsed(offset: pos));
  }
}

/// Short rupiah for tight spaces: "Rp 12,5 jt", "Rp 850 rb", "Rp 1,2 M".
String formatRupiahRingkas(double v) {
  final a = v.abs();
  final sign = v < 0 ? '-' : '';
  // Rounded from the full amount: 3.15 is stored as 3.1499..., so toStringAsFixed would give 3,1.
  String f(double per, String satuan) {
    final x = a >= per * 100 ? (a / per).roundToDouble() : (a / (per / 10)).roundToDouble() / 10;
    final s = x.toStringAsFixed(1).replaceAll(RegExp(r'\.0$'), '').replaceAll('.', ',');
    return '${sign}Rp $s $satuan';
  }
  // Thresholds half a step early, so 999.900 becomes "Rp 1 jt" instead of "Rp 1000 rb".
  if (a >= 999.5e6) return f(1e9, 'M');
  if (a >= 999.5e3) return f(1e6, 'jt');
  if (a >= 1e3) return f(1e3, 'rb');
  return '${sign}Rp ${a.toStringAsFixed(0)}';
}

/// Mengetik lewat papan angka: menambahkan [tombol] ("0" sampai "9", "000", ",") ke [isi], atau
/// menghapus satu angka untuk [hapusAngka]. [isi] berupa digit dengan paling banyak satu koma.
/// Tombol yang membuat angkanya terlalu panjang diabaikan.
String ketikAngka(String isi, String tombol, {int maksDigit = 6}) {
  if (tombol == hapusAngka) return isi.isEmpty ? '' : isi.substring(0, isi.length - 1);
  final koma = isi.indexOf(',');
  if (tombol == ',') return koma >= 0 ? isi : '${isi.isEmpty ? '0' : isi},';
  final baru = koma >= 0 ? isi + tombol : (isi + tombol).replaceFirst(RegExp(r'^0+(?=\d)'), '');
  final muat = koma >= 0 ? baru.length - koma <= 3 : baru.length <= maksDigit; // dua angka di belakang koma
  return muat ? baru : isi;
}

const hapusAngka = '<';

/// Isi papan angka untuk ditampilkan: "1900" jadi "1.900", "2500,5" jadi "2.500,5".
String tampilAngka(String isi) {
  final bagian = (isi.isEmpty ? '0' : isi).split(',');
  final ribuan = bagian[0].replaceAllMapped(RegExp(r'\B(?=(\d{3})+$)'), (_) => '.');
  return bagian.length > 1 ? '$ribuan,${bagian[1]}' : ribuan;
}

/// Kebalikan dari [tampilAngka]: nilai tersimpan jadi isi papan angka.
String isiAngka(double v) => formatAngka(v).replaceAll('.', '');
