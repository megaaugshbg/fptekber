import 'dart:async';
import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';
import 'batas_bayar.dart';
import 'paginasi.dart';
import 'supabase_config.dart';

/// Pemesanan + pembayaran, check-in, check-out.
/// Semua perubahan data lewat RPC (klien tidak boleh insert/update langsung).
class PemesananService {
  /// Join standar: slot, lokasi (nama, alamat, tarif), dan pembayaran.
  static const String _join =
      '*, slot(kode_slot, tipe, lokasi(nama, alamat, tarif_per_jam)), pembayaran(*)';

  /// Join untuk riwayat_pemesanan (tanpa pembayaran).
  static const String _joinRiwayat =
      '*, slot(kode_slot, tipe, lokasi(nama, alamat, tarif_per_jam))';

  static Future<void>? _pembersihan;

  /// Batalkan pesanan milik pengguna yang belum dibayar dan sudah lewat batas.
  /// Gagal diam-diam; panggilan yang bersamaan berbagi satu proses.
  Future<void> bersihkanLewatBatas() => _pembersihan ??= _bersihkan()
      .timeout(const Duration(seconds: 8))
      .catchError((Object _) {})
      .whenComplete(() => _pembersihan = null);

  Future<void> _bersihkan() async {
    final uid = supabase.auth.currentUser?.id;
    if (uid == null) return;
    final data = await supabase
        .from('pemesanan')
        .select('id, status, created_at')
        .eq('user_id', uid)
        .eq('status', 'menunggu_bayar');
    final daftar = List<Map<String, dynamic>>.from(data);
    for (final id in idPerluDibatalkan(daftar, DateTime.now())) {
      try {
        await batalkan(id);
      } catch (_) {
        // Sudah dibatalkan atau koneksi putus: dicoba lagi pada muat berikutnya.
      }
    }
  }

  /// CREATE - pesan slot. Mengembalikan pemesanan berstatus menunggu_bayar.
  Future<Map<String, dynamic>> pesan(int slotId) async {
    final res = await supabase.rpc('pesan', params: {'p_slot_id': slotId});
    return Map<String, dynamic>.from(res as Map);
  }

  /// READ - satu pemesanan aktif (menunggu_bayar / dibayar / check_in)
  /// milik user yang login, atau null kalau tidak ada.
  Future<Map<String, dynamic>?> pesananAktif() async {
    await bersihkanLewatBatas();
    return await supabase
        .from('pemesanan')
        .select(_join)
        .inFilter('status', ['menunggu_bayar', 'dibayar', 'check_in'])
        .order('created_at', ascending: false)
        .limit(1)
        .maybeSingle();
  }

  /// READ - riwayat pemesanan milik user yang login, terbaru di atas.
  Future<List<Map<String, dynamic>>> riwayat() async {
    final data = await supabase
        .from('pemesanan')
        .select(_join)
        .order('created_at', ascending: false);
    return List<Map<String, dynamic>>.from(data);
  }

  /// READ - Riwayat Booking (selesai / dibatalkan), terbaru di atas,
  /// per halaman. [status] null = semua, atau 'selesai' / 'dibatalkan'.
  Future<List<Map<String, dynamic>>> daftarRiwayat({
    String? status,
    int halaman = 0,
    int perHalaman = 10,
  }) async {
    final hasil = await halamanRiwayat(
      status: status,
      halaman: halaman,
      perHalaman: perHalaman,
    );
    return hasil.data;
  }

  /// Seperti [daftarRiwayat], ditambah jumlah seluruh riwayat dengan filter
  /// yang sama (dihitung server, daftar tidak dimuat penuh).
  Future<({List<Map<String, dynamic>> data, int total})> halamanRiwayat({
    String? status,
    int halaman = 0,
    int perHalaman = 10,
  }) async {
    await bersihkanLewatBatas();
    final dari = halaman * perHalaman;
    if (status == 'selesai') return _halamanSelesai(dari, perHalaman);
    if (status == 'dibatalkan') return _halamanBatal(dari, perHalaman);
    // Semua: ambil dari + perHalaman baris teratas tiap tabel, lalu gabung.
    final hasil = await Future.wait([
      _halamanSelesai(0, dari + perHalaman),
      _halamanBatal(0, dari + perHalaman),
    ]);
    return (
      data: gabungHalaman(hasil[0].data, hasil[1].data, dari, perHalaman),
      total: hasil[0].total + hasil[1].total,
    );
  }

