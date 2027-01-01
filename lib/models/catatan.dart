import '../utils/angka.dart';
import '../utils/tanggal.dart';
import 'hasil_panen.dart';
import 'pengeluaran.dart';

/// Panen atau pengeluaran, supaya keduanya bisa tampil dalam satu daftar.
class Catatan {
  Catatan.panen(HasilPanen this.panen, this.namaBlok) : pengeluaran = null;
  Catatan.pengeluaran(Pengeluaran this.pengeluaran, this.namaBlok) : panen = null;

  final HasilPanen? panen;
  final Pengeluaran? pengeluaran;

  /// "Umum" untuk pengeluaran yang tidak terikat blok.
  final String namaBlok;

  int get id => panen?.id ?? pengeluaran!.id!;
  int? get blokId => panen?.blokId ?? pengeluaran?.blokId;
  DateTime get tanggal => hanyaTanggal(panen?.tanggalPanen ?? pengeluaran!.tanggal);
  String get keterangan => panen?.keterangan ?? pengeluaran?.keterangan ?? '';

  /// Pendapatan panen, atau jumlah pengeluaran.
  double get nilai => panen?.totalPendapatan ?? pengeluaran!.jumlah;

  /// Terbaru dulu. Di hari yang sama, yang dicatat belakangan di atas.
  static int terbaru(Catatan a, Catatan b) {
    final t = b.tanggal.compareTo(a.tanggal);
    return t != 0 ? t : b.id.compareTo(a.id);
  }

  /// Semua yang bisa dicari: jenis, blok, kategori, keterangan, tanggal, dan angka (dengan atau tanpa titik).
  late final String _teksCari = [
    if (panen case final p?) ...[
      'panen',
      '${formatAngka(p.beratKg)} kg',
      ..._angka(p.beratKg),
      ..._angka(p.hargaPerKg),
    ],
    if (pengeluaran case final p?) ...['pengeluaran', p.kategori],
    ..._angka(nilai),
    namaBlok,
    keterangan,
    tanggalHari(tanggal),
    tanggalPanjang(tanggal),
  ].join('\n').toLowerCase();

  static List<String> _angka(double v) => [formatRupiah(v), formatAngka(v), isiAngka(v)];

  /// Cocok bila setiap kata di [kueri] ada di catatan ini. Angka pendek harus utuh,
  /// supaya "18 des" menemukan tanggal 18, bukan juga 4 Des yang beratnya 1.820 kg.
  bool cocok(String kueri) => kueri
      .toLowerCase()
      .split(RegExp(r'\s+'))
      .every(
        (kata) => RegExp(r'^\d{1,2}$').hasMatch(kata)
            ? RegExp('(?<![\\d.,])$kata(?![.,]?\\d)').hasMatch(_teksCari)
            : _teksCari.contains(kata),
      );
}
