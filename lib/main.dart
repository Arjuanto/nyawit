import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'screens/dashboard_screen.dart';
import 'screens/blok_screen.dart';
import 'screens/panen_screen.dart';
import 'screens/pengeluaran_screen.dart';
import 'screens/backup_screen.dart';
import 'screens/notifikasi_screen.dart';
import 'screens/laporan_screen.dart';
import 'screens/grafik_blok_screen.dart';
import 'screens/splash_screen.dart';
import 'services/notification_service.dart';
import 'database/database_helper.dart';
import 'utils/galat.dart';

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

  static _MyAppState? of(BuildContext context) => context.findAncestorStateOfType<_MyAppState>();

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  late bool _isDark;

  @override
  void initState() {
    super.initState();
    _isDark = widget.isDark;
  }

  bool get isDark => _isDark;

  Future<void> toggleTheme() async {
    setState(() => _isDark = !_isDark);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('dark_mode', _isDark);
  }

  ThemeData _buildTheme(Brightness brightness) {
    return ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFF2E7D32),
        brightness: brightness,
      ),
      useMaterial3: true,
      cardTheme: CardThemeData(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: brightness == Brightness.light ? Colors.grey.shade200 : Colors.grey.shade800),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        ),
      ),
      dialogTheme: DialogThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 70,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        indicatorShape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Nyawit',
      debugShowCheckedModeBanner: false,
      theme: _buildTheme(Brightness.light),
      darkTheme: _buildTheme(Brightness.dark),
      themeMode: _isDark ? ThemeMode.dark : ThemeMode.light,
      home: SplashScreen(nextScreen: const HomePage()),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _selectedIndex = 0;

  final _dashboardKey = GlobalKey<DashboardScreenState>();
  final _blokKey = GlobalKey<BlokScreenState>();
  final _panenKey = GlobalKey<PanenScreenState>();
  final _pengeluaranKey = GlobalKey<PengeluaranScreenState>();

  static const _titles = ['Dashboard', 'Blok Kebun', 'Hasil Panen', 'Pengeluaran'];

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
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            ruangPenuh(e)
                ? 'Backup otomatis gagal: ruang penyimpanan HP penuh.'
                : 'Backup otomatis gagal. Data terbaru belum ter-backup.',
          ),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 10),
          action: SnackBarAction(label: 'Lihat', onPressed: _bukaBackup),
        ),
      );
    }
  }

  void _bukaBackup() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => BackupScreen(onRestored: _refreshAllTabs)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final appState = MyApp.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _titles[_selectedIndex],
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: false,
        backgroundColor: theme.colorScheme.surface,
        surfaceTintColor: Colors.transparent,
        actions: [
          if (_selectedIndex == 0) ...[
            IconButton(
              tooltip: 'Grafik per Blok',
              icon: const Icon(Icons.bar_chart),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const GrafikBlokScreen()),
                );
              },
            ),
            IconButton(
              tooltip: 'Laporan PDF',
              icon: const Icon(Icons.picture_as_pdf_outlined),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const LaporanScreen()),
                );
              },
            ),
            PopupMenuButton<String>(
              tooltip: 'Menu lainnya',
              onSelected: (value) {
                switch (value) {
                  case 'notif':
                    Navigator.push(context, MaterialPageRoute(builder: (_) => const NotifikasiScreen()));
                  case 'tema':
                    appState?.toggleTheme();
                  case 'backup':
                    _bukaBackup();
                }
              },
              itemBuilder: (_) => [
                const PopupMenuItem(
                  value: 'notif',
                  child: ListTile(leading: Icon(Icons.notifications_outlined), title: Text('Pengingat'), contentPadding: EdgeInsets.zero),
                ),
                PopupMenuItem(
                  value: 'tema',
                  child: ListTile(
                    leading: Icon(appState?.isDark == true ? Icons.light_mode_outlined : Icons.dark_mode_outlined),
                    title: Text(appState?.isDark == true ? 'Mode Terang' : 'Mode Gelap'),
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
                const PopupMenuItem(
                  value: 'backup',
                  child: ListTile(leading: Icon(Icons.settings_outlined), title: Text('Backup & Export'), contentPadding: EdgeInsets.zero),
                ),
              ],
            ),
          ],
        ],
      ),
      body: IndexedStack(
        index: _selectedIndex,
        children: [
          DashboardScreen(key: _dashboardKey),
          BlokScreen(key: _blokKey),
          PanenScreen(key: _panenKey),
          PengeluaranScreen(key: _pengeluaranKey),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) {
          setState(() => _selectedIndex = index);
          _refreshCurrentTab(index);
        },
        destinations: const [
          NavigationDestination(icon: Icon(Icons.dashboard_outlined), selectedIcon: Icon(Icons.dashboard), label: 'Dashboard'),
          NavigationDestination(icon: Icon(Icons.grid_view_outlined), selectedIcon: Icon(Icons.grid_view), label: 'Blok'),
          NavigationDestination(icon: Icon(Icons.agriculture_outlined), selectedIcon: Icon(Icons.agriculture), label: 'Panen'),
          NavigationDestination(icon: Icon(Icons.account_balance_wallet_outlined), selectedIcon: Icon(Icons.account_balance_wallet), label: 'Pengeluaran'),
        ],
      ),
      floatingActionButton: (_selectedIndex >= 1 && _selectedIndex <= 3)
          ? FloatingActionButton.extended(
              onPressed: _onAddPressed,
              icon: const Icon(Icons.add),
              label: Text(_selectedIndex == 1 ? 'Blok' : _selectedIndex == 2 ? 'Panen' : 'Pengeluaran'),
            )
          : null,
    );
  }

  void _refreshAllTabs() {
    _dashboardKey.currentState?.refreshData();
    _blokKey.currentState?.refreshData();
    _panenKey.currentState?.refreshData();
    _pengeluaranKey.currentState?.refreshData();
  }

  void _refreshCurrentTab(int index) {
    switch (index) {
      case 0:
        _dashboardKey.currentState?.refreshData();
        break;
      case 1:
        _blokKey.currentState?.refreshData();
        break;
      case 2:
        _panenKey.currentState?.refreshData();
        break;
      case 3:
        _pengeluaranKey.currentState?.refreshData();
        break;
    }
  }

  void _onAddPressed() {
    switch (_selectedIndex) {
      case 1:
        _blokKey.currentState?.showAddDialog();
        break;
      case 2:
        _panenKey.currentState?.showAddDialog();
        break;
      case 3:
        _pengeluaranKey.currentState?.showAddDialog();
        break;
    }
  }
}
