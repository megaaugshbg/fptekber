import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_application_1/screens/beranda_screen.dart';
import 'package:flutter_application_1/theme/app_theme.dart';
import 'package:flutter_application_1/widgets/beranda/carousel_mal.dart';
import 'package:flutter_application_1/widgets/beranda/kartu_mal.dart';
import 'package:flutter_application_1/widgets/kerangka_markir.dart';

List<Map<String, dynamic>> _mal(int n) => [
      for (var i = 1; i <= n; i++)
        {
          'nama': 'Mal $i',
          'kota': 'Surabaya',
          'alamat': 'Jalan $i',
          'jam_buka': '10:00',
          'jam_tutup': '22:00',
          'slot_tersedia': i,
        },
    ];

void _ukuran(WidgetTester tester, double lebar) {
  tester.view.physicalSize = Size(lebar, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

Future<void> _pasang(
  WidgetTester tester,
  double lebar, {
  required List<Map<String, dynamic>> mal,
}) async {
  _ukuran(tester, lebar);
  final cari = TextEditingController();
  addTearDown(cari.dispose);
  await tester.pumpWidget(MaterialApp(
    theme: buatTema(),
    home: Scaffold(
      body: BerandaScreen(
        profil: Future.value({'nama': 'Budi Santoso'}),
        cari: cari,
        kataKunci: '',
        onCariBerubah: (_) {},
        onCariKirim: (_) {},
        onHapusPencarian: () {},
        navbar: (transparan) => NavbarAtas(
          cari: cari,
          nama: 'Budi Santoso',
          tab: 0,
          onTab: (_) {},
          transparan: transparan,
        ),
        muatLokasi: (_) async => mal,
        muatAktif: () async => null,
        muatRiwayat: () async => [],
      ),
    ),
  ));
  await tester.pumpAndSettle();
}

ScrollPosition _posisiCarousel(WidgetTester tester) => tester
    .state<ScrollableState>(find.descendant(
        of: find.byType(CarouselMal), matching: find.byType(Scrollable)))
    .position;

void main() {
  // Font asli supaya lebar teks sama dengan di aplikasi.
  setUpAll(() async {
    final font = FontLoader(fontUtama);
    for (final tebal in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
      font.addFont(rootBundle.load('assets/fonts/Montserrat-$tebal.ttf'));
    }
    await font.load();
  });

  for (final lebar in [320.0, 375.0, 768.0, 1023.0, 1280.0]) {
    testWidgets('Beranda tampil tanpa luapan ($lebar)', (tester) async {
      await _pasang(tester, lebar, mal: _mal(8));
      expect(find.text('Hey, Budi'), findsOneWidget);
      expect(find.text('Mal di Surabaya'), findsOneWidget);
      expect(find.text('8 lokasi'), findsOneWidget);
      expect(find.textContaining('10:00 - 22:00'), findsWidgets);
      expect(find.text('Riwayat terakhir'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Teks diperbesar tidak meluapkan kartu', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await _pasang(tester, 375, mal: _mal(3));
    expect(tester.takeException(), isNull);
  });

  testWidgets('Tanpa kota: pemilih disembunyikan', (tester) async {
    await _pasang(tester, 375, mal: [
      {'nama': 'Mal A', 'alamat': 'Jalan A', 'slot_tersedia': 1},
    ]);
    expect(find.text('Mal Parkir'), findsOneWidget);
    expect(find.byTooltip('Pilih kota'), findsNothing);
    expect(find.text('Tutup'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Navbar menjadi solid setelah digulir', (tester) async {
    await _pasang(tester, 1280, mal: _mal(3));
    NavbarAtas navbar() => tester.widget(find.byType(NavbarAtas));
    expect(navbar().transparan, isTrue);
    await tester.drag(find.text('Hey, Budi'), const Offset(0, -200));
    await tester.pumpAndSettle();
    expect(navbar().transparan, isFalse);
  });

  testWidgets('Berputar ke kiri dari posisi awal, panah dan keyboard',
      (tester) async {
    await _pasang(tester, 1280, mal: _mal(8));
    await tester.ensureVisible(find.byType(CarouselMal));
    await tester.pumpAndSettle();
    final posisi = _posisiCarousel(tester);
    final awal = posisi.pixels;
    expect(awal, greaterThan(0));

    await tester.tap(find.byTooltip('Geser ke kiri'));
    await tester.pumpAndSettle();
    expect(posisi.pixels, awal - 400);
    // Kartu terakhir muncul di sisi kiri kartu pertama.
    expect(find.text('Mal 8'), findsOneWidget);

    // Seretan pendek kembali ke kartu semula, seretan jauh pindah satu kartu
    // dan tetap berhenti di tepi kartu.
    final mulai = posisi.pixels;
    await tester.drag(find.byType(KartuMal).at(1), const Offset(-80, 0),
        kind: PointerDeviceKind.mouse);
    await tester.pumpAndSettle();
    expect(posisi.pixels, closeTo(mulai, 0.5));
    await tester.drag(find.byType(KartuMal).at(1), const Offset(-300, 0),
        kind: PointerDeviceKind.mouse);
    await tester.pumpAndSettle();
    expect(posisi.pixels, closeTo(mulai + 400, 0.5));

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pumpAndSettle();
    expect(posisi.pixels, closeTo(mulai + 800, 0.5));
  });

  testWidgets('Menu navbar transparan berada di tengah', (tester) async {
    await _pasang(tester, 1280, mal: _mal(3));
    double tengahMenu() => (tester.getTopLeft(find.text('HOME')).dx +
            tester.getTopRight(find.text('PROFIL')).dx) /
        2;
    expect(tengahMenu(), closeTo(640, 2));
    await tester.drag(find.text('Hey, Budi'), const Offset(0, -200));
    await tester.pumpAndSettle();
    // Saat solid menu kembali menempel setelah kolom cari.
    final jarak = tester.getTopLeft(find.text('HOME')).dx -
        tester.getTopRight(find.byType(TextField).last).dx;
    expect(jarak, inInclusiveRange(24, 60));
  });

  testWidgets('Sedikit kartu: tidak berputar dan tanpa panah', (tester) async {
    await _pasang(tester, 1280, mal: _mal(2));
    expect(_posisiCarousel(tester).pixels, 0);
    expect(find.byType(KartuMal), findsNWidgets(2));
    expect(find.byTooltip('Geser ke kanan'), findsNothing);
  });

  testWidgets('Kolom cari navbar tetap lebar pada 768 sampai 1023',
      (tester) async {
    for (final lebar in [768.0, 900.0, 1023.0]) {
      _ukuran(tester, lebar);
      final cari = TextEditingController();
      addTearDown(cari.dispose);
      await tester.pumpWidget(MaterialApp(
        theme: buatTema(),
        home: Scaffold(
          body: NavbarAtas(
            cari: cari,
            nama: 'Nama Pengguna Yang Sangat Panjang',
            tab: 0,
            onTab: (_) {},
          ),
        ),
      ));
      expect(tester.getSize(find.byType(TextField)).width,
          greaterThan(150), reason: 'lebar $lebar');
      expect(tester.takeException(), isNull);
    }
  });
}
