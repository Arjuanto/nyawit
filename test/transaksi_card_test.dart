import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nyawit/widgets/transaksi_card.dart';

void main() {
  testWidgets('cards and summary do not overflow on a 320px phone', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    var dihapus = false;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Column(children: [
          const RingkasanBar(warna: Colors.green, item: [
            ('Data', '1234'),
            ('Berat', '123.456,78 kg'),
            ('Pendapatan', 'Rp 1.234.567.890'),
          ]),
          TransaksiCard(
            icon: Icons.agriculture,
            warna: Colors.orange,
            judul: 'Blok Sebelah Timur Dekat Sungai Besar',
            nominal: 'Rp 125.000.000',
            info: const [
              (Icons.scale, '12.345,5 kg'),
              (Icons.sell_outlined, 'Rp 2.750/kg'),
              (Icons.calendar_today, '30/11/2026'),
            ],
            onTap: () {},
            onHapus: () => dihapus = true,
          ),
          // Read-only variant (Detail Blok) with a long description.
          const TransaksiCard(
            icon: Icons.account_balance_wallet,
            warna: Colors.red,
            judul: 'Pupuk',
            nominal: 'Rp 4.500.000',
            info: [
              (Icons.calendar_today, '30/11/2026'),
              (Icons.notes, 'Pupuk NPK 20 karung untuk pemupukan semester kedua blok timur'),
            ],
          ),
        ]),
      ),
    ));

    expect(tester.takeException(), isNull);
    await tester.tap(find.byTooltip('Hapus'));
    expect(dihapus, isTrue);
    // Delete button meets the 48px touch target.
    expect(tester.getSize(find.byType(IconButton)).width, greaterThanOrEqualTo(48));
  });
}
