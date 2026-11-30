import 'package:flutter/material.dart';
import '../widgets/transaksi_card.dart';
import '../utils/angka.dart';
import '../database/database_helper.dart';
import '../models/blok.dart';
import '../models/pengeluaran.dart';
import '../widgets/foto_picker.dart';
import '../widgets/foto_gallery.dart';

const List<String> kategoriPengeluaran = [
  'Pupuk',
  'Pestisida',
  'Upah Pekerja',
  'Transportasi',
  'Peralatan',
  'Bibit',
  'BBM',
  'Perawatan',
  'Lainnya',
];

const Map<String, IconData> _kategoriIcons = {
  'Pupuk': Icons.eco,
  'Pestisida': Icons.bug_report,
  'Upah Pekerja': Icons.people,
  'Transportasi': Icons.local_shipping,
  'Peralatan': Icons.build,
  'Bibit': Icons.spa,
  'BBM': Icons.local_gas_station,
  'Perawatan': Icons.handyman,
  'Lainnya': Icons.more_horiz,
};

class PengeluaranScreen extends StatefulWidget {
  const PengeluaranScreen({super.key});

  @override
  State<PengeluaranScreen> createState() => PengeluaranScreenState();
}

class PengeluaranScreenState extends State<PengeluaranScreen> {
  final _dbHelper = DatabaseHelper.instance;
  List<Pengeluaran> _allPengeluaranList = [];
  List<Pengeluaran> _filteredPengeluaranList = [];
  List<Blok> _blokList = [];

