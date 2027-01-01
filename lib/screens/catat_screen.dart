import 'dart:math' as math;
import 'dart:ui' show lerpDouble;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../database/database_helper.dart';
import '../models/blok.dart';
import '../models/catatan.dart';
import '../models/hasil_panen.dart';
import '../models/kategori.dart';
import '../models/pengeluaran.dart';
import '../models/saringan.dart';
import '../theme/tema.dart';
import '../theme/warna.dart';
import '../utils/angka.dart';
import '../utils/galat.dart';
import '../utils/ikut_data.dart';
import '../utils/tanggal.dart';
import '../widgets/foto_gallery.dart';
import '../widgets/foto_picker.dart';
import '../widgets/halaman.dart';
import '../widgets/ikon.dart';
import '../widgets/isian.dart';
import '../widgets/kalender.dart';
import '../widgets/lembar.dart';
import '../widgets/papan_angka.dart';
import '../widgets/pilih_blok.dart';
import '../widgets/tombol.dart';
import '../widgets/transaksi_card.dart';
import 'blok_form_screen.dart';

/// Mencatat panen atau pengeluaran baru, lalu membuka tab yang memuat catatannya.
Future<void> catatBaru(BuildContext context, {bool pengeluaran = false}) async {
  final catatan = await Navigator.push<Catatan>(
    context,
    MaterialPageRoute(builder: (_) => CatatScreen(pengeluaran: pengeluaran)),
  );
  if (catatan != null) tabAktif.value = catatan.panen != null ? Halaman.panen : Halaman.pengeluaran;
}

/// Membuka [catatan] untuk diubah atau dihapus.
void ubahCatatan(BuildContext context, Catatan catatan) =>
    Navigator.push(context, MaterialPageRoute(builder: (_) => CatatScreen(ubah: catatan)));

/// Formulir panen dan pengeluaran, diisi lewat papan angka. Ditutup dengan catatan yang tersimpan.
class CatatScreen extends StatefulWidget {
  const CatatScreen({super.key, this.pengeluaran = false, this.blokId, this.ubah});

  /// Mulai dari Pengeluaran, bukan Panen.
  final bool pengeluaran;

  /// Blok yang sudah terpilih. Kosong: blok pertama.
  final int? blokId;
  final Catatan? ubah;

  @override
  State<CatatScreen> createState() => _CatatScreenState();
}

class _CatatScreenState extends State<CatatScreen> {
  final _db = DatabaseHelper.instance;
  late final _panenLama = widget.ubah?.panen;
  late final _pengeluaranLama = widget.ubah?.pengeluaran;

  late bool _keluar = widget.ubah == null ? widget.pengeluaran : _pengeluaranLama != null;
  late String _berat = _tulis(_panenLama?.beratKg);
  late String _harga = _tulis(_panenLama?.hargaPerKg);
  late String _jumlah = _tulis(_pengeluaranLama?.jumlah);
  late String _kategori = _pengeluaranLama?.kategori ?? kategoriPengeluaran.first;
  late DateTime _tanggal = _panenLama?.tanggalPanen ?? _pengeluaranLama?.tanggal ?? hanyaTanggal(DateTime.now());
  late final _ket = TextEditingController(text: widget.ubah?.keterangan);
  final _foto = FotoForm();

  /// Harga yang terisi sendiri dari panen terakhir, hanya untuk panen baru.
  String _hargaTerakhir = '';

  /// Papan angka sedang mengisi harga, bukan berat.
  bool _isiHarga = false;

  /// Kosong: belum selesai dibaca.
  List<Blok>? _semuaBlok;

  /// Kosong berarti Umum, hanya untuk pengeluaran.
  int? _blokId;

  /// Terisi setelah tersimpan, supaya "Simpan" yang diulang tidak membuat catatan dobel.
  late int? _id = widget.ubah?.id;
  bool _menyimpan = false;

  static String _tulis(double? v) => v == null ? '' : isiAngka(v);

  /// Nilai yang tidak diubah dipakai apa adanya; papan angka hanya memuat dua angka di belakang koma.
  static double _nilai(String isi, double? lama) =>
      lama != null && isi == isiAngka(lama) ? lama : parseAngka(isi.replaceFirst(RegExp(r',$'), '')) ?? 0;

