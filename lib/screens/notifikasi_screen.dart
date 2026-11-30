import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../theme/warna.dart';
import '../services/notification_service.dart';

class NotifikasiScreen extends StatefulWidget {
  const NotifikasiScreen({super.key});

  @override
  State<NotifikasiScreen> createState() => _NotifikasiScreenState();
}

class _NotifikasiScreenState extends State<NotifikasiScreen> {
  final _notifService = NotificationService.instance;

  bool _panenEnabled = false;
  int _panenInterval = 14;
  TimeOfDay _panenTime = const TimeOfDay(hour: 7, minute: 0);
  DateTime? _panenNext;

  bool _pengeluaranEnabled = false;
  int _pengeluaranDay = 1;
  TimeOfDay _pengeluaranTime = const TimeOfDay(hour: 8, minute: 0);
  DateTime? _pengeluaranNext;

  bool _loading = true;

  static const _intervalOptions = [7, 14, 21, 30];
  static const _dayOptions = [1, 5, 10, 15, 20, 25, 28];
  static const _hari = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];
  static const _bulan = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _panenEnabled = prefs.getBool(NotificationService.keyPanenEnabled) ?? false;
      _panenInterval = prefs.getInt(NotificationService.keyPanenInterval) ?? 14;
      _panenTime = TimeOfDay(
        hour: prefs.getInt(NotificationService.keyPanenHour) ?? 7,
        minute: prefs.getInt(NotificationService.keyPanenMinute) ?? 0,
      );
      _pengeluaranEnabled = prefs.getBool(NotificationService.keyPengeluaranEnabled) ?? false;
      _pengeluaranDay = prefs.getInt(NotificationService.keyPengeluaranDay) ?? 1;
      _pengeluaranTime = TimeOfDay(
        hour: prefs.getInt(NotificationService.keyPengeluaranHour) ?? 8,
        minute: prefs.getInt(NotificationService.keyPengeluaranMinute) ?? 0,
      );
      _loading = false;
    });
    await _refreshNext();
  }

  Future<void> _refreshNext() async {
    final panen = await _notifService.nextPanen();
    final pengeluaran = await _notifService.nextPengeluaran();
    if (!mounted) return;
    setState(() {
      _panenNext = panen;
      _pengeluaranNext = pengeluaran;
    });
  }

  /// Only asks the OS for permission when turning a reminder on.
  Future<bool> _bolehAktif(bool enabled) async {
    if (!enabled || await _notifService.requestPermission()) return true;
    _showSnack('Izin notifikasi ditolak. Aktifkan di pengaturan HP.');
    return false;
  }

  Future<void> _schedulePanen() => _notifService.schedulePanenReminder(
        intervalDays: _panenInterval,
        hour: _panenTime.hour,
        minute: _panenTime.minute,
      );

  Future<void> _schedulePengeluaran() => _notifService.schedulePengeluaranReminder(
        dayOfMonth: _pengeluaranDay,
        hour: _pengeluaranTime.hour,
        minute: _pengeluaranTime.minute,
      );

  Future<void> _togglePanen(bool enabled) async {
    if (!await _bolehAktif(enabled)) return;
    setState(() => _panenEnabled = enabled);
    enabled ? await _schedulePanen() : await _notifService.cancelPanenReminder();
    await _refreshNext();
  }

  Future<void> _togglePengeluaran(bool enabled) async {
    if (!await _bolehAktif(enabled)) return;
    setState(() => _pengeluaranEnabled = enabled);
    enabled ? await _schedulePengeluaran() : await _notifService.cancelPengeluaranReminder();
    await _refreshNext();
  }

  Future<void> _updatePanen({int? interval, TimeOfDay? time}) async {
    setState(() {
      _panenInterval = interval ?? _panenInterval;
      _panenTime = time ?? _panenTime;
    });
    if (_panenEnabled) {
      await _schedulePanen();
      await _refreshNext();
    }
  }

  Future<void> _updatePengeluaran({int? day, TimeOfDay? time}) async {
    setState(() {
      _pengeluaranDay = day ?? _pengeluaranDay;
      _pengeluaranTime = time ?? _pengeluaranTime;
    });
    if (_pengeluaranEnabled) {
      await _schedulePengeluaran();
      await _refreshNext();
    }
  }

  Future<TimeOfDay?> _pickTime(TimeOfDay initial) => showTimePicker(context: context, initialTime: initial);

  void _showSnack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  String _formatTime(TimeOfDay time) =>
      '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';

  String? _formatNext(DateTime? t) => t == null
      ? null
      : 'Berikutnya: ${_hari[t.weekday - 1]}, ${t.day} ${_bulan[t.month - 1]} ${t.year} · '
          '${_formatTime(TimeOfDay.fromDateTime(t))}';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pengingat', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: theme.colorScheme.surface,
        surfaceTintColor: Colors.transparent,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              children: [
                _ReminderCard(
                  icon: Icons.agriculture,
                  warna: Colors.orange,
                  judul: 'Pengingat Panen',
                  deskripsi: 'Ingatkan untuk mencatat hasil panen',
                  aktif: _panenEnabled,
                  berikutnya: _formatNext(_panenNext),
                  onToggle: _togglePanen,
                  pilihanLabel: 'Ulangi setiap',
                  pilihan: [
                    for (final d in _intervalOptions)
                      ChoiceChip(
                        label: Text('$d hari'),
                        selected: d == _panenInterval,
                        onSelected: (_) => _updatePanen(interval: d),
                      ),
                  ],
                  jam: _formatTime(_panenTime),
                  onPilihJam: () async {
                    final t = await _pickTime(_panenTime);
                    if (t != null) await _updatePanen(time: t);
                  },
                ),
                const SizedBox(height: 12),
                _ReminderCard(
                  icon: Icons.account_balance_wallet,
                  warna: Colors.red,
                  judul: 'Pengingat Pengeluaran',
                  deskripsi: 'Ingatkan untuk mencatat pengeluaran bulanan',
                  aktif: _pengeluaranEnabled,
                  berikutnya: _formatNext(_pengeluaranNext),
                  onToggle: _togglePengeluaran,
                  pilihanLabel: 'Tanggal setiap bulan',
                  pilihan: [
                    for (final d in _dayOptions)
                      ChoiceChip(
                        label: Text('Tgl $d'),
                        selected: d == _pengeluaranDay,
                        onSelected: (_) => _updatePengeluaran(day: d),
                      ),
                  ],
                  jam: _formatTime(_pengeluaranTime),
                  onPilihJam: () async {
                    final t = await _pickTime(_pengeluaranTime);
                    if (t != null) await _updatePengeluaran(time: t);
                  },
                ),
                const SizedBox(height: 16),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.info_outline, size: 16, color: theme.colorScheme.onSurfaceVariant),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Pengingat dijadwalkan ulang setiap aplikasi dibuka. '
                        'Buka aplikasi minimal sekali dalam 3 bulan agar pengingat tetap berjalan.',
                        style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                      ),
                    ),
                  ],
                ),
              ],
            ),
    );
  }
}

