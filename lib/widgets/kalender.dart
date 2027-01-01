import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../database/database_helper.dart';
import '../theme/tema.dart';
import '../theme/warna.dart';
import '../utils/ikut_data.dart';
import '../utils/tanggal.dart';
import 'ikon.dart';
import 'lembar.dart';
import 'tombol.dart';

/// Tanggal paling awal yang bisa dipilih.
const _tahunPertama = 2020;

/// Membuka kalender. Hasilnya kosong bila ditutup tanpa memilih.
/// [aksi] kata di depan tanggal pada tombolnya: "Pakai Jumat, 18 Des".
Future<DateTime?> pilihTanggal(BuildContext context, DateTime awal, {String aksi = 'Pakai'}) async {
  final berisi = {for (final c in await DatabaseHelper.instance.getCatatan()) c.tanggal};
  if (!context.mounted) return null;
  return bukaLembar(context, (_) => _Kalender(awal: awal, aksi: aksi, berisi: berisi));
}

/// Mengganti periode yang dilihat di semua layar: satu bulan atau semua waktu.
Future<void> pilihPeriode(BuildContext context) async {
  final hasil = await bukaLembar<Periode>(context, (_) => const _PilihBulan());
  if (hasil != null) periodeAktif.value = hasil;
}

class _Kalender extends StatefulWidget {
  const _Kalender({required this.awal, required this.aksi, required this.berisi});

  final DateTime awal;
  final String aksi;
  final Set<DateTime> berisi;

  @override
  State<_Kalender> createState() => _KalenderState();
}

class _KalenderState extends State<_Kalender> {
  final _hariIni = hanyaTanggal(DateTime.now());
  late DateTime _dipilih = widget.awal.isAfter(_hariIni) ? _hariIni : hanyaTanggal(widget.awal);
  late DateTime _bulan = DateTime(_dipilih.year, _dipilih.month);

  /// Menampilkan dua belas bulan, supaya tanggal lama cepat dicapai.
  bool _semuaBulan = false;

  void _pilih(DateTime t) => setState(() {
    _dipilih = t;
    _bulan = DateTime(t.year, t.month);
    _semuaBulan = false;
  });

