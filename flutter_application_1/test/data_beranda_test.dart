import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_application_1/services/data_beranda.dart';
import 'package:flutter_application_1/services/validasi_akun.dart';

void main() {
  test('slug kota huruf kecil tanpa spasi', () {
    expect(slugKota('Surabaya'), 'surabaya');
    expect(slugKota(' Jakarta  Selatan '), 'jakartaselatan');
  });

  test('kota dari kolom, lalu dari alamat', () {
    expect(kotaDari({'kota': 'malang'}), 'Malang');
    expect(kotaDari({'alamat': 'Jl. Ahmad Yani, SURABAYA'}), 'Surabaya');
    expect(kotaDari({'alamat': 'Jl. Bandung No. 1, Malang'}), 'Malang');
    expect(kotaDari({'kota': null, 'alamat': 'Jl. Mawar 1'}), isNull);
    expect(kotaDari({}), isNull);
  });

  test('pilihan kota dan penyaringan', () {
    final data = [
      {'kota': 'Surabaya'},
      {'kota': 'Malang'},
      {'alamat': 'Jl. Mawar 1'},
    ];
    final kota = daftarKota(data);
    expect(kota, ['Malang', 'Surabaya', kotaLainnya]);
    expect(kotaAktif(kota, null), 'Surabaya');
    expect(kotaAktif(kota, 'Malang'), 'Malang');
    expect(kotaAktif(const [], 'Malang'), isNull);
    expect(saringKota(data, kotaLainnya), [data[2]]);
    expect(saringKota(data, null), data);
    expect(daftarKota([{'alamat': 'Jl. Mawar 1'}]), isEmpty);
  });

  test('nama depan adalah kata pertama', () {
    expect(namaDepan('  Budi   Santoso '), 'Budi');
    expect(namaDepan(''), '');
    expect(namaDepan(null), '');
  });

  test('nama lokasi lengkap ke foto', () {
    String foto(String n) => fotoMal(n).split('/').last;
    expect(foto('Parkir Mall Galaxy'), 'GalaxyMall.jpg');
    expect(foto('parkir  paris van JAVA'), 'ParisVanJava.JPG');
    expect(foto('Parkir AEON Mall Sentul City'), 'AeonMallSentul.jpg');
    expect(foto('Grand Indonesia'), 'GrandIndonesia.jpg');
    expect(foto('Parkir Mall Olympic Garden'), 'OlympicGarden.jpg');
  });

  test('semua foto di peta tersedia sebagai aset', () {
    for (final nama in [
      'Tunjungan Plaza', 'Mall Galaxy', 'Pakuwon Mall', 'Grand City',
      'Ciputra World', 'Royal Plaza', 'City of Tomorrow',
      'East Coast Center', 'Senayan City', 'Lippo Mall Puri',
      'Grand Indonesia', 'AEON Mall Sentul City', 'Botani Square',
      'Paris Van Java', 'Trans Studio Mall', 'Malioboro Mall',
      'Jogja City Mall', 'Malang Town Square', 'Mall Olympic Garden',
    ]) {
      final jalur = fotoMal('Parkir $nama');
      expect(jalur, isNot(endsWith('default.png')), reason: nama);
      expect(File(jalur).existsSync(), isTrue, reason: jalur);
    }
    for (final kota in kotaDikenal) {
      expect(File('assets/images/kota/${slugKota(kota)}.jpg').existsSync(),
          isTrue, reason: kota);
    }
  });

  test('nama ke foto tanpa peduli huruf besar dan spasi ganda', () {
    expect(fotoMal('GRAND   CITY Mall'), 'assets/images/mal/GrandCity.jpg');
    expect(fotoMal('city  of   tomorrow'), 'assets/images/mal/CITO.jpg');
    expect(fotoMal('Mal Baru'), 'assets/images/mal/default.png');
  });

  test('kolom foto diutamakan bila valid', () {
    String foto(Object? v) => fotoLokasi({'nama': 'Royal Plaza', 'foto': v});
    expect(foto('CITO.jpg'), 'assets/images/mal/CITO.jpg');
    expect(foto('images/mal/CITO.jpg'), 'assets/images/mal/CITO.jpg');
    expect(foto('https://contoh.id/a.jpg'), 'https://contoh.id/a.jpg');
    for (final salah in [null, '', 'tanpa-ekstensi', 12]) {
      expect(foto(salah), 'assets/images/mal/RoyalPlaza.jpg');
    }
  });

  test('area: kecamatan, area, lalu alamat', () {
    expect(areaDari({'kecamatan': 'Genteng', 'area': 'Pusat'}), 'Genteng');
    expect(areaDari({'area': 'Pusat', 'alamat': 'Jl. A'}), 'Pusat');
    expect(areaDari({'alamat': 'Jl. A'}), 'Jl. A');
    expect(areaDari({}), '');
  });

  test('jam hanya tampil bila buka dan tutup ada', () {
    expect(jamOperasional({'jam_buka': '10:00:00', 'jam_tutup': '22:00'}),
        '10:00 - 22:00');
    expect(jamOperasional({'jam_buka': '10:00'}), isNull);
    expect(jamOperasional({}), isNull);
  });

  test('tutup dari kolom buka atau jam WIB', () {
    // 05.00 UTC = 12.00 WIB, 16.00 UTC = 23.00 WIB.
    final siang = DateTime.utc(2026, 3, 5, 5);
    final malam = DateTime.utc(2026, 3, 5, 16);
    const jam = {'jam_buka': '10:00', 'jam_tutup': '22:00'};
    expect(sedangTutup(jam, siang), isFalse);
    expect(sedangTutup(jam, malam), isTrue);
    expect(sedangTutup({...jam, 'buka': true}, malam), isTrue);
    expect(sedangTutup({}, malam), isFalse);
    expect(keteranganTutup(jam, malam), 'Buka pukul 10:00');
    expect(keteranganTutup({'buka': false}, siang), 'Ditutup sementara');
    expect(keteranganTutup(jam, siang), isNull);
  });

  test('yang buka lebih dulu, lalu urut nama', () {
    final hasil = urutkanMal([
      {'nama': 'A', 'buka': false},
      {'nama': 'c'},
      {'nama': 'B'},
    ], DateTime.utc(2026, 3, 5, 5));
    expect([for (final l in hasil) l['nama']], ['B', 'c', 'A']);
  });

  test('lebar kartu mengikuti layar', () {
    expect(lebarKartuMal(320), 272);
    expect(lebarKartuMal(375), 320);
    expect(lebarKartuMal(768), 352);
    expect(lebarKartuMal(1280), 384);
  });

  test('keputusan mode berputar', () {
    bool putar(int n, double tampil) => modeBerputar(
        jumlah: n, lebarKartu: 384, jarak: 16, lebarTampil: tampil);
    expect(putar(1, 0), isFalse);
    expect(putar(2, 375), isTrue);
    expect(putar(2, 401), isFalse);
    expect(putar(4, 1280), isFalse); // 1600 kurang dari 1680
    expect(putar(5, 1280), isTrue);
  });
}
