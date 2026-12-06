/// Fungsi murni untuk Beranda (tanpa UI). Semua kolom opsional dibaca aman:
/// boleh null atau tidak ada sama sekali.
library;

import 'dart:math';

import 'format_pemesanan.dart';
import 'validasi_akun.dart';

/// Kota yang dikenali bila hanya tersedia kolom alamat.
const kotaDikenal = [
  'Bandung',
  'Bogor',
  'Jakarta',
  'Malang',
  'Surabaya',
  'Yogyakarta',
];

/// Pilihan untuk lokasi yang kotanya tidak diketahui.
const kotaLainnya = 'Lainnya';

String _teks(Object? v) => v is String ? v.trim() : '';

/// Huruf kecil tanpa spasi, dipakai sebagai nama berkas foto kota.
String slugKota(String kota) => kota.toLowerCase().replaceAll(RegExp(r'\s+'), '');

/// Kota satu lokasi: kolom `kota`, kalau kosong dicari di `alamat`.
String? kotaDari(Map<String, dynamic> lokasi) {
  final kolom = _teks(lokasi['kota']);
  if (kolom.isNotEmpty) {
    for (final k in kotaDikenal) {
      if (k.toLowerCase() == kolom.toLowerCase()) return k;
    }
    return kolom;
  }
  // Nama kota di alamat ada di bagian belakang, jadi ambil yang paling akhir
  // ("Jl. Bandung No. 1, Malang" adalah Malang).
  final alamat = _teks(lokasi['alamat']).toLowerCase();
  String? hasil;
  var posisi = -1;
  for (final k in kotaDikenal) {
    final cocok = RegExp('\\b${k.toLowerCase()}\\b').allMatches(alamat);
    if (cocok.isNotEmpty && cocok.last.start > posisi) {
      posisi = cocok.last.start;
      hasil = k;
    }
  }
  return hasil;
}

/// Isi pemilih kota, urut abjad. Kosong bila tidak ada kota sama sekali.
List<String> daftarKota(List<Map<String, dynamic>> lokasi) {
  final kota = <String>{};
  var adaTanpaKota = false;
  for (final l in lokasi) {
    final k = kotaDari(l);
    if (k == null) {
      adaTanpaKota = true;
    } else {
      kota.add(k);
    }
  }
  if (kota.isEmpty) return const [];
  return [...kota.toList()..sort(), if (adaTanpaKota) kotaLainnya];
}

/// Kota yang ditampilkan: pilihan pengguna, lalu Surabaya, lalu yang pertama.
String? kotaAktif(List<String> kota, String? pilihan) {
  if (kota.isEmpty) return null;
  if (pilihan != null && kota.contains(pilihan)) return pilihan;
  return kota.contains('Surabaya') ? 'Surabaya' : kota.first;
}

/// [kota] null berarti tidak disaring.
List<Map<String, dynamic>> saringKota(
  List<Map<String, dynamic>> lokasi,
  String? kota,
) {
  if (kota == null) return lokasi;
  return lokasi.where((l) => (kotaDari(l) ?? kotaLainnya) == kota).toList();
}

/// Kata pertama dari nama pengguna, atau teks kosong.
String namaDepan(String? nama) {
  final n = nama?.trim() ?? '';
  return n.isEmpty ? '' : n.split(RegExp(r'\s+')).first;
}

/// Kecamatan atau area; kalau tidak ada, alamat.
String areaDari(Map<String, dynamic> lokasi) {
  for (final kolom in ['kecamatan', 'area', 'alamat']) {
    final v = _teks(lokasi[kolom]);
    if (v.isNotEmpty) return v;
  }
  return '';
}

/// "10:00" atau "10:00:00" menjadi menit sejak tengah malam.
int? _menit(Object? v) {
  final m = RegExp(r'^(\d{1,2})[:.](\d{2})').firstMatch(_teks(v));
  if (m == null) return null;
  final jam = int.parse(m.group(1)!);
  final menit = int.parse(m.group(2)!);
  if (jam > 24 || menit > 59) return null;
  return jam * 60 + menit;
}

String _jam(int menit) => '${(menit ~/ 60).toString().padLeft(2, '0')}:'
    '${(menit % 60).toString().padLeft(2, '0')}';

/// "10:00 - 22:00", hanya bila jam buka dan jam tutup ada.
String? jamOperasional(Map<String, dynamic> lokasi) {
  final buka = _menit(lokasi['jam_buka']);
  final tutup = _menit(lokasi['jam_tutup']);
  if (buka == null || tutup == null) return null;
  return '${_jam(buka)} - ${_jam(tutup)}';
}

/// Hanya untuk tampilan. Kolom `buka` = false berarti ditutup manual; selain
/// itu mengikuti jam (WIB). Tanpa data dianggap buka. Jam buka sama dengan jam
/// tutup berarti 24 jam.
bool sedangTutup(Map<String, dynamic> lokasi, DateTime sekarang) {
  if (lokasi['buka'] == false) return true;
  final buka = _menit(lokasi['jam_buka']);
  final tutup = _menit(lokasi['jam_tutup']);
  if (buka == null || tutup == null || buka == tutup) return false;
  final w = keWib(sekarang);
  final kini = w.hour * 60 + w.minute;
  final terbuka = buka < tutup
      ? kini >= buka && kini < tutup
      : kini >= buka || kini < tutup;
  return !terbuka;
}

