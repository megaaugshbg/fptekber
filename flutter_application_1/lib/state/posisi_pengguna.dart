import 'package:flutter/foundation.dart';

import '../services/lokasi_pengguna.dart';

/// Posisi pengguna terakhir. Hanya di memori, hilang saat aplikasi ditutup.
final ValueNotifier<Posisi?> posisiPengguna = ValueNotifier<Posisi?>(null);

/// Izin lokasi diminta otomatis sekali saja selama aplikasi berjalan.
/// Kalau ditolak, tidak ditanya lagi; tombol "Gunakan lokasi saya" dan chip
/// "Terdekat" tetap bisa meminta ulang.
bool lokasiOtomatisDiminta = false;