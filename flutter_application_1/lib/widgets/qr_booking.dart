import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../theme/app_theme.dart';

/// QR booking: isinya hanya kode booking, mis. MKR-000123.
class QrBooking extends StatelessWidget {
  const QrBooking({super.key, required this.kode, this.ukuran = 192});

  final String kode;
  final double ukuran;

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
              label: 'QR Code booking $kode',
              image: true,
              child: QrImageView(
                data: kode,
                size: ukuran,
                padding: EdgeInsets.zero,
                backgroundColor: Colors.white,
                errorCorrectionLevel: QrErrorCorrectLevel.M,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text.rich(
            TextSpan(children: [
              const TextSpan(text: 'Kode booking: '),
              TextSpan(
                text: kode,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.5,
                  color: AppColors.primer,
                ),
              ),
            ]),
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 12, color: AppColors.slate500),
          ),
        ],
      ),
    );
  }
}
