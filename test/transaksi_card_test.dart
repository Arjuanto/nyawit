import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nyawit/models/catatan.dart';
import 'package:nyawit/models/pengeluaran.dart';
import 'package:nyawit/theme/tema.dart';
import 'package:nyawit/widgets/hiasan.dart';
import 'package:nyawit/widgets/ikon.dart';
import 'package:nyawit/widgets/papan_angka.dart';
import 'package:nyawit/widgets/transaksi_card.dart';

void main() {
  Future<void> tampilkan(WidgetTester tester, Widget isi, {Brightness mode = Brightness.light}) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: temaNyawit(mode),
        builder: (context, child) => MediaQuery.withClampedTextScaling(minScaleFactor: 1.15, child: child!),
        home: Scaffold(body: isi),
      ),
    );
  }

  testWidgets('rows do not overflow on a 320px phone and stay easy to tap', (tester) async {
    var diketuk = 0;
    await tampilkan(
      tester,
      Column(
        children: [
          TransaksiCard(
            ikon: const BulatIkon(Gambar.panen),
            judul: 'Blok Sebelah Timur Dekat Sungai Besar',
            ket: '123.456,78 kg',
            nominal: '+Rp 1.234.567.890',
            masuk: true,
            onTap: () => diketuk++,
          ),
          BarisCatatan(
            Catatan.pengeluaran(
              Pengeluaran(id: 1, tanggal: DateTime(2026, 11, 30), kategori: 'Pupuk', jumlah: 4500000),
              'Umum',
            ),
            ket: 'Umum, 30 Nov',
            ketNominal: 'Pupuk NPK 20 karung untuk pemupukan semester kedua blok timur',
          ),
        ],
      ),
    );

    expect(tester.takeException(), isNull);
    expect(find.text('\u2212Rp 4.500.000'), findsOneWidget);
    await tester.tap(find.text('Blok Sebelah Timur Dekat Sungai Besar'));
    await tester.pumpAndSettle();
    expect(diketuk, 1);
    expect(tester.getSize(find.byType(TransaksiCard).first).height, greaterThanOrEqualTo(48));
  });

  testWidgets('the keypad sends digits, comma or 000, and delete', (tester) async {
    final tombol = <String>[];
    for (final desimal in [true, false]) {
      await tampilkan(
        tester,
        PapanAngka(onTombol: tombol.add, desimal: desimal),
        mode: Brightness.dark,
      );
      expect(tester.takeException(), isNull);
      for (final label in ['7', desimal ? 'Koma' : '000', 'Hapus angka']) {
        await tester.tap(find.bySemanticsLabel(label));
      }
      await tester.pumpAndSettle();
    }
    expect(tombol, ['7', ',', '<', '7', '000', '<']);
  });
}
