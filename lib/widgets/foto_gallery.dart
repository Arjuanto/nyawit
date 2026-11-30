import 'dart:io';
import 'package:flutter/material.dart';
import '../database/database_helper.dart';
import 'foto_preview.dart';

/// Small horizontal photo strip for list items / detail views
class FotoGallery extends StatefulWidget {
  final String tipe;
  final int referensiId;
  final double height;
  final double width;

  const FotoGallery({
    super.key,
    required this.tipe,
    required this.referensiId,
    this.height = 160,
    this.width = 100,
  });

  @override
  State<FotoGallery> createState() => _FotoGalleryState();
}

class _FotoGalleryState extends State<FotoGallery> {
  List<Map<String, dynamic>> _fotos = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final fotos = await DatabaseHelper.instance.getFoto(
      widget.tipe,
      widget.referensiId,
    );
    if (mounted) setState(() => _fotos = fotos);
  }

  void _showFullImage(int index) {
    final allPaths = _fotos.map((f) => f['path'] as String).toList();
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => FotoPreview(paths: allPaths, initialIndex: index),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_fotos.isEmpty) return const SizedBox.shrink();

    return Column(
      children: List.generate(_fotos.length, (i) {
        final path = _fotos[i]['path'] as String;
        return Padding(
          padding: EdgeInsets.only(top: i == 0 ? 0 : 6),
          child: GestureDetector(
            onTap: () => _showFullImage(i),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.file(
                File(path),
                width: double.infinity,
                height: widget.height,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(
                  width: double.infinity,
                  height: widget.height,
                  color: Theme.of(context).colorScheme.outlineVariant,
                  child: Icon(
                    Icons.broken_image,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                    size: 16,
                  ),
                ),
              ),
            ),
          ),
        );
      }),
    );
  }
}
