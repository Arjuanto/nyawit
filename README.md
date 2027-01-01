<p align="center">
  <img src="assets/logo/nyawit_logo.png" width="128" alt="Logo Nyawit">
</p>

<h1 align="center">Nyawit</h1>

<p align="center">Aplikasi Android untuk mencatat kebun kelapa sawit: blok, hasil panen, pengeluaran, dan laba.</p>

## Fitur

- **Beranda**: laba bersih, pendapatan, pengeluaran, panen tiap blok, dan catatan terbaru untuk bulan yang dipilih.
- **Tren 6 bulan**: pendapatan dan pengeluaran tiap bulan, laba dibanding bulan sebelumnya, dan pengeluaran terbesar.
- **Blok kebun**: luas, jumlah pohon, foto, hasil per hektar, dan semua catatan tiap blok.
- **Bandingkan blok**: laba, hasil per hektar, berat panen, pendapatan, atau pengeluaran.
- **Hasil panen & pengeluaran**: papan angka besar dengan titik ribuan otomatis, foto bukti, saringan blok, kategori, dan tanggal, urutan, serta pencarian di semua catatan.
- **Laporan PDF**: ringkasan, panen, dan pengeluaran untuk periode tertentu, langsung dibagikan atau dicetak.
- **Pengingat**: notifikasi untuk mencatat panen dan pengeluaran.
- **Backup & restore**: satu file berisi semua data dan foto, backup otomatis terjadwal, daftar backup di HP, dan pembatalan restore.
- **Export CSV**: siap dibuka di Excel (pemisah titik koma).
- **Pembaruan otomatis**: versi baru dari halaman Releases diunduh lewat Wi-Fi dan dipasang saat aplikasi ditutup.
- Mode gelap.

Semua catatan hanya tersimpan di HP (SQLite), tanpa akun. Internet hanya dipakai untuk mengecek dan mengunduh versi baru.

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