  double get _nilaiBerat => _nilai(_berat, _panenLama?.beratKg);
  double get _nilaiHarga => _nilai(_harga, _panenLama?.hargaPerKg);
  double get _nilaiJumlah => _nilai(_jumlah, _pengeluaranLama?.jumlah);

  /// Blok panen; panen selalu punya blok.
  Blok? get _blokPanen => _semuaBlok!.where((b) => b.id == _blokId).firstOrNull ?? _semuaBlok!.firstOrNull;

  String get _namaBlok =>
      _keluar ? _semuaBlok!.where((b) => b.id == _blokId).firstOrNull?.namaBlok ?? 'Umum' : _blokPanen?.namaBlok ?? '';

  bool get _siap => _keluar ? _nilaiJumlah > 0 : _nilaiBerat > 0 && _nilaiHarga > 0;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  Future<void> _muat() async {
    final ubah = widget.ubah;
    final blok = await _db.getAllBlok();
    final hargaTerakhir = ubah == null ? (await _db.getAllHasilPanen()).firstOrNull?.hargaPerKg : null;
    if (ubah != null) await _foto.muat(_keluar ? 'pengeluaran' : 'panen', ubah.id);
    if (!mounted) return;
    setState(() {
      _semuaBlok = blok;
      _blokId = ubah != null ? ubah.blokId : widget.blokId ?? blok.firstOrNull?.id;
      if (hargaTerakhir != null) _harga = _hargaTerakhir = _tulis(hargaTerakhir);
    });
  }

  @override
  void dispose() {
    _ket.dispose();
    _foto.dispose();
    super.dispose();
  }

  void _ketik(String tombol) => setState(() {
    if (_keluar) {
      _jumlah = ketikAngka(_jumlah, tombol, maksDigit: 10);
    } else if (_isiHarga) {
      _harga = ketikAngka(_harga, tombol);
    } else {
      _berat = ketikAngka(_berat, tombol);
    }
  });

  /// Angka dari papan ketik fisik, juga berguna di emulator.
  KeyEventResult _papanKetik(FocusNode _, KeyEvent e) {
    final tombol = e.logicalKey == LogicalKeyboardKey.backspace
        ? hapusAngka
        : switch (e.character) {
            '.' || ',' when !_keluar && !_isiHarga => ',',
            final c? when RegExp(r'^\d$').hasMatch(c) => c,
            _ => null,
          };
    if (tombol == null || e is KeyUpEvent) return KeyEventResult.ignored;
    _ketik(tombol);
    return KeyEventResult.handled;
  }

  Future<void> _pilihBlok() async {
    final hasil = await pilihBlok(context, awal: _keluar ? _blokId : _blokPanen?.id, umum: _keluar);
    final blok = await _db.getAllBlok(); // bisa bertambah dari dalam pemilih
    if (!mounted) return;
    setState(() {
      _semuaBlok = blok;
      if (hasil != null) _blokId = hasil.$1;
    });
  }

  Future<void> _tambahBlok() async {
    final id = await Navigator.push<int>(context, MaterialPageRoute(builder: (_) => const BlokFormScreen()));
    final blok = await _db.getAllBlok();
    if (!mounted || id == null) return;
    setState(() {
      _semuaBlok = blok;
      _blokId = id;
    });
  }

  Future<void> _pilihTanggal() async {
    final t = await pilihTanggal(context, _tanggal);
    if (t != null && t != hanyaTanggal(_tanggal)) setState(() => _tanggal = t);
  }

  Future<void> _bukaFoto() async {
    await bukaFotoKeterangan(
      context,
      foto: _foto,
      keterangan: _ket,
      contoh: _keluar ? 'Contoh: NPK 7 karung' : 'Contoh: brondolan ikut ditimbang',
    );
    if (mounted) setState(() {});
  }

