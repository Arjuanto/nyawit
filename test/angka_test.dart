import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nyawit/utils/angka.dart';

void main() {
  test('parseAngka accepts comma or dot decimals', () {
    expect(parseAngka('1,5'), 1.5);
    expect(parseAngka(' 2.25 '), 2.25);
    expect(parseAngka('abc'), isNull);
    expect(parseAngka(null), isNull);
  });

  test('parseRupiah treats dots as thousands', () {
    expect(parseRupiah('1.500.000'), 1500000);
    expect(parseRupiah('Rp 2.750'), 2750);
    expect(parseRupiah('2.500,5'), 2500.5);
    expect(parseRupiah('1500'), 1500);
  });

  test('formatAngka round-trips through parseRupiah', () {
    expect(formatAngka(1500000), '1.500.000');
    expect(formatAngka(2500.5), '2.500,5');
    expect(formatAngka(950), '950');
    for (final v in <double>[0.5, 999, 1000, 1234567.25]) {
      expect(parseRupiah(formatAngka(v)), v);
    }
  });

  test('RupiahInputFormatter adds dots and keeps cursor after typed digit', () {
    final f = RupiahInputFormatter();
    TextEditingValue type(String text, int cursor) => f.formatEditUpdate(
        TextEditingValue.empty, TextEditingValue(text: text, selection: TextSelection.collapsed(offset: cursor)));

    expect(type('1500000', 7).text, '1.500.000');
    expect(type('1.500.000', 9).selection.baseOffset, 9);
    expect(type('2500,50', 7).text, '2.500,50');
    expect(type('1,2,3', 5).text, '1,23');
    expect(type('Rp abc', 6).text, '');
    final mid = type('1.5900', 4); // inserted 9 after "1.5"
    expect(mid.text, '15.900');
    expect(mid.selection.baseOffset, 4); // cursor right after the inserted 9: "15.9|00"
    expect(parseRupiah(type('2500000', 7).text), 2500000);
  });

  test('formatRupiahRingkas shortens large amounts', () {
    expect(formatRupiahRingkas(12500000), 'Rp 12,5 jt');
    expect(formatRupiahRingkas(850000), 'Rp 850 rb');
    expect(formatRupiahRingkas(2000000), 'Rp 2 jt');
    expect(formatRupiahRingkas(1200000000), 'Rp 1,2 M');
    expect(formatRupiahRingkas(-3500), '-Rp 3,5 rb');
    expect(formatRupiahRingkas(750), 'Rp 750');
    expect(formatRupiahRingkas(3150000), 'Rp 3,2 jt'); // 3.15 is 3.1499... as a double
    expect(formatRupiahRingkas(999900), 'Rp 1 jt');
    expect(formatRupiahRingkas(155017760), 'Rp 155 jt');
  });

  test('formatRupiah rounds to whole rupiah and puts the minus first', () {
    expect(formatRupiah(19443000), 'Rp 19.443.000');
    expect(formatRupiah(5511450.4), 'Rp 5.511.450');
    expect(formatRupiah(-204000), '\u2212Rp 204.000');
    expect(formatRupiah(0), 'Rp 0');
  });

  test('ketikAngka builds a number one key at a time', () {
    String ketik(String tombol, {String awal = '', int maks = 6}) =>
        tombol.split(' ').fold(awal, (isi, t) => ketikAngka(isi, t, maksDigit: maks));

    expect(ketik('1 9 0 0'), '1900');
    expect(ketik('0 0 5'), '5'); // no leading zeros
    expect(ketik('000 2'), '2');
    expect(ketik('1 9 0 0 , 5 5 5'), '1900,55'); // two decimals at most
    expect(ketik(', 5'), '0,5');
    expect(ketik('1 , , 5'), '1,5');
    expect(ketik('3 1 5 0 000', maks: 10), '3150000');
    expect(ketik('1 2 3 4 5 6 7'), '123456');
    expect(ketik('000', awal: '12345'), '12345'); // does not fit, so nothing is added
    expect(ketik('< <', awal: '12'), '');
    expect(ketik('<'), '');
    expect(ketik('<', awal: '12,'), '12');
  });

  test('tampilAngka and isiAngka convert between keypad and screen', () {
    expect(tampilAngka(''), '0');
    expect(tampilAngka('1900'), '1.900');
    expect(tampilAngka('2500,5'), '2.500,5');
    expect(tampilAngka('12,'), '12,');
    for (final v in <double>[640, 1900.5, 3150000, 12.25]) {
      expect(parseRupiah(tampilAngka(isiAngka(v))), v);
    }
  });
}
