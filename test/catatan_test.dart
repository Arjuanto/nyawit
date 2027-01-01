import 'package:flutter_test/flutter_test.dart';
import 'package:nyawit/models/catatan.dart';
import 'package:nyawit/models/hasil_panen.dart';
import 'package:nyawit/models/pengeluaran.dart';
import 'package:nyawit/models/ringkasan_blok.dart';
import 'package:nyawit/models/saringan.dart';

Catatan panen(int id, DateTime tanggal, {int blok = 1, double berat = 1900, double harga = 2900}) => Catatan.panen(
  HasilPanen(id: id, blokId: blok, tanggalPanen: tanggal, beratKg: berat, hargaPerKg: harga),
  blok == 1 ? 'Blok Sungai' : 'Blok Bukit',
);

Catatan biaya(int id, DateTime tanggal, {int? blok, String kategori = 'Pupuk', double jumlah = 3150000, String? ket}) =>
    Catatan.pengeluaran(
      Pengeluaran(id: id, blokId: blok, tanggal: tanggal, kategori: kategori, jumlah: jumlah, keterangan: ket),
      blok == null ? 'Umum' : 'Blok Sungai',
    );

void main() {
  final des18 = DateTime(2026, 12, 18), des4 = DateTime(2026, 12, 4);

  test('search matches every word, in any field', () {
    final p = panen(1, des18);
    expect(p.cocok(''), isTrue);
    expect(p.cocok('panen sungai'), isTrue);
    expect(p.cocok('SUNGAI  des'), isTrue);
    expect(p.cocok('1.900 kg'), isTrue);
    expect(p.cocok('1900'), isTrue);
    expect(p.cocok('5.510.000'), isTrue);
    expect(p.cocok('5510000'), isTrue);
    expect(p.cocok('18 desember 2026'), isTrue);
    expect(p.cocok('jumat'), isTrue);
    expect(p.cocok('sungai pupuk'), isFalse);

    final b = biaya(1, des18, ket: 'NPK 7 karung');
    expect(b.cocok('npk umum'), isTrue);
    expect(b.cocok('pengeluaran 3150000'), isTrue);
    expect(b.cocok('panen'), isFalse);
  });

  test('a short number is a whole number, not a piece of a bigger one', () {
    final berat1820 = panen(1, des4, berat: 1820, harga: 2850);
    expect(berat1820.cocok('18 des'), isFalse); // 4 Des, 1.820 kg
    expect(berat1820.cocok('4 des'), isTrue);
    expect(berat1820.cocok('182'), isTrue);
    expect(berat1820.cocok('1.82'), isTrue);
    expect(panen(2, des18).cocok('18 des'), isTrue);

    final pupuk = biaya(3, des18, ket: 'NPK 7 karung, 2,5 kg/pohon');
    expect(pupuk.cocok('npk 7'), isTrue);
    expect(pupuk.cocok('2,5'), isTrue);
    expect(pupuk.cocok('5 karung'), isFalse);
  });

  test('newest first; on the same day the last one written comes first, whatever its time', () {
    final a = panen(1, DateTime(2026, 12, 18, 23)), b = panen(2, des18), c = panen(3, des4);
    expect([c, a, b]..sort(Catatan.terbaru), [b, a, c]);
  });

  test('filters by block, general expenses and category', () {
    final umum = biaya(1, des18, kategori: 'BBM'), pupuk = biaya(2, des4, blok: 1);
    final semua = [umum, pupuk];
    expect(const Saringan().terapkan(semua), [umum, pupuk]);
    expect(const Saringan().aktif, isFalse);
    expect(const Saringan(blok: (1,)).terapkan(semua), [pupuk]);
    expect(const Saringan(blok: (null,)).terapkan(semua), [umum]);
    expect(const Saringan(kategori: 'Pupuk').terapkan(semua), [pupuk]);
    expect(const Saringan(blok: (null,), kategori: 'Pupuk').terapkan(semua), isEmpty);
  });

  test('every sort order', () {
    final ringan = panen(1, des18, berat: 600, harga: 3000), berat = panen(2, des4, berat: 700, harga: 2000);
    List<Catatan> urut(Urutan u) => Saringan(urutan: u).terapkan([berat, ringan]);
    expect(urut(Urutan.terbaru), [ringan, berat]);
    expect(urut(Urutan.terlama), [berat, ringan]);
    expect(urut(Urutan.beratTurun), [berat, ringan]);
    expect(urut(Urutan.beratNaik), [ringan, berat]);
    expect(urut(Urutan.nilaiTurun), [ringan, berat]); // 1.800.000 before 1.400.000
    expect(urut(Urutan.nilaiNaik), [berat, ringan]);

    final upah = biaya(1, des18, kategori: 'Upah Pekerja'), bbm = biaya(2, des4, kategori: 'BBM');
    expect(const Saringan(urutan: Urutan.kategori).terapkan([upah, bbm]), [bbm, upah]);
  });

  test('blokSingkat drops the word Blok only when something is left', () {
    expect(blokSingkat('Blok Sungai'), 'Sungai');
    expect(blokSingkat('blok  A1'), 'A1');
    expect(blokSingkat('Blok'), 'Blok');
    expect(blokSingkat('Kebun Blok Timur'), 'Kebun Blok Timur');
  });
}
