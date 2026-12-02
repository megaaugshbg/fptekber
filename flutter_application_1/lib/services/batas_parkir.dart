/// Batas waktu parkir setelah check in (tanpa UI dan tanpa jaringan).
library;

import 'data_pemesanan.dart';

/// Lama parkir yang dibayar, minimal 1 jam.
int jamParkirDibayar(Map<String, dynamic> p) {
  final jam = durasiDibayar(p) ?? 1;
  return jam < 1 ? 1 : jam;
}

/// Waktu check in + jam yang dibayar. Null bila waktu masuk tidak diketahui.
DateTime? batasParkir(Map<String, dynamic> p) =>
    waktuCheckIn(p)?.add(Duration(hours: jamParkirDibayar(p)));

/// Sisa waktu parkir (tidak pernah negatif), null bila tidak diketahui.
Duration? sisaParkir(Map<String, dynamic> p, DateTime sekarang) {
  final batas = batasParkir(p);
  if (batas == null) return null;
  final sisa = batas.difference(sekarang);
  return sisa.isNegative ? Duration.zero : sisa;
}

/// "jj:mm:dd"; detik dibulatkan ke bawah.
String formatHitungMundurJam(Duration sisa) {
  final detik = sisa.isNegative ? 0 : sisa.inSeconds;
  String dua(int n) => n.toString().padLeft(2, '0');
  return '${dua(detik ~/ 3600)}:${dua(detik % 3600 ~/ 60)}:${dua(detik % 60)}';
}

/// Pesan di bawah hitung mundur; kosong bila masih lega.
String pesanBatasParkir(Duration sisa) {
  if (sisa <= Duration.zero) {
    return 'Waktu parkir sudah habis. Segera lakukan check-out.';
  }
  if (sisa <= const Duration(minutes: 10)) {
    return 'Waktu hampir habis (kurang dari 10 menit).';
  }
  return '';
}
