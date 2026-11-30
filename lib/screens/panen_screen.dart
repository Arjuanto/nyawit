import 'package:flutter/material.dart';
import '../widgets/transaksi_card.dart';
import '../utils/angka.dart';
import '../database/database_helper.dart';
import '../models/blok.dart';
import '../models/hasil_panen.dart';
import '../widgets/foto_picker.dart';
import '../widgets/foto_gallery.dart';

class PanenScreen extends StatefulWidget {
  const PanenScreen({super.key});

  @override
  State<PanenScreen> createState() => PanenScreenState();
}

class PanenScreenState extends State<PanenScreen> {
  final _dbHelper = DatabaseHelper.instance;
  List<HasilPanen> _allPanenList = [];
  List<HasilPanen> _filteredPanenList = [];
  List<Blok> _blokList = [];

  int? _filterBlokId;
  DateTime? _filterDari;
  DateTime? _filterSampai;
  String _searchQuery = '';
  String _sortBy = 'tanggal_desc';

  @override
  void initState() {
    super.initState();
    refreshData();
  }

  Future<void> refreshData() async {
    final panen = await _dbHelper.getAllHasilPanen();
    final blok = await _dbHelper.getAllBlok();
    if (!mounted) return;
    setState(() {
      _allPanenList = panen;
      _blokList = blok;
    });
    _applyFilter();
  }

  void _applyFilter() {
    setState(() {
      var list = _allPanenList.where((p) {
        if (_filterBlokId != null && p.blokId != _filterBlokId) return false;
        if (_filterDari != null && p.tanggalPanen.isBefore(_filterDari!)) return false;
        if (_filterSampai != null && p.tanggalPanen.isAfter(_filterSampai!.add(const Duration(days: 1)))) return false;
        if (_searchQuery.isNotEmpty) {
          final blokNama = _blokList.where((b) => b.id == p.blokId).firstOrNull?.namaBlok ?? '';
          final query = _searchQuery.toLowerCase();
          if (!blokNama.toLowerCase().contains(query) &&
              !(p.keterangan?.toLowerCase().contains(query) ?? false) &&
              !p.beratKg.toString().contains(query)) {
            return false;
          }
        }
        return true;
      }).toList();

      switch (_sortBy) {
        case 'tanggal_asc':
          list.sort((a, b) => a.tanggalPanen.compareTo(b.tanggalPanen));
        case 'berat_desc':
          list.sort((a, b) => b.beratKg.compareTo(a.beratKg));
        case 'berat_asc':
          list.sort((a, b) => a.beratKg.compareTo(b.beratKg));
        case 'total_desc':
          list.sort((a, b) => b.totalPendapatan.compareTo(a.totalPendapatan));
        case 'total_asc':
          list.sort((a, b) => a.totalPendapatan.compareTo(b.totalPendapatan));
        default:
          list.sort((a, b) => b.tanggalPanen.compareTo(a.tanggalPanen));
      }

      _filteredPanenList = list;
    });
  }

  void _resetFilter() {
    setState(() {
      _filterBlokId = null;
      _filterDari = null;
      _filterSampai = null;
      _searchQuery = '';
      _sortBy = 'tanggal_desc';
    });
    _applyFilter();
  }

  bool get _isFiltered => _filterBlokId != null || _filterDari != null || _filterSampai != null || _searchQuery.isNotEmpty;

