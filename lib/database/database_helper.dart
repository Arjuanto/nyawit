import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/blok.dart';
import '../models/catatan.dart';
import '../utils/csv.dart';
import '../models/hasil_panen.dart';
import '../models/pengeluaran.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  /// Naik setiap kali data berubah. Layar yang menampilkan data mendengarkan ini, lihat `IkutData`.
  final perubahan = ValueNotifier<int>(0);

  /// Mengabari layar setelah [tulis] selesai, juga bila gagal di tengah jalan.
  Future<T> _kabari<T>(Future<T> tulis) async {
    try {
      return await tulis;
    } finally {
      perubahan.value++;
    }
  }

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('nyawit.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(
      path,
      version: 3,
      // sqflite leaves foreign keys off; without this CASCADE / SET NULL never run.
      onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
      onCreate: _createDB,
      onUpgrade: _upgradeDB,
    );
  }

  Future<void> _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE blok (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nama_blok TEXT NOT NULL,
        luas_hektar REAL NOT NULL,
        jumlah_pohon INTEGER NOT NULL,
        keterangan TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE hasil_panen (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        blok_id INTEGER NOT NULL,
        tanggal_panen TEXT NOT NULL,
        berat_kg REAL NOT NULL,
        harga_per_kg REAL NOT NULL,
        keterangan TEXT,
        FOREIGN KEY (blok_id) REFERENCES blok (id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE pengeluaran (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        blok_id INTEGER,
        tanggal TEXT NOT NULL,
        kategori TEXT NOT NULL,
        jumlah REAL NOT NULL,
        keterangan TEXT,
        FOREIGN KEY (blok_id) REFERENCES blok (id) ON DELETE SET NULL
      )
    ''');

    await _createFotoTable(db);
  }

  Future<void> _createFotoTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS foto (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        tipe TEXT NOT NULL,
        referensi_id INTEGER NOT NULL,
        path TEXT NOT NULL
      )
    ''');
  }

  Future<void> _upgradeDB(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await _createFotoTable(db);
    }
    if (oldVersion < 3) {
      // Rows orphaned while foreign keys were off.
      await db.delete('hasil_panen', where: 'blok_id NOT IN (SELECT id FROM blok)');
      await db.update('pengeluaran', {'blok_id': null},
          where: 'blok_id IS NOT NULL AND blok_id NOT IN (SELECT id FROM blok)');
    }
  }

  // === BLOK ===

  Future<int> insertBlok(Blok blok) async {
    final db = await database;
    return _kabari(db.insert('blok', blok.toMap()));
  }

  Future<List<Blok>> getAllBlok() async {
    final db = await database;
    final result = await db.query('blok', orderBy: 'nama_blok ASC');
    return result.map((map) => Blok.fromMap(map)).toList();
  }

  Future<Blok?> getBlokById(int id) async {
    final db = await database;
    final result = await db.query('blok', where: 'id = ?', whereArgs: [id]);
    if (result.isEmpty) return null;
    return Blok.fromMap(result.first);
  }

  Future<int> updateBlok(Blok blok) async {
    final db = await database;
    return _kabari(db.update('blok', blok.toMap(), where: 'id = ?', whereArgs: [blok.id]));
  }

  Future<int> deleteBlok(int id) async {
    final db = await database;
    // CASCADE removes the panen rows, but their photos live outside the FK chain.
    final panen = await db.query('hasil_panen', columns: ['id'], where: 'blok_id = ?', whereArgs: [id]);
    for (final row in panen) {
      await deleteFotoByRef('panen', row['id'] as int);
    }
    return _kabari(db.delete('blok', where: 'id = ?', whereArgs: [id]));
  }

  // === HASIL PANEN ===

  Future<int> insertHasilPanen(HasilPanen panen) async {
    final db = await database;
    return _kabari(db.insert('hasil_panen', panen.toMap()));
  }

  Future<List<HasilPanen>> getAllHasilPanen() async {
    final db = await database;
    final result = await db.query('hasil_panen', orderBy: 'tanggal_panen DESC');
    return result.map((map) => HasilPanen.fromMap(map)).toList();
  }

  Future<int> updateHasilPanen(HasilPanen panen) async {
    final db = await database;
    return _kabari(db.update('hasil_panen', panen.toMap(), where: 'id = ?', whereArgs: [panen.id]));
  }

  Future<int> deleteHasilPanen(int id) async {
    final db = await database;
    return _kabari(db.delete('hasil_panen', where: 'id = ?', whereArgs: [id]));
  }

  // === PENGELUARAN ===

  Future<int> insertPengeluaran(Pengeluaran pengeluaran) async {
    final db = await database;
    return _kabari(db.insert('pengeluaran', pengeluaran.toMap()));
  }

  Future<List<Pengeluaran>> getAllPengeluaran() async {
    final db = await database;
    final result = await db.query('pengeluaran', orderBy: 'tanggal DESC');
    return result.map((map) => Pengeluaran.fromMap(map)).toList();
  }

  Future<int> updatePengeluaran(Pengeluaran pengeluaran) async {
    final db = await database;
    return _kabari(db.update('pengeluaran', pengeluaran.toMap(), where: 'id = ?', whereArgs: [pengeluaran.id]));
  }

  Future<int> deletePengeluaran(int id) async {
    final db = await database;
    return _kabari(db.delete('pengeluaran', where: 'id = ?', whereArgs: [id]));
  }

  // === FOTO ===

  /// Simpan foto baru. tipe: 'blok', 'panen', 'pengeluaran'
  Future<int> insertFoto(String tipe, int referensiId, String path) async {
    final db = await database;
    return _kabari(db.insert('foto', {
      'tipe': tipe,
      'referensi_id': referensiId,
      'path': path,
    }));
  }

  /// Ambil semua foto untuk entri tertentu
  Future<List<Map<String, dynamic>>> getFoto(String tipe, int referensiId) async {
    final db = await database;
    return await db.query('foto',
      where: 'tipe = ? AND referensi_id = ?',
      whereArgs: [tipe, referensiId],
    );
  }

  /// Hapus satu foto (juga hapus file-nya)
  Future<void> deleteFoto(int id) async {
    final db = await database;
    final rows = await db.query('foto', where: 'id = ?', whereArgs: [id]);
    if (rows.isNotEmpty) {
      final filePath = rows.first['path'] as String;
      final file = File(filePath);
      if (await file.exists()) await file.delete();
    }
    await _kabari(db.delete('foto', where: 'id = ?', whereArgs: [id]));
  }

  /// Hapus semua foto untuk entri tertentu
  Future<void> deleteFotoByRef(String tipe, int referensiId) async {
    final db = await database;
    final rows = await db.query('foto',
      where: 'tipe = ? AND referensi_id = ?',
      whereArgs: [tipe, referensiId],
    );
    for (final row in rows) {
      final file = File(row['path'] as String);
      if (await file.exists()) await file.delete();
    }
    await db.delete('foto',
      where: 'tipe = ? AND referensi_id = ?',
      whereArgs: [tipe, referensiId],
    );
  }

  // === RINGKASAN / DASHBOARD ===

  Future<double> getTotalPendapatan({String? dari, String? sampai}) async {
    final db = await database;
    String where = '';
    final args = <String>[];
    if (dari != null) { where += ' WHERE tanggal_panen >= ?'; args.add(dari); }
    if (sampai != null) { where += '${where.isEmpty ? ' WHERE' : ' AND'} tanggal_panen < ?'; args.add(sampai); }
    final result = await db.rawQuery(
      'SELECT COALESCE(SUM(berat_kg * harga_per_kg), 0) as total FROM hasil_panen$where', args,
    );
    return (result.first['total'] as num).toDouble();
  }

  Future<double> getTotalPengeluaran({String? dari, String? sampai}) async {
    final db = await database;
    String where = '';
    final args = <String>[];
    if (dari != null) { where += ' WHERE tanggal >= ?'; args.add(dari); }
    if (sampai != null) { where += '${where.isEmpty ? ' WHERE' : ' AND'} tanggal < ?'; args.add(sampai); }
    final result = await db.rawQuery(
      'SELECT COALESCE(SUM(jumlah), 0) as total FROM pengeluaran$where', args,
    );
    return (result.first['total'] as num).toDouble();
  }

  Future<double> getTotalBeratPanen({String? dari, String? sampai}) async {
    final db = await database;
    String where = '';
    final args = <String>[];
    if (dari != null) { where += ' WHERE tanggal_panen >= ?'; args.add(dari); }
    if (sampai != null) { where += '${where.isEmpty ? ' WHERE' : ' AND'} tanggal_panen < ?'; args.add(sampai); }
    final result = await db.rawQuery(
      'SELECT COALESCE(SUM(berat_kg), 0) as total FROM hasil_panen$where', args,
    );
    return (result.first['total'] as num).toDouble();
  }

  Future<List<Map<String, dynamic>>> getRingkasanPerBlok({String? dari, String? sampai}) async {
    final db = await database;
    String panenWhere = '';
    String pengeluaranWhere = 'WHERE blok_id IS NOT NULL';
    final panenArgs = <String>[];
    final pengeluaranArgs = <String>[];
    if (dari != null) {
      panenWhere += ' AND hp.tanggal_panen >= ?';
      panenArgs.add(dari);
      pengeluaranWhere += ' AND tanggal >= ?';
      pengeluaranArgs.add(dari);
    }
    if (sampai != null) {
      panenWhere += ' AND hp.tanggal_panen < ?';
      panenArgs.add(sampai);
      pengeluaranWhere += ' AND tanggal < ?';
      pengeluaranArgs.add(sampai);
    }
    return await db.rawQuery('''
      SELECT
        b.id,
        b.nama_blok,
        b.luas_hektar,
        b.jumlah_pohon,
        COALESCE(SUM(hp.berat_kg), 0) as total_berat,
        COALESCE(SUM(hp.berat_kg * hp.harga_per_kg), 0) as total_pendapatan,
        COALESCE(p.total_pengeluaran, 0) as total_pengeluaran
      FROM blok b
      LEFT JOIN hasil_panen hp ON hp.blok_id = b.id${panenWhere.isNotEmpty ? panenWhere : ''}
      LEFT JOIN (
        SELECT blok_id, SUM(jumlah) as total_pengeluaran
        FROM pengeluaran
        $pengeluaranWhere
        GROUP BY blok_id
      ) p ON p.blok_id = b.id
      GROUP BY b.id
      ORDER BY b.nama_blok ASC
    ''', [...panenArgs, ...pengeluaranArgs]);
  }

  /// Semua panen dan/atau pengeluaran dalam satu daftar, terbaru dulu.
  Future<List<Catatan>> getCatatan({bool panen = true, bool pengeluaran = true}) async {
    final nama = {for (final b in await getAllBlok()) b.id: b.namaBlok};
    return [
      if (panen)
        for (final p in await getAllHasilPanen()) Catatan.panen(p, nama[p.blokId] ?? 'Blok ?'),
      if (pengeluaran)
        for (final p in await getAllPengeluaran())
          Catatan.pengeluaran(p, p.blokId == null ? 'Umum' : nama[p.blokId] ?? 'Blok ?'),
    ]..sort(Catatan.terbaru);
  }

  // === CHART DATA ===

  /// Pendapatan & pengeluaran per bulan untuk N bulan terakhir
  Future<List<Map<String, dynamic>>> getPendapatanPengeluaranBulanan(int jumlahBulan) async {
    final db = await database;
    final now = DateTime.now();
    final args = [
      DateTime(now.year, now.month - (jumlahBulan - 1)).toIso8601String(),
      DateTime(now.year, now.month + 1).toIso8601String(),
    ];

    // Dates are ISO-8601 text, so the first 7 chars are 'YYYY-MM'.
    Future<Map<String, double>> perBulan(String sql) async => {
          for (final r in await db.rawQuery(sql, args))
            r['bulan'] as String: (r['total'] as num).toDouble(),
        };
    final pendapatan = await perBulan(
      'SELECT substr(tanggal_panen, 1, 7) AS bulan, SUM(berat_kg * harga_per_kg) AS total '
      'FROM hasil_panen WHERE tanggal_panen >= ? AND tanggal_panen < ? GROUP BY bulan',
    );
    final pengeluaran = await perBulan(
      'SELECT substr(tanggal, 1, 7) AS bulan, SUM(jumlah) AS total '
      'FROM pengeluaran WHERE tanggal >= ? AND tanggal < ? GROUP BY bulan',
    );

    final results = <Map<String, dynamic>>[];
    for (int i = jumlahBulan - 1; i >= 0; i--) {
      final bulan = DateTime(now.year, now.month - i);
      final key = '${bulan.year}-${bulan.month.toString().padLeft(2, '0')}';
      results.add({
        'tahun': bulan.year,
        'bulan': bulan.month,
        'pendapatan': pendapatan[key] ?? 0.0,
        'pengeluaran': pengeluaran[key] ?? 0.0,
      });
    }
    return results;
  }

  /// Pengeluaran dikelompokkan per kategori
  Future<List<Map<String, dynamic>>> getPengeluaranPerKategori({String? dari, String? sampai}) async {
    final db = await database;
    String where = '';
    final args = <String>[];
    if (dari != null) { where += ' WHERE tanggal >= ?'; args.add(dari); }
    if (sampai != null) { where += '${where.isEmpty ? ' WHERE' : ' AND'} tanggal < ?'; args.add(sampai); }
    return await db.rawQuery(
      'SELECT kategori, SUM(jumlah) as total FROM pengeluaran$where GROUP BY kategori ORDER BY total DESC',
      args,
    );
  }

  /// Path to the database file
  Future<String> get databasePath async {
    final dbPath = await getDatabasesPath();
    return join(dbPath, 'nyawit.db');
  }

  /// Export semua data panen sebagai CSV string
  Future<String> exportPanenCsv() async {
    final db = await database;
    final rows = await db.rawQuery('''
      SELECT hp.id, b.nama_blok, hp.tanggal_panen, hp.berat_kg, hp.harga_per_kg,
             (hp.berat_kg * hp.harga_per_kg) as total, hp.keterangan
      FROM hasil_panen hp
      LEFT JOIN blok b ON b.id = hp.blok_id
      ORDER BY hp.tanggal_panen DESC
    ''');
    final buf = StringBuffer(csvBom);
    buf.writeln(csvBaris(['ID', 'Blok', 'Tanggal', 'Berat (Kg)', 'Harga/Kg', 'Total', 'Keterangan']));
    for (final r in rows) {
      buf.writeln(csvBaris([
        r['id'], r['nama_blok'], _tanggalCsv(r['tanggal_panen']),
        r['berat_kg'], r['harga_per_kg'], r['total'], r['keterangan'],
      ]));
    }
    return buf.toString();
  }

  /// Export semua data pengeluaran sebagai CSV string
  Future<String> exportPengeluaranCsv() async {
    final db = await database;
    final rows = await db.rawQuery('''
      SELECT p.id, b.nama_blok, p.tanggal, p.kategori, p.jumlah, p.keterangan
      FROM pengeluaran p
      LEFT JOIN blok b ON b.id = p.blok_id
      ORDER BY p.tanggal DESC
    ''');
    final buf = StringBuffer(csvBom);
    buf.writeln(csvBaris(['ID', 'Blok', 'Tanggal', 'Kategori', 'Jumlah', 'Keterangan']));
    for (final r in rows) {
      buf.writeln(csvBaris([
        r['id'], r['nama_blok'] ?? 'Umum', _tanggalCsv(r['tanggal']),
        r['kategori'], r['jumlah'], r['keterangan'],
      ]));
    }
    return buf.toString();
  }

  /// 'YYYY-MM-DD' (drops the time part) so Excel reads it as a date.
  String _tanggalCsv(Object? iso) => (iso as String).substring(0, 10);

  /// Copy of the data as it was right before the last restore.
  Future<String> get _cadanganPath async => join(dirname(await databasePath), 'nyawit_before_restore.db');

  Future<void> _tutupDb() async {
    await _database?.close();
    _database = null;
  }

  /// Restore database from a file path (replaces current DB).
  /// The previous DB is kept so [batalkanRestore] can put it back.
  Future<void> restoreFrom(String sourcePath) async {
    await _validateBackup(sourcePath);
    await _tutupDb();

    final dbPath = await databasePath;
    final current = File(dbPath);
    if (await current.exists()) {
      final cadangan = await current.copy(await _cadanganPath);
      await cadangan.setLastModified(DateTime.now()); // copy may keep the old mtime
    }
    await File(sourcePath).copy(dbPath);
    await _kabari(_extractFotos(await database));
  }

  /// When the pre-restore copy was made, or null when there is none.
  Future<DateTime?> waktuCadanganRestore() async {
    final f = File(await _cadanganPath);
    return await f.exists() ? f.lastModified() : null;
  }

  /// Puts back the data from before the last restore, then deletes that copy.
  /// Photos still work: restore never deletes the old photo files.
  /// Photos that only the undone restore used are deleted.
  Future<void> batalkanRestore() async {
    final cadangan = File(await _cadanganPath);
    await _validateBackup(cadangan.path);
    await _tutupDb();
    await cadangan.copy(await databasePath);
    await cadangan.delete();
    await _kabari(_hapusFotoRestoreTakTerpakai(await database));
  }

  /// Deletes photo files written by a restore that the current data no longer uses.
  /// Only touches `restore_*` files, so photos taken in the app are never removed here.
  Future<void> _hapusFotoRestoreTakTerpakai(Database db) async {
    final fotoDir = Directory(join((await getApplicationDocumentsDirectory()).path, 'nyawit_foto'));
    if (!await fotoDir.exists()) return;
    final dipakai = {
      for (final r in await db.query('foto', columns: ['path'])) basename(r['path'] as String),
    };
    await for (final f in fotoDir.list()) {
      final nama = basename(f.path);
      if (f is File && nama.startsWith('restore_') && !dipakai.contains(nama)) {
        await f.delete();
      }
    }
  }

  /// Copy of the DB with every photo's bytes embedded in `foto.data`,
  /// so a single backup file carries the photos to another device.
  /// Also kept on the phone (see [daftarBackup]); older ones beyond [jumlahBackupDisimpan] are deleted.
  Future<String> createBackupFile() async {
    // 2026-11-30T14:05:01.123 -> 20261130T140501 (sortable, and DateTime.parse reads it back)
    final stamp = DateTime.now().toIso8601String().replaceAll(RegExp(r'[-:]'), '').substring(0, 15);
    final backupPath = join((await _backupDir).path, 'nyawit_backup_$stamp.db');
    await File(await databasePath).copy(backupPath);

    try {
      final backup = await openDatabase(backupPath);
      try {
        await _ensureFotoDataColumn(backup);
        for (final row in await backup.query('foto', columns: ['id', 'path'])) {
          final file = File(row['path'] as String);
          if (!await file.exists()) continue;
          await backup.update('foto', {'data': await file.readAsBytes()},
              where: 'id = ?', whereArgs: [row['id']]);
        }
      } finally {
        await backup.close();
      }
    } catch (_) {
      await File(backupPath).delete(); // never list a half-written backup
      rethrow;
    }

    await _pangkasBackup(await jumlahBackupDisimpan());
    await (await SharedPreferences.getInstance()).remove(keyGalatBackupOtomatis);
    return backupPath;
  }

  static const keyJumlahBackup = 'backup_jumlah_disimpan';
  static const pilihanJumlahBackup = [3, 5, 10, 20];

  /// How many backups to keep on the phone (setting, default 5).
  Future<int> jumlahBackupDisimpan() async =>
      (await SharedPreferences.getInstance()).getInt(keyJumlahBackup) ?? 5;

  /// Saves the setting and deletes the oldest backups beyond it right away.
  Future<void> setJumlahBackupDisimpan(int jumlah) async {
    await (await SharedPreferences.getInstance()).setInt(keyJumlahBackup, jumlah);
    await _pangkasBackup(jumlah);
  }

  static const keyBackupOtomatis = 'backup_otomatis_hari';
  static const pilihanBackupOtomatis = {0: 'Mati', 1: 'Harian', 7: 'Mingguan', 30: 'Bulanan'};

  /// Auto-backup interval in days; 0 = off (default).
  Future<int> intervalBackupOtomatis() async =>
      (await SharedPreferences.getInstance()).getInt(keyBackupOtomatis) ?? 0;

  Future<void> setIntervalBackupOtomatis(int hari) async =>
      (await SharedPreferences.getInstance()).setInt(keyBackupOtomatis, hari);

  /// Due when at least [intervalHari] calendar days passed since [terakhir] (or there is none).
  static bool perluBackupOtomatis({required DateTime? terakhir, required int intervalHari, required DateTime sekarang}) {
    if (intervalHari <= 0) return false;
    if (terakhir == null) return true;
    final hari = DateTime(sekarang.year, sekarang.month, sekarang.day)
        .difference(DateTime(terakhir.year, terakhir.month, terakhir.day))
        .inDays;
    return hari >= intervalHari;
  }

  /// Run on app start: data only changes inside the app, so a check here is enough.
  /// Returns the new backup path, or null when none was due.
  Future<String?> backupOtomatisJikaPerlu() async {
    final interval = await intervalBackupOtomatis();
    if (interval <= 0) return null;
    try {
      final daftar = await daftarBackup();
      final due = perluBackupOtomatis(
        terakhir: daftar.isEmpty ? null : waktuBackup(daftar.first),
        intervalHari: interval,
        sekarang: DateTime.now(),
      );
      return due ? await createBackupFile() : null;
    } catch (e) {
      // Kept until the next successful backup, so the backup screen can show it.
      await (await SharedPreferences.getInstance()).setString(keyGalatBackupOtomatis, '$e');
      rethrow;
    }
  }

  static const keyGalatBackupOtomatis = 'backup_otomatis_galat';

  /// Error of the last failed auto backup, or null when the last backup worked.
  Future<String?> galatBackupOtomatis() async =>
      (await SharedPreferences.getInstance()).getString(keyGalatBackupOtomatis);

  Future<void> _pangkasBackup(int jumlah) async {
    for (final lama in (await daftarBackup()).skip(jumlah)) {
      await lama.delete();
    }
  }

  Future<Directory> get _backupDir async {
    final dir = Directory(join((await getApplicationDocumentsDirectory()).path, 'nyawit_backup'));
    await dir.create(recursive: true);
    return dir;
  }

  /// Backups saved on this phone, newest first.
  Future<List<File>> daftarBackup() async {
    final files = await (await _backupDir)
        .list()
        .where((f) => f is File && basename(f.path).startsWith('nyawit_backup_') && f.path.endsWith('.db'))
        .cast<File>()
        .toList();
    files.sort((a, b) => basename(b.path).compareTo(basename(a.path)));
    return files;
  }

  /// When a backup from [daftarBackup] was made, read from its file name.
  static DateTime? waktuBackup(File f) =>
      DateTime.tryParse(basename(f.path).replaceFirst('nyawit_backup_', '').replaceFirst('.db', ''));

  Future<void> _ensureFotoDataColumn(Database db) async {
    final cols = await db.rawQuery('PRAGMA table_info(foto)');
    if (!cols.any((c) => c['name'] == 'data')) {
      await db.execute('ALTER TABLE foto ADD COLUMN data BLOB');
    }
  }

  /// Writes photos embedded by [createBackupFile] back to disk and repoints their paths.
  Future<void> _extractFotos(Database db) async {
    final cols = await db.rawQuery('PRAGMA table_info(foto)');
    if (!cols.any((c) => c['name'] == 'data')) return; // backup from before photos were embedded

    final appDir = await getApplicationDocumentsDirectory();
    final fotoDir = Directory(join(appDir.path, 'nyawit_foto'));
    await fotoDir.create(recursive: true);

    final rows = await db.query('foto', columns: ['id', 'path', 'data'], where: 'data IS NOT NULL');
    final ts = DateTime.now().millisecondsSinceEpoch;
    for (final row in rows) {
      final dest = join(fotoDir.path, 'restore_${ts}_${row['id']}_${basename(row['path'] as String)}');
      await File(dest).writeAsBytes(row['data'] as List<int>);
      await db.update('foto', {'path': dest, 'data': null}, where: 'id = ?', whereArgs: [row['id']]);
    }
    if (rows.isNotEmpty) await db.execute('VACUUM');
  }

  Future<void> _validateBackup(String path) async {
    const required = {'blok', 'hasil_panen', 'pengeluaran'};
    Database? src;
    try {
      src = await openReadOnlyDatabase(path);
      final rows = await src.rawQuery("SELECT name FROM sqlite_master WHERE type = 'table'");
      final tables = rows.map((r) => r['name'] as String).toSet();
      if (!tables.containsAll(required)) {
        throw const FormatException('File bukan backup Nyawit yang valid');
      }
    } on FormatException {
      rethrow;
    } catch (_) {
      throw const FormatException('File bukan database backup yang valid');
    } finally {
      await src?.close();
    }
  }

  Future<void> close() async {
    final db = await database;
    db.close();
    _database = null;
  }
}
