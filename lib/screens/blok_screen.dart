import 'package:flutter/material.dart';
import '../utils/angka.dart';
import '../database/database_helper.dart';
import '../models/blok.dart';
import '../widgets/foto_picker.dart';
import '../widgets/foto_gallery.dart';
import '../widgets/transaksi_card.dart';
import 'detail_blok_screen.dart';

class BlokScreen extends StatefulWidget {
  const BlokScreen({super.key});

  @override
  State<BlokScreen> createState() => BlokScreenState();
}

class BlokScreenState extends State<BlokScreen> {
  final _dbHelper = DatabaseHelper.instance;
  List<Blok> _blokList = [];

  @override
  void initState() {
    super.initState();
    refreshData();
  }

  Future<void> refreshData() async {
    final blok = await _dbHelper.getAllBlok();
    if (!mounted) return;
    setState(() => _blokList = blok);
  }

  List<Blok> get blokList => _blokList;

  void showAddDialog() => _showBlokDialog();

  @override
  Widget build(BuildContext context) {
    if (_blokList.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.grid_view_outlined, size: 64, color: Theme.of(context).colorScheme.outlineVariant),
            const SizedBox(height: 16),
            Text('Belum ada blok kebun', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Theme.of(context).colorScheme.onSurfaceVariant)),
            const SizedBox(height: 4),
            Text('Tap + untuk menambahkan blok', style: TextStyle(fontSize: 13, color: Theme.of(context).colorScheme.onSurfaceVariant)),
          ],
        ),
      );
    }
    return Column(
      children: [
        const SizedBox(height: 8),
        RingkasanBar(
          warna: Colors.green,
          item: [
            ('Blok', '${_blokList.length}'),
            ('Total Luas', '${formatAngka(_blokList.fold<double>(0, (s, b) => s + b.luasHektar))} ha'),
            ('Total Pohon', formatAngka(_blokList.fold<double>(0, (s, b) => s + b.jumlahPohon))),
          ],
        ),
        const SizedBox(height: 8),
        Expanded(child: _buildList()),
      ],
    );
  }

  Widget _buildList() {
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
      itemCount: _blokList.length,
      itemBuilder: (context, index) {
        final blok = _blokList[index];
        return Card(
          margin: const EdgeInsets.only(bottom: 10),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => DetailBlokScreen(blok: blok)),
              );
              refreshData();
            },
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 24,
                    backgroundColor: Theme.of(context).colorScheme.primaryContainer,
                    child: Text(
                      blok.namaBlok[0].toUpperCase(),
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(blok.namaBlok, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600), maxLines: 2, overflow: TextOverflow.ellipsis),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 12,
                          runSpacing: 2,
                          children: [
                            _InfoTag(icon: Icons.square_foot, label: '${formatAngka(blok.luasHektar)} ha'),
                            _InfoTag(icon: Icons.park, label: '${formatAngka(blok.jumlahPohon.toDouble())} pohon'),
                          ],
                        ),
                        if (blok.keterangan != null && blok.keterangan!.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Text(
                            blok.keterangan!,
                            style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                        if (blok.id != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: FotoGallery(tipe: 'blok', referensiId: blok.id!),
                          ),
                      ],
                    ),
                  ),
                  PopupMenuButton<String>(
                    icon: Icon(Icons.more_vert, color: Theme.of(context).colorScheme.onSurfaceVariant),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    onSelected: (val) async {
                      if (val == 'edit') {
                        _showBlokDialog(blok: blok);
                      } else if (val == 'delete') {
                        final confirm = await showDialog<bool>(
                          context: context,
                          builder: (ctx) => AlertDialog(
                            title: const Text('Hapus Blok'),
                            content: Text(
                              'Yakin ingin menghapus "${blok.namaBlok}"?\n\n'
                              'Semua data panen di blok ini ikut terhapus. '
                              'Pengeluaran blok ini dipindah ke "Umum".',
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
                        if (confirm == true) {
                          await _dbHelper.deleteFotoByRef('blok', blok.id!);
                          await _dbHelper.deleteBlok(blok.id!);
                          refreshData();
                        }
                      }
                    },
                    itemBuilder: (ctx) => [
                      const PopupMenuItem(value: 'edit', child: ListTile(leading: Icon(Icons.edit), title: Text('Edit'), contentPadding: EdgeInsets.zero)),
                      const PopupMenuItem(value: 'delete', child: ListTile(leading: Icon(Icons.delete, color: Colors.red), title: Text('Hapus', style: TextStyle(color: Colors.red)), contentPadding: EdgeInsets.zero)),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  void _showBlokDialog({Blok? blok}) {
    final formKey = GlobalKey<FormState>();
    final fotoPickerKey = GlobalKey<FotoPickerState>();
    final namaController = TextEditingController(text: blok?.namaBlok ?? '');
    final luasController = TextEditingController(text: blok != null ? blok.luasHektar.toString() : '');
    final pohonController = TextEditingController(text: blok != null ? blok.jumlahPohon.toString() : '');
    final ketController = TextEditingController(text: blok?.keterangan ?? '');

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(blok == null ? 'Tambah Blok' : 'Edit Blok'),
        content: SingleChildScrollView(
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: namaController,
                  decoration: const InputDecoration(labelText: 'Nama Blok', prefixIcon: Icon(Icons.label)),
                  validator: (val) => val == null || val.trim().isEmpty ? 'Nama blok wajib diisi' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: luasController,
                  decoration: const InputDecoration(labelText: 'Luas (Ha)', prefixIcon: Icon(Icons.square_foot)),
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  validator: (val) {
                    if (val == null || val.trim().isEmpty) return 'Luas wajib diisi';
                    if (parseAngka(val) == null) return 'Masukkan angka yang valid';
                    if (parseAngka(val)! <= 0) return 'Luas harus lebih dari 0';
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: pohonController,
                  decoration: const InputDecoration(labelText: 'Jumlah Pohon', prefixIcon: Icon(Icons.park)),
                  keyboardType: TextInputType.number,
                  validator: (val) {
                    if (val == null || val.trim().isEmpty) return 'Jumlah pohon wajib diisi';
                    if (int.tryParse(val) == null) return 'Masukkan angka bulat';
                    if (int.parse(val) <= 0) return 'Jumlah harus lebih dari 0';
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
                  tipe: 'blok',
                  referensiId: blok?.id,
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
              final newBlok = Blok(
                id: blok?.id,
                namaBlok: namaController.text.trim(),
                luasHektar: parseAngka(luasController.text)!,
                jumlahPohon: int.parse(pohonController.text),
                keterangan: ketController.text.trim().isEmpty ? null : ketController.text.trim(),
              );
              int savedId;
              if (blok == null) {
                savedId = await _dbHelper.insertBlok(newBlok);
              } else {
                await _dbHelper.updateBlok(newBlok);
                savedId = blok.id!;
              }
              final newPaths = fotoPickerKey.currentState?.newPaths ?? [];
              for (final path in newPaths) {
                await _dbHelper.insertFoto('blok', savedId, path);
              }
              if (context.mounted) Navigator.pop(context);
              refreshData();
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }
}

class _InfoTag extends StatelessWidget {
  final IconData icon;
  final String label;

  const _InfoTag({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: Theme.of(context).colorScheme.onSurfaceVariant),
        const SizedBox(width: 4),
        Text(label, style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant)),
      ],
    );
  }
}
