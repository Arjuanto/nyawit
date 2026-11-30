import 'package:flutter_test/flutter_test.dart';
import 'package:nyawit/utils/csv.dart';

void main() {
  test('csvBaris uses semicolons, comma decimals and quoted text', () {
    expect(csvBaris([1, 'Blok "A"', '2026-11-30', 12.5, 2750, 34375.0, null]),
        '1;"Blok ""A""";"2026-11-30";12,5;2750;34375;');
    expect(csvBaris([0.1 * 3]), '0,3');
    expect(csvBaris(['a;b']), '"a;b"');
  });

  test('csvBom is the UTF-8 byte order mark', () {
    expect(csvBom.codeUnits, [0xFEFF]);
  });
}
