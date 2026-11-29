/// Fungsi murni untuk Landing, Login, dan Registrasi (tanpa UI).
library;

import 'format_pemesanan.dart';

/// Sapaan menurut jam WIB (UTC+7), tidak bergantung zona perangkat.
String sapaanWib(DateTime waktu) {
  final jam = keWib(waktu).hour;
  final bagian = jam < 11
      ? 'pagi'
      : jam < 15
          ? 'siang'
          : jam < 19
              ? 'sore'
              : 'malam';
  return 'Halo! Selamat $bagian!';
}

/// Gabungkan nama depan dan belakang (belakang boleh kosong).
String gabungNama(String depan, String belakang) =>
    '${depan.trim()} ${belakang.trim()}'.trim();

/// Nomor tanpa +62 menjadi format kirim +62..., nol di depan dibuang.
String formatNoHp(String input) =>
    '+62${input.trim().replaceFirst(RegExp(r'^0+'), '')}';

bool _kosong(String? v) => v == null || v.trim().isEmpty;

String? cekNamaDepan(String? v) {
  if (_kosong(v)) return 'Nama depan wajib diisi.';
  if (v!.trim().length > 100) return 'Nama depan maksimal 100 karakter.';
  return null;
}

String? cekNamaBelakang(String? v) => (v != null && v.trim().length > 100)
    ? 'Nama belakang maksimal 100 karakter.'
    : null;

String? cekAlamat(String? v) {
  if (_kosong(v)) return 'Alamat wajib diisi.';
  if (v!.trim().length > 255) return 'Alamat maksimal 255 karakter.';
  return null;
}

String? cekJenisKelamin(String? v) => (v == 'laki-laki' || v == 'perempuan')
    ? null
    : 'Jenis kelamin wajib dipilih.';

String? cekNoHp(String? v) {
  if (_kosong(v)) return 'Nomor HP wajib diisi.';
  return RegExp(r'^\d{8,13}$').hasMatch(v!.trim())
      ? null
      : 'Nomor HP diisi tanpa +62, contoh: 81234567890.';
}

String? cekEmail(String? v) {
  if (_kosong(v)) return 'Alamat email wajib diisi.';
  return RegExp(r'^[\w.+-]+@[\w-]+(\.[\w-]+)+$').hasMatch(v!.trim())
      ? null
      : 'Format email belum benar.';
}

/// Login: password hanya wajib diisi (akun lama boleh lebih pendek).
String? cekPasswordMasuk(String? v) =>
    (v == null || v.isEmpty) ? 'Password wajib diisi.' : null;

String? cekPasswordBaru(String? v) {
  if (v == null || v.isEmpty) return 'Password wajib diisi.';
  return v.length < 8 ? 'Password minimal 8 karakter.' : null;
}

String? cekKonfirmasi(String? v, String password) =>
    v == password ? null : 'Verifikasi password tidak cocok.';

/// Foto bawaan menurut nama lokasi (berkas di assets/images/mal/).
const _fotoBawaan = {
  'Parkir Tunjungan Plaza': 'TunjunganPlaza.jpg',
  'Parkir Mall Galaxy': 'GalaxyMall.jpg',
  'Parkir Pakuwon Mall': 'PakuwonMall.jpg',
  'Parkir Grand City': 'GrandCity.jpg',
  'Parkir Ciputra World': 'CiputraWorld.jpg',
  'Parkir Royal Plaza': 'RoyalPlaza.jpg',
  'Parkir City of Tomorrow': 'CITO.jpg',
  'Parkir East Coast Center': 'EastCoast.jpg',
  // Jakarta
  'Parkir Senayan City': 'SenCy.jpg',
  'Parkir Lippo Mall Puri': 'LippoMallPuri.jpg',
  'Parkir Grand Indonesia': 'GrandIndonesia.jpg',
  // Bogor
  'Parkir AEON Mall Sentul City': 'AeonMallSentul.jpg',
  'Parkir Botani Square': 'BotaniSquare.jpg',
  // Bandung (ekstensi huruf besar harus persis sama)
  'Parkir Paris Van Java': 'ParisVanJava.JPG',
  'Parkir Trans Studio Mall': 'TSMBandung.jpg',
  // Yogyakarta
  'Parkir Malioboro Mall': 'MalioboroMall.jpg',
  'Parkir Jogja City Mall': 'JCM.jpg',
  // Malang
  'Parkir Malang Town Square': 'Matos.jpg',
  'Parkir Mall Olympic Garden': 'OlympicGarden.jpg',
};

/// Cadangan untuk penulisan nama lain dari mal Surabaya.
const _kataKunciFoto = {
  'tunjungan': 'TunjunganPlaza.jpg',
  'galaxy': 'GalaxyMall.jpg',
  'pakuwon': 'PakuwonMall.jpg',
  'grand city': 'GrandCity.jpg',
  'ciputra': 'CiputraWorld.jpg',
  'royal': 'RoyalPlaza.jpg',
  'city of tomorrow': 'CITO.jpg',
  'cito': 'CITO.jpg',
  'east coast': 'EastCoast.jpg',
};

/// Huruf kecil, spasi ganda dirapikan, awalan "parkir" diabaikan.
String _rapikanNama(String nama) => nama
    .toLowerCase()
    .trim()
    .replaceAll(RegExp(r'\s+'), ' ')
    .replaceFirst(RegExp(r'^parkir '), '');

/// Foto mal di assets berdasarkan nama lokasi.
String fotoMal(String nama) {
  final n = _rapikanNama(nama);
  for (final e in _fotoBawaan.entries) {
    if (_rapikanNama(e.key) == n) return 'assets/images/mal/${e.value}';
  }
  for (final e in _kataKunciFoto.entries) {
    if (n.contains(e.key)) return 'assets/images/mal/${e.value}';
  }
  return 'assets/images/mal/default.png';
}
