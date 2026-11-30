import 'package:flutter_test/flutter_test.dart';
import 'package:nyawit/services/notification_service.dart';

void main() {
  test('panenTimes keeps the cycle from the anchor and skips past dates', () {
    final anchor = DateTime(2026, 1, 1, 7);
    final now = DateTime(2026, 1, 20, 12);
    final times = NotificationService.panenTimes(anchor, 14, now, count: 3);
    expect(times, [DateTime(2026, 1, 29, 7), DateTime(2026, 2, 12, 7), DateTime(2026, 2, 26, 7)]);
  });

  test('panenTimes fires today if the time has not passed', () {
    final now = DateTime(2026, 3, 1, 6);
    final times = NotificationService.panenTimes(DateTime(2026, 3, 1, 7), 30, now, count: 2);
    expect(times, [DateTime(2026, 3, 1, 7), DateTime(2026, 3, 31, 7)]);
  });

  test('pengeluaranTimes rolls into next month and year', () {
    final now = DateTime(2026, 12, 10, 9);
    final times = NotificationService.pengeluaranTimes(5, 8, 0, now, count: 2);
    expect(times, [DateTime(2027, 1, 5, 8), DateTime(2027, 2, 5, 8)]);
  });
}
