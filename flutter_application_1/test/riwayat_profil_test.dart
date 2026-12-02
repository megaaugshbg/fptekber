import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_application_1/services/data_profil.dart';
import 'package:flutter_application_1/services/paginasi.dart';

void main() {
  group('paginasi riwayat', () {
    test('jumlah halaman dibulatkan ke atas, minimal 1', () {
      expect(jumlahHalaman(0, 10), 1);
      expect(jumlahHalaman(10, 10), 1);
      expect(jumlahHalaman(11, 10), 2);
      expect(jumlahHalaman(35, 10), 4);
    });

    test('teks halaman', () {
      expect(teksHalaman(0, 35, 10), 'Halaman 1 dari 4');
      expect(teksHalaman(3, 35, 10), 'Halaman 4 dari 4');
      expect(teksHalaman(0, 0, 10), 'Halaman 1 dari 1');
    });

    test('Sebelumnya nonaktif di halaman 1, Berikutnya di halaman terakhir',
        () {
      expect(adaSebelumnya(0), isFalse);
      expect(adaSebelumnya(1), isTrue);
      expect(adaBerikutnya(0, 35, 10), isTrue);
      expect(adaBerikutnya(3, 35, 10), isFalse);
      expect(adaBerikutnya(0, 10, 10), isFalse);
    });
  });

  group('profil', () {
    test('teks halaman sama dengan PPPL', () {
      expect(judulProfil, 'Profil');
      expect(subProfil, 'Data akun.');
      expect(pesanProfilTersimpan, 'Profil berhasil disimpan.');
    });

    test('data dibaca dari kunci profiles, no_telp boleh kosong', () {
      final p = {'nama': ' Sari ', 'email': 'a@b.id', 'no_telp': null};
      expect(namaDariProfil(p), 'Sari');
      expect(emailDariProfil(p), 'a@b.id');
      expect(noTelpDariProfil(p), '');
      expect(tampilanProfil(noTelpDariProfil(p)), '-');
      expect(noTelpDariProfil({'no_telp': '+6281234567890'}), '+6281234567890');
      expect(namaDariProfil(null), '');
    });

    test('validasi nama', () {
      expect(cekNamaProfil(''), 'Nama wajib diisi.');
      expect(cekNamaProfil('   '), 'Nama wajib diisi.');
      expect(cekNamaProfil('a' * 101), 'Nama maksimal 100 karakter.');
      expect(cekNamaProfil('Sari'), isNull);
    });

    test('validasi nomor HP (boleh kosong)', () {
      expect(cekNoTelpProfil(''), isNull);
      expect(cekNoTelpProfil(null), isNull);
      expect(cekNoTelpProfil('+6281234567890'), isNull);
      expect(cekNoTelpProfil('081234567890'), isNull);
      expect(cekNoTelpProfil('12345'), 'Nomor HP tidak valid (8-15 digit).');
      expect(cekNoTelpProfil('08a1234567'), isNotNull);
    });

    test('payload simpan hanya berisi nama dan no_telp', () {
      final p = payloadSimpanProfil(nama: ' Sari ', noTelp: ' 0812345678 ');
      expect(p.keys.toSet(), {'nama', 'no_telp'});
      expect(p['nama'], 'Sari');
      expect(p['no_telp'], '0812345678');
    });

    test('nomor kosong dikirim null, kunci tetap no_telp', () {
      final p = payloadSimpanProfil(nama: 'Sari', noTelp: '  ');
      expect(p.containsKey('no_telp'), isTrue);
      expect(p['no_telp'], isNull);
      expect(p.containsKey('phone'), isFalse);
      expect(p.containsKey('telepon'), isFalse);
      expect(p.containsKey('email'), isFalse);
    });
  });
}
