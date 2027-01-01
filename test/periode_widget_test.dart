import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nyawit/theme/tema.dart';
import 'package:nyawit/utils/ikut_data.dart';
import 'package:nyawit/utils/tanggal.dart';
import 'package:nyawit/widgets/kalender.dart';

void main() {
  testWidgets('the period label follows the shared period, even inside a const widget', (tester) async {
    final semula = periodeAktif.value;
    addTearDown(() => periodeAktif.value = semula);
    periodeAktif.value = Periode.bulan(2026, 12);
    await tester.pumpWidget(
      MaterialApp(
        theme: temaNyawit(Brightness.light),
        home: const Scaffold(body: Center(child: TeksPeriode())),
      ),
    );
    expect(find.text('Desember 2026'), findsOneWidget);

    periodeAktif.value = const Periode.semua();
    await tester.pumpAndSettle();
    expect(find.text('Desember 2026'), findsNothing);
    expect(find.text('Semua waktu'), findsOneWidget);
  });
}
