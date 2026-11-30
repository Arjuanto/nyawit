/// One CSV row for Excel with Indonesian regional settings:
/// `;` between columns, `,` as decimal separator, text always quoted.
String csvBaris(List<Object?> kolom) => kolom.map(_sel).join(';');

String _sel(Object? v) {
  if (v == null) return '';
  if (v is num) {
    // Round away float noise (0.1 * 3), drop trailing zeros, comma decimals.
    final s = v.toStringAsFixed(2).replaceAll(RegExp(r'\.?0+$'), '');
    return s.replaceAll('.', ',');
  }
  return '"${v.toString().replaceAll('"', '""')}"';
}

/// UTF-8 BOM so Excel detects the encoding instead of guessing ANSI.
const csvBom = '\uFEFF';
