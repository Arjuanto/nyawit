import 'package:flutter_test/flutter_test.dart';
import 'package:nyawit/utils/tanggal.dart';

void main() {
  test('dates are written in Indonesian', () {
    final t = DateTime(2026, 12, 18, 6, 5);
    expect(tanggalSingkat(t), '18 Des');
    expect(tanggalPendek(t), '18 Des 2026');
    expect(tanggalPanjang(t), '18 Desember 2026');
    expect(tanggalHari(t), 'Jumat, 18 Des 2026');
    expect(waktuLengkap(t), '18 Des 2026, 06:05');
  });

  test('the year is only written when it is not this year', () {
    final t = DateTime(2026, 12, 18);
    expect(judulTanggal(t, sekarang: DateTime(2026, 12, 22)), '18 Desember');
    expect(judulTanggal(t, sekarang: DateTime(2027)), '18 Desember 2026');
    expect(tanggalRingkas(t, sekarang: DateTime(2026, 12, 22)), '18 Des');
    expect(tanggalRingkas(t, sekarang: DateTime(2027)), '18 Des 2026');
  });

  test('a month includes its last minute but not the next midnight', () {
    final des = Periode.bulan(2026, 12);
    expect(des.memuat(DateTime(2026, 12)), isTrue);
    expect(des.memuat(DateTime(2026, 12, 31, 23, 59)), isTrue);
    expect(des.memuat(DateTime(2027)), isFalse);
    expect(des.memuat(DateTime(2026, 11, 30, 23, 59)), isFalse);
    expect(des.batasDari, '2026-12-01T00:00:00.000');
    expect(des.batasSampai, '2027-01-01T00:00:00.000');
  });

  test('a range includes both ends, and equals the month when it covers one', () {
    final r = Periode.rentang(DateTime(2026, 12, 1, 9), DateTime(2026, 12, 10, 17));
    expect(r.memuat(DateTime(2026, 12, 10, 23)), isTrue);
    expect(r.memuat(DateTime(2026, 12, 11)), isFalse);
    expect(r.satuBulan, isFalse);
    expect(Periode.rentang(DateTime(2026, 2), DateTime(2026, 2, 28)), Periode.bulan(2026, 2));
    expect(Periode.bulan(2027, 0), Periode.bulan(2026, 12)); // "last month" in January
  });

  test('period labels', () {
    expect(Periode.bulan(2026, 12).label, 'Des 2026');
    expect(Periode.bulan(2026, 12).kalimat, 'Desember 2026');
    expect(const Periode.semua().label, 'Semua waktu');
    expect(const Periode.semua().memuat(DateTime(1999)), isTrue);
    expect(const Periode.semua().batasDari, isNull);
    String label(DateTime dari, DateTime sampai) => Periode.rentang(dari, sampai).label;
    expect(label(DateTime(2026, 12), DateTime(2026, 12, 10)), '1 - 10 Des 2026');
    expect(label(DateTime(2026, 7, 6), DateTime(2026, 12, 22)), '6 Jul - 22 Des 2026');
    expect(label(DateTime(2026, 12, 20), DateTime(2027, 1, 5)), '20 Des 2026 - 5 Jan 2027');
    expect(label(DateTime(2026, 12, 5), DateTime(2026, 12, 5)), '5 Des 2026');
  });
}
