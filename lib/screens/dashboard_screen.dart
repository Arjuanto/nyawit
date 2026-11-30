import 'package:flutter/material.dart';
import '../theme/warna.dart';
import '../utils/angka.dart';
import 'package:fl_chart/fl_chart.dart';
import '../database/database_helper.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => DashboardScreenState();
}

class DashboardScreenState extends State<DashboardScreen> {
  final _dbHelper = DatabaseHelper.instance;

  double _totalPendapatan = 0;
  double _totalPengeluaran = 0;
  double _totalBerat = 0;
  List<Map<String, dynamic>> _ringkasanBlok = [];
  List<Map<String, dynamic>> _chartBulanan = [];
  List<Map<String, dynamic>> _chartKategori = [];

  // Filter: null = semua waktu, otherwise bulan tertentu
  DateTime? _selectedMonth;

  static const _bulanNama = [
    '', 'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
    'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
  ];

  @override
  void initState() {
    super.initState();
    refreshData();
  }

  String? get _dari => _selectedMonth?.toIso8601String();
  String? get _sampai {
    if (_selectedMonth == null) return null;
    final next = DateTime(_selectedMonth!.year, _selectedMonth!.month + 1);
    return next.toIso8601String();
  }

  String get _periodeLabel {
    if (_selectedMonth == null) return 'Semua Waktu';
    return '${_bulanNama[_selectedMonth!.month]} ${_selectedMonth!.year}';
  }

  Future<void> refreshData() async {
    final pendapatan = await _dbHelper.getTotalPendapatan(dari: _dari, sampai: _sampai);
    final pengeluaran = await _dbHelper.getTotalPengeluaran(dari: _dari, sampai: _sampai);
    final berat = await _dbHelper.getTotalBeratPanen(dari: _dari, sampai: _sampai);
    final ringkasan = await _dbHelper.getRingkasanPerBlok(dari: _dari, sampai: _sampai);
    final chartBulanan = await _dbHelper.getPendapatanPengeluaranBulanan(6);
    final chartKategori = await _dbHelper.getPengeluaranPerKategori(dari: _dari, sampai: _sampai);
    if (!mounted) return;
    setState(() {
      _totalPendapatan = pendapatan;
      _totalPengeluaran = pengeluaran;
      _totalBerat = berat;
      _ringkasanBlok = ringkasan;
      _chartBulanan = chartBulanan;
      _chartKategori = chartKategori;
    });
  }

