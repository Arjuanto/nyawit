import 'package:flutter_test/flutter_test.dart';
import 'package:nyawit/services/pembaruan_service.dart';

Map<String, dynamic> rilis(String tag, {String? nama, String? url}) => {
  'tag_name': tag,
  'assets': [
    {'name': 'catatan.txt', 'browser_download_url': '${alamatUnduh}x/catatan.txt', 'size': 10},
    {
      'name': nama ?? 'Nyawit-2.0.10.apk',
      'browser_download_url': url ?? '$alamatUnduh$tag/${nama ?? 'Nyawit-2.0.10.apk'}',
      'size': 55253621,
    },
  ],
};

void main() {
  test('a newer release is offered with its APK', () {
    final r = Rilis.baca(rilis('v2.0.10'), '2.0.9')!;
    expect(r.versi, '2.0.10');
    expect(r.url, endsWith('/v2.0.10/Nyawit-2.0.10.apk'));
    expect(r.ukuran, '55 MB');
  });

  test('the same or an older release is ignored', () {
    expect(Rilis.baca(rilis('v2.0.10'), '2.0.10'), isNull);
    expect(Rilis.baca(rilis('v2.0.10'), '2.1.0'), isNull);
    expect(Rilis.baca(rilis('v2.0.10'), '10.0.0'), isNull);
  });

  test('a release that cannot be installed is ignored', () {
    expect(Rilis.baca(rilis('v3.0.0-beta'), '2.0.0'), isNull);
    expect(Rilis.baca(rilis('v3.0.0', nama: 'Nyawit.aab'), '2.0.0'), isNull);
    expect(Rilis.baca(rilis('v3.0.0', url: 'https://contoh.com/Nyawit.apk'), '2.0.0'), isNull);
    expect(Rilis.baca({'message': 'Not Found'}, '2.0.0'), isNull);
  });

  Langkah langkah(Unduhan unduhan, {bool izin = true, bool kuota = false, bool tanpaKetuk = true}) =>
      Keadaan(unduhan: unduhan, izin: izin, kuota: kuota, tanpaKetuk: tanpaKetuk).langkah;

  test('permission is asked first, then Wi-Fi downloads without asking', () {
    expect(langkah(Unduhan.belum, izin: false), Langkah.mintaIzin);
    expect(langkah(Unduhan.belum), Langkah.unduh);
    expect(langkah(Unduhan.belum, kuota: true), Langkah.tanyaKuota);
    expect(langkah(Unduhan.jalan, kuota: true), Langkah.tunggu);
  });

  test('a finished download installs by itself, or asks where Android needs a tap', () {
    expect(langkah(Unduhan.siap, kuota: true), Langkah.tunggu);
    expect(langkah(Unduhan.siap, tanpaKetuk: false), Langkah.tanyaPasang);
    expect(langkah(Unduhan.siap, izin: false), Langkah.mintaIzin);
  });
}
