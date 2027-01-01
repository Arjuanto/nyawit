import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/tema.dart';
import '../utils/galat.dart';
import 'foto_picker.dart';
import 'ikon.dart';
import 'lembar.dart';
import 'tombol.dart';

/// Foto satu layar penuh: bisa digeser, diperbesar, dan dihapus.
class FotoPreview extends StatefulWidget {
  const FotoPreview({super.key, required this.foto, this.awal = 0, this.ket, this.subket});

  final FotoForm foto;
  final int awal;
  final String? ket;
  final String? subket;

  static Future<void> buka(BuildContext context, FotoForm foto, {int awal = 0, String? ket, String? subket}) =>
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => FotoPreview(foto: foto, awal: awal, ket: ket, subket: subket),
        ),
      );

  @override
  State<FotoPreview> createState() => _FotoPreviewState();
}

class _FotoPreviewState extends State<FotoPreview> {
  late int _ke = widget.awal;
  late final _halaman = PageController(initialPage: widget.awal);

  @override
  void dispose() {
    _halaman.dispose();
    super.dispose();
  }

  Future<void> _hapus() async {
    final yakin = await tanya(
      context,
      judul: 'Hapus foto ini?',
      isi: 'Foto yang sudah dihapus tidak bisa dikembalikan.',
      aksi: 'Hapus foto',
    );
    if (!yakin) return;
    try {
      await widget.foto.hapus(_ke);
    } catch (e) {
      if (mounted) pesan(context, 'Gagal menghapus foto: ${pesanGalat(e)}', galat: true);
      return;
    }
    if (!mounted) return;
    if (widget.foto.jumlah == 0) {
      Navigator.pop(context);
    } else {
      setState(() => _ke = _ke.clamp(0, widget.foto.jumlah - 1));
    }
  }

  @override
  Widget build(BuildContext context) {
    const redup = Color(0xFFA9B9B1);
    final paths = widget.foto.paths;
    return AnnotatedRegion(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: const Color(0xFF0B100E),
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                child: Row(
                  children: [
                    TombolIkon(
                      Gambar.kembali,
                      label: 'Kembali',
                      warna: Colors.white,
                      onTap: () => Navigator.pop(context),
                    ),
                    Expanded(
                      child: Text(
                        '${_ke + 1} dari ${paths.length}',
                        textAlign: TextAlign.center,
                        style: huruf(17, berat: sedang, warna: Colors.white),
                      ),
                    ),
                    TombolIkon(Gambar.hapus, label: 'Hapus foto', warna: Colors.white, onTap: _hapus),
                  ],
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: PageView.builder(
                    controller: _halaman,
                    itemCount: paths.length,
                    onPageChanged: (i) => setState(() => _ke = i),
                    itemBuilder: (_, i) => InteractiveViewer(
                      maxScale: 4,
                      child: SizedBox.expand(
                        child: Image.file(
                          File(paths[i]),
                          key: ValueKey(paths[i]),
                          fit: BoxFit.contain,
                          semanticLabel: 'Foto ${i + 1}',
                          errorBuilder: (_, _, _) => Center(
                            child: Text('Foto tidak ditemukan', style: huruf(16, warna: redup)),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              if (widget.ket != null)
                Text(
                  widget.ket!,
                  style: huruf(16, berat: sedang, warna: Colors.white),
                ),
              if (widget.subket != null) Text(widget.subket!, style: huruf(14, warna: redup)),
              SizedBox(
                height: 44,
                child: paths.length < 2
                    ? null
                    : Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        spacing: 6,
                        children: [
                          for (var i = 0; i < paths.length; i++)
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              width: i == _ke ? 22 : 8,
                              height: 8,
                              decoration: BoxDecoration(
                                color: i == _ke ? Colors.white : const Color(0xFF6C7B74),
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                        ],
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
