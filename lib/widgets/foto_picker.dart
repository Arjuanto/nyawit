import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import '../database/database_helper.dart';
import 'foto_preview.dart';

/// Widget untuk menampilkan dan menambah foto pada form dialog
class FotoPicker extends StatefulWidget {
  /// tipe: 'blok', 'panen', 'pengeluaran'
  final String tipe;

  /// ID entri yang sudah ada (null jika entri baru)
  final int? referensiId;

  /// Callback untuk menyimpan foto setelah entri disimpan (untuk entri baru)
  final void Function(List<String> paths)? onPhotosChanged;

  const FotoPicker({
    super.key,
    required this.tipe,
    this.referensiId,
    this.onPhotosChanged,
  });

  @override
  State<FotoPicker> createState() => FotoPickerState();
}

class FotoPickerState extends State<FotoPicker> {
  final _dbHelper = DatabaseHelper.instance;
  final _picker = ImagePicker();

  // Foto yang sudah tersimpan di DB (untuk entri yang sudah ada)
  List<Map<String, dynamic>> _savedFotos = [];
  // Foto baru yang belum disimpan (untuk entri baru atau tambahan)
  List<String> _newPaths = [];

  List<String> get newPaths => _newPaths;

  @override
  void initState() {
    super.initState();
    if (widget.referensiId != null) {
      _loadSavedFotos();
    }
  }

  Future<void> _loadSavedFotos() async {
    final fotos = await _dbHelper.getFoto(widget.tipe, widget.referensiId!);
    if (!mounted) return;
    setState(() => _savedFotos = fotos);
  }

  Future<String> _copyToAppDir(String sourcePath) async {
    final appDir = await getApplicationDocumentsDirectory();
    final fotoDir = Directory('${appDir.path}/nyawit_foto');
    if (!await fotoDir.exists()) await fotoDir.create(recursive: true);
    final fileName = '${DateTime.now().millisecondsSinceEpoch}_${p.basename(sourcePath)}';
    final dest = '${fotoDir.path}/$fileName';
    await File(sourcePath).copy(dest);
    return dest;
  }

  Future<void> _pickPhoto(ImageSource source) async {
    final picked = await _picker.pickImage(source: source, maxWidth: 1200, imageQuality: 80);
    if (picked == null) return;
    final savedPath = await _copyToAppDir(picked.path);
    if (!mounted) return;
    setState(() => _newPaths.add(savedPath));
    widget.onPhotosChanged?.call(_newPaths);
  }

  void _showPickerOptions() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.camera_alt),
                title: const Text('Ambil Foto'),
                onTap: () {
                  Navigator.pop(ctx);
                  _pickPhoto(ImageSource.camera);
                },
              ),
              ListTile(
                leading: const Icon(Icons.photo_library),
                title: const Text('Pilih dari Galeri'),
                onTap: () {
                  Navigator.pop(ctx);
                  _pickPhoto(ImageSource.gallery);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _confirmRemovePhoto({int? newIndex, int? savedId}) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Foto'),
        content: const Text('Yakin ingin menghapus foto ini?'),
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

    if (newIndex != null) {
      final path = _newPaths[newIndex];
      File(path).delete().ignore();
      setState(() => _newPaths.removeAt(newIndex));
      widget.onPhotosChanged?.call(_newPaths);
    } else if (savedId != null) {
      await _dbHelper.deleteFoto(savedId);
      _loadSavedFotos();
    }
  }

  void _showFullImage(int index, List<String> allPaths) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => FotoPreview(paths: allPaths, initialIndex: index),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final allPhotos = <_PhotoItem>[];

    for (final foto in _savedFotos) {
      allPhotos.add(_PhotoItem(
        path: foto['path'] as String,
        isSaved: true,
        id: foto['id'] as int,
      ));
    }
    for (int i = 0; i < _newPaths.length; i++) {
      allPhotos.add(_PhotoItem(path: _newPaths[i], isSaved: false, index: i));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.photo_camera, size: 16, color: Theme.of(context).colorScheme.onSurfaceVariant),
            const SizedBox(width: 6),
            Text('Foto', style: TextStyle(fontSize: 13, color: Theme.of(context).colorScheme.onSurfaceVariant, fontWeight: FontWeight.w500)),
            const Spacer(),
            Text('${allPhotos.length} foto', style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant)),
          ],
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 90,
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                GestureDetector(
                  onTap: _showPickerOptions,
                  child: Container(
                    width: 90,
                    height: 90,
                    decoration: BoxDecoration(
                      border: Border.all(color: Theme.of(context).colorScheme.outlineVariant, style: BorderStyle.solid),
                      borderRadius: BorderRadius.circular(12),
                      color: Theme.of(context).colorScheme.surfaceContainerHighest,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.add_a_photo, color: Theme.of(context).colorScheme.onSurfaceVariant, size: 24),
                        const SizedBox(height: 4),
                        Text('Tambah', style: TextStyle(fontSize: 10, color: Theme.of(context).colorScheme.onSurfaceVariant)),
                      ],
                    ),
                  ),
                ),
                ...allPhotos.asMap().entries.map((entry) {
                  final photoIndex = entry.key;
                  final photo = entry.value;
                  return Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: GestureDetector(
                    onTap: () => _showFullImage(photoIndex, allPhotos.map((p) => p.path).toList()),
                    child: Stack(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.file(
                            File(photo.path),
                            width: 90,
                            height: 90,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => Container(
                              width: 90, height: 90,
                              decoration: BoxDecoration(
                                color: Theme.of(context).colorScheme.outlineVariant,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(Icons.broken_image, color: Theme.of(context).colorScheme.onSurfaceVariant),
                            ),
                          ),
                        ),
                        Positioned(
                          top: 4,
                          right: 4,
                          child: GestureDetector(
                            onTap: () {
                              if (photo.isSaved) {
                                _confirmRemovePhoto(savedId: photo.id!);
                              } else {
                                _confirmRemovePhoto(newIndex: photo.index!);
                              }
                            },
                            child: Container(
                              padding: const EdgeInsets.all(2),
                              decoration: const BoxDecoration(
                                color: Colors.black54,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(Icons.close, color: Colors.white, size: 14),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
                }),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _PhotoItem {
  final String path;
  final bool isSaved;
  final int? id;
  final int? index;

  _PhotoItem({required this.path, required this.isSaved, this.id, this.index});
}