  void _showPeriodPicker() {
    final now = DateTime.now();
    DateTime tempSelected = _selectedMonth ?? DateTime(now.year, now.month);

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => StatefulBuilder(
        builder: (context, setSheetState) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40, height: 4,
                  decoration: BoxDecoration(color: Theme.of(context).colorScheme.outlineVariant, borderRadius: BorderRadius.circular(2)),
                ),
                const SizedBox(height: 16),
                Text('Pilih Periode', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                const SizedBox(height: 16),

                // Year selector
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.chevron_left),
                      onPressed: () => setSheetState(() => tempSelected = DateTime(tempSelected.year - 1, tempSelected.month)),
                    ),
                    Text('${tempSelected.year}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    IconButton(
                      icon: const Icon(Icons.chevron_right),
                      onPressed: tempSelected.year >= now.year
                          ? null
                          : () => setSheetState(() => tempSelected = DateTime(tempSelected.year + 1, tempSelected.month)),
                    ),
                  ],
                ),
                const SizedBox(height: 8),

                // Month grid
                GridView.count(
                  crossAxisCount: 4,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                  childAspectRatio: 2,
                  children: List.generate(12, (i) {
                    final month = i + 1;
                    final isSelected = tempSelected.month == month;
                    final isFuture = tempSelected.year == now.year && month > now.month;
                    return GestureDetector(
                      onTap: isFuture ? null : () => setSheetState(() => tempSelected = DateTime(tempSelected.year, month)),
                      child: Container(
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: isSelected ? Theme.of(context).colorScheme.primary : Theme.of(context).colorScheme.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          _bulanNama[month],
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: isFuture ? Theme.of(context).colorScheme.outlineVariant : isSelected ? Colors.white : Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    );
                  }),
                ),
                const SizedBox(height: 16),

                // Action buttons
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () {
                          Navigator.pop(context);
                          setState(() => _selectedMonth = null);
                          refreshData();
                        },
                        child: const Text('Semua Waktu'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton(
                        onPressed: () {
                          Navigator.pop(context);
                          setState(() => _selectedMonth = tempSelected);
                          refreshData();
                        },
                        child: const Text('Terapkan'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  static const _pieColors = [
    Color(0xFFEF5350), Color(0xFFFF7043), Color(0xFFFFCA28),
    Color(0xFF66BB6A), Color(0xFF42A5F5), Color(0xFFAB47BC),
    Color(0xFF26C6DA), Color(0xFF8D6E63), Color(0xFFEC407A),
  ];

  Widget _buildBarChart(ThemeData theme) {
    final maxVal = _chartBulanan.fold<double>(0, (prev, d) {
      final p = d['pendapatan'] as double;
      final e = d['pengeluaran'] as double;
      return p > prev ? p : (e > prev ? e : prev);
    });

    return BarChart(
      BarChartData(
        alignment: BarChartAlignment.spaceAround,
        maxY: maxVal * 1.2,
        barTouchData: BarTouchData(
          touchTooltipData: BarTouchTooltipData(
            getTooltipItem: (group, groupIndex, rod, rodIndex) {
              final label = rodIndex == 0 ? 'Pendapatan' : 'Pengeluaran';
              return BarTooltipItem(
                '$label\n${_formatRupiah(rod.toY)}',
                const TextStyle(color: Colors.white, fontSize: 11),
              );
            },
          ),
        ),
        titlesData: FlTitlesData(
          show: true,
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (value, meta) {
                final i = value.toInt();
                if (i < 0 || i >= _chartBulanan.length) return const SizedBox();
                return Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    _bulanNama[_chartBulanan[i]['bulan'] as int],
                    style: TextStyle(fontSize: 11, color: Theme.of(context).colorScheme.onSurfaceVariant),
                  ),
                );
              },
              reservedSize: 28,
            ),
          ),
          leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        ),
        gridData: const FlGridData(show: false),
        borderData: FlBorderData(show: false),
        barGroups: List.generate(_chartBulanan.length, (i) {
          final d = _chartBulanan[i];
          return BarChartGroupData(
            x: i,
            barRods: [
              BarChartRodData(
                toY: d['pendapatan'] as double,
                color: Colors.green.shade400,
                width: 12,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
              ),
              BarChartRodData(
                toY: d['pengeluaran'] as double,
                color: Colors.red.shade400,
                width: 12,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
              ),
            ],
          );
        }),
      ),
    );
  }

  Widget _buildPieChart(ThemeData theme) {
    final total = _chartKategori.fold<double>(0, (s, k) => s + (k['total'] as num).toDouble());
    return PieChart(
      PieChartData(
        sectionsSpace: 2,
        centerSpaceRadius: 28,
        sections: List.generate(_chartKategori.length, (i) {
          final k = _chartKategori[i];
          final value = (k['total'] as num).toDouble();
          final pct = total > 0 ? (value / total * 100) : 0;
          return PieChartSectionData(
            color: _pieColors[i % _pieColors.length],
            value: value,
            title: '${pct.toStringAsFixed(0)}%',
            titleStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.white),
            radius: 40,
          );
        }),
      ),
    );
  }

  String _formatRupiah(double value) {
    final formatted = value.toStringAsFixed(0).replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (m) => '${m[1]}.',
    );
    return 'Rp $formatted';
  }

  @override
  Widget build(BuildContext context) {
    final laba = _totalPendapatan - _totalPengeluaran;
    final theme = Theme.of(context);

    return RefreshIndicator(
      onRefresh: refreshData,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
        children: [
          // === PERIOD FILTER ===
          GestureDetector(
            onTap: _showPeriodPicker,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: _selectedMonth != null ? theme.colorScheme.primaryContainer : Theme.of(context).colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.calendar_month, size: 18, color: _selectedMonth != null ? theme.colorScheme.primary : Theme.of(context).colorScheme.onSurfaceVariant),
                  const SizedBox(width: 8),
                  Text(
                    _periodeLabel,
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: _selectedMonth != null ? theme.colorScheme.primary : Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const Spacer(),
                  if (_selectedMonth != null)
                    GestureDetector(
                      onTap: () {
                        setState(() => _selectedMonth = null);
                        refreshData();
                      },
                      child: Icon(Icons.close, size: 18, color: theme.colorScheme.primary),
                    )
                  else
                    Icon(Icons.expand_more, size: 18, color: Theme.of(context).colorScheme.onSurfaceVariant),
                ],
              ),
            ),
          ),

          // === LABA / RUGI CARD ===
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: laba >= 0
                    ? [const Color(0xFF2E7D32), const Color(0xFF66BB6A)]
                    : [const Color(0xFFC62828), const Color(0xFFEF5350)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      laba >= 0 ? Icons.trending_up : Icons.trending_down,
                      color: Colors.white70,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      laba >= 0 ? 'Laba Bersih' : 'Rugi Bersih',
                      style: theme.textTheme.bodyMedium?.copyWith(color: Colors.white70),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    _formatRupiah(laba.abs()),
                    style: theme.textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(child: _MiniStat(label: 'Pendapatan', value: _formatRupiah(_totalPendapatan))),
                    const SizedBox(width: 16),
                    Expanded(child: _MiniStat(label: 'Pengeluaran', value: _formatRupiah(_totalPengeluaran))),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // === STAT ROW ===
          Row(
            children: [
              Expanded(
                child: _StatCard(
                  icon: Icons.agriculture,
                  iconColor: Colors.orange,
                  iconBgColor: Colors.orange.withValues(alpha: 0.15),
                  title: 'Total Panen',
                  value: '${formatAngka(_totalBerat)} kg',
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _StatCard(
                  icon: Icons.grid_view,
                  iconColor: Colors.blue,
                  iconBgColor: Colors.blue.withValues(alpha: 0.15),
                  title: 'Jumlah Blok',
                  value: '${_ringkasanBlok.length}',
                ),
              ),
            ],
          ),

          // === BAR CHART: PENDAPATAN VS PENGELUARAN ===
          if (_chartBulanan.any((d) => (d['pendapatan'] as double) > 0 || (d['pengeluaran'] as double) > 0)) ...[
            const SizedBox(height: 16),
            _Section(
              title: 'Pendapatan vs Pengeluaran',
              subtitle: '6 bulan terakhir',
              child: Column(
                children: [
                  SizedBox(height: 200, child: _buildBarChart(theme)),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _Legend(color: Colors.green.shade400, label: 'Pendapatan'),
                      const SizedBox(width: 16),
                      _Legend(color: Colors.red.shade400, label: 'Pengeluaran'),
                    ],
                  ),
                ],
              ),
            ),
          ],

          // === PIE CHART: PENGELUARAN PER KATEGORI ===
          if (_chartKategori.isNotEmpty) ...[
            const SizedBox(height: 16),
            _Section(
              title: 'Pengeluaran per Kategori',
              subtitle: _periodeLabel,
              child: Row(
                children: [
                  SizedBox(width: 140, height: 140, child: _buildPieChart(theme)),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: List.generate(_chartKategori.length, (i) {
                        final k = _chartKategori[i];
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 3),
                          child: Row(
                            children: [
                              Expanded(child: _Legend(color: _pieColors[i % _pieColors.length], label: '${k['kategori']}')),
                              Text(
                                formatRupiahRingkas((k['total'] as num).toDouble()),
                                style: theme.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600),
                              ),
                            ],
                          ),
                        );
                      }),
                    ),
                  ),
                ],
              ),
            ),
          ],

          // === RINGKASAN PER BLOK ===
          const SizedBox(height: 24),
          Row(
            children: [
              Text('Ringkasan per Blok', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
              const Spacer(),
              Text('${_ringkasanBlok.length} blok', style: theme.textTheme.bodySmall?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant)),
            ],
          ),
          const SizedBox(height: 12),

          if (_ringkasanBlok.isEmpty)
            _EmptyState(
              icon: Icons.grid_view_outlined,
              title: 'Belum ada blok',
              subtitle: 'Tambahkan blok kebun untuk melihat ringkasan',
            )
          else
            ..._ringkasanBlok.map((blok) {
              final pendapatan = (blok['total_pendapatan'] as num).toDouble();
              final pengeluaran = (blok['total_pengeluaran'] as num).toDouble();
              final labaBlok = pendapatan - pengeluaran;
              final berat = (blok['total_berat'] as num).toDouble();

              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 18,
                            backgroundColor: theme.colorScheme.primaryContainer,
                            child: Text(
                              (blok['nama_blok'] as String)[0].toUpperCase(),
                              style: TextStyle(fontWeight: FontWeight.bold, color: theme.colorScheme.primary),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              blok['nama_blok'] as String,
                              style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: labaBlok >= 0 ? Colors.green.withValues(alpha: 0.15) : Colors.red.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              '${labaBlok >= 0 ? '+' : '-'}${formatRupiahRingkas(labaBlok.abs())}',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: labaBlok >= 0 ? warnaTeks(context, Colors.green) : warnaTeks(context, Colors.red),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          _BlokInfoChip(icon: Icons.scale, label: '${formatAngka(berat)} kg'),
                          const SizedBox(width: 8),
                          _BlokInfoChip(icon: Icons.arrow_upward, label: formatRupiahRingkas(pendapatan), color: warnaTeks(context, Colors.green)),
                          const SizedBox(width: 8),
                          _BlokInfoChip(icon: Icons.arrow_downward, label: formatRupiahRingkas(pengeluaran), color: warnaTeks(context, Colors.red)),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  final String label;
  final String value;

  const _MiniStat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: Colors.white60, fontSize: 12)),
        const SizedBox(height: 2),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(value, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 14)),
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final Color iconBgColor;
  final String title;
  final String value;

  const _StatCard({
    required this.icon,
    required this.iconColor,
    required this.iconBgColor,
    required this.title,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: iconBgColor,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: iconColor, size: 22),
            ),
            const SizedBox(height: 12),
            Text(title, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant)),
            const SizedBox(height: 4),
            Text(
              value,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }
}

