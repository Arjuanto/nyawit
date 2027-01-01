import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/tema.dart';
import '../theme/warna.dart';
import 'hiasan.dart';
import 'ikon.dart';
import 'tombol.dart';

/// Kolom teks dengan label kecil di dalamnya, dan pesan merah di bawahnya bila [galat] diisi.
class Isian extends StatefulWidget {
  const Isian(
    this.label, {
    super.key,
    required this.isi,
    this.contoh,
    this.satuan,
    this.galat,
    this.jenis,
    this.formatter,
    this.baris = 1,
    this.onUbah,
  });

  final String label;
  final TextEditingController isi;
  final String? contoh;

  /// Teks kecil di kanan, misalnya "ha".
  final String? satuan;
  final String? galat;
  final TextInputType? jenis;
  final TextInputFormatter? formatter;

  /// Jumlah baris. Lebih dari satu: teks panjang.
  final int baris;
  final VoidCallback? onUbah;

  @override
  State<Isian> createState() => _IsianState();
}

class _IsianState extends State<Isian> {
  late final _fokus = FocusNode()..addListener(() => setState(() {}));

  @override
  void dispose() {
    _fokus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final w = context.warna;
    final panjang = widget.baris > 1;
    final gaya = huruf(panjang ? 17 : 18, berat: panjang ? FontWeight.w400 : sedang, warna: w.tinta);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 6,
      children: [
        GestureDetector(
          onTap: _fokus.requestFocus,
          child: Container(
            padding: const EdgeInsets.fromLTRB(14, 9, 14, 10),
            decoration: BoxDecoration(
              color: w.kolom,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                width: 2,
                color: widget.galat != null
                    ? w.merah
                    : _fokus.hasFocus
                    ? w.hijau
                    : Colors.transparent,
              ),
            ),
            child: MergeSemantics(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 3,
                children: [
                  Text(widget.label, style: huruf(14, warna: w.redup)),
                  Row(
                    spacing: 6,
                    children: [
                      Expanded(
                        child: TextField(
                          controller: widget.isi,
                          focusNode: _fokus,
                          keyboardType: widget.jenis ?? (panjang ? TextInputType.multiline : TextInputType.text),
                          inputFormatters: [?widget.formatter],
                          textCapitalization: TextCapitalization.sentences,
                          textInputAction: panjang ? TextInputAction.newline : TextInputAction.next,
                          minLines: widget.baris,
                          maxLines: panjang ? widget.baris + 2 : 1,
                          style: gaya,
                          decoration: InputDecoration.collapsed(
                            hintText: widget.contoh,
                            hintStyle: gaya.copyWith(color: w.redup, fontWeight: FontWeight.w400),
                          ),
                          onChanged: (_) => widget.onUbah?.call(),
                        ),
                      ),
                      if (widget.satuan != null) Text(widget.satuan!, style: huruf(16, warna: w.redup)),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
        if (widget.galat != null)
          Padding(
            padding: const EdgeInsets.only(left: 14),
            child: Semantics(
              liveRegion: true,
              child: Text(widget.galat!, style: huruf(14, warna: w.merah)),
            ),
          ),
      ],
    );
  }
}

/// Baris yang membuka pemilih: ikon, label kecil, dan nilainya sekarang.
class BarisPilihan extends StatelessWidget {
  const BarisPilihan(
    this.label, {
    super.key,
    required this.ikon,
    required this.nilai,
    required this.onTap,
    this.aktif = false,
    this.jarak = 6,
  });

  final String label;
  final Gambar ikon;
  final String nilai;
  final VoidCallback onTap;

  /// Sedang diisi lewat papan angka.
  final bool aktif;

  /// Jarak di atas dan di bawah isi baris.
  final double jarak;

  @override
  Widget build(BuildContext context) {
    final w = context.warna;
    return Ketuk(
      onTap: onTap,
      latar: aktif ? w.rona(Rona.hijau).$1 : Colors.transparent,
      sudut: 20,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 8, vertical: jarak),
        child: Row(
          spacing: 12,
          children: [
            BulatIkon(ikon, rona: Rona.netral, ukuran: 44),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: huruf(14, warna: w.redup),
                  ),
                  Text(
                    nilai,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: huruf(16, berat: sedang, warna: w.tinta),
                  ),
                ],
              ),
            ),
            Ikon(Gambar.kanan, ukuran: 20, warna: w.redup, tebal: 2),
          ],
        ),
      ),
    );
  }
}

/// Dua kotak tanggal bersebelahan: Dari dan Sampai.
class KotakRentang extends StatelessWidget {
  const KotakRentang({
    super.key,
    required this.dari,
    required this.sampai,
    required this.onDari,
    required this.onSampai,
  });

  final String dari;
  final String sampai;
  final VoidCallback onDari;
  final VoidCallback onSampai;

  @override
  Widget build(BuildContext context) {
    final w = context.warna;
    Widget kotak(String label, String nilai, VoidCallback onTap) => Expanded(
      child: Ketuk(
        onTap: onTap,
        latar: w.lembaran,
        sudut: 20,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: huruf(14, warna: w.redup)),
              Text(
                nilai,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: huruf(16, berat: sedang, warna: w.tinta),
              ),
            ],
          ),
        ),
      ),
    );
    return Row(spacing: 10, children: [kotak('Dari', dari, onDari), kotak('Sampai', sampai, onSampai)]);
  }
}
