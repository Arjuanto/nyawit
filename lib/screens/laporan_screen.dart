import 'package:flutter/material.dart';
import 'package:printing/printing.dart';
import '../theme/warna.dart';
import '../services/pdf_service.dart';

class LaporanScreen extends StatefulWidget {
  const LaporanScreen({super.key});

  @override
  State<LaporanScreen> createState() => _LaporanScreenState();
}

class _LaporanScreenState extends State<LaporanScreen> {
  final _pdfService = PdfService.instance;

  DateTime _dari = DateTime(DateTime.now().year, DateTime.now().month, 1);
  DateTime _sampai = DateUtils.dateOnly(DateTime.now());

  String _formatTanggal(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
  }

  Future<void> _pickDari() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _dari,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (picked == null) return;
    setState(() {
      _dari = picked;
      if (_sampai.isBefore(picked)) _sampai = picked;
    });
  }

  Future<void> _pickSampai() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _sampai,
      firstDate: _dari,
      lastDate: DateTime.now(),
    );
    if (picked != null) setState(() => _sampai = picked);
  }

  String _kodeTanggal(DateTime d) =>
      '${d.year}${d.month.toString().padLeft(2, '0')}${d.day.toString().padLeft(2, '0')}';

  /// Builds the PDF and opens the system share sheet (save to Files/Drive, WhatsApp, print).
  /// Writing to /storage/emulated/0/Download directly fails on Android 11+.
  Future<void> _generateAndShare(String tipe) async {
    _showLoading();
    try {
      final doc = switch (tipe) {
        'panen' => await _pdfService.generateLaporanPanen(dari: _dari, sampai: _sampai),
        'pengeluaran' => await _pdfService.generateLaporanPengeluaran(dari: _dari, sampai: _sampai),
        _ => await _pdfService.generateLaporanRingkasan(dari: _dari, sampai: _sampai),
      };
      final bytes = await doc.save();

      if (!mounted) return;
      Navigator.pop(context);
      await Printing.sharePdf(
        bytes: bytes,
        filename: 'laporan_${tipe}_${_kodeTanggal(_dari)}-${_kodeTanggal(_sampai)}.pdf',
      );
    } catch (e) {
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal membuat laporan: $e'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  void _showLoading() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Laporan PDF', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: theme.colorScheme.surface,
        surfaceTintColor: Colors.transparent,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // === PERIODE ===
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Periode Laporan', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: _pickDari,
                          child: InputDecorator(
                            decoration: const InputDecoration(
                              labelText: 'Dari',
                              suffixIcon: Icon(Icons.expand_more, size: 20),
                              isDense: true,
                            ),
                            child: Text(_formatTanggal(_dari)),
                          ),
                        ),
                      ),
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: 8),
                        child: Icon(Icons.arrow_forward, size: 18, color: Theme.of(context).colorScheme.onSurfaceVariant),
                      ),
                      Expanded(
                        child: InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: _pickSampai,
                          child: InputDecorator(
                            decoration: const InputDecoration(
                              labelText: 'Sampai',
                              suffixIcon: Icon(Icons.expand_more, size: 20),
                              isDense: true,
                            ),
                            child: Text(_formatTanggal(_sampai)),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 20),
          Text('Pilih Laporan', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),

          // === PILIHAN LAPORAN ===
          _LaporanTile(
            icon: Icons.summarize,
            color: Colors.blue,
            title: 'Laporan Ringkasan',
            subtitle: 'Rangkuman pendapatan, pengeluaran, dan laba per blok',
            onTap: () => _generateAndShare('ringkasan'),
          ),

          const SizedBox(height: 8),

          _LaporanTile(
            icon: Icons.agriculture,
            color: Colors.orange,
            title: 'Laporan Panen',
            subtitle: 'Detail semua hasil panen per tanggal dan blok',
            onTap: () => _generateAndShare('panen'),
          ),

          const SizedBox(height: 8),

          _LaporanTile(
            icon: Icons.account_balance_wallet,
            color: Colors.red,
            title: 'Laporan Pengeluaran',
            subtitle: 'Detail semua pengeluaran per kategori dan blok',
            onTap: () => _generateAndShare('pengeluaran'),
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.info_outline, size: 16, color: theme.colorScheme.onSurfaceVariant),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Setelah dibuat, PDF bisa disimpan ke File atau Drive, dicetak, atau dikirim lewat WhatsApp.',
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

class _LaporanTile extends StatelessWidget {
  final IconData icon;
  final MaterialColor color;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _LaporanTile({
    required this.icon,
    required this.color,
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
                  color: color.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: warnaTeks(context, color), size: 28),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 2),
                    Text(subtitle, style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant)),
                  ],
                ),
              ),
              Icon(Icons.ios_share, size: 20, color: Theme.of(context).colorScheme.onSurfaceVariant),
            ],
          ),
        ),
      ),
    );
  }
}
