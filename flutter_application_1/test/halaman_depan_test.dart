import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_application_1/screens/landing_screen.dart';
import 'package:flutter_application_1/screens/registrasi_screen.dart';

Future<void> _pasang(WidgetTester tester, Widget layar, double lebar) async {
  tester.view.physicalSize = Size(lebar, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(home: layar));
  await tester.pumpAndSettle(const Duration(milliseconds: 100));
}

void main() {
  testWidgets('Field Nomor HP setinggi field lain', (tester) async {
    await _pasang(tester, const RegistrasiScreen(), 375);
    final field = find.byType(InputDecorator);
    // Urutan: nama depan, nama belakang, alamat, nomor HP, ...
    expect(tester.getSize(field.at(3)).height,
        tester.getSize(field.at(2)).height);
  });

  for (final lebar in [375.0, 768.0, 1280.0]) {
    testWidgets('Landing tanpa data menyembunyikan mal dan angka ($lebar)',
        (tester) async {
      await _pasang(
        tester,
        LandingScreen(muatLokasi: () async => throw Exception('ditolak')),
        lebar,
      );
      expect(find.text('Sudah tersedia di'), findsNothing);
      expect(find.text('Mal tersedia'), findsNothing);
      expect(find.text('Daftar Gratis'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Landing dengan data menampilkan mal dan angka ($lebar)',
        (tester) async {
      await _pasang(
        tester,
        LandingScreen(
          muatLokasi: () async => [
            for (var i = 1; i <= 7; i++)
              {'nama': 'Mal $i', 'kota': 'Surabaya', 'alamat': 'Jalan $i'},
          ],
        ),
        lebar,
      );
      expect(find.text('Sudah tersedia di'), findsOneWidget);
      expect(find.text('7'), findsOneWidget);
      expect(find.text('Kota'), findsOneWidget);
      expect(find.text('Mal 6'), findsOneWidget);
      expect(find.text('Mal 7'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Registrasi kosong menampilkan pesan wajib isi ($lebar)',
        (tester) async {
      await _pasang(tester, const RegistrasiScreen(), lebar);
      await tester.ensureVisible(find.text('Daftar'));
      await tester.tap(find.text('Daftar'));
      await tester.pumpAndSettle();
      for (final pesan in [
        'Nama depan wajib diisi.',
        'Alamat wajib diisi.',
        'Jenis kelamin wajib dipilih.',
        'Nomor HP wajib diisi.',
        'Alamat email wajib diisi.',
        'Password wajib diisi.',
      ]) {
        expect(find.text(pesan), findsOneWidget);
      }
      expect(tester.takeException(), isNull);
    });
  }
}