class _BlokInfoChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color? color;

  const _BlokInfoChip({required this.icon, required this.label, this.color});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 12, color: color ?? Theme.of(context).colorScheme.onSurfaceVariant),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                label,
                style: TextStyle(fontSize: 11, color: color ?? Theme.of(context).colorScheme.onSurfaceVariant, fontWeight: FontWeight.w500),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const _EmptyState({required this.icon, required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(32),
      child: Column(
        children: [
          Icon(icon, size: 56, color: Theme.of(context).colorScheme.outlineVariant),
          const SizedBox(height: 16),
          Text(title, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Theme.of(context).colorScheme.onSurfaceVariant)),
          const SizedBox(height: 4),
          Text(subtitle, style: TextStyle(fontSize: 13, color: Theme.of(context).colorScheme.onSurfaceVariant), textAlign: TextAlign.center),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget child;

  const _Section({required this.title, this.subtitle, required this.child});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
            if (subtitle != null)
              Text(subtitle!, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
            const SizedBox(height: 16),
            child,
          ],
        ),
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  final Color color;
  final String label;

  const _Legend({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 10, height: 10, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 6),
        Flexible(child: Text(label, style: const TextStyle(fontSize: 12), overflow: TextOverflow.ellipsis)),
      ],
    );
  }
}