  Future<void> _simpan() async {
    if (_menyimpan) return;
    setState(() => _menyimpan = true);
    final ket = _ket.text.trim().isEmpty ? null : _ket.text.trim();
    try {
      final Catatan catatan;
      if (_keluar) {
        final p = Pengeluaran(
          id: _id,
          blokId: _blokId,
          tanggal: _tanggal,
          kategori: _kategori,
          jumlah: _nilaiJumlah,
          keterangan: ket,
        );
        _id == null ? _id = await _db.insertPengeluaran(p) : await _db.updatePengeluaran(p);
        await _foto.simpan('pengeluaran', _id!);
        catatan = Catatan.pengeluaran(p, _namaBlok);
      } else {
        final p = HasilPanen(
          id: _id,
          blokId: _blokPanen!.id!,
          tanggalPanen: _tanggal,
          beratKg: _nilaiBerat,
          hargaPerKg: _nilaiHarga,
          keterangan: ket,
        );
        _id == null ? _id = await _db.insertHasilPanen(p) : await _db.updateHasilPanen(p);
        await _foto.simpan('panen', _id!);
        catatan = Catatan.panen(p, _namaBlok);
      }
      if (widget.ubah == null) _pastikanTerlihat(catatan);
      if (mounted) Navigator.pop(context, catatan);
    } catch (e) {
      if (!mounted) return;
      setState(() => _menyimpan = false);
      pesan(context, 'Gagal menyimpan: ${pesanGalat(e)}', galat: true);
    }
  }

  /// Catatan baru jangan sampai tersembunyi oleh periode atau saringan yang sedang aktif.
  void _pastikanTerlihat(Catatan c) {
    if (!periodeAktif.value.memuat(c.tanggal)) periodeAktif.value = Periode.bulan(c.tanggal.year, c.tanggal.month);
    final saringan = _keluar ? saringanPengeluaran : saringanPanen;
    if (!saringan.value.cocok(c)) saringan.value = const Saringan();
  }

