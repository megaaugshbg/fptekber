/// Fungsi murni untuk batas waktu pembayaran (tanpa UI dan tanpa jaringan).
library;

import 'data_pemesanan.dart';
import 'format_pemesanan.dart';

/// Lama waktu membayar sejak pesanan dibuat.
const int batasBayarMenit = 5;

/// Waktu terakhir boleh membayar: created_at + [batasBayarMenit].
/// Null bila waktu pesan tidak diketahui.
DateTime? batasBayar(Map<String, dynamic> p) =>
    waktuDipesan(p)?.add(const Duration(minutes: batasBayarMenit));

/// Sisa waktu membayar (tidak pernah negatif), null bila tidak diketahui.
Duration? sisaBayar(Map<String, dynamic> p, DateTime sekarang) {
  final batas = batasBayar(p);
  if (batas == null) return null;
  final sisa = batas.difference(sekarang);
  return sisa.isNegative ? Duration.zero : sisa;
}

/// Tepat di batas sudah dianggap lewat. Tanpa waktu pesan dianggap belum.
bool lewatBatasBayar(Map<String, dynamic> p, DateTime sekarang) =>
    sisaBayar(p, sekarang) == Duration.zero;

/// "mm:ss"; detik dibulatkan ke atas, jadi 00:00 hanya saat benar-benar habis.
String formatHitungMundur(Duration sisa) {
  final detik = sisa.isNegative ? 0 : (sisa.inMilliseconds + 999) ~/ 1000;
  String dua(int n) => n.toString().padLeft(2, '0');
  return '${dua(detik ~/ 60)}:${dua(detik % 60)}';
}

/// "HH:MM WIB", apa pun zona waktu perangkat.
String jamWib(DateTime t) {
  final w = keWib(t);
  String dua(int n) => n.toString().padLeft(2, '0');
  return '${dua(w.hour)}:${dua(w.minute)} WIB';
}

/// Id pesanan yang belum dibayar dan sudah lewat batas.
List<int> idPerluDibatalkan(
  List<Map<String, dynamic>> daftar,
  DateTime sekarang,
) =>
    [
      for (final p in daftar)
        if (p['status'] == 'menunggu_bayar' && lewatBatasBayar(p, sekarang))
          (p['id'] as num).toInt(),
    ];
