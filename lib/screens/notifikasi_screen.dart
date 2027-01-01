import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/notification_service.dart';
import '../theme/tema.dart';
import '../theme/warna.dart';
import '../utils/tanggal.dart';
import '../widgets/halaman.dart';
import '../widgets/hiasan.dart';
import '../widgets/ikon.dart';
import '../widgets/lembar.dart';
import '../widgets/pilih_jam.dart';
import '../widgets/tombol.dart';

/// Pengaturan pengingat panen dan pengeluaran.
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
    if (mounted) pesan(context, 'Izin notifikasi ditolak. Aktifkan di pengaturan HP.', galat: true);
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

  @override
  Widget build(BuildContext context) {
    final w = context.warna;
    return Scaffold(
      appBar: kepalaLayar(context, 'Pengingat'),
      body: _loading
          ? null
          : SafeArea(
              top: false,
              child: CustomScrollView(
                slivers: [
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _KartuPengingat(
                            ikon: Gambar.panen,
                            rona: Rona.hijau,
                            judul: 'Catat panen',
                            aktif: _panenEnabled,
                            berikutnya: _panenNext,
                            onUbah: _togglePanen,
                            labelPilihan: 'Ulangi setiap',
                            pilihan: {for (final d in _intervalOptions) d: '$d hari'},
                            dipilih: _panenInterval,
                            onPilih: (d) => _updatePanen(interval: d),
                            jam: _panenTime,
                            onJam: () async {
                              final t = await pilihJam(context, 'Jam pengingat panen', _panenTime);
                              if (t != null) await _updatePanen(time: t);
                            },
                          ),
                          const SizedBox(height: 14),
                          _KartuPengingat(
                            ikon: Gambar.dompet,
                            rona: Rona.kuning,
                            judul: 'Catat pengeluaran',
                            aktif: _pengeluaranEnabled,
                            berikutnya: _pengeluaranNext,
                            onUbah: _togglePengeluaran,
                            labelPilihan: 'Tanggal setiap bulan',
                            pilihan: {for (final d in _dayOptions) d: '$d'},
                            dipilih: _pengeluaranDay,
                            onPilih: (d) => _updatePengeluaran(day: d),
                            jam: _pengeluaranTime,
                            onJam: () async {
                              final t = await pilihJam(context, 'Jam pengingat pengeluaran', _pengeluaranTime);
                              if (t != null) await _updatePengeluaran(time: t);
                            },
                          ),
                          const SizedBox(height: 24),
                          const Spacer(),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 6),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              spacing: 10,
                              children: [
                                Ikon(Gambar.lampu, ukuran: 20, warna: w.redup),
                                Expanded(
                                  child: Text(
                                    'Buka aplikasi minimal sekali dalam 3 bulan agar pengingat tetap berjalan.',
                                    style: huruf(14, warna: w.redup, tinggi: 1.45),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}

class _KartuPengingat extends StatelessWidget {
  const _KartuPengingat({
    required this.ikon,
    required this.rona,
    required this.judul,
    required this.aktif,
    required this.berikutnya,
    required this.onUbah,
    required this.labelPilihan,
    required this.pilihan,
    required this.dipilih,
    required this.onPilih,
    required this.jam,
    required this.onJam,
  });

  final Gambar ikon;
  final Rona rona;
  final String judul;
  final bool aktif;
  final DateTime? berikutnya;
  final ValueChanged<bool> onUbah;
  final String labelPilihan;

  /// Nilai dan tulisannya.
  final Map<int, String> pilihan;
  final int dipilih;
  final ValueChanged<int> onPilih;
  final TimeOfDay jam;
  final VoidCallback onJam;

  @override
  Widget build(BuildContext context) {
    final w = context.warna;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: w.lembaran, borderRadius: BorderRadius.circular(28)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            spacing: 12,
            children: [
              BulatIkon(ikon, rona: rona, ukuran: 50),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      judul,
                      style: huruf(18, berat: tebal, warna: w.tinta),
                    ),
                    Text(
                      !aktif
                          ? 'Mati'
                          : berikutnya == null
                          ? ''
                          : 'Berikutnya ${tanggalHari(berikutnya!)}',
                      style: huruf(14, warna: w.redup),
                    ),
                  ],
                ),
              ),
              Sakelar(nyala: aktif, onUbah: onUbah, label: 'Pengingat ${judul.toLowerCase()}'),
            ],
          ),
          if (aktif) ...[
            const SizedBox(height: 16),
            Text(
              labelPilihan,
              style: huruf(15, berat: sedang, warna: w.tinta),
            ),
            const SizedBox(height: 9),
            KisiCip(pilihan: pilihan, dipilih: dipilih, onPilih: onPilih, latar: w.kartu),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Jam',
                    style: huruf(15, berat: sedang, warna: w.tinta),
                  ),
                ),
                Ketuk(
                  onTap: onJam,
                  label: 'Ganti jam, sekarang ${jamMenit(jam.hour, jam.minute)}',
                  latar: w.kartu,
                  sudut: 23,
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 46),
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    child: Row(
                      spacing: 8,
                      children: [
                        Ikon(Gambar.jam, ukuran: 20, warna: w.hijau, tebal: 2),
                        Text(
                          jamMenit(jam.hour, jam.minute),
                          style: huruf(18, berat: tebal, warna: w.tinta),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
