import 'package:flutter/material.dart';

import '../services/data_pemesanan.dart';
import '../theme/app_theme.dart';
import '../widgets/komponen_checkin.dart';
import '../widgets/komponen_pemesanan.dart';
import '../widgets/markir_widgets.dart';

class StrukScreen extends StatelessWidget {
  const StrukScreen({super.key, required this.data});

  /// Pemesanan lengkap yang sudah check-out.
  final Map<String, dynamic> data;

  @override
  Widget build(BuildContext context) {
    return KerangkaLayarBooking(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const TombolKembali('Kembali'),
          const SizedBox(height: 4),
          KartuPutih(
            radius: 24,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const LogoMarkir(height: 32),
                    const Spacer(),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        const Text('Struk Parkir',
                            style: TextStyle(
                                fontSize: 16, fontWeight: FontWeight.w700)),
                        const SizedBox(height: 2),
                        PilStatus(labelStatusAlur(data['status'] as String?)),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                const Divider(height: 1),
                const SizedBox(height: 16),
                RingkasanCheckout(data, lengkap: true),
                const SizedBox(height: 16),
                const Text(
                  'Biaya parkir dibayar sebelum check in. Terima kasih telah memakai Markir.In.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: AppColors.slate500),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          TombolUtama(
            label: 'Selesai',
            onPressed: () => kembaliKeKerangka(context, 0),
          ),
        ],
      ),
    );
  }
}
