import 'package:flutter/material.dart';
import '../theme/tema.dart';
import '../theme/warna.dart';
import 'ikon.dart';

/// Kotak membulat yang bisa diketuk.
class Ketuk extends StatelessWidget {
  const Ketuk({
    super.key,
    required this.onTap,
    required this.child,
    this.latar = Colors.transparent,
    this.sudut = 24,
    this.garis = BorderSide.none,
    this.dipilih,
    this.label,
    this.potong = false,
  });

  final VoidCallback? onTap;
  final Widget child;
  final Color latar;
  final double sudut;
  final BorderSide garis;

  /// Diisi bila kotak ini salah satu pilihan; dibacakan oleh pembaca layar.
  final bool? dipilih;

  /// Pengganti teks di dalamnya untuk pembaca layar.
  final String? label;

  /// Isi (foto, pola) ikut dipotong mengikuti [sudut].
  final bool potong;

  @override
  Widget build(BuildContext context) {
    final bentuk = RoundedRectangleBorder(borderRadius: BorderRadius.circular(sudut), side: garis);
    return Semantics(
      button: true,
      enabled: onTap != null,
      selected: dipilih,
      label: label,
      child: Material(
        color: latar,
        clipBehavior: potong ? Clip.antiAlias : Clip.none,
        shape: bentuk,
        child: InkWell(
          onTap: onTap,
          customBorder: bentuk,
          child: label == null ? child : ExcludeSemantics(child: child),
        ),
      ),
    );
  }
}

enum JenisTombol { utama, bahaya, lembut, kartu }

/// Tombol selebar layar.
class Tombol extends StatelessWidget {
  const Tombol(
    this.teks, {
    super.key,
    required this.onTap,
    this.jenis = JenisTombol.utama,
    this.ikon,
    this.sibuk = false,
  });

  final String teks;

  /// Kosong berarti belum bisa ditekan.
  final VoidCallback? onTap;
  final JenisTombol jenis;
  final Gambar? ikon;

  /// Sedang bekerja: menampilkan putaran dan tidak bisa ditekan lagi.
  final bool sibuk;

  @override
  Widget build(BuildContext context) {
    final w = context.warna;
    final (latar, isi) = switch (jenis) {
      _ when onTap == null && !sibuk => (w.matiMuda, w.redup),
      JenisTombol.utama => (w.isi, w.diIsi),
      JenisTombol.bahaya => (w.merah, w.diMerah),
      JenisTombol.lembut => (w.lembaran, w.tinta),
      JenisTombol.kartu => (w.kartu, w.hijau),
    };
    final kuat = jenis == JenisTombol.utama || jenis == JenisTombol.bahaya;
    return Ketuk(
      onTap: sibuk ? null : onTap,
      latar: latar,
      sudut: 28,
      child: Container(
        constraints: const BoxConstraints(minHeight: 56),
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (sibuk)
              SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2.4, color: isi))
            else if (ikon != null)
              Ikon(ikon!, ukuran: 20, warna: isi, tebal: 2.1),
            if (sibuk || ikon != null) const SizedBox(width: 8),
            Flexible(
              child: Text(
                teks,
                textAlign: TextAlign.center,
                style: huruf(17, berat: kuat ? tebal : sedang, warna: isi),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Tombol kecil setinggi 54, untuk sepasang aksi bersebelahan.
class TombolPendek extends StatelessWidget {
  const TombolPendek(this.teks, {super.key, required this.onTap, required this.ikon, this.hijau = true, this.latar});

  final String teks;
  final VoidCallback? onTap;
  final Gambar ikon;
  final bool hijau;
  final Color? latar;

  @override
  Widget build(BuildContext context) {
    final w = context.warna;
    final isi = hijau ? w.hijau : w.tinta;
    return Ketuk(
      onTap: onTap,
      latar: latar ?? w.kartu,
      sudut: 27,
      child: Container(
        constraints: const BoxConstraints(minHeight: 54),
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Ikon(ikon, ukuran: 20, warna: isi, tebal: 2.1),
            const SizedBox(width: 8),
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  teks,
                  style: huruf(16, berat: sedang, warna: isi),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Tombol ikon 48 x 48. [label] dibacakan pembaca layar dan muncul saat ditekan lama.
class TombolIkon extends StatelessWidget {
  const TombolIkon(this.gambar, {super.key, required this.label, required this.onTap, this.warna});

  final Gambar gambar;
  final String label;
  final VoidCallback? onTap;
  final Color? warna;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: label,
    onPressed: onTap,
    constraints: const BoxConstraints.tightFor(width: 48, height: 48),
    padding: EdgeInsets.zero,
    icon: Ikon(gambar, warna: onTap == null ? context.warna.mati : warna ?? context.warna.tinta),
  );
}

/// Teks hijau yang bisa diketuk, misalnya "Bandingkan".
class TombolTeks extends StatelessWidget {
  const TombolTeks(this.teks, {super.key, required this.onTap});

  final String teks;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => TextButton(
    onPressed: onTap,
    style: TextButton.styleFrom(
      foregroundColor: context.warna.hijau,
      minimumSize: const Size(48, 44),
      padding: const EdgeInsets.symmetric(horizontal: 8),
      textStyle: huruf(15, berat: sedang),
    ),
    child: Text(teks),
  );
}

/// Pilihan berbentuk pil. Yang aktif berwarna gelap (terang di mode gelap).
class Cip extends StatelessWidget {
  const Cip(this.teks, {super.key, required this.aktif, required this.onTap, this.latar, this.padat = false});

  final String teks;
  final bool aktif;
  final VoidCallback onTap;

  /// Latar saat tidak dipilih.
  final Color? latar;

  /// Mengisi lebar yang tersedia, untuk pilihan dalam kisi.
  final bool padat;

  @override
  Widget build(BuildContext context) {
    final w = context.warna;
    return Ketuk(
      onTap: onTap,
      dipilih: aktif,
      latar: aktif ? w.pilih : latar ?? w.lembaran,
      sudut: 22,
      child: Container(
        constraints: const BoxConstraints(minHeight: 44),
        padding: EdgeInsets.symmetric(horizontal: padat ? 4 : 15, vertical: 6),
        child: Center(
          widthFactor: padat ? null : 1,
          heightFactor: 1,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              teks,
              maxLines: 1,
              style: huruf(15, berat: sedang, warna: aktif ? w.diPilih : w.tinta),
            ),
          ),
        ),
      ),
    );
  }
}

/// Pil dengan panah ke bawah: membuka pilihan lain (bulan, blok).
class Pil extends StatelessWidget {
  const Pil(this.teks, {super.key, required this.onTap, this.latar});

  final String teks;
  final VoidCallback onTap;
  final Color? latar;

  @override
  Widget build(BuildContext context) {
    final w = context.warna;
    return Ketuk(
      onTap: onTap,
      latar: latar ?? w.kartu,
      sudut: 22,
      child: Container(
        constraints: const BoxConstraints(minHeight: 44),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                teks,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: huruf(15, berat: sedang, warna: w.tinta),
              ),
            ),
            const SizedBox(width: 6),
            Ikon(Gambar.bawah, ukuran: 16, warna: w.tinta, tebal: 2),
          ],
        ),
      ),
    );
  }
}

/// Deretan pilihan dalam satu bingkai, misalnya Panen | Pengeluaran.
class Ruas extends StatelessWidget {
  const Ruas({super.key, required this.pilihan, required this.aktif, required this.onPilih, this.ukuranHuruf = 16});

