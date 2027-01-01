import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../database/database_helper.dart';
import '../utils/angka.dart';

class PdfService {
  static final PdfService instance = PdfService._();
  PdfService._();

  final _db = DatabaseHelper.instance;

  String _formatRupiah(double value) {
    final formatted = value.toStringAsFixed(0).replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (m) => '${m[1]}.',
    );
    return 'Rp $formatted';
  }

  String _formatTanggal(DateTime date) {
    const bulan = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];
    return '${date.day} ${bulan[date.month - 1]} ${date.year}';
  }

  Future<pw.Document> generateLaporanPanen({DateTime? dari, DateTime? sampai}) async {
    final allPanen = await _db.getAllHasilPanen();
    final blokList = await _db.getAllBlok();
    final blokMap = {for (final b in blokList) b.id!: b.namaBlok};

    final filtered = allPanen.where((p) {
      if (dari != null && p.tanggalPanen.isBefore(dari)) return false;
      if (sampai != null && !p.tanggalPanen.isBefore(sampai.add(const Duration(days: 1)))) return false;
      return true;
    }).toList();

    double totalBerat = 0;
    double totalPendapatan = 0;
    for (final p in filtered) {
      totalBerat += p.beratKg;
      totalPendapatan += p.totalPendapatan;
    }

    final pdf = pw.Document();
    final periodeText = dari != null && sampai != null
        ? '${_formatTanggal(dari)} - ${_formatTanggal(sampai)}'
        : 'Semua Data';

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        header: (context) => _buildHeader('Laporan Hasil Panen', periodeText),
        footer: (context) => _buildFooter(context),
        build: (context) => [
          _buildSummaryRow([
            _SummaryItem('Total Panen', '${filtered.length} kali'),
            _SummaryItem('Total Berat', '${formatAngka(totalBerat)} kg'),
            _SummaryItem('Total Pendapatan', _formatRupiah(totalPendapatan)),
          ]),
          pw.SizedBox(height: 16),
          if (filtered.isEmpty)
            pw.Center(child: pw.Text('Tidak ada data panen pada periode ini', style: const pw.TextStyle(fontSize: 12, color: PdfColors.grey)))
          else
            pw.TableHelper.fromTextArray(
              headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10),
              cellStyle: const pw.TextStyle(fontSize: 9),
              headerDecoration: const pw.BoxDecoration(color: PdfColors.green50),
              cellAlignments: {
                0: pw.Alignment.center,
                1: pw.Alignment.centerLeft,
                2: pw.Alignment.center,
                3: pw.Alignment.centerRight,
                4: pw.Alignment.centerRight,
                5: pw.Alignment.centerRight,
              },
              headers: ['No', 'Blok', 'Tanggal', 'Berat (Kg)', 'Harga/Kg', 'Total'],
              data: List.generate(filtered.length, (i) {
                final p = filtered[i];
                return [
                  '${i + 1}',
                  blokMap[p.blokId] ?? '-',
                  _formatTanggal(p.tanggalPanen),
                  formatAngka(p.beratKg),
                  _formatRupiah(p.hargaPerKg),
                  _formatRupiah(p.totalPendapatan),
                ];
              }),
            ),
        ],
      ),
    );

    return pdf;
  }

  Future<pw.Document> generateLaporanPengeluaran({DateTime? dari, DateTime? sampai}) async {
    final allPengeluaran = await _db.getAllPengeluaran();
    final blokList = await _db.getAllBlok();
    final blokMap = {for (final b in blokList) b.id!: b.namaBlok};

    final filtered = allPengeluaran.where((p) {
      if (dari != null && p.tanggal.isBefore(dari)) return false;
      if (sampai != null && !p.tanggal.isBefore(sampai.add(const Duration(days: 1)))) return false;
      return true;
    }).toList();

    double totalJumlah = 0;
    for (final p in filtered) {
      totalJumlah += p.jumlah;
    }

    final kategoriMap = <String, double>{};
    for (final p in filtered) {
      kategoriMap[p.kategori] = (kategoriMap[p.kategori] ?? 0) + p.jumlah;
    }

    final pdf = pw.Document();
    final periodeText = dari != null && sampai != null
        ? '${_formatTanggal(dari)} - ${_formatTanggal(sampai)}'
        : 'Semua Data';

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        header: (context) => _buildHeader('Laporan Pengeluaran', periodeText),
        footer: (context) => _buildFooter(context),
        build: (context) => [
          _buildSummaryRow([
            _SummaryItem('Total Transaksi', '${filtered.length} kali'),
            _SummaryItem('Total Pengeluaran', _formatRupiah(totalJumlah)),
            _SummaryItem('Kategori', '${kategoriMap.length} jenis'),
          ]),
          pw.SizedBox(height: 16),
          if (filtered.isEmpty)
            pw.Center(child: pw.Text('Tidak ada data pengeluaran pada periode ini', style: const pw.TextStyle(fontSize: 12, color: PdfColors.grey)))
          else ...[
            pw.TableHelper.fromTextArray(
              headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10),
              cellStyle: const pw.TextStyle(fontSize: 9),
              headerDecoration: const pw.BoxDecoration(color: PdfColors.red50),
              cellAlignments: {
                0: pw.Alignment.center,
                1: pw.Alignment.centerLeft,
                2: pw.Alignment.center,
                3: pw.Alignment.centerLeft,
                4: pw.Alignment.centerRight,
                5: pw.Alignment.centerLeft,
              },
              headers: ['No', 'Blok', 'Tanggal', 'Kategori', 'Jumlah', 'Keterangan'],
              data: List.generate(filtered.length, (i) {
                final p = filtered[i];
                return [
                  '${i + 1}',
                  p.blokId != null ? (blokMap[p.blokId] ?? '-') : 'Umum',
                  _formatTanggal(p.tanggal),
                  p.kategori,
                  _formatRupiah(p.jumlah),
                  p.keterangan ?? '-',
                ];
              }),
            ),
          ],
          if (kategoriMap.isNotEmpty) ...[
            pw.SizedBox(height: 20),
            pw.Text('Ringkasan per Kategori', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 12)),
            pw.SizedBox(height: 8),
            pw.TableHelper.fromTextArray(
              headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10),
              cellStyle: const pw.TextStyle(fontSize: 9),
              headerDecoration: const pw.BoxDecoration(color: PdfColors.grey200),
              cellAlignments: {
                0: pw.Alignment.center,
                1: pw.Alignment.centerLeft,
                2: pw.Alignment.centerRight,
              },
              headers: ['No', 'Kategori', 'Total'],
              data: List.generate(kategoriMap.length, (i) {
                final entry = kategoriMap.entries.toList()[i];
                return ['${i + 1}', entry.key, _formatRupiah(entry.value)];
              }),
            ),
          ],
        ],
      ),
    );

    return pdf;
  }

  Future<pw.Document> generateLaporanRingkasan({DateTime? dari, DateTime? sampai}) async {
    final dariStr = dari?.toIso8601String();
    final sampaiStr = sampai?.add(const Duration(days: 1)).toIso8601String();

    final totalPendapatan = await _db.getTotalPendapatan(dari: dariStr, sampai: sampaiStr);
    final totalPengeluaran = await _db.getTotalPengeluaran(dari: dariStr, sampai: sampaiStr);
    final totalBerat = await _db.getTotalBeratPanen(dari: dariStr, sampai: sampaiStr);
    final ringkasanBlok = await _db.getRingkasanPerBlok(dari: dariStr, sampai: sampaiStr);
    final laba = totalPendapatan - totalPengeluaran;

    final pdf = pw.Document();
    final periodeText = dari != null && sampai != null
        ? '${_formatTanggal(dari)} - ${_formatTanggal(sampai)}'
        : 'Semua Data';

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        header: (context) => _buildHeader('Laporan Ringkasan Kebun', periodeText),
        footer: (context) => _buildFooter(context),
        build: (context) => [
          _buildSummaryRow([
            _SummaryItem('Total Panen', '${formatAngka(totalBerat)} kg'),
            _SummaryItem('Pendapatan', _formatRupiah(totalPendapatan)),
            _SummaryItem('Pengeluaran', _formatRupiah(totalPengeluaran)),
          ]),
          pw.SizedBox(height: 4),
          pw.Container(
            padding: const pw.EdgeInsets.all(12),
            decoration: pw.BoxDecoration(
              color: laba >= 0 ? PdfColors.green50 : PdfColors.red50,
              borderRadius: pw.BorderRadius.circular(8),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.center,
              children: [
                pw.Text(
                  laba >= 0 ? 'LABA: ' : 'RUGI: ',
                  style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 14),
                ),
                pw.Text(
                  _formatRupiah(laba.abs()),
                  style: pw.TextStyle(
                    fontWeight: pw.FontWeight.bold,
                    fontSize: 14,
                    color: laba >= 0 ? PdfColors.green800 : PdfColors.red800,
                  ),
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 20),
          pw.Text('Performa per Blok', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 12)),
          pw.SizedBox(height: 8),
          pw.TableHelper.fromTextArray(
            headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10),
            cellStyle: const pw.TextStyle(fontSize: 9),
            headerDecoration: const pw.BoxDecoration(color: PdfColors.blue50),
            cellAlignments: {
              0: pw.Alignment.center,
              1: pw.Alignment.centerLeft,
              2: pw.Alignment.centerRight,
              3: pw.Alignment.centerRight,
              4: pw.Alignment.centerRight,
              5: pw.Alignment.centerRight,
            },
            headers: ['No', 'Blok', 'Berat (Kg)', 'Pendapatan', 'Pengeluaran', 'Laba/Rugi'],
            data: List.generate(ringkasanBlok.length, (i) {
              final r = ringkasanBlok[i];
              final pendapatan = (r['total_pendapatan'] as num).toDouble();
              final pengeluaran = (r['total_pengeluaran'] as num).toDouble();
              final blokLaba = pendapatan - pengeluaran;
              return [
                '${i + 1}',
                r['nama_blok'] as String,
                formatAngka((r['total_berat'] as num).toDouble()),
                _formatRupiah(pendapatan),
                _formatRupiah(pengeluaran),
                _formatRupiah(blokLaba),
              ];
            }),
          ),
        ],
      ),
    );

    return pdf;
  }

  pw.Widget _buildHeader(String title, String periode) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text(title, style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold)),
            pw.Text('Nyawit', style: pw.TextStyle(fontSize: 14, color: PdfColors.green800, fontWeight: pw.FontWeight.bold)),
          ],
        ),
        pw.SizedBox(height: 4),
        pw.Text('Periode: $periode', style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey600)),
        pw.Divider(thickness: 1.5, color: PdfColors.green800),
        pw.SizedBox(height: 8),
      ],
    );
  }

  pw.Widget _buildFooter(pw.Context context) {
    return pw.Container(
      alignment: pw.Alignment.centerRight,
      margin: const pw.EdgeInsets.only(top: 8),
      child: pw.Text(
        'Halaman ${context.pageNumber} / ${context.pagesCount}',
        style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey),
      ),
    );
  }

  pw.Widget _buildSummaryRow(List<_SummaryItem> items) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(12),
      decoration: pw.BoxDecoration(
        color: PdfColors.grey100,
        borderRadius: pw.BorderRadius.circular(8),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceAround,
        children: items.map((item) => pw.Column(
          children: [
            pw.Text(item.label, style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700)),
            pw.SizedBox(height: 4),
            pw.Text(item.value, style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold)),
          ],
        )).toList(),
      ),
    );
  }
}

class _SummaryItem {
  final String label;
  final String value;
  _SummaryItem(this.label, this.value);
}