  @override
  Widget build(BuildContext context) {
    final w = context.warna;
    final kemarin = DateTime(_hariIni.year, _hariIni.month, _hariIni.day - 1);
    final tahun = _dipilih.year == _hariIni.year ? '' : ' ${_dipilih.year}';
    return IsiLembar(
      anak: [
        Row(
          children: [
            Expanded(
              child: Align(
                alignment: Alignment.centerLeft,
                child: Ketuk(
                  onTap: () => setState(() => _semuaBulan = !_semuaBulan),
                  sudut: 14,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 48),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              _semuaBulan ? '${_bulan.year}' : '${namaBulan[_bulan.month - 1]} ${_bulan.year}',
                              style: huruf(21, berat: tebal, warna: w.tinta),
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Ikon(_semuaBulan ? Gambar.atas : Gambar.bawah, ukuran: 18, warna: w.redup, tebal: 2),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            _Panah(bulan: _bulan, perTahun: _semuaBulan, onPindah: (b) => setState(() => _bulan = b)),
          ],
        ),
        if (_semuaBulan)
          _KisiBulan(
            tahun: _bulan.year,
            dipilih: _bulan,
            onPilih: (b) => setState(() {
              _bulan = b;
              _semuaBulan = false;
            }),
          )
        else ...[
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 8,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 8,
                children: [
                  Cip('Hari ini', aktif: _dipilih == _hariIni, onTap: () => _pilih(_hariIni)),
                  Cip('Kemarin', aktif: _dipilih == kemarin, onTap: () => _pilih(kemarin)),
                ],
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 7,
                children: [
                  _Titik(w.isi, 6),
                  Text('Ada catatan', style: huruf(14, warna: w.redup)),
                ],
              ),
            ],
          ),
          Column(
            children: [
              ExcludeSemantics(
                child: Row(
                  children: [
                    for (final h in namaHari)
                      Expanded(
                        child: Text(
                          h.substring(0, 3),
                          maxLines: 1,
                          textAlign: TextAlign.center,
                          style: huruf(14, warna: w.redup),
                          textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.15),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              for (var minggu = 0; minggu < 6; minggu++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 2),
                  child: Row(children: [for (var i = 0; i < 7; i++) Expanded(child: _hari(minggu * 7 + i))]),
                ),
            ],
          ),
        ],
      ],
      kaki: [
        Tombol(
          '${widget.aksi} ${namaHari[_dipilih.weekday - 1]}, ${tanggalSingkat(_dipilih)}$tahun',
          onTap: () => Navigator.pop(context, _dipilih),
        ),
      ],
    );
  }

  Widget _hari(int kotak) {
    final w = context.warna;
    final t = DateTime(_bulan.year, _bulan.month, kotak - (_bulan.weekday - 1) + 1);
    if (t.month != _bulan.month) return const SizedBox(height: 46);
    final mati = t.isAfter(_hariIni);
    final aktif = t == _dipilih;
    final berisi = widget.berisi.contains(t);
    return Center(
      child: SizedBox.square(
        dimension: math.min(46, (MediaQuery.sizeOf(context).width - 40) / 7),
        child: Ketuk(
          onTap: mati ? null : () => _pilih(t),
          label: '${tanggalHari(t)}${berisi ? ', ada catatan' : ''}',
          dipilih: aktif,
          latar: aktif ? w.isi : Colors.transparent,
          sudut: 23,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                '${t.day}',
                textScaler: TextScaler.noScaling,
                style: huruf(
                  16,
                  berat: aktif || t == _hariIni ? tebal : FontWeight.w400,
                  warna: aktif
                      ? w.diIsi
                      : mati
                      ? w.mati
                      : w.tinta,
                ),
              ),
              const SizedBox(height: 2),
              _Titik(
                !berisi
                    ? Colors.transparent
                    : aktif
                    ? w.diIsi
                    : w.isi,
                5,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Titik extends StatelessWidget {
  const _Titik(this.warna, this.ukuran);
  final Color warna;
  final double ukuran;

  @override
  Widget build(BuildContext context) => Container(
    width: ukuran,
    height: ukuran,
    decoration: BoxDecoration(color: warna, shape: BoxShape.circle),
  );
}

class _PilihBulan extends StatefulWidget {
  const _PilihBulan();

  @override
  State<_PilihBulan> createState() => _PilihBulanState();
}

class _PilihBulanState extends State<_PilihBulan> {
  late DateTime _dipilih;
  late DateTime _bulan;

  @override
  void initState() {
    super.initState();
    final p = periodeAktif.value, kini = DateTime.now();
    final awal = p.sampai == null || p.sampai!.isAfter(kini) ? kini : p.sampai!;
    _dipilih = _bulan = DateTime(awal.year, awal.month);
  }

  @override
  Widget build(BuildContext context) => IsiLembar(
    anak: [
      JudulLembar(
        'Lihat bulan apa?',
        kanan: _Panah(bulan: _bulan, perTahun: true, denganTahun: true, onPindah: (b) => setState(() => _bulan = b)),
      ),
      _KisiBulan(tahun: _bulan.year, dipilih: _dipilih, onPilih: (b) => setState(() => _dipilih = _bulan = b)),
    ],
    kaki: [
      Tombol(
        'Lihat ${bulanSingkat(_dipilih.month)} ${_dipilih.year}',
        onTap: () => Navigator.pop(context, Periode.bulan(_dipilih.year, _dipilih.month)),
      ),
      Tombol('Semua waktu', jenis: JenisTombol.lembut, onTap: () => Navigator.pop(context, const Periode.semua())),
    ],
  );
}

/// Panah mundur dan maju, per bulan atau per tahun. Berhenti di bulan ini.
class _Panah extends StatelessWidget {
  const _Panah({required this.bulan, required this.perTahun, required this.onPindah, this.denganTahun = false});

  final DateTime bulan;
  final bool perTahun;
  final bool denganTahun;
  final ValueChanged<DateTime> onPindah;

  @override
  Widget build(BuildContext context) {
    final kini = DateTime.now();
    final akhir = DateTime(kini.year, kini.month);
    final mundur = perTahun ? DateTime(bulan.year - 1, bulan.month) : DateTime(bulan.year, bulan.month - 1);
    final maju = perTahun ? DateTime(bulan.year + 1, bulan.month) : DateTime(bulan.year, bulan.month + 1);
    final satuan = perTahun ? 'Tahun' : 'Bulan';
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        TombolIkon(
          Gambar.kiri,
          label: '$satuan sebelumnya',
          onTap: mundur.year < _tahunPertama ? null : () => onPindah(mundur),
        ),
        if (denganTahun)
          Text(
            '${bulan.year}',
            style: huruf(18, berat: tebal, warna: context.warna.tinta),
          ),
        TombolIkon(
          Gambar.kanan,
          label: '$satuan berikutnya',
          onTap: perTahun && maju.year > akhir.year || !perTahun && maju.isAfter(akhir)
              ? null
              : () => onPindah(maju.isAfter(akhir) ? akhir : maju),
        ),
      ],
    );
  }
}

/// Dua belas bulan dalam setahun. Bulan yang belum tiba tidak bisa dipilih.
class _KisiBulan extends StatelessWidget {
  const _KisiBulan({required this.tahun, required this.dipilih, required this.onPilih});

  final int tahun;
  final DateTime dipilih;
  final ValueChanged<DateTime> onPilih;

  @override
  Widget build(BuildContext context) => Column(
    spacing: 10,
    children: [
      for (var baris = 0; baris < 4; baris++)
        Row(spacing: 10, children: [for (var i = 1; i <= 3; i++) Expanded(child: _bulan(context, baris * 3 + i))]),
    ],
  );

  Widget _bulan(BuildContext context, int bulan) {
    final w = context.warna;
    final b = DateTime(tahun, bulan);
    final mati = b.isAfter(DateTime.now());
    final aktif = b == dipilih;
    return Ketuk(
      onTap: mati ? null : () => onPilih(b),
      label: '${namaBulan[bulan - 1]} $tahun',
      dipilih: aktif,
      latar: aktif ? w.pilih : w.lembaran,
      sudut: 20,
      child: Container(
        constraints: const BoxConstraints(minHeight: 56),
        alignment: Alignment.center,
        child: Text(
          bulanSingkat(bulan),
          style: huruf(
            17,
            berat: sedang,
            warna: aktif
                ? w.diPilih
                : mati
                ? w.mati
                : w.tinta,
          ),
        ),
      ),
    );
  }
}

/// Nama periode yang sedang dilihat ("Desember 2026"); ketuk untuk menggantinya.
class TeksPeriode extends StatelessWidget {
  const TeksPeriode({super.key, this.awalan = ''});

  /// Kata di depannya, misalnya "laba ".
  final String awalan;

  @override
  Widget build(BuildContext context) {
    final w = context.warna;
    return Ketuk(
      onTap: () => pilihPeriode(context),
      sudut: 12,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 5,
          children: [
            Flexible(
              child: ValueListenableBuilder(
                valueListenable: periodeAktif,
                builder: (context, periode, _) {
                  final teks = '$awalan${periode.kalimat}';
                  return Text(
                    awalan.isEmpty ? teks[0].toUpperCase() + teks.substring(1) : teks,
                    style: huruf(15, warna: w.redup),
                  );
                },
              ),
            ),
            Ikon(Gambar.bawah, ukuran: 15, warna: w.redup, tebal: 2),
          ],
        ),
      ),
    );
  }
}