  void showAddDialog() => _showPanenDialog();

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
    return Column(
      children: [
        // === SEARCH & SORT ===
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  decoration: InputDecoration(
                    hintText: 'Cari blok, keterangan...',
                    prefixIcon: const Icon(Icons.search, size: 20),
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(vertical: 8),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onChanged: (val) {
                    _searchQuery = val;
                    _applyFilter();
                  },
                ),
              ),
              const SizedBox(width: 8),
              PopupMenuButton<String>(
                icon: const Icon(Icons.sort),
                tooltip: 'Urutkan',
                onSelected: (val) {
                  _sortBy = val;
                  _applyFilter();
                },
                itemBuilder: (_) => [
                  PopupMenuItem(value: 'tanggal_desc', child: Row(children: [if (_sortBy == 'tanggal_desc') const Icon(Icons.check, size: 18), const SizedBox(width: 8), const Text('Terbaru')])),
                  PopupMenuItem(value: 'tanggal_asc', child: Row(children: [if (_sortBy == 'tanggal_asc') const Icon(Icons.check, size: 18), const SizedBox(width: 8), const Text('Terlama')])),
                  PopupMenuItem(value: 'berat_desc', child: Row(children: [if (_sortBy == 'berat_desc') const Icon(Icons.check, size: 18), const SizedBox(width: 8), const Text('Berat terbanyak')])),
                  PopupMenuItem(value: 'berat_asc', child: Row(children: [if (_sortBy == 'berat_asc') const Icon(Icons.check, size: 18), const SizedBox(width: 8), const Text('Berat tersedikit')])),
                  PopupMenuItem(value: 'total_desc', child: Row(children: [if (_sortBy == 'total_desc') const Icon(Icons.check, size: 18), const SizedBox(width: 8), const Text('Total tertinggi')])),
                  PopupMenuItem(value: 'total_asc', child: Row(children: [if (_sortBy == 'total_asc') const Icon(Icons.check, size: 18), const SizedBox(width: 8), const Text('Total terendah')])),
                ],
              ),
            ],
          ),
        ),

        // === FILTER BAR ===
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      FilterChip(
                        avatar: const Icon(Icons.grid_view, size: 16),
                        label: Text(_filterBlokId != null
                            ? _blokList.where((b) => b.id == _filterBlokId).firstOrNull?.namaBlok ?? 'Blok'
                            : 'Semua Blok'),
                        selected: _filterBlokId != null,
                        onSelected: (_) => _showBlokFilterDialog(),
                      ),
                      const SizedBox(width: 8),
                      FilterChip(
                        avatar: const Icon(Icons.date_range, size: 16),
                        label: Text(_filterDari != null ? 'Dari: ${_formatTanggal(_filterDari!)}' : 'Dari Tanggal'),
                        selected: _filterDari != null,
                        onSelected: (_) async {
                          final picked = await showDatePicker(
                            context: context,
                            initialDate: _filterDari ?? DateTime.now(),
                            firstDate: DateTime(2020),
                            lastDate: DateTime.now(),
                          );
                          if (picked != null) {
                            _filterDari = picked;
                            _applyFilter();
                          }
                        },
                      ),
                      const SizedBox(width: 8),
                      FilterChip(
                        avatar: const Icon(Icons.date_range, size: 16),
                        label: Text(_filterSampai != null ? 'Sampai: ${_formatTanggal(_filterSampai!)}' : 'Sampai Tanggal'),
                        selected: _filterSampai != null,
                        onSelected: (_) async {
                          final picked = await showDatePicker(
                            context: context,
                            initialDate: _filterSampai ?? DateTime.now(),
                            firstDate: DateTime(2020),
                            lastDate: DateTime.now(),
                          );
                          if (picked != null) {
                            _filterSampai = picked;
                            _applyFilter();
                          }
                        },
                      ),
                    ],
                  ),
                ),
              ),
              if (_isFiltered)
                IconButton(
                  icon: const Icon(Icons.clear, size: 20),
                  tooltip: 'Reset Filter',
                  onPressed: _resetFilter,
                ),
            ],
          ),
        ),

        // === RINGKASAN FILTER ===
        if (_filteredPanenList.isNotEmpty)
          RingkasanBar(
            warna: Colors.green,
            item: [
              ('Data', '${_filteredPanenList.length}'),
              ('Berat', '${formatAngka(_filteredPanenList.fold<double>(0, (sum, p) => sum + p.beratKg))} kg'),
              ('Pendapatan', _formatRupiah(_filteredPanenList.fold<double>(0, (sum, p) => sum + p.totalPendapatan))),
            ],
          ),

        const SizedBox(height: 4),

        // === LIST ===
        Expanded(
          child: _filteredPanenList.isEmpty
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.agriculture_outlined, size: 64, color: Theme.of(context).colorScheme.outlineVariant),
                      const SizedBox(height: 16),
                      Text(
                        _isFiltered ? 'Tidak ada data sesuai filter' : 'Belum ada data panen',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Theme.of(context).colorScheme.onSurfaceVariant),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _isFiltered ? 'Coba ubah filter' : 'Tap + untuk menambahkan panen',
                        style: TextStyle(fontSize: 13, color: Theme.of(context).colorScheme.onSurfaceVariant),
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
                  itemCount: _filteredPanenList.length,
                  itemBuilder: (context, index) {
                    final panen = _filteredPanenList[index];
                    final blokNama = _blokList.where((b) => b.id == panen.blokId).firstOrNull?.namaBlok ?? 'Blok ?';
                    return TransaksiCard(
                      icon: Icons.agriculture,
                      warna: Colors.orange,
                      judul: blokNama,
                      nominal: _formatRupiah(panen.totalPendapatan),
                      info: [
                        (Icons.scale, '${formatAngka(panen.beratKg)} kg'),
                        (Icons.sell_outlined, '${_formatRupiah(panen.hargaPerKg)}/kg'),
                        (Icons.calendar_today, _formatTanggal(panen.tanggalPanen)),
                      ],
                      onTap: () => _showPanenDialog(panen: panen),
                      onHapus: () => _confirmDelete(
                        judul: 'Hapus Panen',
                        pesan: 'Yakin ingin menghapus data panen ${formatAngka(panen.beratKg)} kg di $blokNama?',
                        onHapus: () async {
                          await _dbHelper.deleteFotoByRef('panen', panen.id!);
                          await _dbHelper.deleteHasilPanen(panen.id!);
                          refreshData();
                        },
                      ),
                      footer: panen.id != null ? FotoGallery(tipe: 'panen', referensiId: panen.id!) : null,
                    );
                  },
                ),
        ),
      ],
    );
  }

  Future<void> _confirmDelete({required String judul, required String pesan, required VoidCallback onHapus}) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(judul),
        content: Text(pesan),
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
    if (confirm == true) onHapus();
  }

  void _showBlokFilterDialog() {
    showDialog(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Pilih Blok'),
        children: [
          SimpleDialogOption(
            onPressed: () {
              Navigator.pop(context);
              _filterBlokId = null;
              _applyFilter();
            },
            child: const Text('Semua Blok'),
          ),
          ..._blokList.map((b) => SimpleDialogOption(
            onPressed: () {
              Navigator.pop(context);
              _filterBlokId = b.id;
              _applyFilter();
            },
            child: Text(b.namaBlok),
          )),
        ],
      ),
    );
  }

  void _showPanenDialog({HasilPanen? panen}) {
    if (_blokList.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Tambahkan blok terlebih dahulu'),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
      return;
    }
    final isEdit = panen != null;
    final formKey = GlobalKey<FormState>();
    final fotoPickerKey = GlobalKey<FotoPickerState>();
    final beratController = TextEditingController(text: isEdit ? panen.beratKg.toString() : '');
    final lastHarga = !isEdit && _allPanenList.isNotEmpty ? formatAngka(_allPanenList.first.hargaPerKg) : '';
    final hargaController = TextEditingController(text: isEdit ? formatAngka(panen.hargaPerKg) : lastHarga);
    final ketController = TextEditingController(text: panen?.keterangan ?? '');
    int selectedBlokId = isEdit ? panen.blokId : _blokList.first.id!;
    DateTime selectedDate = isEdit ? panen.tanggalPanen : DateTime.now();

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(isEdit ? 'Edit Hasil Panen' : 'Tambah Hasil Panen'),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButtonFormField<int>(
                    value: selectedBlokId,
                    decoration: const InputDecoration(labelText: 'Blok', prefixIcon: Icon(Icons.grid_view)),
                    items: _blokList.map((b) => DropdownMenuItem(value: b.id, child: Text(b.namaBlok))).toList(),
                    onChanged: (val) => setDialogState(() => selectedBlokId = val!),
                  ),
                  const SizedBox(height: 12),
                  InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: selectedDate,
                        firstDate: DateTime(2020),
                        lastDate: DateTime.now(),
                      );
                      if (picked != null) {
                        setDialogState(() => selectedDate = picked);
                      }
                    },
                    child: InputDecorator(
                      decoration: const InputDecoration(labelText: 'Tanggal Panen', prefixIcon: Icon(Icons.calendar_today)),
                      child: Text(_formatTanggal(selectedDate)),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: beratController,
                    decoration: const InputDecoration(labelText: 'Berat (Kg)', prefixIcon: Icon(Icons.scale)),
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    validator: (val) {
                      if (val == null || val.trim().isEmpty) return 'Berat wajib diisi';
                      if (parseAngka(val) == null) return 'Masukkan angka yang valid';
                      if (parseAngka(val)! <= 0) return 'Berat harus lebih dari 0';
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: hargaController,
                    inputFormatters: [RupiahInputFormatter()],
                    decoration: const InputDecoration(labelText: 'Harga per Kg (Rp)', prefixIcon: Icon(Icons.attach_money)),
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    validator: (val) {
                      if (val == null || val.trim().isEmpty) return 'Harga wajib diisi';
                      if (parseRupiah(val) == null) return 'Masukkan angka yang valid';
                      if (parseRupiah(val)! <= 0) return 'Harga harus lebih dari 0';
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: ketController,
                    decoration: const InputDecoration(labelText: 'Keterangan (opsional)', prefixIcon: Icon(Icons.notes)),
                    maxLines: 2,
                  ),
                  const SizedBox(height: 12),
                  FotoPicker(
                    key: fotoPickerKey,
                    tipe: 'panen',
                    referensiId: panen?.id,
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Batal')),
            FilledButton(
              onPressed: () async {
                if (!formKey.currentState!.validate()) return;
                final newPanen = HasilPanen(
                  id: panen?.id,
                  blokId: selectedBlokId,
                  tanggalPanen: selectedDate,
                  beratKg: parseAngka(beratController.text)!,
                  hargaPerKg: parseRupiah(hargaController.text)!,
                  keterangan: ketController.text.trim().isEmpty ? null : ketController.text.trim(),
                );
                int savedId;
                if (isEdit) {
                  await _dbHelper.updateHasilPanen(newPanen);
                  savedId = panen.id!;
                } else {
                  savedId = await _dbHelper.insertHasilPanen(newPanen);
                }
                // Save new photos
                final newPaths = fotoPickerKey.currentState?.newPaths ?? [];
                for (final path in newPaths) {
                  await _dbHelper.insertFoto('panen', savedId, path);
                }
                if (context.mounted) Navigator.pop(context);
                refreshData();
              },
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
  }
}
