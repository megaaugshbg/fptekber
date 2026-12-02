import 'package:flutter/material.dart';

import '../services/data_pemesanan.dart';
import '../services/pemesanan_service.dart';
import '../state/sesi_booking.dart';
import '../widgets/komponen_checkin.dart';
import '../widgets/komponen_pemesanan.dart';
import '../widgets/markir_widgets.dart';
import 'check_in_berhasil_screen.dart';

class CheckInScreen extends StatefulWidget {
  const CheckInScreen({
    super.key,
    required this.pemesanan,
    this.prosesCheckIn,
    this.muat,
  });

  /// Pemesanan berstatus dibayar (hasil detail() atau pesananAktif()).
  final Map<String, dynamic> pemesanan;

  /// Sumber data dan aksi; bawaan layanan asli (diganti saat uji).
  final Future<void> Function(int id)? prosesCheckIn;
  final Future<Map<String, dynamic>> Function(int id)? muat;

  @override
  State<CheckInScreen> createState() => _CheckInScreenState();
}

class _CheckInScreenState extends State<CheckInScreen> {
  bool _loading = false;
  String? _error;

  int get _id => (widget.pemesanan['id'] as num).toInt();

  Future<void> _checkIn() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await (widget.prosesCheckIn ?? PemesananService().checkIn)(_id);
      segarkanData();
      if (!mounted) return;
      await Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => CheckInBerhasilScreen(id: _id, muat: widget.muat),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = PemesananService.pesanError(e);
        _loading = false;
      });
    }
  }

  /// Batal check in: kembali ke tab Booking dengan pesan singkat.
  void _batal() {
    final pesan = ScaffoldMessenger.of(context);
    kembaliKeKerangka(context, 1);
    pesan
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(
        content: Text(
            'Check in dibatalkan. Kamu bisa check in lagi saat sudah tiba di lokasi parkir.'),
        behavior: SnackBarBehavior.floating,
      ));
  }

  @override
  Widget build(BuildContext context) {
    return KerangkaLayarBooking(
      child: MuatPemesanan(
        id: _id,
        awal: widget.pemesanan,
        muat: widget.muat,
        builder: (context, p) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const TombolKembali('Kembali ke status pembayaran'),
            const SizedBox(height: 4),
            const JudulLayar('Check In',
                'Konfirmasi check in saat kamu sudah sampai di lokasi parkir.'),
            if (_error != null) ...[
              BannerPesan(_error!),
              const SizedBox(height: 20),
            ],
            KartuSlotRingkas(
              slot: kodeSlotDari(p),
              judul: namaLokasiDari(p),
              atas: 'Slot kamu',
              sub: '${tipeSlotDari(p)} · dibayar untuk ${durasiDibayar(p) ?? '-'} jam',
            ),
            const SizedBox(height: 20),
            KartuQr(
              kode: kodePesanan(p),
              judul: 'QR Code booking',
              ket: 'Tunjukkan QR ini jika diminta petugas saat masuk.',
            ),
            const SizedBox(height: 20),
            const Padding(
              padding: EdgeInsets.only(bottom: 12),
              child: Text('Detail booking',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
            ),
            KartuBaris(barisRincianPesanan(p)),
            const SizedBox(height: 20),
            TombolUtama(
              label: 'Konfirmasi Check In',
              loading: _loading,
              onPressed: _checkIn,
            ),
            const SizedBox(height: 12),
            TombolOutline(
              label: 'Batalkan Check In',
              onPressed: _loading ? null : _batal,
            ),
          ],
        ),
      ),
    );
  }
}
