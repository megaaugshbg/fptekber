import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../services/format_pemesanan.dart';
import '../theme/app_theme.dart';

/// Isi QR pembayaran (simulasi QRIS). Sengaja berbeda dari QR check-in
/// (QrBooking) yang isinya hanya kode booking.
String isiQrPembayaran(String kode, num? total) =>
    'MARKIRIN-QRIS|$kode|${total == null ? 0 : total.round()}';

/// QR pembayaran simulasi QRIS, ditampilkan di kartu metode QRIS.
class QrPembayaran extends StatelessWidget {
  const QrPembayaran({
    super.key,
    required this.kode,
    required this.total,
    this.ukuran = 200,
  });

  /// Kode pesanan, mis. MKR-000123.
  final String kode;
  final num? total;
  final double ukuran;

  /// Isi QR yang dikodekan.
  String get isi => isiQrPembayaran(kode, total);

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.garis),
            ),
            child: Semantics(
              label: 'QR Code pembayaran QRIS $kode',
              image: true,
              child: QrImageView(
                data: isi,
                size: ukuran,
                padding: EdgeInsets.zero,
                backgroundColor: Colors.white,
                errorCorrectionLevel: QrErrorCorrectLevel.M,
              ),
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Scan QRIS untuk membayar',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
          ),
          const Text(
            'Markir.In',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: AppColors.slate500),
          ),
          const SizedBox(height: 4),
          Text(
            total == null ? '-' : formatRupiah(total!),
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: AppColors.primer,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Simulasi pembayaran',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 11, color: AppColors.slate500),
          ),
        ],
      ),
    );
  }
}
