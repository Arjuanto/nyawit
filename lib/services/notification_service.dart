import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:shared_preferences/shared_preferences.dart';

class NotificationService {
  static final NotificationService instance = NotificationService._();
  NotificationService._();

  final _plugin = FlutterLocalNotificationsPlugin();
  static const _channelId = 'nyawit_reminders';
  static const _channelName = 'Pengingat Nyawit';

  static const keyPanenEnabled = 'notif_panen_enabled';
  static const keyPanenInterval = 'notif_panen_interval';
  static const keyPanenHour = 'notif_panen_hour';
  static const keyPanenMinute = 'notif_panen_minute';
  static const keyPanenAnchor = 'notif_panen_anchor';
  static const keyPengeluaranEnabled = 'notif_pengeluaran_enabled';
  static const keyPengeluaranDay = 'notif_pengeluaran_day';
  static const keyPengeluaranHour = 'notif_pengeluaran_hour';
  static const keyPengeluaranMinute = 'notif_pengeluaran_minute';

  static const panenNotifId = 100;
  static const pengeluaranNotifId = 200;

  Future<void> init() async {
    tz_data.initializeTimeZones();

    const androidSettings = AndroidInitializationSettings('ic_notification');
    const initSettings = InitializationSettings(android: androidSettings);
    await _plugin.initialize(initSettings);

    await _restoreScheduledNotifications();
  }

  Future<bool> requestPermission() async {
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (android != null) {
      final granted = await android.requestNotificationsPermission();
      return granted ?? false;
    }
    return true;
  }

  Future<void> _restoreScheduledNotifications() async {
    final prefs = await SharedPreferences.getInstance();

    if (prefs.getBool(keyPanenEnabled) == true) {
      final interval = prefs.getInt(keyPanenInterval) ?? 14;
      final hour = prefs.getInt(keyPanenHour) ?? 7;
      final minute = prefs.getInt(keyPanenMinute) ?? 0;
      final anchor = DateTime.tryParse(prefs.getString(keyPanenAnchor) ?? '');
      await schedulePanenReminder(intervalDays: interval, hour: hour, minute: minute, anchor: anchor);
    }

    if (prefs.getBool(keyPengeluaranEnabled) == true) {
      final day = prefs.getInt(keyPengeluaranDay) ?? 1;
      final hour = prefs.getInt(keyPengeluaranHour) ?? 8;
      final minute = prefs.getInt(keyPengeluaranMinute) ?? 0;
      await schedulePengeluaranReminder(dayOfMonth: day, hour: hour, minute: minute);
    }
  }

  // shortcut: one-shot notifications for the next [_ahead] occurrences, re-armed on
  // every app start (init). Upgrade to a background job if users skip the app for months.
  static const _ahead = 12;

  static const _details = NotificationDetails(
    android: AndroidNotificationDetails(
      _channelId,
      _channelName,
      importance: Importance.high,
      priority: Priority.high,
      icon: 'ic_notification', // white silhouette; adaptive launcher icons break small icons on Android 8
    ),
  );

  /// Next [count] reminder times after [now], every [intervalDays] days starting at [anchor].
  static List<DateTime> panenTimes(DateTime anchor, int intervalDays, DateTime now, {int count = _ahead}) {
    final out = <DateTime>[];
    for (var k = 0; out.length < count; k++) {
      final t = DateTime(anchor.year, anchor.month, anchor.day + k * intervalDays, anchor.hour, anchor.minute);
      if (t.isAfter(now)) out.add(t);
    }
    return out;
  }

  /// Next [count] monthly reminder times after [now] on [dayOfMonth] (1-28).
  static List<DateTime> pengeluaranTimes(int dayOfMonth, int hour, int minute, DateTime now, {int count = _ahead}) {
    final out = <DateTime>[];
    for (var k = 0; out.length < count; k++) {
      final t = DateTime(now.year, now.month + k, dayOfMonth, hour, minute);
      if (t.isAfter(now)) out.add(t);
    }
    return out;
  }

  Future<void> _cancelSeries(int baseId) async {
    for (var i = 0; i < _ahead; i++) {
      await _plugin.cancel(baseId + i);
    }
  }

  Future<void> _scheduleSeries(int baseId, String title, String body, List<DateTime> times) async {
    await _cancelSeries(baseId);
    for (var i = 0; i < times.length; i++) {
      await _plugin.zonedSchedule(
        baseId + i,
        title,
        body,
        // tz.local is never set (UTC), so convert the device-local instant instead.
        tz.TZDateTime.from(times[i], tz.local),
        _details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
      );
    }
  }

  /// [anchor] keeps the existing cycle (used on app start); null starts a new cycle today.
  Future<void> schedulePanenReminder({
    required int intervalDays,
    required int hour,
    required int minute,
    DateTime? anchor,
  }) async {
    final now = DateTime.now();
    final start = anchor ?? DateTime(now.year, now.month, now.day, hour, minute);

    await _scheduleSeries(
      panenNotifId,
      'Pengingat Panen',
      'Sudah waktunya cek dan catat hasil panen kebun Anda!',
      panenTimes(start, intervalDays, now),
    );

    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(keyPanenEnabled, true);
    await prefs.setInt(keyPanenInterval, intervalDays);
    await prefs.setInt(keyPanenHour, hour);
    await prefs.setInt(keyPanenMinute, minute);
    await prefs.setString(keyPanenAnchor, start.toIso8601String());
  }

  /// Next panen reminder time, or null when disabled.
  Future<DateTime?> nextPanen() async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool(keyPanenEnabled) != true) return null;
    final anchor = DateTime.tryParse(prefs.getString(keyPanenAnchor) ?? '');
    if (anchor == null) return null;
    return panenTimes(anchor, prefs.getInt(keyPanenInterval) ?? 14, DateTime.now(), count: 1).first;
  }

  /// Next pengeluaran reminder time, or null when disabled.
  Future<DateTime?> nextPengeluaran() async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool(keyPengeluaranEnabled) != true) return null;
    return pengeluaranTimes(
      prefs.getInt(keyPengeluaranDay) ?? 1,
      prefs.getInt(keyPengeluaranHour) ?? 8,
      prefs.getInt(keyPengeluaranMinute) ?? 0,
      DateTime.now(),
      count: 1,
    ).first;
  }

  Future<void> cancelPanenReminder() async {
    await _cancelSeries(panenNotifId);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(keyPanenEnabled, false);
  }

  Future<void> schedulePengeluaranReminder({
    required int dayOfMonth,
    required int hour,
    required int minute,
  }) async {
    await _scheduleSeries(
      pengeluaranNotifId,
      'Pengingat Pengeluaran',
      'Jangan lupa catat pengeluaran kebun bulan ini!',
      pengeluaranTimes(dayOfMonth, hour, minute, DateTime.now()),
    );

    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(keyPengeluaranEnabled, true);
    await prefs.setInt(keyPengeluaranDay, dayOfMonth);
    await prefs.setInt(keyPengeluaranHour, hour);
    await prefs.setInt(keyPengeluaranMinute, minute);
  }

  Future<void> cancelPengeluaranReminder() async {
    await _cancelSeries(pengeluaranNotifId);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(keyPengeluaranEnabled, false);
  }

  Future<void> showTestNotification({required String title, required String body}) async {
    await _plugin.show(0, title, body, _details);
  }

  Future<void> cancelAll() async {
    await _plugin.cancelAll();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(keyPanenEnabled, false);
    await prefs.setBool(keyPengeluaranEnabled, false);
  }
}