  /// Selesai dibaca dari tabel pemesanan.
  Future<({List<Map<String, dynamic>> data, int total})> _halamanSelesai(
      int dari, int jumlah) async {
    final res = await supabase
        .from('pemesanan')
        .select(_join)
        .eq('status', 'selesai')
        .order('id', ascending: false)
        .range(dari, dari + jumlah - 1)
        .count(CountOption.exact);
    return (data: List<Map<String, dynamic>>.from(res.data), total: res.count);
  }

  /// Dibatalkan dibaca dari tabel riwayat_pemesanan.
  Future<({List<Map<String, dynamic>> data, int total})> _halamanBatal(
      int dari, int jumlah) async {
    final res = await supabase
        .from('riwayat_pemesanan')
        .select(_joinRiwayat)
        .eq('status', 'dibatalkan')
        .order('id', ascending: false)
        .range(dari, dari + jumlah - 1)
        .count(CountOption.exact);
    return (data: List<Map<String, dynamic>>.from(res.data), total: res.count);
  }

  /// READ - detail satu pemesanan. Pesanan yang sudah dibatalkan tidak lagi
  /// ada di pemesanan, jadi dibaca dari riwayat_pemesanan.
  Future<Map<String, dynamic>> detail(int id) async {
    final p =
        await supabase.from('pemesanan').select(_join).eq('id', id).maybeSingle();
    if (p != null) return p;
    return await supabase
        .from('riwayat_pemesanan')
        .select(_joinRiwayat)
        .eq('id', id)
        .single();
  }

  /// UPDATE - ubah jadwal. Sebelum bayar boleh ubah mulai dan durasi,
  /// sesudah bayar hanya mulai. [mulai] harus waktu sebenarnya
  /// (kalau dari jam dinding WIB, ubah dulu dengan dariWib).
  Future<Map<String, dynamic>> ubahJadwal(
    int id,
    DateTime mulai, {
    int? durasi,
  }) async {
    final res = await supabase.rpc('ubah_jadwal', params: {
      'p_pemesanan_id': id,
      'p_mulai': mulai.toUtc().toIso8601String(),
      'p_durasi': ?durasi,
    });
    return Map<String, dynamic>.from(res as Map);
  }

  /// UPDATE - batalkan pesanan (hanya yang masih menunggu_bayar).
  Future<Map<String, dynamic>> batalkan(int id) async {
    final res = await supabase.rpc('batalkan', params: {'p_pemesanan_id': id});
    return Map<String, dynamic>.from(res as Map);
  }

  /// Bayar (simulasi). Harga flat = tarif lokasi (dihitung database).
  /// Status pemesanan jadi 'dibayar'.
  Future<Map<String, dynamic>> bayar(
    int id, {
    String metode = 'QRIS',
  }) async {
    final res = await supabase.rpc('bayar', params: {
      'p_pemesanan_id': id,
      'p_durasi': 1, // masih ada di database tapi diabaikan

      'p_metode': metode,
    });
    return Map<String, dynamic>.from(res as Map);
  }

  /// Check-in saat sampai di lokasi. Slot jadi 'terisi'.
  Future<Map<String, dynamic>> checkIn(int id) async {
    final res = await supabase.rpc('checkin', params: {'p_pemesanan_id': id});
    return Map<String, dynamic>.from(res as Map);
  }

  /// Check-out pakai kode booking hasil scan. total_biaya TIDAK berubah:
  /// sama dengan jumlah yang sudah dibayar.
  Future<Map<String, dynamic>> checkOut(String kodeBooking) async {
    final res = await supabase.rpc('checkout', params: {
      'p_kode_booking': kodeBooking,
    });
    return Map<String, dynamic>.from(res as Map);
  }

  /// Gagal karena koneksi (bukan karena data), jadi aman diulang.
  static bool errorKoneksi(Object e) =>
      e is SocketException ||
      e is TimeoutException ||
      e.runtimeType.toString() == 'ClientException';

  /// Pesan error untuk SnackBar. Pesan dari database sudah berbahasa Indonesia.
  static String pesanError(Object e) {
    if (e is PostgrestException) return e.message;
    if (errorKoneksi(e)) {
      return 'Koneksi terputus. Silakan coba lagi.';
    }
    if (e is ArgumentError) return e.message.toString();
    if (e is Exception) {
      return e.toString().replaceFirst('Exception: ', '');
    }
    return 'Terjadi kesalahan, coba lagi';
  }
}
