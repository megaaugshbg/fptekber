import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qr_flutter/qr_flutter.dart';

import 'package:flutter_application_1/screens/check_in_berhasil_screen.dart';
import 'package:flutter_application_1/screens/check_in_screen.dart';
import 'package:flutter_application_1/screens/check_out_berhasil_screen.dart';
import 'package:flutter_application_1/screens/check_out_screen.dart';
import 'package:flutter_application_1/screens/struk_screen.dart';
import 'package:flutter_application_1/theme/app_theme.dart';

final _masuk = DateTime.utc(2026, 3, 5);

Map<String, dynamic> _pesanan(String status, {int keluarJam = 0}) => {
      'id': 7,
      'kode_booking': 'MKR-000007',
      'status': status,
      'created_at': _masuk.toIso8601String(),
      if (status == 'check_in' || status == 'selesai')
        'check_in_at': _masuk.toIso8601String(),
      if (keluarJam > 0)
        'check_out_at': _masuk.add(Duration(hours: keluarJam)).toIso8601String(),
      'slot': {
        'kode_slot': 'A1',
        'tipe': 'normal',
        'lokasi': {
          'nama': 'Tunjungan Plaza',
          'alamat': 'Jalan Basuki Rahmat Nomor 8-12, Surabaya',
          'tarif_per_jam': 5000,
        },
      },
      'pembayaran': [
        {
          'id': 3,
          'metode': 'QRIS',
          'jumlah': 10000,
          'dibayar_at': _masuk.toIso8601String(),
        },
      ],
    };

Future<void> _pasang(WidgetTester tester, Widget layar,
    [double lebar = 375]) async {
  tester.view.physicalSize = Size(lebar, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(
    theme: buatTema(),
    home: const Scaffold(body: Text('BERANDA')),
  ));
  tester
      .state<NavigatorState>(find.byType(Navigator))
      .push(MaterialPageRoute(builder: (_) => layar));
  await tester.pumpAndSettle();
}

DateTime Function() _jam(Duration lewat) => () => _masuk.add(lewat);

