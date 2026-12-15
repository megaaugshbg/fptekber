
import 'package:flutter/material.dart';

import '../services/data_pemesanan.dart';
import '../services/format_pemesanan.dart';
import '../theme/app_theme.dart';
import 'komponen_pemesanan.dart';
import 'markir_widgets.dart';
import 'qr_booking.dart';

/// Kartu ringkas: kotak kode slot di kiri, keterangan di kanan.
/// [atas] + [pil] tampil sebaris di atas judul bila diisi.
class KartuSlotRingkas extends StatelessWidget {
  const KartuSlotRingkas({
    super.key,
    required this.slot,
    required this.judul,
    required this.sub,
    this.atas,
    this.pil,
  });

  final String slot;
  final String judul;
  final String sub;
  final String? atas;
  final Widget? pil;

  @override
  Widget build(BuildContext context) {
    return KartuPutih(
      child: Row(
        children: [
          Container(
            width: 56,
            height: 56,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.primer,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Text(
              slot,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.onPrimer,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (atas != null)
                  Row(
                    children: [
                      Expanded(
                        child: Text(atas!,
                            style: const TextStyle(
                                fontSize: 12, color: AppColors.slate500)),
                      ),
                      ?pil,
                    ],
                  ),
                Text(judul,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w600)),
                Text(sub,
                    style: const TextStyle(
                        fontSize: 12, color: AppColors.slate500)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Kartu berisi QR booking, dengan judul dan keterangan bila diisi.
class KartuQr extends StatelessWidget {
  const KartuQr({super.key, required this.kode, this.judul, required this.ket});

  final String kode;
  final String? judul;
  final String ket;

  @override
  Widget build(BuildContext context) {
    return KartuPutih(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (judul != null) ...[
            Text(judul!,
                textAlign: TextAlign.center,
                style:
                    const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
          ],
          QrBooking(kode: kode),
          const SizedBox(height: 8),
          Text(ket,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12, color: AppColors.slate500)),
        ],
      ),
    );
  }
}

/// Catatan kecil di kotak krem.
class CatatanKecil extends StatelessWidget {
  const CatatanKecil(this.teks, {super.key});

  final String teks;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.permukaanAlt,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(teks,
          style: const TextStyle(fontSize: 12, color: AppColors.slate500)),
    );
  }
}

/// Rincian pesanan: kode, lokasi, alamat, tipe, slot, tarif, [tambahan], status.
List<BarisInfo> barisRincianPesanan(
  Map<String, dynamic> p, {
  List<BarisInfo> tambahan = const [],
}) {
  final tarif = tarifPerJamDari(p);
  return [
    BarisInfo.teks('Kode pesanan', kodePesanan(p), tebal: true),
    BarisInfo.teks('Lokasi', namaLokasiDari(p), tebal: true),
    BarisInfo.teks('Alamat', alamatLokasiDari(p)),
    BarisInfo.teks('Tipe slot', tipeSlotDari(p)),
    BarisInfo.teks('Slot', kodeSlotDari(p), tebal: true),
    BarisInfo.teks(
        'Tarif parkir', tarif == null ? '-' : formatRupiah(tarif)),
    ...tambahan,
    BarisInfo(
      'Status',
      PilStatus(labelStatusAlur(p['status'] as String?),
          latar: AppColors.primerSoft, warna: AppColors.primer),
    ),
  ];
}

/// Ringkasan check-out (halaman berhasil dan struk). Biaya sudah dibayar di
/// muka, jadi total biaya sama dengan jumlah yang dibayar.
class RingkasanCheckout extends StatelessWidget {
  const RingkasanCheckout(this.data, {super.key, this.lengkap = false});

  final Map<String, dynamic> data;
  final bool lengkap;

  @override
  Widget build(BuildContext context) {
    final aktual = durasiParkirAktual(data);
    final dibayar = jumlahDibayar(data);
    final total = dibayar ?? totalBiaya(data);
    final metode = metodePembayaran(data);
    final idBayar = idPembayaran(data);
    final baris = <(String, String)>[
      ('Kode booking', kodePesanan(data)),
      ('Lokasi', namaLokasiDari(data)),
      if (lengkap) ('Alamat', alamatLokasiDari(data)),
      ('Slot', kodeSlotDari(data)),
      ('Tipe parkir', tipeSlotDari(data)),
      ('Waktu masuk', tampilWib(waktuCheckIn(data))),
      ('Waktu keluar', tampilWib(waktuCheckOut(data))),
      ('Durasi parkir', teksJam(aktual)),
      if (lengkap && metode != null && metode.isNotEmpty)
        ('Metode pembayaran', metode),
      if (lengkap && idBayar != null) ('No. transaksi', nomorTransaksi(idBayar)),
      ('Sudah dibayar', dibayar == null ? '-' : formatRupiah(dibayar)),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Container(
            decoration: BoxDecoration(
              color: AppColors.permukaan,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.garis),
            ),
            child: Column(
              children: [
                for (final b in baris)
                  BarisInfo.teks(b.$1, b.$2, tebal: true),
                Container(
                  color: AppColors.permukaanAlt,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  child: Row(
                    children: [
                      const Text('Total biaya parkir',
                          style: TextStyle(
                              fontSize: 14, fontWeight: FontWeight.w600)),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Text(
                          total == null ? '-' : formatRupiah(total),
                          textAlign: TextAlign.right,
                          style: const TextStyle(
                              fontSize: 18, fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
