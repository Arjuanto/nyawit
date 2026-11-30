import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:nyawit/database/database_helper.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('waktuBackup reads the timestamp from the backup file name', () {
    expect(DatabaseHelper.waktuBackup(File('/data/nyawit_backup/nyawit_backup_20261130T140501.db')),
        DateTime(2026, 11, 30, 14, 5, 1));
    expect(DatabaseHelper.waktuBackup(File('/data/nyawit_backup/lain.db')), isNull);
  });

  test('perluBackupOtomatis counts calendar days and respects off', () {
    bool perlu(DateTime? terakhir, int hari, DateTime sekarang) =>
        DatabaseHelper.perluBackupOtomatis(terakhir: terakhir, intervalHari: hari, sekarang: sekarang);
    final pagi = DateTime(2026, 11, 30, 8);

    expect(perlu(null, 0, pagi), isFalse); // off
    expect(perlu(null, 7, pagi), isTrue); // no backup yet
    expect(perlu(DateTime(2026, 11, 29, 22), 1, pagi), isTrue); // daily: yesterday evening counts
    expect(perlu(DateTime(2026, 11, 30, 7), 1, pagi), isFalse); // already today
    expect(perlu(DateTime(2026, 11, 24, 9), 7, pagi), isFalse); // 6 days
    expect(perlu(DateTime(2026, 11, 23, 23), 7, pagi), isTrue); // 7 days
  });

  test('a failed auto backup is recorded for the backup screen', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    // Auto backup on; no storage plugin in tests, so creating it fails.
    SharedPreferences.setMockInitialValues({DatabaseHelper.keyBackupOtomatis: 1});

    await expectLater(DatabaseHelper.instance.backupOtomatisJikaPerlu(), throwsA(anything));
    expect(await DatabaseHelper.instance.galatBackupOtomatis(), isNotNull);
  });

  test('auto backup off does nothing and records nothing', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});

    expect(await DatabaseHelper.instance.backupOtomatisJikaPerlu(), isNull);
    expect(await DatabaseHelper.instance.galatBackupOtomatis(), isNull);
  });
}
