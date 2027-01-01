import '../theme/warna.dart';
import '../widgets/ikon.dart';

const List<String> kategoriPengeluaran = [
  'Pupuk',
  'Pestisida',
  'Upah Pekerja',
  'Transportasi',
  'Peralatan',
  'Bibit',
  'BBM',
  'Perawatan',
  'Lainnya',
];

const _gayaKategori = <String, (Gambar, Rona)>{
  'Pupuk': (Gambar.pupuk, Rona.kuning),
  'Pestisida': (Gambar.hama, Rona.lemon),
  'Upah Pekerja': (Gambar.orang, Rona.ungu),
  'Transportasi': (Gambar.truk, Rona.biru),
  'Peralatan': (Gambar.alat, Rona.merah),
  'Bibit': (Gambar.bibit, Rona.hijau),
  'BBM': (Gambar.bbm, Rona.cokelat),
  'Perawatan': (Gambar.rawat, Rona.toska),
};

/// Ikon dan warna sebuah kategori; yang tidak dikenal memakai gaya "Lainnya".
(Gambar, Rona) gayaKategori(String kategori) => _gayaKategori[kategori] ?? (Gambar.lain, Rona.netral);

/// Nama pendek untuk tempat sempit: "Upah Pekerja" jadi "Upah".
String kategoriSingkat(String kategori) => kategori == 'Upah Pekerja' ? 'Upah' : kategori;
