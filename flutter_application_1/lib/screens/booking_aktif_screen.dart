import 'package:flutter/material.dart';

import '../services/data_pemesanan.dart';
import '../services/format_pemesanan.dart';
import '../services/pemesanan_service.dart';
import '../state/sesi_booking.dart';
import '../theme/app_theme.dart';
import '../widgets/kerangka_markir.dart';
import '../widgets/komponen_checkin.dart';
import '../widgets/komponen_pemesanan.dart';
import '../widgets/markir_widgets.dart';
import 'check_in_screen.dart';
import 'check_out_screen.dart';
import 'pembayaran_screen.dart';
import 'struk_screen.dart';

/// Isi tab Booking: pesanan aktif milik pengguna.
class BookingAktifScreen extends StatefulWidget {
  const BookingAktifScreen({super.key, this.kepala});

  /// Ikut tergulir di atas judul (tombol segmen Booking).
  final Widget? kepala;

  @override
  State<BookingAktifScreen> createState() => _BookingAktifScreenState();
}

class _BookingAktifScreenState extends State<BookingAktifScreen> {
  late Future<Map<String, dynamic>?> _aktif;
  bool _membatalkan = false;

  @override
  void initState() {
    super.initState();
    _aktif = PemesananService().pesananAktif();
    versiData.addListener(_muatUlang);
    tabAktif.addListener(_saatTabBerubah);
  }

  @override
  void dispose() {
    versiData.removeListener(_muatUlang);
    tabAktif.removeListener(_saatTabBerubah);
    super.dispose();
  }

  void _saatTabBerubah() {
    if (tabAktif.value == 1) _muatUlang();
  }

  void _muatUlang() {
    if (!mounted) return;
    setState(() => _aktif = PemesananService().pesananAktif());
  }

  void _buka(Widget layar) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => layar));

  @override
  Widget build(BuildContext context) {
    final desktop = MediaQuery.sizeOf(context).width >= batasDesktop;
    final sisi = desktop ? 24.0 : 16.0;
    return Align(
      alignment: Alignment.topCenter,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(sisi, desktop ? 32 : 20, sisi, 16),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: 576 - 2 * sisi),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ?widget.kepala,
              const JudulLayar('Booking Aktif', 'Booking yang sedang berjalan.'),
              FutureBuilder<Map<String, dynamic>?>(
                future: _aktif,
                builder: (context, snap) {
                  if (snap.connectionState != ConnectionState.done) {
                    return const Padding(
                      padding: EdgeInsets.all(48),
                      child: Center(child: CircularProgressIndicator()),
                    );
                  }
                  if (snap.hasError) {
                    return Column(
                      children: [
                        BannerPesan(PemesananService.pesanError(snap.error!)),
                        const SizedBox(height: 12),
                        TextButton(
                          onPressed: _muatUlang,
                          child: const Text('Coba lagi'),
                        ),
                      ],
                    );
                  }
                  final p = snap.data;
                  return p == null ? _kosong() : _aktifKartu(p);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _kosong() {
    return ValueListenableBuilder<Map<String, dynamic>?>(
      valueListenable: strukTerakhir,
      builder: (context, struk, _) => KartuKosongPutus(
        judul: 'Tidak ada booking aktif',
        sub: 'Pesan slot parkir dari beranda untuk memulai.',
        aksi: [
          TombolUtama(
            label: 'Cari parkir',
            onPressed: () => tabAktif.value = 0,
          ),
          if (struk != null) ...[
            const SizedBox(height: 10),
            TombolOutline(
              label: 'Lihat struk terakhir (${kodePesanan(struk)})',
              onPressed: () => _buka(StrukScreen(data: struk)),
            ),
          ],
        ],
      ),
    );
  }

  Widget _aktifKartu(Map<String, dynamic> p) {
    final aksi = aksiBooking(p['status'] as String?);
    switch (aksi) {
      case AksiBooking.lanjutBayar:
        return _kartuSederhana(
          p,
          label: 'Lanjut ke pembayaran',
          onPressed: () => _buka(PembayaranScreen(pemesanan: p)),
          batal: () => _batalkan(p),
        );
      case AksiBooking.checkIn:
        return _kartuSederhana(
          p,
          label: 'Check In',
          onPressed: () => _buka(CheckInScreen(pemesanan: p)),
        );
      case AksiBooking.parkirBerlangsung:
        return _kartuParkir(p);
      case AksiBooking.tidakAda:
        return _kosong();
    }
  }

  Widget _kartuSederhana(Map<String, dynamic> p,
      {required String label,
      required VoidCallback onPressed,
      VoidCallback? batal}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        KartuBaris([
          BarisInfo.teks('Kode pesanan', kodePesanan(p), tebal: true),
          BarisInfo.teks('Lokasi', namaLokasiDari(p)),
          BarisInfo.teks('Slot (Normal)', kodeSlotDari(p), tebal: true),
          BarisInfo(
            'Status',
            PilStatus(labelStatus(p['status'] as String?),
                latar: AppColors.primerSoft, warna: AppColors.primer),
          ),
        ]),
        const SizedBox(height: 20),
        TombolUtama(label: label, onPressed: onPressed),
        if (batal != null) ...[
          const SizedBox(height: 12),
          TombolGaris(
            label: 'Batalkan Pesanan',
            onPressed: _membatalkan ? null : batal,
          ),
        ],
      ],
    );
  }

  Future<void> _batalkan(Map<String, dynamic> p) async {
    final ya = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Batalkan pesanan?'),
        content: const Text('Pesanan ini akan dibatalkan dan slot dilepas.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Tidak'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Ya'),
          ),
        ],
      ),
    );
    if (ya != true || !mounted) return;
    setState(() => _membatalkan = true);
    final messenger = ScaffoldMessenger.of(context);
    String pesan;
    try {
      await PemesananService().batalkan((p['id'] as num).toInt());
      pesan = 'Pesanan berhasil dibatalkan.';
    } catch (e) {
      pesan = PemesananService.pesanError(e);
    }
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(pesan),
        behavior: SnackBarBehavior.floating,
      ));
    if (!mounted) return;
    setState(() => _membatalkan = false);
    segarkanData(); // memuat ulang tab Booking lewat versiData
  }

  Widget _kartuParkir(Map<String, dynamic> p) {
    final dibayar = jumlahDibayar(p);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        KartuSlotRingkas(
          slot: kodeSlotDari(p),
          atas: kodePesanan(p),
          pil: const PilStatus('Sedang parkir'),
          judul: namaLokasiDari(p),
          sub: '${tipeSlotDari(p)} · masuk ${tampilWib(waktuCheckIn(p))}',
        ),
        const SizedBox(height: 20),
        KartuBaris(barisRincianPesanan(
          p,
          tambahan: [
            BarisInfo.teks('Waktu masuk', tampilWib(waktuCheckIn(p))),
            BarisInfo.teks(
              'Dibayar',
              dibayar == null ? '-' : formatRupiah(dibayar),
            ),
          ],
        )),
        const SizedBox(height: 20),
        TombolUtama(
          label: 'Parkir Berlangsung',
          onPressed: () => _buka(CheckOutScreen(pemesanan: p)),
        ),
        const SizedBox(height: 12),
        const Text(
          'Pilih saat kamu akan keluar dari lokasi parkir untuk melakukan check-out.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 12, color: AppColors.slate500),
        ),
      ],
    );
  }
}
