import 'package:flutter/material.dart';
import 'dart:math' as math;
import 'package:fl_chart/fl_chart.dart';
import '../database/database_helper.dart';
import '../utils/angka.dart';
import '../widgets/transaksi_card.dart';

class GrafikBlokScreen extends StatefulWidget {
  const GrafikBlokScreen({super.key});

  @override
  State<GrafikBlokScreen> createState() => _GrafikBlokScreenState();
}

class _GrafikBlokScreenState extends State<GrafikBlokScreen> {
  final _db = DatabaseHelper.instance;

  List<Map<String, dynamic>> _ringkasan = [];
  bool _loaded = false;
  String _mode = 'laba';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final data = await _db.getRingkasanPerBlok();
    if (!mounted) return;
    setState(() {
      _ringkasan = data;
      _loaded = true;
    });
  }

  String _formatRupiah(double value) {
    final formatted = value.abs().toStringAsFixed(0).replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (m) => '${m[1]}.',
    );
    return '${value < 0 ? '-' : ''}Rp $formatted';
  }

  String _formatShort(double value) {
    if (value.abs() >= 1000000) return '${(value / 1000000).toStringAsFixed(1)}jt';
    if (value.abs() >= 1000) return '${(value / 1000).toStringAsFixed(0)}rb';
    return value.toStringAsFixed(0);
  }

  double _getValue(Map<String, dynamic> r) {
    final pendapatan = (r['total_pendapatan'] as num).toDouble();
    final pengeluaran = (r['total_pengeluaran'] as num).toDouble();
    return switch (_mode) {
      'pendapatan' => pendapatan,
      'pengeluaran' => pengeluaran,
      'berat' => (r['total_berat'] as num).toDouble(),
      _ => pendapatan - pengeluaran,
    };
  }

  Color _barColor(double v) {
    if (v < 0 || _mode == 'pengeluaran') return Colors.red.shade400;
    if (_mode == 'berat') return Colors.orange.shade400;
    return Colors.green.shade400;
  }

  String get _modeLabel => switch (_mode) {
    'pendapatan' => 'Pendapatan',
    'pengeluaran' => 'Pengeluaran',
    'berat' => 'Berat Panen (kg)',
    _ => 'Laba / Rugi',
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Grafik per Blok', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: theme.colorScheme.surface,
        surfaceTintColor: Colors.transparent,
      ),
      body: !_loaded
          ? const Center(child: CircularProgressIndicator())
          : _ringkasan.isEmpty
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.bar_chart, size: 64, color: theme.colorScheme.outlineVariant),
                  const SizedBox(height: 16),
                  Text('Belum ada blok', style: TextStyle(fontSize: 16, color: theme.colorScheme.onSurfaceVariant)),
                ],
              ),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    for (final (label, value) in const [
                      ('Laba/Rugi', 'laba'),
                      ('Pendapatan', 'pendapatan'),
                      ('Pengeluaran', 'pengeluaran'),
                      ('Berat Panen', 'berat'),
                    ])
                      _ModeChip(label: label, value: value, current: _mode, onTap: (v) => setState(() => _mode = v)),
                  ],
                ),
                const SizedBox(height: 12),
                Card(
                  margin: EdgeInsets.zero,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(8, 16, 16, 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(left: 8, bottom: 16),
                          child: Text(_modeLabel, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                        ),
                        _buildChartArea(),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                Text('Detail per Blok', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                const SizedBox(height: 12),
                for (final r in _ringkasan) _buildDetailCard(r),
              ],
            ),
    );
  }

  Widget _buildDetailCard(Map<String, dynamic> r) {
    final pendapatan = (r['total_pendapatan'] as num).toDouble();
    final pengeluaran = (r['total_pengeluaran'] as num).toDouble();
    final laba = pendapatan - pengeluaran;
    return TransaksiCard(
      icon: Icons.grid_view,
      warna: laba >= 0 ? Colors.green : Colors.red,
      judul: r['nama_blok'] as String,
      nominal: '${laba >= 0 ? '+' : ''}${_formatRupiah(laba)}',
      info: [
        (Icons.scale, '${formatAngka((r['total_berat'] as num).toDouble())} kg'),
        (Icons.arrow_upward, formatRupiahRingkas(pendapatan)),
        (Icons.arrow_downward, formatRupiahRingkas(pengeluaran)),
      ],
    );
  }

  /// Empty message when this mode has no values; horizontal scroll when blocks don't fit.
  Widget _buildChartArea() {
    if (_ringkasan.every((r) => _getValue(r) == 0)) {
      return SizedBox(
        height: 120,
        child: Center(
          child: Text(
            'Belum ada data ${_modeLabel.toLowerCase()}',
            style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
          ),
        ),
      );
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = math.max(constraints.maxWidth, _ringkasan.length * 56.0);
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SizedBox(width: width, height: 260, child: _buildBarChart()),
        );
      },
    );
  }

  Widget _buildBarChart() {
    final values = _ringkasan.map((r) => _getValue(r)).toList();
    final maxVal = values.fold<double>(0, (prev, v) => v.abs() > prev ? v.abs() : prev);
    final hasNegative = values.any((v) => v < 0);

    return BarChart(
      BarChartData(
        alignment: BarChartAlignment.spaceAround,
        maxY: maxVal * 1.3,
        minY: hasNegative ? -maxVal * 1.3 : 0,
        barTouchData: BarTouchData(
          touchTooltipData: BarTouchTooltipData(
            getTooltipItem: (group, groupIndex, rod, rodIndex) {
              final nama = _ringkasan[groupIndex]['nama_blok'] as String;
              final val = rod.toY;
              final label = _mode == 'berat' ? '${formatAngka(val)} kg' : _formatRupiah(val);
              return BarTooltipItem(
                '$nama\n$label',
                const TextStyle(color: Colors.white, fontSize: 11),
              );
            },
          ),
        ),
        titlesData: FlTitlesData(
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (value, meta) {
                final i = value.toInt();
                if (i < 0 || i >= _ringkasan.length) return const SizedBox();
                final nama = _ringkasan[i]['nama_blok'] as String;
                return Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    nama.length > 8 ? '${nama.substring(0, 7)}…' : nama,
                    style: TextStyle(fontSize: 10, color: Theme.of(context).colorScheme.onSurfaceVariant),
                  ),
                );
              },
              reservedSize: 28,
            ),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 50,
              getTitlesWidget: (value, meta) {
                return Text(
                  _formatShort(value),
                  style: TextStyle(fontSize: 9, color: Theme.of(context).colorScheme.onSurfaceVariant),
                );
              },
            ),
          ),
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        ),
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: maxVal > 0 ? maxVal / 4 : 1,
          getDrawingHorizontalLine: (value) => FlLine(
            color: Theme.of(context).colorScheme.outlineVariant,
            strokeWidth: 1,
          ),
        ),
        borderData: FlBorderData(show: false),
        barGroups: List.generate(_ringkasan.length, (i) {
          final val = values[i];
          return BarChartGroupData(
            x: i,
            barRods: [
              BarChartRodData(
                toY: val,
                color: _barColor(val),
                width: 24,
                borderRadius: val >= 0
                    ? const BorderRadius.vertical(top: Radius.circular(6))
                    : const BorderRadius.vertical(bottom: Radius.circular(6)),
              ),
            ],
          );
        }),
      ),
    );
  }
}

class _ModeChip extends StatelessWidget {
  final String label;
  final String value;
  final String current;
  final void Function(String) onTap;

  const _ModeChip({required this.label, required this.value, required this.current, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final selected = value == current;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(value),
    );
  }
}
