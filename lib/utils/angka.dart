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
  String f(double x, String satuan) {
    final s = x.toStringAsFixed(x >= 100 ? 0 : 1).replaceAll(RegExp(r'\.0$'), '').replaceAll('.', ',');
    return '${sign}Rp $s $satuan';
  }
  if (a >= 1e9) return f(a / 1e9, 'M');
  if (a >= 1e6) return f(a / 1e6, 'jt');
  if (a >= 1e3) return f(a / 1e3, 'rb');
  return '${sign}Rp ${a.toStringAsFixed(0)}';
}
