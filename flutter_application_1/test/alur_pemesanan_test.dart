import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qr_flutter/qr_flutter.dart';

import 'package:flutter_application_1/screens/pembayaran_berhasil_screen.dart';
import 'package:flutter_application_1/screens/pembayaran_screen.dart';
import 'package:flutter_application_1/screens/pilih_slot_screen.dart';
import 'package:flutter_application_1/screens/konfirmasi_pesanan_screen.dart';
import 'package:flutter_application_1/theme/app_theme.dart';

final _dibuat = DateTime.utc(2026, 3, 5);

Map<String, dynamic> _pesanan(String status) => {
      'id': 7,
      'kode_booking': 'MKR-000007',
      'status': status,
      'created_at': _dibuat.toIso8601String(),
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
        {'id': 3, 'metode': 'QRIS', 'jumlah': 10000},
      ],
    };

List<Map<String, dynamic>> _slot({bool lantai = false}) => [
      for (var i = 1; i <= 7; i++)
        {
          'id': i,
          'kode_slot': 'A$i',
          'status': i == 2 ? 'terisi' : 'tersedia',
          if (lantai) 'lantai': i <= 4 ? 1 : 2,
        },
    ];

const _lokasi = {
  'id': 1,
  'nama': 'Tunjungan Plaza',
  'alamat': 'Jalan Basuki Rahmat Nomor 8-12, Surabaya',
  'tarif_per_jam': 5000,
};

Future<void> _pasang(WidgetTester tester, Widget layar,
    [double lebar = 375]) async {
  tester.view.physicalSize = Size(lebar, 900);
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

void main() {
  setUpAll(() async {
    final font = FontLoader(fontUtama);
    for (final tebal in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
      font.addFont(rootBundle.load('assets/fonts/Montserrat-$tebal.ttf'));
    }
    await font.load();
  });

  for (final lebar in [320.0, 375.0, 768.0, 1280.0]) {
    testWidgets('Alur pemesanan tampil tanpa luapan ($lebar)', (tester) async {
      await _pasang(
        tester,
        PilihSlotScreen(
          lokasi: _lokasi,
          aliranSlot: Stream.value(_slot(lantai: true)),
        ),
        lebar,
      );
      expect(find.text('Pilih Slot Parkir'), findsOneWidget);
      expect(find.text('Tersedia (6)'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await _pasang(tester,
          KonfirmasiPesananScreen(pemesanan: _pesanan('menunggu_bayar')), lebar);
      expect(find.text('Pesanan berhasil'), findsOneWidget);
      expect(find.text('Terpesan'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await _pasang(
        tester,
        PembayaranScreen(
          pemesanan: _pesanan('menunggu_bayar'),
          muat: (_) async => _pesanan('menunggu_bayar'),
          sekarang: () => _dibuat,
        ),
        lebar,
      );
      expect(find.text('05:00'), findsOneWidget);
      expect(find.text('Terpesan'), findsOneWidget);
      expect(find.byType(QrImageView), findsOneWidget);
      expect(tester.takeException(), isNull);

      await _pasang(
        tester,
        PembayaranBerhasilScreen(id: 7, muat: (_) async => _pesanan('dibayar')),
        lebar,
      );
      expect(find.text('Lanjut ke check in'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Sudah check in: tombol lanjut check in disembunyikan',
      (tester) async {
    await _pasang(
      tester,
      PembayaranBerhasilScreen(id: 7, muat: (_) async => _pesanan('check_in')),
    );
    expect(find.text('Lanjut ke check in'), findsNothing);
    expect(find.text('Kembali ke beranda'), findsOneWidget);
  });

  testWidgets('Pilih slot: navigasi lantai dan tombol pesan', (tester) async {
    await _pasang(
      tester,
      PilihSlotScreen(
          lokasi: _lokasi, aliranSlot: Stream.value(_slot(lantai: true))),
      1280,
    );
    ElevatedButton tombol() => tester.widget(
        find.widgetWithText(ElevatedButton, 'Pesan Slot'));
    expect(tombol().onPressed, isNull);
    expect(find.text('Lantai 1'), findsOneWidget);

    await tester.tap(find.text('A1'));
    await tester.pumpAndSettle();
    expect(tombol().onPressed, isNotNull);
    expect(find.text('A1 (Lantai 1)'), findsOneWidget);
    expect(find.text('Terpilih'), findsOneWidget);

    await tester.tap(find.byTooltip('Lantai berikutnya'));
    await tester.pumpAndSettle();
    expect(find.text('Lantai 2'), findsOneWidget);
    expect(find.text('A5'), findsOneWidget);
    expect(find.text('A1'), findsNothing);
  });

  testWidgets('Tanpa info lantai tidak ada navigasi; lokasi tutup',
      (tester) async {
    await _pasang(
      tester,
      PilihSlotScreen(
        lokasi: const {..._lokasi, 'buka': false},
        aliranSlot: Stream.value(_slot()),
      ),
    );
    expect(find.byTooltip('Lantai berikutnya'), findsNothing);
    expect(find.textContaining('Lantai '), findsNothing);
    expect(find.text('Lokasi sedang tutup'), findsOneWidget);
    expect(find.textContaining('Ditutup sementara.'), findsOneWidget);
  });

  testWidgets('Waktu habis: batalkan sekali, pesan, kembali ke beranda',
      (tester) async {
    var kini = _dibuat.add(const Duration(minutes: 4, seconds: 58));
    var dibatalkan = 0;
    await _pasang(
      tester,
      PembayaranScreen(
        pemesanan: _pesanan('menunggu_bayar'),
        muat: (_) async => _pesanan('menunggu_bayar'),
        batalkan: (_) async => dibatalkan++,
        sekarang: () => kini,
      ),
    );
    expect(find.text('00:02'), findsOneWidget);
    expect(find.textContaining('pukul 07:05 WIB'), findsOneWidget);

    // Dialog yang sedang terbuka ikut ditutup saat waktu habis.
    await tester.ensureVisible(find.text('Batalkan Pesanan'));
    await tester.tap(find.text('Batalkan Pesanan'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);

    kini = _dibuat.add(const Duration(minutes: 5));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.text('Waktu pembayaran habis'), findsOneWidget);
    expect(find.byType(QrImageView), findsNothing);
    expect(find.textContaining('QR tidak berlaku'), findsOneWidget);
    expect(
        tester
            .widget<ElevatedButton>(
                find.widgetWithText(ElevatedButton, 'Konfirmasi Pembayaran'))
            .onPressed,
        isNull);

    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(dibatalkan, 1);
    expect(find.text('BERANDA'), findsOneWidget);
    expect(
        find.text('Pesanan dibatalkan karena melewati batas waktu pembayaran.'),
        findsOneWidget);
  });

  testWidgets('Batal otomatis gagal tidak mengaku sudah dibatalkan',
      (tester) async {
    await _pasang(
      tester,
      PembayaranScreen(
        pemesanan: _pesanan('menunggu_bayar'),
        muat: (_) async => _pesanan('menunggu_bayar'),
        batalkan: (_) async => throw Exception('putus'),
        sekarang: () => _dibuat.add(const Duration(hours: 1)),
      ),
    );
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(find.textContaining('akan dicoba lagi'), findsOneWidget);
  });
}
