import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'database/database_helper.dart';
import 'screens/backup_screen.dart';
import 'screens/blok_screen.dart';
import 'screens/catat_screen.dart';
import 'screens/dashboard_screen.dart';
import 'screens/panen_screen.dart';
import 'screens/pengeluaran_screen.dart';
import 'screens/splash_screen.dart';
import 'services/notification_service.dart';
import 'theme/tema.dart';
import 'theme/warna.dart';
import 'utils/galat.dart';
import 'utils/ikut_data.dart';
import 'widgets/ikon.dart';
import 'widgets/lembar.dart';
import 'widgets/tombol.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await NotificationService.instance.init();
  final prefs = await SharedPreferences.getInstance();
  final isDark = prefs.getBool('dark_mode') ?? false;
  runApp(MyApp(isDark: isDark));
}

class MyApp extends StatefulWidget {
  final bool isDark;
  const MyApp({super.key, required this.isDark});

  static MyAppState? of(BuildContext context) => context.findAncestorStateOfType<MyAppState>();

  @override
  State<MyApp> createState() => MyAppState();
}

class MyAppState extends State<MyApp> {
  late bool _isDark = widget.isDark;

  @override
  void initState() {
    super.initState();
    // Selesai selama layar pembuka. Bila gagal, tetap mulai dari bulan ini.
    periodeMula().then((p) => periodeAktif.value = p).ignore();
  }

  bool get isDark => _isDark;

  Future<void> toggleTheme() async {
    setState(() => _isDark = !_isDark);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('dark_mode', _isDark);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Nyawit',
      debugShowCheckedModeBanner: false,
      theme: temaNyawit(Brightness.light),
      darkTheme: temaNyawit(Brightness.dark),
      themeMode: _isDark ? ThemeMode.dark : ThemeMode.light,
      // Huruf besar dari pengaturan HP tetap diikuti, sampai batas yang masih muat di lebar layarnya.
      builder: (context, child) => MediaQuery.withClampedTextScaling(
        maxScaleFactor: (MediaQuery.sizeOf(context).width / 280).clamp(1.15, 1.4),
        child: child!,
      ),
      home: const SplashScreen(nextScreen: HomePage()),
    );
  }
}

/// Layar utama: empat tab dengan tombol catat di tengah.
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  @override
  void initState() {
    super.initState();
    // After the first frame, so the snackbar has a Scaffold; not awaited by startup.
    WidgetsBinding.instance.addPostFrameCallback((_) => _backupOtomatis());
  }

  Future<void> _backupOtomatis() async {
    try {
      await DatabaseHelper.instance.backupOtomatisJikaPerlu();
    } catch (e) {
      debugPrint('Backup otomatis gagal: $e');
      if (!mounted) return;
      pesan(
        context,
        ruangPenuh(e)
            ? 'Backup otomatis gagal: ruang penyimpanan HP penuh.'
            : 'Backup otomatis gagal. Data terbaru belum ter-backup.',
        galat: true,
        aksi: SnackBarAction(
          label: 'Lihat',
          onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const BackupScreen())),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) => AnnotatedRegion(
    value: gayaSistem(Theme.of(context).brightness),
    child: ValueListenableBuilder(
      valueListenable: tabAktif,
      builder: (context, tab, _) => PopScope(
        // Tombol kembali di tab lain membuka beranda dulu, baru menutup aplikasi.
        canPop: tab == Halaman.beranda,
        onPopInvokedWithResult: (keluar, _) {
          if (!keluar) tabAktif.value = Halaman.beranda;
        },
        child: Scaffold(
          body: IndexedStack(
            index: tab.index,
            children: const [DashboardScreen(), BlokScreen(), PanenScreen(), PengeluaranScreen()],
          ),
          bottomNavigationBar: _BilahBawah(tab),
        ),
      ),
    ),
  );
}

class _BilahBawah extends StatelessWidget {
  const _BilahBawah(this.aktif);
  final Halaman aktif;

  @override
  Widget build(BuildContext context) {
    final w = context.warna;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: w.dasar,
        border: Border(top: BorderSide(color: w.garis)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(6, 6, 6, 8),
          child: MediaQuery.withClampedTextScaling(
            maxScaleFactor: 1.1,
            child: Row(
              children: [
                _tab(context, Halaman.beranda, Gambar.rumah, 'Beranda'),
                _tab(context, Halaman.blok, Gambar.peta, 'Blok'),
                Expanded(
                  flex: 18,
                  child: Center(
                    heightFactor: 1,
                    child: Ketuk(
                      onTap: () => catatBaru(context, pengeluaran: aktif == Halaman.pengeluaran),
                      label: 'Catat panen atau pengeluaran',
                      latar: w.isi,
                      sudut: 29,
                      child: SizedBox.square(
                        dimension: 58,
                        child: Center(child: Ikon(Gambar.tambah, ukuran: 28, warna: w.diIsi, tebal: 2.2)),
                      ),
                    ),
                  ),
                ),
                _tab(context, Halaman.panen, Gambar.panen, 'Panen'),
                _tab(context, Halaman.pengeluaran, Gambar.dompet, 'Pengeluaran'),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _tab(BuildContext context, Halaman halaman, Gambar ikon, String label) {
    final w = context.warna;
    final pilih = halaman == aktif;
    final warna = pilih ? w.tinta : w.redup;
    return Expanded(
      // Tab di tepi sedikit lebih lebar, supaya "Pengeluaran" muat di HP kecil.
      flex: halaman == Halaman.beranda || halaman == Halaman.pengeluaran ? 23 : 18,
      child: Ketuk(
        onTap: () => tabAktif.value = halaman,
        dipilih: pilih,
        sudut: 18,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: 3,
            children: [
              Ikon(ikon, warna: warna, tebal: pilih ? 2.2 : 1.7),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  style: huruf(13, berat: sedang, warna: warna),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
