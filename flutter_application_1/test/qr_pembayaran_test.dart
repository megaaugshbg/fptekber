import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qr_flutter/qr_flutter.dart';

import 'package:flutter_application_1/widgets/qr_pembayaran.dart';

void main() {
  testWidgets('QR pembayaran tampil dan isinya bukan kode booking murni', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: QrPembayaran(kode: 'MKR-000123', total: 10000)),
      ),
    );

    expect(find.byType(QrImageView), findsOneWidget);
    final qr = tester.widget<QrPembayaran>(find.byType(QrPembayaran));
    expect(qr.isi, 'MARKIRIN-QRIS|MKR-000123|10000');
    expect(qr.isi, isNot('MKR-000123'));
    expect(find.text('Scan QRIS untuk membayar'), findsOneWidget);
    expect(find.text('Markir.In'), findsOneWidget);
    expect(find.text('Rp 10.000'), findsOneWidget);
    expect(find.text('Simulasi pembayaran'), findsOneWidget);
  });

  test('isi QR tanpa total memakai 0', () {
    expect(isiQrPembayaran('MKR-000001', null), 'MARKIRIN-QRIS|MKR-000001|0');
  });
}
