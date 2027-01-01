import 'package:flutter_test/flutter_test.dart';
import 'package:nyawit/utils/tren.dart';

void main() {
  BulanTren bulan(int b, double masuk, double keluar) => BulanTren(tahun: 2026, bulan: b, masuk: masuk, keluar: keluar);

  test('compares the profit with the month before', () {
    final nov = bulan(11, 27400000, 8800000);
    expect(kalimatTren(bulan(12, 28800000, 9400000), nov), 'Laba naik Rp 800 rb dari November.');
    expect(kalimatTren(bulan(12, 20000000, 9400000), nov), 'Laba turun Rp 8 jt dari November.');
    expect(kalimatTren(bulan(12, 27400000, 8800000), nov), 'Hasilnya sama dengan November.');
  });

  test('stands on its own when there is no month to compare with', () {
    final kosong = bulan(11, 0, 0);
    for (final lalu in [null, kosong]) {
      expect(kalimatTren(bulan(12, 1000000, 250000), lalu), 'Dari setiap Rp 100 yang masuk, Rp 75 jadi laba.');
      expect(kalimatTren(bulan(12, 1000000, 1500000), lalu), 'Pengeluaran lebih besar dari hasil panen.');
      expect(kalimatTren(bulan(12, 0, 1500000), lalu), 'Belum ada panen di Desember.');
      expect(kalimatTren(bulan(12, 0, 0), lalu), 'Belum ada catatan di Desember.');
    }
  });
}
