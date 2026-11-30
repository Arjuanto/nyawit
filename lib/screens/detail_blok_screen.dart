import 'package:flutter/material.dart';
import '../utils/angka.dart';
import '../database/database_helper.dart';
import '../models/blok.dart';
import '../models/hasil_panen.dart';
import '../models/pengeluaran.dart';
import '../widgets/foto_gallery.dart';
import '../widgets/transaksi_card.dart';

class DetailBlokScreen extends StatefulWidget {
  final Blok blok;

  const DetailBlokScreen({super.key, required this.blok});

  @override
  State<DetailBlokScreen> createState() => _DetailBlokScreenState();
}

class _DetailBlokScreenState extends State<DetailBlokScreen> with SingleTickerProviderStateMixin {
  final _dbHelper = DatabaseHelper.instance;
  late TabController _tabController;

  List<HasilPanen> _panenList = [];
  List<Pengeluaran> _pengeluaranList = [];
  double _totalPendapatan = 0;
  double _totalPengeluaran = 0;
  double _totalBerat = 0;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _refreshData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _refreshData() async {
    final panen = await _dbHelper.getHasilPanenByBlok(widget.blok.id!);
    final pengeluaran = await _dbHelper.getPengeluaranByBlok(widget.blok.id!);

    double totalPendapatan = 0;
    double totalBerat = 0;
    for (final p in panen) {
      totalPendapatan += p.totalPendapatan;
      totalBerat += p.beratKg;
    }

    double totalPengeluaran = 0;
    for (final p in pengeluaran) {
      totalPengeluaran += p.jumlah;
    }

    if (!mounted) return;
    setState(() {
      _panenList = panen;
      _pengeluaranList = pengeluaran;
      _totalPendapatan = totalPendapatan;
      _totalPengeluaran = totalPengeluaran;
      _totalBerat = totalBerat;
    });
  }

  String _formatRupiah(double value) {
    final formatted = value.toStringAsFixed(0).replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (m) => '${m[1]}.',
    );
    return 'Rp $formatted';
  }

  String _formatTanggal(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    final laba = _totalPendapatan - _totalPengeluaran;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.blok.namaBlok, style: const TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: theme.colorScheme.surface,
        surfaceTintColor: Colors.transparent,
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(icon: Icon(Icons.agriculture), text: 'Panen'),
            Tab(icon: Icon(Icons.account_balance_wallet), text: 'Pengeluaran'),
          ],
        ),
      ),
      body: Column(
        children: [
          // === INFO HEADER ===
          Container(
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: laba >= 0
                    ? [const Color(0xFF2E7D32), const Color(0xFF66BB6A)]
                    : [const Color(0xFFC62828), const Color(0xFFEF5350)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    _HeaderStat(label: 'Luas', value: '${formatAngka(widget.blok.luasHektar)} ha'),
                    _HeaderStat(label: 'Pohon', value: formatAngka(widget.blok.jumlahPohon.toDouble())),
                    _HeaderStat(label: 'Panen', value: '${formatAngka(_totalBerat)} kg'),
                  ],
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 10),
                  child: Divider(color: Colors.white24),
                ),
                Row(
                  children: [
                    _HeaderStat(label: 'Pendapatan', value: _formatRupiah(_totalPendapatan)),
                    _HeaderStat(label: 'Pengeluaran', value: _formatRupiah(_totalPengeluaran)),
                    _HeaderStat(label: laba >= 0 ? 'Laba' : 'Rugi', value: _formatRupiah(laba.abs())),
                  ],
                ),
              ],
            ),
          ),
          // === TAB CONTENT ===
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildPanenList(),
                _buildPengeluaranList(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPanenList() {
    if (_panenList.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.agriculture_outlined, size: 56, color: Theme.of(context).colorScheme.outlineVariant),
            const SizedBox(height: 12),
            Text('Belum ada data panen', style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, fontWeight: FontWeight.w500)),
          ],
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: _refreshData,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        itemCount: _panenList.length,
        itemBuilder: (context, index) {
          final panen = _panenList[index];
          return TransaksiCard(
            icon: Icons.agriculture,
            warna: Colors.orange,
            judul: '${formatAngka(panen.beratKg)} kg',
            nominal: _formatRupiah(panen.totalPendapatan),
            info: [
              (Icons.sell_outlined, '${_formatRupiah(panen.hargaPerKg)}/kg'),
              (Icons.calendar_today, _formatTanggal(panen.tanggalPanen)),
            ],
            footer: panen.id != null ? FotoGallery(tipe: 'panen', referensiId: panen.id!) : null,
          );
        },
      ),
    );
  }

  Widget _buildPengeluaranList() {
    if (_pengeluaranList.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.account_balance_wallet_outlined, size: 56, color: Theme.of(context).colorScheme.outlineVariant),
            const SizedBox(height: 12),
            Text('Belum ada data pengeluaran', style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, fontWeight: FontWeight.w500)),
          ],
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: _refreshData,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        itemCount: _pengeluaranList.length,
        itemBuilder: (context, index) {
          final p = _pengeluaranList[index];
          return TransaksiCard(
            icon: Icons.account_balance_wallet,
            warna: Colors.red,
            judul: p.kategori,
            nominal: _formatRupiah(p.jumlah),
            info: [
              (Icons.calendar_today, _formatTanggal(p.tanggal)),
              if (p.keterangan != null && p.keterangan!.isNotEmpty) (Icons.notes, p.keterangan!),
            ],
            footer: p.id != null ? FotoGallery(tipe: 'pengeluaran', referensiId: p.id!) : null,
          );
        },
      ),
    );
  }
}

class _HeaderStat extends StatelessWidget {
  final String label;
  final String value;

  const _HeaderStat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(label, style: const TextStyle(color: Colors.white70, fontSize: 12)),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}
