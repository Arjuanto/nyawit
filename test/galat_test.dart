import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:nyawit/utils/galat.dart';

void main() {
  const penuh = 'Ruang penyimpanan HP penuh.';

  test('storage-full errors get a friendly message', () {
    expect(pesanGalat(const FileSystemException('Cannot copy file', '/x.db', OSError('No space left on device', 28))),
        startsWith(penuh));
    expect(pesanGalat(Exception('DatabaseException(database or disk is full (code 13 SQLITE_FULL))')),
        startsWith(penuh));
  });

  test('other errors pass through; FormatException shows only its message', () {
    expect(pesanGalat(const FormatException('File bukan backup Nyawit yang valid')), 'File bukan backup Nyawit yang valid');
    expect(pesanGalat(Exception('lain')), 'Exception: lain');
  });
}
