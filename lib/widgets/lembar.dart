import 'package:flutter/material.dart';
import '../theme/tema.dart';
import '../theme/warna.dart';
import '../utils/galat.dart';
import 'hiasan.dart';
import 'ikon.dart';
import 'tombol.dart';

/// Membuka lembar dari bawah layar. Isinya sebaiknya [IsiLembar].
Future<T?> bukaLembar<T>(BuildContext context, WidgetBuilder isi) {
  final w = context.warna;
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    barrierLabel: 'Tutup',
    barrierColor: w.tirai,
    backgroundColor: w.dasar,
    elevation: 0,
    clipBehavior: Clip.antiAlias,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(30))),
    builder: (context) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom), // naik di atas papan ketik
      child: SafeArea(top: false, child: isi(context)),
    ),
  );
}

/// Isi lembar: [anak] bisa digulir bila tidak muat, [kaki] (tombol) selalu terlihat.
class IsiLembar extends StatelessWidget {
  const IsiLembar({super.key, required this.anak, this.kaki = const []});

  final List<Widget> anak;
  final List<Widget> kaki;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const Padding(padding: EdgeInsets.only(top: 10), child: Gagang()),
      Flexible(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 18, children: anak),
        ),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 10, children: kaki),
      ),
    ],
  );
}

/// Judul lembar, dengan aksi kecil di kanan bila ada.
class JudulLembar extends StatelessWidget {
  const JudulLembar(this.teks, {super.key, this.kanan});

  final String teks;
  final Widget? kanan;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(minHeight: 44),
    child: Row(
      children: [
        Expanded(
          child: Semantics(
            header: true,
            child: Text(
              teks,
              style: huruf(21, berat: tebal, warna: context.warna.tinta),
            ),
          ),
        ),
        ?kanan,
      ],
    ),
  );
}

/// Menanyakan sesuatu sebelum dijalankan. Hasilnya true hanya bila [aksi] ditekan.
Future<bool> tanya(
  BuildContext context, {
  required String judul,
  required String isi,
  required String aksi,
  Gambar ikon = Gambar.hapus,
  Rona rona = Rona.merah,
  JenisTombol jenis = JenisTombol.bahaya,
  String batal = 'Batal',
  Widget? ringkasan,
}) async {
  final hasil = await bukaLembar<bool>(context, (context) {
    final w = context.warna;
    return IsiLembar(
      anak: [
        Column(
          children: [
            const SizedBox(height: 8),
            BulatIkon(ikon, rona: rona, ukuran: 72),
            const SizedBox(height: 18),
            Semantics(
              header: true,
              child: Text(
                judul,
                textAlign: TextAlign.center,
                style: huruf(23, berat: tebal, warna: w.tinta, tinggi: 1.25),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              isi,
              textAlign: TextAlign.center,
              style: huruf(16, warna: w.redup, tinggi: 1.5),
            ),
          ],
        ),
        if (ringkasan != null)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            decoration: BoxDecoration(color: w.lembaran, borderRadius: BorderRadius.circular(24)),
            child: ringkasan,
          ),
      ],
      kaki: [
        Tombol(aksi, jenis: jenis, onTap: () => Navigator.pop(context, true)),
        Tombol(batal, jenis: JenisTombol.lembut, onTap: () => Navigator.pop(context, false)),
      ],
    );
  });
  return hasil ?? false;
}

/// Kabar singkat di bawah layar.
void pesan(BuildContext context, String teks, {bool galat = false, SnackBarAction? aksi}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        duration: Duration(seconds: galat ? 10 : 3),
        persist: false,
        padding: EdgeInsets.fromLTRB(16, 14, aksi == null ? 16 : 8, 14),
        content: Row(
          children: [
            BulatIkon(galat ? Gambar.awas : Gambar.centang, rona: galat ? Rona.kuning : Rona.hijau, ukuran: 42),
            const SizedBox(width: 12),
            Expanded(child: Text(teks)),
          ],
        ),
        action: aksi,
      ),
    );
}

/// Menjalankan [kerja] di belakang putaran yang menutup layar. Hasilnya kosong bila gagal,
/// dan pesan "[gagal]: ..." sudah ditampilkan.
Future<T?> tunggu<T>(BuildContext context, String gagal, Future<T> Function() kerja) async {
  final navigator = Navigator.of(context, rootNavigator: true);
  showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => const PopScope(canPop: false, child: Center(child: CircularProgressIndicator())),
  );
  try {
    final hasil = await kerja();
    navigator.pop();
    return hasil;
  } catch (e) {
    navigator.pop();
    if (context.mounted) pesan(context, '$gagal: ${pesanGalat(e)}', galat: true);
    return null;
  }
}