class _ReminderCard extends StatelessWidget {
  final IconData icon;
  final MaterialColor warna;
  final String judul;
  final String deskripsi;
  final bool aktif;
  final String? berikutnya;
  final ValueChanged<bool> onToggle;
  final String pilihanLabel;
  final List<Widget> pilihan;
  final String jam;
  final VoidCallback onPilihJam;

  const _ReminderCard({
    required this.icon,
    required this.warna,
    required this.judul,
    required this.deskripsi,
    required this.aktif,
    required this.berikutnya,
    required this.onToggle,
    required this.pilihanLabel,
    required this.pilihan,
    required this.jam,
    required this.onPilihJam,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final redup = theme.colorScheme.onSurfaceVariant;

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: warna.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, color: warnaTeks(context, warna)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(judul, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                      Text(deskripsi, style: TextStyle(fontSize: 12, color: redup)),
                    ],
                  ),
                ),
                Switch(value: aktif, onChanged: onToggle),
              ],
            ),
            if (aktif) ...[
              if (berikutnya != null) ...[
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.notifications_active_outlined, size: 16, color: theme.colorScheme.onPrimaryContainer),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          berikutnya!,
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: theme.colorScheme.onPrimaryContainer),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 16),
              Text(pilihanLabel, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
              const SizedBox(height: 8),
              Wrap(spacing: 8, runSpacing: 8, children: pilihan),
              const SizedBox(height: 8),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.access_time, color: redup),
                title: const Text('Jam pengingat'),
                trailing: FilledButton.tonal(onPressed: onPilihJam, child: Text(jam)),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
