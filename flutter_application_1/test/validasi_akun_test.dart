import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_application_1/services/validasi_akun.dart';

void main() {
  // Jam WIB yang diubah ke UTC (WIB = UTC + 7).
  String sapa(int jamWib, [int menit = 0]) => sapaanWib(
      DateTime.utc(2026, 3, 5, jamWib, menit)
          .subtract(const Duration(hours: 7)));

  test('sapaan mengikuti batas jam WIB', () {
    expect(sapa(0), 'Halo! Selamat pagi!');
    expect(sapa(10, 59), 'Halo! Selamat pagi!');
    expect(sapa(11), 'Halo! Selamat siang!');
    expect(sapa(14, 59), 'Halo! Selamat siang!');
    expect(sapa(15), 'Halo! Selamat sore!');
    expect(sapa(18, 59), 'Halo! Selamat sore!');
    expect(sapa(19), 'Halo! Selamat malam!');
  });

  test('gabung nama depan dan belakang', () {
    expect(gabungNama(' Budi ', ' Santoso '), 'Budi Santoso');
    expect(gabungNama('Budi', ''), 'Budi');
  });

  test('nomor HP 8 sampai 13 digit dan format kirim +62', () {
    expect(cekNoHp('81234567'), isNull);
    expect(cekNoHp('8123456789012'), isNull);
    expect(cekNoHp('8123456'), isNotNull);
    expect(cekNoHp('81234567890123'), isNotNull);
    expect(cekNoHp('+6281234567'), isNotNull);
    expect(formatNoHp('81234567890'), '+6281234567890');
    expect(formatNoHp('081234567890'), '+6281234567890');
  });

  test('password baru minimal 8 dan harus cocok', () {
    expect(cekPasswordBaru('1234567'), 'Password minimal 8 karakter.');
    expect(cekPasswordBaru('12345678'), isNull);
    expect(cekPasswordMasuk('123456'), isNull);
    expect(cekPasswordMasuk(''), 'Password wajib diisi.');
    expect(cekKonfirmasi('abc', 'abd'), 'Verifikasi password tidak cocok.');
    expect(cekKonfirmasi('abc', 'abc'), isNull);
  });

  test('field wajib lain', () {
    expect(cekEmail(''), 'Alamat email wajib diisi.');
    expect(cekEmail('budi'), 'Format email belum benar.');
    expect(cekEmail('budi@email.com'), isNull);
    expect(cekNamaDepan('  '), 'Nama depan wajib diisi.');
    expect(cekAlamat(''), 'Alamat wajib diisi.');
    expect(cekJenisKelamin(null), 'Jenis kelamin wajib dipilih.');
    expect(cekJenisKelamin('perempuan'), isNull);
  });

  test('foto mal berdasarkan nama lokasi', () {
    expect(fotoMal('Parkir City of Tomorrow'), 'assets/images/mal/CITO.jpg');
    expect(fotoMal('Parkir Ciputra World'),
        'assets/images/mal/CiputraWorld.jpg');
    expect(fotoMal('Lain'), 'assets/images/mal/default.png');
  });
}
