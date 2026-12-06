import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:geolocator/geolocator.dart';

/// Posisi pengguna, dibulatkan 3 desimal (sekitar 100 m) seperti di PPPL.
typedef Posisi = ({double lat, double lng});

enum AlasanGagalLokasi { tidakDidukung, gpsMati, ditolak, tidakTerbaca }

class LokasiGagal implements Exception {
  const LokasiGagal(this.alasan);

  final AlasanGagalLokasi alasan;

  String get pesan => switch (alasan) {
        AlasanGagalLokasi.tidakDidukung => kIsWeb
            ? 'Browser tidak mendukung lokasi.'
            : 'Perangkat tidak mendukung lokasi.',
        AlasanGagalLokasi.gpsMati =>
          'GPS perangkat mati. Nyalakan GPS lalu coba lagi.',
        AlasanGagalLokasi.ditolak => kIsWeb
            ? 'Izin lokasi ditolak. Aktifkan di pengaturan browser untuk melihat jarak.'
            : 'Izin lokasi ditolak. Aktifkan di pengaturan aplikasi untuk melihat jarak.',
        AlasanGagalLokasi.tidakTerbaca =>
          'Lokasimu belum bisa dibaca. Coba lagi beberapa saat.',
      };
}

double _bulat(double v) => (v * 1000).round() / 1000;

/// Minta izin bila perlu, lalu baca posisi sekarang (batas 10 detik).
/// Melempar [LokasiGagal] bila tidak berhasil.
Future<Posisi> ambilPosisiPengguna() async {
  try {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw LokasiGagal(kIsWeb
          ? AlasanGagalLokasi.tidakDidukung
          : AlasanGagalLokasi.gpsMati);
    }

    var izin = await Geolocator.checkPermission();
    if (izin == LocationPermission.denied) {
      izin = await Geolocator.requestPermission();
    }
    if (izin == LocationPermission.denied ||
        izin == LocationPermission.deniedForever) {
      throw const LokasiGagal(AlasanGagalLokasi.ditolak);
    }

    final p = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.medium,
        timeLimit: Duration(seconds: 10),
      ),
    );
    return (lat: _bulat(p.latitude), lng: _bulat(p.longitude));
  } on LokasiGagal {
    rethrow;
  } on PermissionDeniedException {
    throw const LokasiGagal(AlasanGagalLokasi.ditolak);
  } on LocationServiceDisabledException {
    throw const LokasiGagal(AlasanGagalLokasi.gpsMati);
  } catch (_) {
    throw const LokasiGagal(AlasanGagalLokasi.tidakTerbaca);
  }
}