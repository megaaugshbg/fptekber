import 'package:flutter/material.dart';

import '../services/data_pemesanan.dart';
import '../theme/app_theme.dart';
import '../widgets/komponen_pemesanan.dart';
import '../widgets/markir_widgets.dart';
import '../widgets/navbar_penuh.dart';
import 'pembayaran_screen.dart';

class KonfirmasiPesananScreen extends StatelessWidget {
  const KonfirmasiPesananScreen({super.key, required this.pemesanan});

  /// Hasil PemesananService.pesan() atau pesananAktif().
  final Map<String, dynamic> pemesanan;

  @override
  Widget build(BuildContext context) {
    return KerangkaLayarBooking(
      navIndex: 0,
      navbar: const NavbarPenuh(),
      // Hasil RPC mungkin belum berisi join lokasi & slot.
      child: MuatPemesanan(
        id: (pemesanan['id'] as num).toInt(),
        awal: pemesanan,
        builder: _isi,
      ),
    );
  }

  Widget _isi(BuildContext context, Map<String, dynamic> p) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const IkonCentang(),
        const SizedBox(height: 12),
        const Text(
          'Pesanan berhasil',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 4),
        Text.rich(
          TextSpan(children: [
            const TextSpan(
              text: 'Kode pesanan ',
              style: TextStyle(color: AppColors.slate500),
            ),
            TextSpan(
              text: kodePesanan(p),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ]),
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 14),
        ),
        const SizedBox(height: 24),
        KartuBaris([
          ...barisPesanan(p),
          BarisInfo('Status', PilStatus(labelStatusPesanan(p['status'] as String?))),
        ]),
        const SizedBox(height: 24),
        DuaTombol(
          utama: TombolUtama(
            label: 'Lanjut ke pembayaran',
            onPressed: () => Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (_) => PembayaranScreen(pemesanan: p),
              ),
            ),
          ),
          kedua: TombolGaris(
            label: 'Kembali ke beranda',
            onPressed: () => kembaliKeKerangka(context, 0),
          ),
        ),
      ],
    );
  }
}
