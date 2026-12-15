import 'package:flutter/material.dart';

import '../services/data_pemesanan.dart';
import '../services/format_pemesanan.dart';
import '../theme/app_theme.dart';
import '../widgets/komponen_checkin.dart';
import '../widgets/komponen_pemesanan.dart';
import '../widgets/markir_widgets.dart';
import 'struk_screen.dart';

class CheckOutBerhasilScreen extends StatelessWidget {
  const CheckOutBerhasilScreen({super.key, required this.data});

  /// Pemesanan lengkap setelah check-out.
  final Map<String, dynamic> data;

  Widget _ubin(String label, String nilai) => Expanded(
        child: KartuPutih(
          padding: const EdgeInsets.all(12),
          radius: 16,
          child: Column(
            children: [
              Text(label,
                  textAlign: TextAlign.center,
                  style:
                      const TextStyle(fontSize: 11, color: AppColors.slate500)),
              const SizedBox(height: 2),
              Text(nilai,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontSize: 14, fontWeight: FontWeight.w700)),
            ],
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final aktual = durasiParkirAktual(data);
    final keluar = waktuCheckOut(data);
    final total = jumlahDibayar(data) ?? totalBiaya(data);
    return KerangkaLayarBooking(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const IkonCentang(),
          const SizedBox(height: 12),
          const Text('Check-out berhasil',
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primer)),
          const SizedBox(height: 4),
          Text.rich(
            TextSpan(children: [
              const TextSpan(text: 'Terima kasih, booking '),
              TextSpan(
                text: kodePesanan(data),
                style: const TextStyle(
                    fontWeight: FontWeight.w700, color: AppColors.primer),
              ),
              const TextSpan(text: ' sudah selesai.'),
            ]),
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 14, color: AppColors.slate500),
          ),
          const SizedBox(height: 24),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _ubin(
                    'Waktu keluar',
                    keluar == null
                        ? '-'
                        : formatTanggalWib(keluar).split(' ').last),
                const SizedBox(width: 8),
                _ubin('Durasi parkir', teksJam(aktual)),
                const SizedBox(width: 8),
                _ubin('Total biaya', total == null ? '-' : formatRupiah(total)),
              ],
            ),
          ),
          const SizedBox(height: 16),
          RingkasanCheckout(data),
          const SizedBox(height: 12),
          const CatatanKecil(
              'Biaya parkir sudah dibayar sebelum check in, jadi tidak ada '
              'pembayaran tambahan saat check-out.'),
          const SizedBox(height: 24),
          DuaTombol(
            utamaDulu: false,
            utama: TombolUtama(
              label: 'Selesai',
              onPressed: () => kembaliKeKerangka(context, 0),
            ),
            kedua: TombolGaris(
              label: 'Lihat Struk',
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => StrukScreen(data: data)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
