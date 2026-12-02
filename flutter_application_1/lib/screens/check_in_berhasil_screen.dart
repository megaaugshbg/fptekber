import 'package:flutter/material.dart';

import '../services/data_pemesanan.dart';
import '../theme/app_theme.dart';
import '../widgets/komponen_checkin.dart';
import '../widgets/komponen_pemesanan.dart';
import '../widgets/markir_widgets.dart';

class CheckInBerhasilScreen extends StatelessWidget {
  const CheckInBerhasilScreen({
    super.key,
    required this.id,
    this.muat,
    this.sekarang,
  });

  final int id;

  /// Sumber data dan jam; bawaan layanan asli (diganti saat uji).
  final Future<Map<String, dynamic>> Function(int id)? muat;
  final DateTime Function()? sekarang;

  @override
  Widget build(BuildContext context) {
    return KerangkaLayarBooking(
      child: MuatPemesanan(
        id: id,
        paksa: true, // butuh waktu masuk terbaru
        muat: muat,
        builder: (context, p) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const IkonCentang(),
            const SizedBox(height: 12),
            const Text('Check in berhasil',
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primer)),
            const SizedBox(height: 4),
            Text.rich(
              TextSpan(children: [
                const TextSpan(text: 'Silakan parkir di slot '),
                TextSpan(
                  text: kodeSlotDari(p),
                  style: const TextStyle(
                      fontWeight: FontWeight.w700, color: AppColors.primer),
                ),
              ]),
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 14, color: AppColors.slate500),
            ),
            const SizedBox(height: 24),
            BatasWaktuParkir(pemesanan: p, sekarang: sekarang),
            const SizedBox(height: 16),
            KartuQr(
              kode: kodePesanan(p),
              ket: 'Simpan QR ini, dipakai untuk check-out saat keluar.',
            ),
            const SizedBox(height: 16),
            KartuBaris([
              BarisInfo.teks('Kode pesanan', kodePesanan(p), tebal: true),
              BarisInfo.teks('Lokasi', namaLokasiDari(p)),
              BarisInfo.teks('Slot', '${kodeSlotDari(p)} (${tipeSlotDari(p)})'),
              BarisInfo.teks('Waktu masuk', tampilWib(waktuCheckIn(p))),
              BarisInfo(
                'Status slot',
                const PilStatus('Terisi',
                    latar: AppColors.primerSoft, warna: AppColors.primer),
              ),
              BarisInfo('Status booking',
                  PilStatus(labelStatusAlur(p['status'] as String?))),
            ]),
            const SizedBox(height: 12),
            const CatatanKecil(
                'Saat keluar, lakukan check-out dengan scan barcode booking.'),
            const SizedBox(height: 24),
            DuaTombol(
              utama: TombolUtama(
                label: 'Ke halaman check-out',
                onPressed: () => kembaliKeKerangka(context, 1),
              ),
              kedua: TombolGaris(
                label: 'Kembali ke beranda',
                onPressed: () => kembaliKeKerangka(context, 0),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