  final List<String> pilihan;

  /// Urutan yang aktif, atau -1 bila tidak ada.
  final int aktif;
  final ValueChanged<int> onPilih;
  final double ukuranHuruf;

  @override
  Widget build(BuildContext context) {
    final w = context.warna;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: w.lembaran, borderRadius: BorderRadius.circular(19)),
      child: Row(
        children: [
          for (final (i, teks) in pilihan.indexed)
            Expanded(
              child: Ketuk(
                onTap: () => onPilih(i),
                dipilih: i == aktif,
                latar: i == aktif ? w.pilih : Colors.transparent,
                sudut: 15,
                child: Container(
                  constraints: const BoxConstraints(minHeight: 46),
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      teks,
                      maxLines: 1,
                      style: huruf(ukuranHuruf, berat: sedang, warna: i == aktif ? w.diPilih : w.tinta),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Sakelar nyala atau mati.
class Sakelar extends StatelessWidget {
  const Sakelar({super.key, required this.nyala, required this.onUbah, required this.label});

  final bool nyala;
  final ValueChanged<bool> onUbah;
  final String label;

  @override
  Widget build(BuildContext context) => Semantics(
    toggled: nyala,
    child: Ketuk(
      onTap: () => onUbah(!nyala),
      label: label,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: GambarSakelar(nyala: nyala),
      ),
    ),
  );
}

/// Gambar sakelarnya saja, untuk baris yang seluruhnya bisa diketuk.
class GambarSakelar extends StatelessWidget {
  const GambarSakelar({super.key, required this.nyala});
  final bool nyala;

  @override
  Widget build(BuildContext context) {
    final w = context.warna;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 160),
      curve: Curves.easeOut,
      width: 58,
      height: 32,
      padding: const EdgeInsets.all(4),
      alignment: nyala ? Alignment.centerRight : Alignment.centerLeft,
      decoration: BoxDecoration(color: nyala ? w.isi : w.redup, borderRadius: BorderRadius.circular(16)),
      child: Container(
        width: 24,
        height: 24,
        decoration: BoxDecoration(color: identical(w, Warna.gelap) ? w.lembaran : Colors.white, shape: BoxShape.circle),
      ),
    );
  }
}

/// Pilihan berbentuk pil dalam kisi empat kolom.
class KisiCip extends StatelessWidget {
  const KisiCip({super.key, required this.pilihan, required this.dipilih, required this.onPilih, this.latar});

  /// Nilai dan tulisannya.
  final Map<int, String> pilihan;
  final int dipilih;
  final ValueChanged<int> onPilih;
  final Color? latar;

  @override
  Widget build(BuildContext context) {
    final isi = pilihan.entries.toList();
    return Column(
      spacing: 7,
      children: [
        for (var baris = 0; baris < isi.length; baris += 4)
          Row(
            spacing: 7,
            children: [
              for (var i = baris; i < baris + 4; i++)
                Expanded(
                  child: i < isi.length
                      ? Cip(
                          isi[i].value,
                          padat: true,
                          aktif: isi[i].key == dipilih,
                          latar: latar,
                          onTap: () => onPilih(isi[i].key),
                        )
                      : const SizedBox.shrink(),
                ),
            ],
          ),
      ],
    );
  }
}