  Future<void> _hapus() async {
    final c = widget.ubah!;
    final jenis = _keluar ? 'pengeluaran' : 'panen';
    final yakin = await tanya(
      context,
      judul: 'Hapus $jenis ini?',
      isi:
          '${_foto.jumlah > 0 ? 'Foto yang menempel ikut terhapus. ' : ''}'
          '${_keluar ? 'Pengeluaran' : 'Panen'} yang sudah dihapus tidak bisa dikembalikan.',
      aksi: 'Hapus $jenis',
      ringkasan: TransaksiCard(
        ikon: IkonCatatan(c),
        judul: c.pengeluaran?.kategori ?? c.namaBlok,
        ket: _keluar
            ? '${c.namaBlok}, ${tanggalSingkat(c.tanggal)}'
            : '${tanggalSingkat(c.tanggal)}, ${formatAngka(c.panen!.beratKg)} kg',
        nominal: formatRupiah(c.nilai),
      ),
    );
    if (!yakin) return;
    try {
      await _db.deleteFotoByRef(jenis, c.id);
      _keluar ? await _db.deletePengeluaran(c.id) : await _db.deleteHasilPanen(c.id);
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) pesan(context, 'Gagal menghapus: ${pesanGalat(e)}', galat: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final w = context.warna;
    final ubah = widget.ubah != null;
    return PopScope(
      canPop: !_menyimpan, // jangan terputus di tengah penyimpanan
      child: Scaffold(
        appBar: kepalaLayar(
          context,
          !ubah
              ? 'Catat'
              : _keluar
              ? 'Ubah pengeluaran'
              : 'Ubah panen',
          aksi: ubah
              ? TombolIkon(
                  Gambar.hapus,
                  label: _keluar ? 'Hapus pengeluaran' : 'Hapus panen',
                  warna: w.merah,
                  onTap: _hapus,
                )
              : null,
        ),
        body: _semuaBlok == null ? null : Focus(autofocus: true, onKeyEvent: _papanKetik, child: _isi(context)),
      ),
    );
  }

  Widget _isi(BuildContext context) {
    final w = context.warna;
    final ubah = widget.ubah != null;
    final ruas = Ruas(
      pilihan: const ['Panen', 'Pengeluaran'],
      aktif: _keluar ? 1 : 0,
      onPilih: (i) => setState(() => _keluar = i == 1),
    );
    if (!_keluar && _semuaBlok!.isEmpty) {
      return SafeArea(
        top: false,
        child: CustomScrollView(
          slivers: [
            SliverFillRemaining(
              hasScrollBody: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                child: Column(
                  children: [
                    ruas,
                    Expanded(
                      child: Hampa(
                        ikon: Gambar.peta,
                        judul: 'Tambah blok dulu',
                        isi: 'Panen dicatat per blok. Setelah ada satu blok, berat timbangannya bisa langsung diisi.',
                        aksi: 'Tambah blok',
                        onAksi: _tambahBlok,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    }

    // 0 di HP pendek, 1 di HP yang cukup tinggi untuk ukuran penuh.
    final layar = MediaQuery.of(context);
    final lega = ((layar.size.height - layar.padding.vertical - 740) / 110).clamp(0.0, 1.0);
    final jarak = lerpDouble(4, 6, lega)!;
    return Column(
      children: [
        Expanded(
          child: CustomScrollView(
            slivers: [
              SliverFillRemaining(
                hasScrollBody: false,
                child: Padding(
                  padding: EdgeInsets.fromLTRB(12, lerpDouble(4, 12, lega)!, 12, lerpDouble(6, 14, lega)!),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (!ubah) Padding(padding: const EdgeInsets.symmetric(horizontal: 8), child: ruas),
                      SizedBox(height: lerpDouble(8, 14, lega)),
                      _keluar ? _angkaJumlah(lega) : _angkaBerat(lega),
                      if (_keluar) ...[const SizedBox(height: 10), _pilihanKategori()],
                      if (ubah)
                        ListenableBuilder(
                          listenable: _foto,
                          builder: (context, _) => _foto.jumlah == 0
                              ? const SizedBox.shrink()
                              : Padding(
                                  padding: const EdgeInsets.fromLTRB(8, 12, 8, 0),
                                  child: KartuFoto(
                                    _keluar ? 'Foto nota' : 'Foto panen',
                                    foto: _foto,
                                    ket: _keluar
                                        ? '$_kategori, ${formatRupiah(_nilaiJumlah)}'
                                        : '$_namaBlok, ${tampilAngka(_berat)} kg',
                                    subket: tanggalHari(_tanggal),
                                  ),
                                ),
                        ),
                      SizedBox(height: lerpDouble(6, 14, lega)),
                      const Spacer(),
                      BarisPilihan('Blok', ikon: Gambar.peta, nilai: _namaBlok, onTap: _pilihBlok, jarak: jarak),
                      BarisPilihan(
                        'Tanggal',
                        ikon: Gambar.kalender,
                        nilai: tanggalHari(_tanggal),
                        onTap: _pilihTanggal,
                        jarak: jarak,
                      ),
                      if (!_keluar)
                        BarisPilihan(
                          'Harga per kg${_harga.isNotEmpty && _harga == _hargaTerakhir ? ', dari panen terakhir' : ''}',
                          ikon: Gambar.harga,
                          nilai: _harga.isEmpty && !_isiHarga ? 'Belum diisi' : 'Rp ${tampilAngka(_harga)}',
                          aktif: _isiHarga,
                          jarak: jarak,
                          onTap: () => setState(() => _isiHarga = !_isiHarga),
                        ),
                      ListenableBuilder(
                        listenable: Listenable.merge([_foto, _ket]),
                        builder: (context, _) => BarisPilihan(
                          'Foto dan keterangan',
                          ikon: Gambar.foto,
                          jarak: jarak,
                          nilai: [
                            if (_foto.jumlah > 0) '${_foto.jumlah} foto',
                            if (_ket.text.trim().isNotEmpty) _ket.text.trim(),
                            if (_foto.jumlah == 0 && _ket.text.trim().isEmpty) 'Boleh kosong',
                          ].join(', '),
                          onTap: _bukaFoto,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        Container(
          padding: EdgeInsets.fromLTRB(
            16,
            lerpDouble(10, 16, lega)!,
            16,
            lerpDouble(10, 24, lega)! + layar.padding.bottom,
          ),
          decoration: lembaranAbu(w),
          child: Column(
            spacing: lerpDouble(8, 12, lega)!,
            children: [
              PapanAngka(onTombol: _ketik, desimal: !_keluar && !_isiHarga, tinggi: lerpDouble(44, 52, lega)!),
              Tombol(
                !_siap
                    ? (_keluar ? 'Isi jumlahnya dulu' : 'Isi berat dan harga dulu')
                    : ubah
                    ? 'Simpan perubahan'
                    : _keluar
                    ? 'Simpan pengeluaran'
                    : 'Simpan panen',
                sibuk: _menyimpan,
                onTap: _siap ? _simpan : null,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _angkaBerat(double lega) {
    final w = context.warna;
    return Ketuk(
      onTap: () => setState(() => _isiHarga = false),
      dipilih: !_isiHarga,
      child: Column(
        children: [
          Text('Berat timbangan', style: huruf(15, warna: w.redup)),
          _AngkaBerkursor(tampilAngka(_berat), ukuran: lerpDouble(46, 58, lega)!, belakang: 'kg', aktif: !_isiHarga),
          AngkaBesar('Pendapatan ${formatRupiah(_nilaiBerat * _nilaiHarga)}', ukuran: 17, warna: w.hijau),
        ],
      ),
    );
  }

  Widget _angkaJumlah(double lega) {
    return MergeSemantics(
      child: Column(
        children: [
          Text('Jumlah', style: huruf(15, warna: context.warna.redup)),
          _AngkaBerkursor(tampilAngka(_jumlah), ukuran: lerpDouble(42, 50, lega)!, depan: 'Rp '),
        ],
      ),
    );
  }

  Widget _pilihanKategori() {
    final w = context.warna;
    // Kategori dari data lama yang tidak ada di daftar tetap bisa dipilih.
    final semua = [...kategoriPengeluaran, if (!kategoriPengeluaran.contains(_kategori)) _kategori];
    return _GulirKe(
      urutan: semua.indexOf(_kategori),
      lebar: 80,
      anak: [
        for (final k in semua)
          Ketuk(
            onTap: () => setState(() => _kategori = k),
            dipilih: k == _kategori,
            sudut: 20,
            child: SizedBox(
              width: 80,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Column(
                  spacing: 7,
                  children: [
                    Container(
                      width: 58,
                      height: 58,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: k == _kategori ? w.pilih : w.rona(gayaKategori(k).$2).$1,
                        shape: BoxShape.circle,
                      ),
                      child: Ikon(
                        gayaKategori(k).$1,
                        ukuran: 26,
                        warna: k == _kategori ? w.diPilih : w.rona(gayaKategori(k).$2).$2,
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          kategoriSingkat(k),
                          style: huruf(13, berat: k == _kategori ? tebal : FontWeight.w400, warna: w.tinta),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Angka besar yang sedang diisi, dengan kursor dan satuan kecil yang sejajar garis bawahnya.
class _AngkaBerkursor extends StatelessWidget {
  const _AngkaBerkursor(this.angka, {required this.ukuran, this.depan = '', this.belakang = '', this.aktif = true});

  final String angka;
  final double ukuran;
  final String depan;
  final String belakang;
  final bool aktif;

  @override
  Widget build(BuildContext context) {
    final w = context.warna;
    final satuan = huruf(24, berat: sedang, warna: w.redup);
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(text: depan, style: satuan),
            TextSpan(text: angka),
            WidgetSpan(
              alignment: PlaceholderAlignment.middle,
              child: Container(
                width: 3,
                height: ukuran * 0.8,
                margin: const EdgeInsets.only(left: 4, right: 6),
                decoration: BoxDecoration(
                  color: aktif ? w.isi : Colors.transparent,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            TextSpan(text: belakang, style: satuan),
          ],
        ),
        style: huruf(ukuran, berat: tebal, warna: w.tinta, tinggi: 1.15),
      ),
    );
  }
}

/// Baris mendatar yang saat dibuka sudah tergulir ke [urutan].
class _GulirKe extends StatefulWidget {
  const _GulirKe({required this.urutan, required this.lebar, required this.anak});

  final int urutan;
  final double lebar;
  final List<Widget> anak;

  @override
  State<_GulirKe> createState() => _GulirKeState();
}

class _GulirKeState extends State<_GulirKe> {
  ScrollController? _gulir;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final akhir = widget.anak.length * widget.lebar + 4 - MediaQuery.sizeOf(context).width;
    _gulir ??= ScrollController(
      initialScrollOffset: ((widget.urutan - 1.5) * widget.lebar).clamp(0, math.max(0, akhir)).toDouble(),
    );
  }

  @override
  void dispose() {
    _gulir?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    controller: _gulir,
    scrollDirection: Axis.horizontal,
    padding: const EdgeInsets.symmetric(horizontal: 2),
    clipBehavior: Clip.none,
    child: Row(children: widget.anak),
  );
}
