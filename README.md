<p align="center">
  <img src="assets/logo/nyawit_logo.png" width="128" alt="Logo Nyawit">
</p>

<h1 align="center">Nyawit</h1>

<p align="center">Aplikasi Android untuk mencatat kebun kelapa sawit: blok, hasil panen, pengeluaran, dan laba.</p>

## Fitur

- **Dashboard**: laba/rugi, total panen, grafik pendapatan vs pengeluaran 6 bulan, pengeluaran per kategori, ringkasan per blok. Bisa difilter per bulan.
- **Blok kebun**: luas, jumlah pohon, foto, dan detail panen/pengeluaran tiap blok.
- **Hasil panen & pengeluaran**: pencarian, filter blok dan tanggal, urutan, foto bukti. Input rupiah otomatis memakai titik ribuan.
- **Grafik per blok**: bandingkan laba, pendapatan, pengeluaran, atau berat panen antar blok.
- **Laporan PDF**: ringkasan, panen, dan pengeluaran untuk periode tertentu, langsung dibagikan atau dicetak.
- **Pengingat**: notifikasi untuk mencatat panen dan pengeluaran.
- **Backup & restore**: satu file berisi semua data dan foto, backup otomatis terjadwal, daftar backup di HP, dan pembatalan restore.
- **Export CSV**: siap dibuka di Excel (pemisah titik koma).
- Mode gelap.

Semua data tersimpan di HP (SQLite), tanpa akun dan tanpa internet.

## Instal

Unduh `Nyawit-<versi>.apk` dari halaman [Releases](../../releases), lalu buka di HP Android. Izinkan "Instal aplikasi tidak dikenal" bila diminta.

## Build sendiri

Butuh [Flutter](https://docs.flutter.dev/get-started/install) (Dart SDK 3.11+).

```bash
flutter pub get
flutter test
flutter build apk --release
```

APK ada di `build/app/outputs/flutter-apk/app-release.apk`.
