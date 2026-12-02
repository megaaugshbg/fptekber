import 'package:flutter/material.dart';

import '../services/data_pemesanan.dart';
import '../services/pemesanan_service.dart';
import '../state/sesi_booking.dart';
import '../theme/app_theme.dart';
import '../widgets/komponen_checkin.dart';
import '../widgets/komponen_pemesanan.dart';
import '../widgets/markir_widgets.dart';
import 'check_out_berhasil_screen.dart';
import 'struk_screen.dart';

class CheckOutScreen extends StatefulWidget {
  const CheckOutScreen({
    super.key,
    required this.pemesanan,
    this.prosesCheckOut,
    this.muat,
    this.sekarang,
  });

  /// Pemesanan berstatus check_in.
  final Map<String, dynamic> pemesanan;

  /// Sumber data, aksi, dan jam; bawaan layanan asli (diganti saat uji).
  final Future<Map<String, dynamic>> Function(String kode)? prosesCheckOut;
  final Future<Map<String, dynamic>> Function(int id)? muat;
  final DateTime Function()? sekarang;

  @override
  State<CheckOutScreen> createState() => _CheckOutScreenState();
}

class _CheckOutScreenState extends State<CheckOutScreen> {
  bool _loading = false;
  String? _error;
  bool _sudahCheckOut = false;
  bool _bisaUlang = false;

  /// Kode booking dikirim otomatis (isi QR).
  String get _kode => kodePesanan(widget.pemesanan);

  Future<void> _konfirmasi() async {
    setState(() {
      _loading = true;
      _error = null;
      _sudahCheckOut = false;
      _bisaUlang = false;
    });
    try {
      final svc = PemesananService();
      final hasil = await (widget.prosesCheckOut ?? svc.checkOut)(_kode);
      final id = ((hasil['id'] ?? widget.pemesanan['id']) as num).toInt();
      // Ambil data lengkap (join lokasi/slot/pembayaran); jika gagal pakai hasil RPC.
      Map<String, dynamic> data;
      try {
        data = await (widget.muat ?? svc.detail)(id);
      } catch (_) {
        data = {...widget.pemesanan, ...hasil};
      }
      strukTerakhir.value = data;
      segarkanData();
      if (!mounted) return;
      await Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => CheckOutBerhasilScreen(data: data)),
      );
    } catch (e) {
      if (!mounted) return;
      final pesan = PemesananService.pesanError(e);
      setState(() {
        _error = pesan;
        _sudahCheckOut = pesan.toLowerCase().contains('sudah check-out');
        _bisaUlang = PemesananService.errorKoneksi(e);
        _loading = false;
      });
    }
  }

  /// Cari struk booking yang sudah check-out (sesi ini, lalu riwayat).
  Future<void> _lihatStruk() async {
    Map<String, dynamic>? data;
    final terakhir = strukTerakhir.value;
    if (terakhir != null && kodePesanan(terakhir) == _kode) data = terakhir;
    if (data == null) {
      try {
        final semua = await PemesananService().riwayat();
        for (final r in semua) {
          if (kodePesanan(r) == _kode && r['status'] == 'selesai') {
            data = r;
            break;
          }
        }
      } catch (_) {}
    }
    if (!mounted) return;
    if (data == null) {
      pesanSnack(context, 'Struk untuk kode ini tidak ditemukan.');
      return;
    }
    final struk = data;
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => StrukScreen(data: struk)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.pemesanan;
    return KerangkaLayarBooking(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const TombolKembali('Kembali ke booking aktif'),
          const SizedBox(height: 4),
          const JudulLayar('Check-out',
              'Tunjukkan QR booking di gerbang keluar untuk menyelesaikan parkir.'),
          if (_error != null) ...[
            BannerPesan(_error!),
            if (_sudahCheckOut)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                  onPressed: _lihatStruk,
                  child: const Text('Lihat struk'),
                ),
              ),
            const SizedBox(height: 20),
          ],
          KartuSlotRingkas(
            slot: kodeSlotDari(p),
            judul: namaLokasiDari(p),
            sub: '${tipeSlotDari(p)} · masuk ${tampilWib(waktuCheckIn(p))}',
          ),
          const SizedBox(height: 20),
          BatasWaktuParkir(pemesanan: p, sekarang: widget.sekarang),
          const SizedBox(height: 20),
          KartuQr(
            kode: _kode,
            judul: 'QR Code check-out',
            ket: 'Arahkan QR ini ke pemindai di gerbang keluar.',
          ),
          const SizedBox(height: 20),
          KartuPutih(
            child: ElevatedButton(
              onPressed: _loading ? null : _konfirmasi,
              child: _loading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: AppColors.primer,
                      ),
                    )
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.qr_code_scanner_rounded, size: 20),
                        const SizedBox(width: 8),
                        Text(_bisaUlang ? 'Coba lagi' : 'Konfirmasi'),
                      ],
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
