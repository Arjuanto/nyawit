import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../database/database_helper.dart';
import '../models/ringkasan_blok.dart';
import '../theme/tema.dart';
import '../theme/warna.dart';
import '../utils/angka.dart';
import '../utils/ikut_data.dart';
import '../widgets/halaman.dart';
import '../widgets/hiasan.dart';
import '../widgets/ikon.dart';
import '../widgets/kalender.dart';
import '../widgets/pilih_blok.dart';
import '../widgets/tombol.dart';
import 'blok_form_screen.dart';
import 'detail_blok_screen.dart';
import 'grafik_blok_screen.dart';

/// Tab Blok: luas seluruh kebun, lalu hasil per hektar tiap blok.
class BlokScreen extends StatefulWidget {
  const BlokScreen({super.key});

  @override
  State<BlokScreen> createState() => _BlokScreenState();
}

class _BlokScreenState extends State<BlokScreen> with IkutData {
  List<RingkasanBlok>? _blok;

  @override
  Future<void> muat() async {
    final p = periodeAktif.value;
    final blok =
        (await DatabaseHelper.instance.getRingkasanPerBlok(
            dari: p.batasDari,
            sampai: p.batasSampai,
          )).map(RingkasanBlok.new).toList()
          ..sort((a, b) => a.perHektar != b.perHektar ? b.perHektar.compareTo(a.perHektar) : b.luas.compareTo(a.luas));
    if (mounted) setState(() => _blok = blok);
  }

  void _tambah() => Navigator.push(context, MaterialPageRoute(builder: (_) => const BlokFormScreen()));

  @override
  Widget build(BuildContext context) {
    final w = context.warna;
    final blok = _blok;
    if (blok == null) return ColoredBox(color: w.dasar, child: const SizedBox.expand());
    if (blok.isEmpty) {
      return DuaLapis(
        terbalik: true,
        kepala: const KepalaTab('Blok Kebun'),
        atas: const SizedBox(height: 20),
        jarak: const EdgeInsets.fromLTRB(28, 0, 28, 28),
        bawah: Hampa(
          ikon: Gambar.peta,
          judul: 'Belum ada blok',
          isi: 'Bagi kebunmu jadi beberapa blok, supaya hasil tiap bagian bisa dibandingkan.',
          aksi: 'Tambah blok',
          onAksi: _tambah,
        ),
      );
    }

    final luas = blok.fold(0.0, (j, b) => j + b.luas);
    final pohon = blok.fold(0, (j, b) => j + b.pohon);
    final berat = blok.fold(0.0, (j, b) => j + b.berat);
    return DuaLapis(
      kepala: KepalaTab(
        'Blok Kebun',
        aksi: [
          _TombolTambah(onTap: _tambah),
          const SizedBox(width: 8),
        ],
      ),
      atas: Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 22),
        child: Column(
          spacing: 16,
          children: [
            DuaAngka(
              kiri: '${formatAngka(luas)} ha',
              ketKiri: '${blok.length} blok, ${formatAngka(pohon.toDouble())} pohon',
              kanan: '${formatAngka((berat / luas).roundToDouble())} kg',
              ketKanan: 'rata-rata per hektar',
            ),
            _PetaBlok(blok),
          ],
        ),
      ),
      jarak: const EdgeInsets.fromLTRB(16, 20, 16, 20),
      daftar: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [JudulBagian('Hasil per hektar'), TeksPeriode()],
                ),
              ),
              TombolTeks(
                'Bandingkan',
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const GrafikBlokScreen())),
              ),
            ],
          ),
        ),
        for (final b in blok) Padding(padding: const EdgeInsets.only(top: 10), child: _KartuBlok(b)),
      ],
    );
  }
}

class _TombolTambah extends StatelessWidget {
  const _TombolTambah({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final (latar, isi) = context.warna.rona(Rona.hijau);
    return Ketuk(
      onTap: onTap,
      label: 'Tambah blok',
      latar: latar,
      sudut: 23,
      child: Container(
        constraints: const BoxConstraints(minHeight: 46),
        padding: const EdgeInsets.only(left: 14, right: 18),
        child: Row(
          spacing: 6,
          children: [
            Ikon(Gambar.tambah, ukuran: 20, warna: isi, tebal: 2.2),
            Text(
              'Tambah',
              style: huruf(16, berat: sedang, warna: isi),
            ),
          ],
        ),
      ),
    );
  }
}

/// Satu bidang tanah yang dibagi menurut luas tiap blok.
class _PetaBlok extends StatelessWidget {
  const _PetaBlok(this.blok);
  final List<RingkasanBlok> blok;

  @override
  Widget build(BuildContext context) {
    // Lebar paling kecil supaya blok sempit tetap terlihat.
    final total = blok.fold(0.0, (j, b) => j + b.luas);
    final bagian = [for (final b in blok) math.max(40, (b.luas / total * 1000).round())];
    return Semantics(
      image: true,
      label: 'Perbandingan luas: ${[for (final b in blok) '${b.nama} ${formatAngka(b.luas)} ha'].join(', ')}',
      child: ExcludeSemantics(
        child: Column(
          spacing: 7,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: SizedBox(
                height: 96,
                child: Row(
                  spacing: 4,
                  children: [
                    for (final (i, b) in blok.indexed)
                      Expanded(
                        flex: bagian[i],
                        child: HiasPelepah(
                          alas: warnaBlok(b.id).$1,
                          daun: warnaBlok(b.id).$2.withValues(alpha: 0.4),
                          besar: 1.3,
                          letak: Alignment.center,
                        ),
                      ),
                  ],
                ),
              ),
            ),
            if (blok.length <= 6)
              Row(
                spacing: 4,
                children: [
                  for (final (i, b) in blok.indexed)
                    Expanded(
                      flex: bagian[i],
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text('${formatAngka(b.luas)} ha', style: huruf(13, warna: context.warna.redup)),
                      ),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _KartuBlok extends StatelessWidget {
  const _KartuBlok(this.blok);
  final RingkasanBlok blok;

  @override
  Widget build(BuildContext context) {
    final w = context.warna;
    return Ketuk(
      onTap: () => bukaDetailBlok(context, blok.id),
      latar: w.kartu,
      sudut: 22,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(13, 13, 16, 13),
        child: Row(
          spacing: 14,
          children: [
            BulatBlok(blok.id, ukuran: 52),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    blok.nama,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: huruf(17, berat: sedang, warna: w.tinta),
                  ),
                  Text(ukuranBlok(blok.luas, blok.pohon), style: huruf(14, warna: w.redup)),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  formatAngka(blok.perHektar.roundToDouble()),
                  style: huruf(18, berat: tebal, warna: w.tinta),
                ),
                Text('kg/ha', style: huruf(14, warna: w.redup)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
