import 'package:flutter/material.dart';
import '../theme/tema.dart';
import '../theme/warna.dart';
import 'hiasan.dart';
import 'ikon.dart';
import 'tombol.dart';

/// Kepala layar: tombol kembali, judul di tengah, dan satu aksi di kanan.
AppBar kepalaLayar(BuildContext context, String judul, {Widget? aksi, Color? latar}) => AppBar(
  backgroundColor: latar,
  automaticallyImplyLeading: false,
  leadingWidth: 60,
  leading: Padding(
    padding: const EdgeInsets.only(left: 12),
    child: TombolIkon(Gambar.kembali, label: 'Kembali', onTap: () => Navigator.maybePop(context)),
  ),
  title: Text(judul),
  actions: [if (aksi != null) Padding(padding: const EdgeInsets.only(right: 12), child: aksi)],
);

/// Judul besar di tab (Blok Kebun, Hasil Panen, Pengeluaran).
class KepalaTab extends StatelessWidget {
  const KepalaTab(this.judul, {super.key, this.aksi = const []});

  final String judul;
  final List<Widget> aksi;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 8, 12, 0),
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  judul,
                  style: huruf(24, berat: tebal, warna: context.warna.tinta),
                ),
              ),
            ),
          ),
          ...aksi,
        ],
      ),
    ),
  );
}

const _sudutAtas = BorderRadius.vertical(top: Radius.circular(28));

/// Lembaran abu membulat di atas latar putih.
BoxDecoration lembaranAbu(Warna w) => BoxDecoration(color: w.lembaran, borderRadius: _sudutAtas);

/// Lembaran putih membulat di atas latar abu, dengan bayangan tipis di mode terang.
BoxDecoration lembaranPutih(Warna w) => BoxDecoration(
  color: w.dasar,
  borderRadius: _sudutAtas,
  boxShadow: identical(w, Warna.terang)
      ? const [BoxShadow(color: Color(0x0D10201A), blurRadius: 24, offset: Offset(0, -6))]
      : null,
);

/// Layar dua lapis: [atas] di latar layar, lalu lembaran membulat yang mengisi sisanya.
/// Isi lembaran berupa [bawah], atau [daftar] untuk baris yang banyak.
class DuaLapis extends StatelessWidget {
  const DuaLapis({
    super.key,
    this.kepala,
    required this.atas,
    this.bawah,
    this.daftar,
    this.terbalik = false,
    this.jarak = const EdgeInsets.fromLTRB(20, 22, 20, 24),
  }) : assert((bawah == null) != (daftar == null));

  /// Tetap di atas saat isi digulir. Dipakai tab, yang tidak punya AppBar.
  final Widget? kepala;
  final Widget atas;
  final Widget? bawah;
  final List<Widget>? daftar;

  /// Latar abu dengan lembaran putih, untuk layar yang isinya daftar.
  final bool terbalik;
  final EdgeInsets jarak;