  int? _filterBlokId;
  String? _filterKategori;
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
    final pengeluaran = await _dbHelper.getAllPengeluaran();
    final blok = await _dbHelper.getAllBlok();
    if (!mounted) return;
    setState(() {
      _allPengeluaranList = pengeluaran;
      _blokList = blok;
    });
    _applyFilter();
  }

  void _applyFilter() {
    setState(() {
      var list = _allPengeluaranList.where((p) {
        if (_filterBlokId != null && p.blokId != _filterBlokId) return false;
        if (_filterKategori != null && p.kategori != _filterKategori) return false;
        if (_filterDari != null && p.tanggal.isBefore(_filterDari!)) return false;
        if (_filterSampai != null && p.tanggal.isAfter(_filterSampai!.add(const Duration(days: 1)))) return false;
        if (_searchQuery.isNotEmpty) {
          final blokNama = _blokList.where((b) => b.id == p.blokId).firstOrNull?.namaBlok ?? '';
          final query = _searchQuery.toLowerCase();
          if (!blokNama.toLowerCase().contains(query) &&
              !p.kategori.toLowerCase().contains(query) &&
              !(p.keterangan?.toLowerCase().contains(query) ?? false) &&
              !p.jumlah.toString().contains(query)) {
            return false;
          }
        }
        return true;
      }).toList();

      switch (_sortBy) {
        case 'tanggal_asc':
          list.sort((a, b) => a.tanggal.compareTo(b.tanggal));
        case 'jumlah_desc':
          list.sort((a, b) => b.jumlah.compareTo(a.jumlah));
        case 'jumlah_asc':
          list.sort((a, b) => a.jumlah.compareTo(b.jumlah));
        case 'kategori':
          list.sort((a, b) => a.kategori.compareTo(b.kategori));
        default:
          list.sort((a, b) => b.tanggal.compareTo(a.tanggal));
      }

      _filteredPengeluaranList = list;
    });
  }

  void _resetFilter() {
    setState(() {
      _filterBlokId = null;
      _filterKategori = null;
      _filterDari = null;
      _filterSampai = null;
      _searchQuery = '';
      _sortBy = 'tanggal_desc';
    });
    _applyFilter();
  }

  bool get _isFiltered => _filterBlokId != null || _filterKategori != null || _filterDari != null || _filterSampai != null || _searchQuery.isNotEmpty;

  void showAddDialog() => _showPengeluaranDialog();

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
                    hintText: 'Cari kategori, blok, keterangan...',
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
                  PopupMenuItem(value: 'jumlah_desc', child: Row(children: [if (_sortBy == 'jumlah_desc') const Icon(Icons.check, size: 18), const SizedBox(width: 8), const Text('Jumlah terbesar')])),
                  PopupMenuItem(value: 'jumlah_asc', child: Row(children: [if (_sortBy == 'jumlah_asc') const Icon(Icons.check, size: 18), const SizedBox(width: 8), const Text('Jumlah terkecil')])),
                  PopupMenuItem(value: 'kategori', child: Row(children: [if (_sortBy == 'kategori') const Icon(Icons.check, size: 18), const SizedBox(width: 8), const Text('Kategori A-Z')])),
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
                        avatar: const Icon(Icons.category, size: 16),
                        label: Text(_filterKategori ?? 'Semua Kategori'),
                        selected: _filterKategori != null,
                        onSelected: (_) => _showKategoriFilterDialog(),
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
        if (_filteredPengeluaranList.isNotEmpty)
          RingkasanBar(
            warna: Colors.red,
            item: [
              ('Data', '${_filteredPengeluaranList.length}'),
              ('Total', _formatRupiah(_filteredPengeluaranList.fold<double>(0, (sum, p) => sum + p.jumlah))),
            ],
          ),

        const SizedBox(height: 4),

        // === LIST ===
        Expanded(
          child: _filteredPengeluaranList.isEmpty
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.account_balance_wallet_outlined, size: 64, color: Theme.of(context).colorScheme.outlineVariant),
                      const SizedBox(height: 16),
                      Text(
                        _isFiltered ? 'Tidak ada data sesuai filter' : 'Belum ada data pengeluaran',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Theme.of(context).colorScheme.onSurfaceVariant),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _isFiltered ? 'Coba ubah filter' : 'Tap + untuk menambahkan pengeluaran',
                        style: TextStyle(fontSize: 13, color: Theme.of(context).colorScheme.onSurfaceVariant),
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
                  itemCount: _filteredPengeluaranList.length,
                  itemBuilder: (context, index) {
                    final p = _filteredPengeluaranList[index];
                    final blokNama = p.blokId != null
                        ? _blokList.where((b) => b.id == p.blokId).firstOrNull?.namaBlok ?? 'Blok ?'
                        : 'Umum';
                    final katIcon = _kategoriIcons[p.kategori] ?? Icons.more_horiz;

                    return TransaksiCard(
                      icon: katIcon,
                      warna: Colors.red,
                      judul: p.kategori,
                      nominal: _formatRupiah(p.jumlah),
                      info: [
                        (Icons.grid_view, blokNama),
                        (Icons.calendar_today, _formatTanggal(p.tanggal)),
                      ],
                      onTap: () => _showPengeluaranDialog(pengeluaran: p),
                      onHapus: () => _confirmDelete(
                        judul: 'Hapus Pengeluaran',
                        pesan: 'Yakin ingin menghapus pengeluaran "${p.kategori}" ${_formatRupiah(p.jumlah)}?',
                        onHapus: () async {
                          await _dbHelper.deleteFotoByRef('pengeluaran', p.id!);
                          await _dbHelper.deletePengeluaran(p.id!);
                          refreshData();
                        },
                      ),
                      footer: p.id != null ? FotoGallery(tipe: 'pengeluaran', referensiId: p.id!) : null,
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

  void _showKategoriFilterDialog() {
    showDialog(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Pilih Kategori'),
        children: [
          SimpleDialogOption(
            onPressed: () {
              Navigator.pop(context);
              _filterKategori = null;
              _applyFilter();
            },
            child: const Text('Semua Kategori'),
          ),
          ...kategoriPengeluaran.map((k) => SimpleDialogOption(
            onPressed: () {
              Navigator.pop(context);
              _filterKategori = k;
              _applyFilter();
            },
            child: Row(
              children: [
                Icon(_kategoriIcons[k] ?? Icons.more_horiz, size: 20, color: Theme.of(context).colorScheme.onSurfaceVariant),
                const SizedBox(width: 12),
                Text(k),
              ],
            ),
          )),
        ],
      ),
    );
  }

  void _showPengeluaranDialog({Pengeluaran? pengeluaran}) {
    final isEdit = pengeluaran != null;
    final formKey = GlobalKey<FormState>();
    final fotoPickerKey = GlobalKey<FotoPickerState>();
    final jumlahController = TextEditingController(text: isEdit ? formatAngka(pengeluaran.jumlah) : '');
    final ketController = TextEditingController(text: pengeluaran?.keterangan ?? '');
    int? selectedBlokId = isEdit ? pengeluaran.blokId : (_blokList.isNotEmpty ? _blokList.first.id : null);
    String selectedKategori = isEdit ? pengeluaran.kategori : kategoriPengeluaran.first;
    DateTime selectedDate = isEdit ? pengeluaran.tanggal : DateTime.now();

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(isEdit ? 'Edit Pengeluaran' : 'Tambah Pengeluaran'),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (_blokList.isNotEmpty)
                    DropdownButtonFormField<int?>(
                      value: selectedBlokId,
                      decoration: const InputDecoration(labelText: 'Blok (opsional)', prefixIcon: Icon(Icons.grid_view)),
                      items: [
                        const DropdownMenuItem(value: null, child: Text('Umum')),
                        ..._blokList.map((b) => DropdownMenuItem(value: b.id, child: Text(b.namaBlok))),
                      ],
                      onChanged: (val) => setDialogState(() => selectedBlokId = val),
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
                      decoration: const InputDecoration(labelText: 'Tanggal', prefixIcon: Icon(Icons.calendar_today)),
                      child: Text(_formatTanggal(selectedDate)),
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    value: selectedKategori,
                    decoration: const InputDecoration(labelText: 'Kategori', prefixIcon: Icon(Icons.category)),
                    items: kategoriPengeluaran.map((k) => DropdownMenuItem(value: k, child: Text(k))).toList(),
                    onChanged: (val) => setDialogState(() => selectedKategori = val!),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: jumlahController,
                    inputFormatters: [RupiahInputFormatter()],
                    decoration: const InputDecoration(labelText: 'Jumlah (Rp)', prefixIcon: Icon(Icons.attach_money)),
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    validator: (val) {
                      if (val == null || val.trim().isEmpty) return 'Jumlah wajib diisi';
                      if (parseRupiah(val) == null) return 'Masukkan angka yang valid';
                      if (parseRupiah(val)! <= 0) return 'Jumlah harus lebih dari 0';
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
                    tipe: 'pengeluaran',
                    referensiId: pengeluaran?.id,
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
                final newPengeluaran = Pengeluaran(
                  id: pengeluaran?.id,
                  blokId: selectedBlokId,
                  tanggal: selectedDate,
                  kategori: selectedKategori,
                  jumlah: parseRupiah(jumlahController.text)!,
                  keterangan: ketController.text.trim().isEmpty ? null : ketController.text.trim(),
                );
                int savedId;
                if (isEdit) {
                  await _dbHelper.updatePengeluaran(newPengeluaran);
                  savedId = pengeluaran.id!;
                } else {
                  savedId = await _dbHelper.insertPengeluaran(newPengeluaran);
                }
                final newPaths = fotoPickerKey.currentState?.newPaths ?? [];
                for (final path in newPaths) {
                  await _dbHelper.insertFoto('pengeluaran', savedId, path);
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