/// "Buka pukul 10:00" atau "Ditutup sementara"; null bila tidak tutup.
String? keteranganTutup(Map<String, dynamic> lokasi, DateTime sekarang) {
  if (!sedangTutup(lokasi, sekarang)) return null;
  final buka = _menit(lokasi['jam_buka']);
  return lokasi['buka'] == false || buka == null
      ? 'Ditutup sementara'
      : 'Buka pukul ${_jam(buka)}';
}

/// Yang buka lebih dulu, lalu urut nama.
List<Map<String, dynamic>> urutkanMal(
  List<Map<String, dynamic>> lokasi,
  DateTime sekarang,
) {
  String kunci(Map<String, dynamic> l) =>
      '${sedangTutup(l, sekarang) ? 1 : 0}'
      '${_teks(l['nama']).toLowerCase()}';
  return [...lokasi]..sort((a, b) => kunci(a).compareTo(kunci(b)));
}

/// Alamat internet dari kolom `foto`, atau aset bernama sama.
/// Null bila kolomnya kosong atau bukan gambar.
String? fotoDariKolom(Object? nilai) {
  final v = _teks(nilai);
  if (v.isEmpty) return null;
  final uri = Uri.tryParse(v);
  if (uri != null &&
      (uri.scheme == 'http' || uri.scheme == 'https') &&
      uri.host.isNotEmpty) {
    return v;
  }
  final berkas = v.split(RegExp(r'[/\\]')).last;
  if (!RegExp(r'\.(jpe?g|png|webp)$', caseSensitive: false).hasMatch(berkas)) {
    return null;
  }
  return 'assets/images/mal/$berkas';
}

/// Foto satu lokasi: kolom `foto` bila valid, kalau tidak menurut nama.
String fotoLokasi(Map<String, dynamic> lokasi) =>
    fotoDariKolom(lokasi['foto']) ?? fotoMal(_teks(lokasi['nama']));

/// Lebar kartu mal menurut lebar layar.
double lebarKartuMal(double lebarLayar) {
  final dasar = lebarLayar >= 1024
      ? 384.0
      : lebarLayar >= 768
          ? 352.0
          : 320.0;
  final batas = lebarLayar - 48;
  return batas < dasar ? batas : dasar;
}

/// Carousel berputar bila kartunya minimal dua dan satu set (kartu beserta
/// jaraknya) setidaknya selebar layar ditambah satu kartu.
bool modeBerputar({
  required int jumlah,
  required double lebarKartu,
  required double jarak,
  required double lebarTampil,
}) {
  final langkah = lebarKartu + jarak;
  return jumlah >= 2 && jumlah * langkah >= lebarTampil + langkah;
}

// ------------------------------------------------------------ lokasi GPS

/// Jarak garis lurus dua titik di permukaan bumi (km), rumus haversine.
double jarakKm(double lat1, double lng1, double lat2, double lng2) {
  const r = 6371.0;
  double rad(double d) => d * pi / 180;
  final dLat = rad(lat2 - lat1);
  final dLng = rad(lng2 - lng1);
  final a = sin(dLat / 2) * sin(dLat / 2) +
      cos(rad(lat1)) * cos(rad(lat2)) * sin(dLng / 2) * sin(dLng / 2);
  return r * 2 * atan2(sqrt(a), sqrt(1 - a));
}

double? _angka(Object? v) => v is num ? v.toDouble() : null;

/// Jarak satu lokasi dari posisi (km); null bila koordinatnya kosong.
double? jarakDari(Map<String, dynamic> lokasi, double lat, double lng) {
  final la = _angka(lokasi['latitude']);
  final lo = _angka(lokasi['longitude']);
  if (la == null || lo == null) return null;
  return jarakKm(lat, lng, la, lo);
}

/// Kota milik lokasi terdekat dari posisi; null bila tidak ada koordinat.
String? kotaTerdekat(
  List<Map<String, dynamic>> lokasi,
  double lat,
  double lng,
) {
  String? hasil;
  var terdekat = double.infinity;
  for (final l in lokasi) {
    final j = jarakDari(l, lat, lng);
    if (j != null && j < terdekat) {
      terdekat = j;
      hasil = kotaDari(l) ?? kotaLainnya;
    }
  }
  return hasil;
}

/// Salinan lokasi yang diberi kolom `jarak_km` (null bila tanpa koordinat).
List<Map<String, dynamic>> beriJarak(
  List<Map<String, dynamic>> lokasi,
  double lat,
  double lng,
) =>
    [
      for (final l in lokasi) {...l, 'jarak_km': jarakDari(l, lat, lng)},
    ];

/// Urut dari yang terdekat; lokasi tanpa jarak di akhir.
List<Map<String, dynamic>> urutkanJarak(List<Map<String, dynamic>> lokasi) {
  double j(Map<String, dynamic> l) =>
      (l['jarak_km'] as double?) ?? double.infinity;
  return [...lokasi]..sort((a, b) => j(a).compareTo(j(b)));
}