  @override
  Widget build(BuildContext context) {
    final w = context.warna;
    final hiasan = terbalik ? lembaranPutih(w) : lembaranAbu(w);
    final aman = jarak + EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom);
    final gagang = [if (terbalik) const Padding(padding: EdgeInsets.only(top: 10), child: Gagang())];
    return ColoredBox(
      color: terbalik ? w.lembaran : w.dasar,
      child: Column(
        children: [
          if (kepala != null) SafeArea(bottom: false, child: kepala!),
          Expanded(
            child: CustomScrollView(
              slivers: [
                SliverToBoxAdapter(child: atas),
                if (daftar case final baris?)
                  DecoratedSliver(
                    decoration: hiasan,
                    sliver: SliverMainAxisGroup(
                      slivers: [
                        for (final g in gagang) SliverToBoxAdapter(child: g),
                        SliverPadding(
                          padding: aman,
                          sliver: SliverList.list(children: baris),
                        ),
                        const SliverFillRemaining(hasScrollBody: false, child: SizedBox.shrink()),
                      ],
                    ),
                  )
                else
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: DecoratedBox(
                      decoration: hiasan,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          ...gagang,
                          Expanded(
                            child: Padding(padding: aman, child: bawah),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Judul bagian kecil, dengan keterangan dan aksi bila ada.
class JudulBagian extends StatelessWidget {
  const JudulBagian(this.teks, {super.key, this.ket, this.kanan});

  final String teks;
  final String? ket;
  final Widget? kanan;

  @override
  Widget build(BuildContext context) {
    final w = context.warna;
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                header: true,
                child: Text(
                  teks,
                  style: huruf(17, berat: tebal, warna: w.tinta),
                ),
              ),
              if (ket != null) Text(ket!, style: huruf(14, warna: w.redup)),
            ],
          ),
        ),
        ?kanan,
      ],
    );
  }
}

/// Angka besar yang mengecil sendiri bila tidak muat.
class AngkaBesar extends StatelessWidget {
  const AngkaBesar(this.teks, {super.key, required this.ukuran, this.warna});

  final String teks;
  final double ukuran;
  final Color? warna;

  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.scaleDown,
    child: Text(
      teks,
      maxLines: 1,
      style: huruf(ukuran, berat: tebal, warna: warna ?? context.warna.tinta, tinggi: 1.15),
    ),
  );
}

/// Angka besar di kiri dan angka sedang di kanan, masing-masing dengan keterangannya.
class DuaAngka extends StatelessWidget {
  const DuaAngka({
    super.key,
    required this.kiri,
    required this.ketKiri,
    required this.kanan,
    required this.ketKanan,
    this.warnaKanan,
  });

  final String kiri;
  final String ketKiri;
  final String kanan;
  final String ketKanan;
  final Color? warnaKanan;

  @override
  Widget build(BuildContext context) {
    final redup = huruf(15, warna: context.warna.redup);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      spacing: 12,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AngkaBesar(kiri, ukuran: 38),
              Text(ketKiri, style: redup),
            ],
          ),
        ),
        ConstrainedBox(
          constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.45),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              AngkaBesar(kanan, ukuran: 19, warna: warnaKanan),
              Text(ketKanan, textAlign: TextAlign.end, style: redup),
            ],
          ),
        ),
      ],
    );
  }
}

/// Tampilan saat belum ada isi: pelepah sawit, kalimat singkat, dan satu tombol.
class Hampa extends StatelessWidget {
  const Hampa({
    super.key,
    required this.ikon,
    this.rona = Rona.hijau,
    required this.judul,
    required this.isi,
    required this.aksi,
    required this.onAksi,
    this.ikonAksi = Gambar.tambah,
  });

  final Gambar ikon;
  final Rona rona;
  final String judul;
  final String isi;
  final String aksi;
  final VoidCallback onAksi;
  final Gambar? ikonAksi;

  @override
  Widget build(BuildContext context) {
    final w = context.warna;
    return Column(
      children: [
        const Spacer(),
        const SizedBox(height: 20),
        ClipOval(
          child: SizedBox.square(
            dimension: 172,
            child: HiasPelepah(
              besar: 1,
              letak: Alignment.center,
              child: Center(
                child: Container(
                  width: 84,
                  height: 84,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: w.dasar, shape: BoxShape.circle),
                  child: Ikon(ikon, ukuran: 42, warna: w.rona(rona).$2, tebal: 1.7),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 28),
        Text(
          judul,
          textAlign: TextAlign.center,
          style: huruf(23, berat: tebal, warna: w.tinta),
        ),
        const SizedBox(height: 12),
        Text(
          isi,
          textAlign: TextAlign.center,
          style: huruf(16, warna: w.redup, tinggi: 1.5),
        ),
        const SizedBox(height: 28),
        const Spacer(),
        Tombol(aksi, ikon: ikonAksi, onTap: onAksi),
      ],
    );
  }
}