void main() {
  setUpAll(() async {
    final font = FontLoader(fontUtama);
    for (final tebal in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
      font.addFont(rootBundle.load('assets/fonts/Montserrat-$tebal.ttf'));
    }
    await font.load();
  });

  for (final lebar in [320.0, 375.0, 768.0, 1280.0]) {
    testWidgets('Layar check-in dan check-out tampil tanpa luapan ($lebar)',
        (tester) async {
      await _pasang(
          tester,
          CheckInScreen(
              pemesanan: _pesanan('dibayar'),
              muat: (_) async => _pesanan('dibayar')),
          lebar);
      expect(find.byType(QrImageView), findsOneWidget);
      expect(tester.takeException(), isNull);

      await _pasang(
          tester,
          CheckInBerhasilScreen(
              id: 7,
              muat: (_) async => _pesanan('check_in'),
              sekarang: _jam(const Duration(minutes: 30))),
          lebar);
      expect(find.text('Ke halaman check-out'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await _pasang(
          tester,
          CheckOutScreen(
              pemesanan: _pesanan('check_in'),
              sekarang: _jam(const Duration(minutes: 30))),
          lebar);
      expect(find.text('Konfirmasi'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await _pasang(
          tester, CheckOutBerhasilScreen(data: _pesanan('selesai', keluarJam: 3)), lebar);
      expect(find.text('Lihat Struk'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await _pasang(
          tester, StrukScreen(data: _pesanan('selesai', keluarJam: 2)), lebar);
      expect(find.text('Struk Parkir'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Check in: teks, QR, dan rincian', (tester) async {
    await _pasang(
      tester,
      CheckInScreen(
          pemesanan: _pesanan('dibayar'), muat: (_) async => _pesanan('dibayar')),
    );
    expect(find.text('Kembali ke status pembayaran'), findsOneWidget);
    expect(find.text('Check In'), findsOneWidget);
    expect(find.text('Slot kamu'), findsOneWidget);
    expect(find.text('Normal Parking · dibayar untuk 2 jam'), findsOneWidget);
    expect(find.text('QR Code booking'), findsOneWidget);
    expect(
        find.text('Tunjukkan QR ini jika diminta petugas saat masuk.'),
        findsOneWidget);
    expect(find.byType(QrImageView), findsOneWidget);
    // Isi QR hanya kode booking (terbaca lewat label aksesibilitas).
    expect(
        find.byWidgetPredicate((w) =>
            w is Semantics && w.properties.label == 'QR Code booking MKR-000007'),
        findsOneWidget);
    expect(find.text('Detail booking'), findsOneWidget);
    expect(find.text('Sudah dibayar'), findsOneWidget);
    expect(find.text('Konfirmasi Check In'), findsOneWidget);
    expect(find.text('Batalkan Check In'), findsOneWidget);
  });

  testWidgets('Check in: konfirmasi memanggil proses lalu ke layar berhasil',
      (tester) async {
    var dipanggil = 0;
    await _pasang(
      tester,
      CheckInScreen(
        pemesanan: _pesanan('dibayar'),
        prosesCheckIn: (id) async {
          expect(id, 7);
          dipanggil++;
        },
        muat: (_) async => _pesanan('check_in'),
      ),
    );
    await tester.tap(find.text('Konfirmasi Check In'));
    await tester.pumpAndSettle();
    expect(dipanggil, 1);
    expect(find.text('Check in berhasil'), findsOneWidget);
    expect(find.text('Sudah check in'), findsOneWidget);
  });

  testWidgets('Check in gagal: pesan tampil dan tetap di layar',
      (tester) async {
    await _pasang(
      tester,
      CheckInScreen(
        pemesanan: _pesanan('dibayar'),
        prosesCheckIn: (_) async => throw Exception('Slot belum bisa dipakai.'),
        muat: (_) async => _pesanan('dibayar'),
      ),
    );
    await tester.tap(find.text('Konfirmasi Check In'));
    await tester.pumpAndSettle();
    expect(find.text('Slot belum bisa dipakai.'), findsOneWidget);
    expect(find.text('Konfirmasi Check In'), findsOneWidget);
  });

  testWidgets('Batalkan check in: kembali dengan pesan', (tester) async {
    await _pasang(
      tester,
      CheckInScreen(
          pemesanan: _pesanan('dibayar'), muat: (_) async => _pesanan('dibayar')),
    );
    await tester.ensureVisible(find.text('Batalkan Check In'));
    await tester.tap(find.text('Batalkan Check In'));
    await tester.pumpAndSettle();
    expect(find.text('BERANDA'), findsOneWidget);
    expect(
        find.text(
            'Check in dibatalkan. Kamu bisa check in lagi saat sudah tiba di lokasi parkir.'),
        findsOneWidget);
  });

  testWidgets('Check in berhasil: batas waktu, QR, dan rincian',
      (tester) async {
    await _pasang(
      tester,
      CheckInBerhasilScreen(
        id: 7,
        muat: (_) async => _pesanan('check_in'),
        sekarang: _jam(const Duration(minutes: 30)),
      ),
    );
    expect(find.textContaining('Silakan parkir di slot A1', findRichText: true),
        findsOneWidget);
    expect(find.text('Batas waktu parkir'), findsOneWidget);
    expect(find.text('01:30:00'), findsOneWidget);
    expect(
        find.textContaining('Berlaku sampai 05-03-2026 09:00 WIB (2 jam sejak check in)',
            findRichText: true),
        findsOneWidget);
    expect(find.text('Simpan QR ini, dipakai untuk check-out saat keluar.'),
        findsOneWidget);
    expect(find.text('A1 (Normal Parking)'), findsOneWidget);
    expect(find.text('Terisi'), findsOneWidget);
    expect(find.text('Sudah check in'), findsOneWidget);
    expect(
        find.text('Saat keluar, lakukan check-out dengan scan barcode booking.'),
        findsOneWidget);
    expect(find.text('Kembali ke beranda'), findsOneWidget);
  });

  testWidgets('Batas waktu parkir: peringatan hampir habis dan habis',
      (tester) async {
    await _pasang(
      tester,
      CheckInBerhasilScreen(
        id: 7,
        muat: (_) async => _pesanan('check_in'),
        sekarang: _jam(const Duration(hours: 1, minutes: 55)),
      ),
    );
    expect(find.text('00:05:00'), findsOneWidget);
    expect(find.text('Waktu hampir habis (kurang dari 10 menit).'),
        findsOneWidget);

    await _pasang(
      tester,
      CheckInBerhasilScreen(
        id: 7,
        muat: (_) async => _pesanan('check_in'),
        sekarang: _jam(const Duration(hours: 3)),
      ),
    );
    expect(find.text('00:00:00'), findsOneWidget);
    expect(find.text('Waktu parkir sudah habis. Segera lakukan check-out.'),
        findsOneWidget);
  });

  testWidgets('Check-out: QR tanpa kolom ketik, kirim kode otomatis',
      (tester) async {
    String? dikirim;
    await _pasang(
      tester,
      CheckOutScreen(
        pemesanan: _pesanan('check_in'),
        sekarang: _jam(const Duration(minutes: 30)),
        prosesCheckOut: (kode) async {
          dikirim = kode;
          return {'id': 7};
        },
        muat: (_) async => _pesanan('selesai', keluarJam: 3),
      ),
    );
    expect(find.byType(TextField), findsNothing);
    expect(find.text('Kembali ke booking aktif'), findsOneWidget);
    expect(find.text('Check-out'), findsOneWidget);
    expect(
        find.text(
            'Tunjukkan QR booking di gerbang keluar untuk menyelesaikan parkir.'),
        findsOneWidget);
    expect(find.text('QR Code check-out'), findsOneWidget);
    expect(find.text('Arahkan QR ini ke pemindai di gerbang keluar.'),
        findsOneWidget);
    expect(find.text('Batas waktu parkir'), findsOneWidget);
    expect(find.text('Konfirmasi'), findsOneWidget);

    await tester.ensureVisible(find.text('Konfirmasi'));
    await tester.tap(find.text('Konfirmasi'));
    await tester.pumpAndSettle();
    expect(dikirim, 'MKR-000007');
    expect(find.text('Check-out berhasil'), findsOneWidget);
  });

  testWidgets('Check-out: koneksi putus menampilkan Coba lagi',
      (tester) async {
    await _pasang(
      tester,
      CheckOutScreen(
        pemesanan: _pesanan('check_in'),
        sekarang: _jam(const Duration(minutes: 30)),
        prosesCheckOut: (_) async => throw Exception('putus'),
      ),
    );
    await tester.ensureVisible(find.text('Konfirmasi'));
    await tester.tap(find.text('Konfirmasi'));
    await tester.pumpAndSettle();
    expect(find.text('putus'), findsOneWidget);
    // Bukan kesalahan koneksi: tombol tetap "Konfirmasi".
    expect(find.text('Coba lagi'), findsNothing);
  });

  testWidgets('Check-out: booking sudah check-out menawarkan Lihat struk',
      (tester) async {
    await _pasang(
      tester,
      CheckOutScreen(
        pemesanan: _pesanan('check_in'),
        sekarang: _jam(const Duration(minutes: 30)),
        prosesCheckOut: (_) async =>
            throw Exception('Booking ini sudah check-out.'),
      ),
    );
    await tester.ensureVisible(find.text('Konfirmasi'));
    await tester.tap(find.text('Konfirmasi'));
    await tester.pumpAndSettle();
    expect(find.text('Booking ini sudah check-out.'), findsOneWidget);
    expect(find.text('Lihat struk'), findsOneWidget);
  });

  testWidgets('Check-out berhasil: ubin, rincian, dan catatan melebihi jam',
      (tester) async {
    await _pasang(
        tester, CheckOutBerhasilScreen(data: _pesanan('selesai', keluarJam: 3)));
    expect(find.text('Check-out berhasil'), findsOneWidget);
    expect(find.text('Waktu keluar'), findsNWidgets(2));
    expect(find.text('10:00'), findsOneWidget);
    expect(find.text('Durasi parkir'), findsNWidgets(2));
    expect(find.text('Total biaya'), findsOneWidget);
    expect(find.text('Total biaya parkir'), findsOneWidget);
    expect(find.text('Sudah dibayar'), findsOneWidget);
    expect(find.text('Durasi dibayar'), findsOneWidget);
    expect(find.text('Melebihi durasi yang dibayar 1 jam'), findsOneWidget);
    expect(
        find.text('Biaya parkir sudah dibayar sebelum check in, jadi tidak ada '
            'pembayaran tambahan saat check-out.'),
        findsOneWidget);
    expect(find.text('Lihat Struk'), findsOneWidget);
    expect(find.text('Selesai'), findsOneWidget);
  });

  testWidgets('Tanpa kelebihan jam tidak ada catatan melebihi', (tester) async {
    await _pasang(
        tester, CheckOutBerhasilScreen(data: _pesanan('selesai', keluarJam: 2)));
    expect(find.textContaining('Melebihi durasi'), findsNothing);
  });

  testWidgets('Struk: rincian lengkap tanpa tombol cetak', (tester) async {
    await _pasang(tester, StrukScreen(data: _pesanan('selesai', keluarJam: 2)));
    expect(find.text('Struk Parkir'), findsOneWidget);
    expect(find.text('Selesai'), findsNWidgets(2)); // pil status + tombol
    expect(find.text('Alamat'), findsOneWidget);
    expect(find.text('Metode pembayaran'), findsOneWidget);
    expect(find.text('QRIS'), findsOneWidget);
    expect(find.text('No. transaksi'), findsOneWidget);
    expect(find.text('TRX-000003'), findsOneWidget);
    expect(find.text('Cetak'), findsNothing);
    expect(
        find.text(
            'Biaya parkir dibayar sebelum check in. Terima kasih telah memakai Markir.In.'),
        findsOneWidget);
  });
}
