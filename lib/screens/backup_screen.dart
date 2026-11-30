import 'dart:io';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import '../database/database_helper.dart';
import '../theme/warna.dart';
import '../utils/galat.dart';

class BackupScreen extends StatefulWidget {
  final VoidCallback? onRestored;

  const BackupScreen({super.key, this.onRestored});

  @override
  State<BackupScreen> createState() => _BackupScreenState();
}

class _BackupScreenState extends State<BackupScreen> {
  var _backups = DatabaseHelper.instance.daftarBackup();
  var _galat = DatabaseHelper.instance.galatBackupOtomatis();
  int? _jumlahDisimpan;
  int? _intervalOtomatis;

  @override
  void initState() {
    super.initState();
    DatabaseHelper.instance.jumlahBackupDisimpan().then((n) {
      if (mounted) setState(() => _jumlahDisimpan = n);
    });
    DatabaseHelper.instance.intervalBackupOtomatis().then((n) {
      if (mounted) setState(() => _intervalOtomatis = n);
    });
  }

  Future<void> _ubahIntervalOtomatis(int hari) async {
    await DatabaseHelper.instance.setIntervalBackupOtomatis(hari);
    if (mounted) setState(() => _intervalOtomatis = hari);
  }

  Future<void> _ubahJumlahDisimpan(int jumlah) async {
    final terhapus = (await _backups).length - jumlah;
    if (terhapus > 0 && mounted) {
      final confirm = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Kurangi Backup Tersimpan'),
          content: Text('$terhapus backup terlama akan dihapus dari HP. Lanjutkan?'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: Colors.red),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Hapus'),
            ),
          ],
        ),
      );
      if (confirm != true) return;
    }
    await DatabaseHelper.instance.setJumlahBackupDisimpan(jumlah);
    if (!mounted) return;
    setState(() {
      _jumlahDisimpan = jumlah;
      _backups = DatabaseHelper.instance.daftarBackup();
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Backup & Export', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: theme.colorScheme.surface,
        surfaceTintColor: Colors.transparent,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // === PERINGATAN BACKUP OTOMATIS GAGAL ===
          FutureBuilder<String?>(
            future: _galat,
            builder: (context, snap) {
              final galat = snap.data;
              if (galat == null) return const SizedBox.shrink();
              return Container(
                margin: const EdgeInsets.only(bottom: 16),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: theme.colorScheme.errorContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.warning_amber_rounded, color: theme.colorScheme.onErrorContainer),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Backup otomatis terakhir gagal',
                              style: TextStyle(fontWeight: FontWeight.w600, color: theme.colorScheme.onErrorContainer)),
                          const SizedBox(height: 2),
                          Text(
                            '${pesanGalat(galat)}\n\nTekan "Backup Data" untuk mencoba lagi.',
                            style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onErrorContainer),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),

          // === BACKUP SECTION ===
          Text('Backup Database', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          Text('Simpan atau pulihkan seluruh data aplikasi', style: theme.textTheme.bodySmall?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant)),
          const SizedBox(height: 12),

          _ActionCard(
            icon: Icons.backup,
            warna: Colors.blue,
            title: 'Backup Data',
            subtitle: 'Simpan semua data dan foto dalam satu file',
            onTap: () => _backupDatabase(context),
          ),
          const SizedBox(height: 8),
          _ActionCard(
            icon: Icons.restore,
            warna: Colors.orange,
            title: 'Restore Data',
            subtitle: 'Pilih file backup dari folder HP, Drive, atau WhatsApp',
            onTap: () => _restoreDatabase(context),
          ),
          FutureBuilder<DateTime?>(
            future: DatabaseHelper.instance.waktuCadanganRestore(),
            builder: (context, snap) {
              final waktu = snap.data;
              if (waktu == null) return const SizedBox.shrink();
              return Padding(
                padding: const EdgeInsets.only(top: 8),
                child: _ActionCard(
                  icon: Icons.undo,
                  warna: Colors.blueGrey,
                  title: 'Batalkan Restore Terakhir',
                  subtitle: 'Kembalikan data seperti sebelum restore ${_formatWaktu(waktu)}',
                  onTap: () => _batalkanRestore(context),
                ),
              );
            },
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.info_outline, size: 16, color: theme.colorScheme.onSurfaceVariant),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Simpan file backup di Drive atau kirim ke diri sendiri, supaya data aman kalau HP hilang atau rusak.',
                  style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                ),
              ),
            ],
          ),

          const SizedBox(height: 28),

          // === BACKUP TERSIMPAN ===
          Text('Backup Tersimpan di HP', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          Text('Ketuk untuk restore, atau tekan ikon tempat sampah untuk menghapus.',
              style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Backup otomatis', style: theme.textTheme.bodyMedium),
                    Text('Dibuat saat aplikasi dibuka',
                        style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                  ],
                ),
              ),
              if (_intervalOtomatis != null)
                DropdownButton<int>(
                  value: DatabaseHelper.pilihanBackupOtomatis.containsKey(_intervalOtomatis) ? _intervalOtomatis : 0,
                  underline: const SizedBox.shrink(),
                  borderRadius: BorderRadius.circular(12),
                  items: [
                    for (final e in DatabaseHelper.pilihanBackupOtomatis.entries)
                      DropdownMenuItem(value: e.key, child: Text(e.value)),
                  ],
                  onChanged: (n) {
                    if (n != null && n != _intervalOtomatis) _ubahIntervalOtomatis(n);
                  },
                ),
            ],
          ),
          Row(
            children: [
              Expanded(child: Text('Jumlah backup disimpan', style: theme.textTheme.bodyMedium)),
              if (_jumlahDisimpan != null)
                DropdownButton<int>(
                  value: _jumlahDisimpan,
                  underline: const SizedBox.shrink(),
                  borderRadius: BorderRadius.circular(12),
                  items: [
                    for (final n in DatabaseHelper.pilihanJumlahBackup)
                      DropdownMenuItem(value: n, child: Text('$n terakhir')),
                  ],
                  onChanged: (n) {
                    if (n != null && n != _jumlahDisimpan) _ubahJumlahDisimpan(n);
                  },
                ),
            ],
          ),
          const SizedBox(height: 8),
          FutureBuilder<List<File>>(
            future: _backups,
            builder: (context, snap) {
              final files = snap.data ?? const <File>[];
              if (files.isEmpty) {
                return Text(
                  snap.connectionState == ConnectionState.done ? 'Belum ada. Tekan "Backup Data" untuk membuat.' : '',
                  style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                );
              }
              return Card(
                margin: EdgeInsets.zero,
                child: Column(
                  children: [
                    for (final (i, file) in files.indexed) ...[
                      if (i > 0) const Divider(height: 1, indent: 56),
                      ListTile(
                        leading: Icon(Icons.history, color: theme.colorScheme.onSurfaceVariant),
                        title: Text(
                          _judulBackup(file),
                          style: const TextStyle(fontWeight: FontWeight.w500),
                        ),
                        subtitle: Text(i == 0 ? 'Terbaru · ${_ukuran(file)}' : _ukuran(file)),
                        trailing: IconButton(
                          tooltip: 'Hapus backup',
                          icon: Icon(Icons.delete_outline, color: theme.colorScheme.onSurfaceVariant),
                          onPressed: () => _hapusBackup(context, file),
                        ),
                        onTap: () => _restoreDatabase(context, path: file.path),
                      ),
                    ],
                  ],
                ),
              );
            },
          ),

          const SizedBox(height: 28),

          // === EXPORT SECTION ===
          Text('Export CSV', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          Text('Export data ke format CSV untuk dibuka di Excel', style: theme.textTheme.bodySmall?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant)),
          const SizedBox(height: 12),

          _ActionCard(
            icon: Icons.agriculture,
            warna: Colors.green,
            title: 'Export Hasil Panen',
            subtitle: 'Semua data panen dalam format CSV',
            onTap: () => _exportPanenCsv(context),
          ),
          const SizedBox(height: 8),
          _ActionCard(
            icon: Icons.account_balance_wallet,
            warna: Colors.red,
            title: 'Export Pengeluaran',
            subtitle: 'Semua data pengeluaran dalam format CSV',
            onTap: () => _exportPengeluaranCsv(context),
          ),
        ],
      ),
    );
  }

  /// Runs [task] behind a blocking spinner; returns its result, or null after showing [gagal].
  Future<T?> _denganLoading<T>(BuildContext context, String gagal, Future<T> Function() task) async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );
    T? hasil;
    Object? galat;
    try {
      hasil = await task();
    } catch (e) {
      galat = e;
    }
    if (!context.mounted) return hasil;
    Navigator.pop(context); // close the spinner
    if (galat != null) {
      _showSnackBar(context, '$gagal: ${pesanGalat(galat)}', isError: true);
    }
    return hasil;
  }

  Future<void> _backupDatabase(BuildContext context) async {
    final path = await _denganLoading(context, 'Gagal backup', DatabaseHelper.instance.createBackupFile);
    if (path == null) return;
    setState(() {
      _backups = DatabaseHelper.instance.daftarBackup();
      _galat = DatabaseHelper.instance.galatBackupOtomatis(); // cleared by the successful backup
    });
    await Share.shareXFiles([XFile(path)], text: 'Backup Nyawit');
  }

  /// Restores [path] when given (saved backup), otherwise asks the user to pick a file.
  Future<void> _restoreDatabase(BuildContext context, {String? path}) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Restore Data'),
        content: const Text(
          'Data saat ini akan diganti dengan isi file backup.\n\n'
          'Kalau salah file, restore bisa dibatalkan dari layar ini.\n\n'
          'Lanjutkan?',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.orange),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Restore'),
          ),
        ],
      ),
    );
    if (confirm != true) return;

    final sourcePath = path ?? (await FilePicker.platform.pickFiles())?.files.single.path;
    if (sourcePath == null || !context.mounted) return;

    final ok = await _denganLoading(context, 'Gagal restore', () async {
      await DatabaseHelper.instance.restoreFrom(sourcePath);
      return true;
    });
    if (ok == true && context.mounted) {
      _showSnackBar(context, 'Data berhasil dipulihkan');
      widget.onRestored?.call();
      Navigator.pop(context);
    }
  }

  Future<void> _hapusBackup(BuildContext context, File file) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Backup'),
        content: Text(
          'Hapus backup ${_judulBackup(file)} dari HP?\n\n'
          'Data di aplikasi tidak berubah. Salinan yang sudah dibagikan ke Drive atau WhatsApp juga tidak ikut terhapus.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    try {
      await file.delete();
    } catch (e) {
      if (context.mounted) _showSnackBar(context, 'Gagal menghapus backup: $e', isError: true);
    }
    if (mounted) setState(() => _backups = DatabaseHelper.instance.daftarBackup());
  }

  String _judulBackup(File f) {
    final w = DatabaseHelper.waktuBackup(f);
    return w == null ? 'Backup' : _formatWaktu(w);
  }

  String _ukuran(File f) {
    final mb = f.lengthSync() / (1024 * 1024);
    return mb < 1 ? '${(mb * 1024).toStringAsFixed(0)} KB' : '${mb.toStringAsFixed(1).replaceAll('.', ',')} MB';
  }

  static const _bulan = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];

  String _formatWaktu(DateTime t) =>
      '${t.day} ${_bulan[t.month - 1]} ${t.year}, ${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  Future<void> _batalkanRestore(BuildContext context) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Batalkan Restore'),
        content: const Text(
          'Data sekarang (hasil restore) akan diganti dengan data sebelum restore.\n\n'
          'Data hasil restore bisa dipulihkan lagi dari file backup-nya.\n\n'
          'Lanjutkan?',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Kembalikan')),
        ],
      ),
    );
    if (confirm != true || !context.mounted) return;

    final ok = await _denganLoading(context, 'Gagal mengembalikan data', () async {
      await DatabaseHelper.instance.batalkanRestore();
      return true;
    });
    if (ok == true && context.mounted) {
      _showSnackBar(context, 'Data sebelum restore berhasil dikembalikan');
      widget.onRestored?.call();
      Navigator.pop(context);
    }
  }

  Future<void> _exportPanenCsv(BuildContext context) async {
    final path = await _denganLoading(context, 'Gagal export', () async {
      final file = File('${(await getTemporaryDirectory()).path}/nyawit_panen.csv');
      await file.writeAsString(await DatabaseHelper.instance.exportPanenCsv());
      return file.path;
    });
    if (path != null) await Share.shareXFiles([XFile(path)], text: 'Export Hasil Panen');
  }

  Future<void> _exportPengeluaranCsv(BuildContext context) async {
    final path = await _denganLoading(context, 'Gagal export', () async {
      final file = File('${(await getTemporaryDirectory()).path}/nyawit_pengeluaran.csv');
      await file.writeAsString(await DatabaseHelper.instance.exportPengeluaranCsv());
      return file.path;
    });
    if (path != null) await Share.shareXFiles([XFile(path)], text: 'Export Pengeluaran');
  }

  void _showSnackBar(BuildContext context, String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red : null,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }
}

class _ActionCard extends StatelessWidget {
  final IconData icon;
  final MaterialColor warna;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _ActionCard({
    required this.icon,
    required this.warna,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: warna.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: warnaTeks(context, warna), size: 24),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
                    const SizedBox(height: 2),
                    Text(subtitle, style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant)),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: Theme.of(context).colorScheme.onSurfaceVariant),
            ],
          ),
        ),
      ),
    );
  }
}
