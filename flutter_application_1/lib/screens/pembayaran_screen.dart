import 'dart:async';

import 'package:flutter/material.dart';

import '../services/batas_bayar.dart';
import '../services/data_pemesanan.dart';
import '../services/format_pemesanan.dart';
import '../services/pemesanan_service.dart';
import '../state/sesi_booking.dart';
import '../theme/app_theme.dart';
import '../widgets/komponen_pemesanan.dart';
import '../widgets/markir_widgets.dart';
import '../widgets/navbar_penuh.dart';
import 'konfirmasi_pesanan_screen.dart';
import 'pembayaran_berhasil_screen.dart';

const _pesanKedaluwarsa =
    'Pesanan dibatalkan karena melewati batas waktu pembayaran.';
const _pesanBelumBatal =
    'Waktu pembayaran habis. Pesanan belum bisa dibatalkan, akan dicoba lagi otomatis.';

/// Jeda supaya tulisan "waktu habis" sempat terbaca sebelum pindah.
const _jedaKeluar = Duration(milliseconds: 1500);

class PembayaranScreen extends StatelessWidget {
  const PembayaranScreen({
    super.key,
    required this.pemesanan,
    this.muat,
    this.bayar,
    this.batalkan,
    this.sekarang,
  });

  /// Hasil pesan() atau pesananAktif().
  final Map<String, dynamic> pemesanan;

  /// Sumber data dan jam; bawaan layanan asli (diganti saat uji).
  final Future<Map<String, dynamic>> Function(int id)? muat;
  final Future<void> Function(int id, int durasi)? bayar;
  final Future<void> Function(int id)? batalkan;
  final DateTime Function()? sekarang;

  @override
  Widget build(BuildContext context) {
    return KerangkaLayarBooking(
      navbar: const NavbarPenuh(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TombolKembali(
            'Kembali ke pesanan',
            onPressed: () => Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (_) => KonfirmasiPesananScreen(pemesanan: pemesanan),
              ),
            ),
          ),
          const SizedBox(height: 4),
          const JudulLayar(
              'Pembayaran', 'Cek rincian tagihan, lalu bayar sebelum check in.'),
          MuatPemesanan(
            id: (pemesanan['id'] as num).toInt(),
            paksa: true, // status dan waktu pesan harus yang terbaru
            muat: muat,
            builder: (_, data) => _FormBayar(layar: this, pemesanan: data),
          ),
        ],
      ),
    );
  }
}

class _FormBayar extends StatefulWidget {
  const _FormBayar({required this.layar, required this.pemesanan});

  final PembayaranScreen layar;
  final Map<String, dynamic> pemesanan;

  @override
  State<_FormBayar> createState() => _FormBayarState();
}

class _FormBayarState extends State<_FormBayar> {
  int _durasi = 2;
  bool _loading = false;
  String? _error;

  Timer? _hitung;
  Timer? _keluar;
  bool _habis = false;
  bool _sudahBatalOtomatis = false;
  BuildContext? _dialog;

  int get _id => (widget.pemesanan['id'] as num).toInt();

  DateTime _sekarang() => (widget.layar.sekarang ?? DateTime.now)();

  Future<void> _batalkanPesanan() async {
    final f = widget.layar.batalkan;
    if (f != null) return f(_id);
    await PemesananService().batalkan(_id);
  }

  Future<Map<String, dynamic>> _detail() =>
      (widget.layar.muat ?? PemesananService().detail)(_id);

  @override
  void initState() {
    super.initState();
    final status = widget.pemesanan['status'] as String?;
    if (status != 'menunggu_bayar') {
      WidgetsBinding.instance.addPostFrameCallback((_) => _bukanMenunggu());
      return;
    }
    if (batasBayar(widget.pemesanan) == null) return;
    if (lewatBatasBayar(widget.pemesanan, _sekarang())) {
      _habis = true;
      WidgetsBinding.instance.addPostFrameCallback((_) => _batalOtomatis());
      return;
    }
    _hitung = Timer.periodic(const Duration(seconds: 1), (_) => _detik());
  }

  @override
  void dispose() {
    _hitung?.cancel();
    _keluar?.cancel();
    super.dispose();
  }

  void _detik() {
    if (!mounted) return;
    setState(() {});
    if (lewatBatasBayar(widget.pemesanan, _sekarang())) _waktuHabis();
  }

  void _waktuHabis() {
    _hitung?.cancel();
    setState(() => _habis = true);
    final d = _dialog;
    if (d != null && d.mounted) Navigator.pop(d, false);
    // Bila bayar/batal sedang berjalan, hasilnya ditunggu dulu.
    if (!_loading) _batalOtomatis();
  }

  Future<void> _batalOtomatis() async {
    if (_sudahBatalOtomatis || !mounted) return;
    _sudahBatalOtomatis = true;
    var pesan = _pesanKedaluwarsa;
    try {
      await _batalkanPesanan();
    } catch (_) {
      // Bisa jadi sudah dibatalkan atau sudah dibayar di tempat lain.
      try {
        final status = (await _detail())['status'];
        if (status == 'dibayar' || status == 'check_in') {
          segarkanData();
          _keBerhasil();
          return;
        }
        if (status != 'dibatalkan') pesan = _pesanBelumBatal;
      } catch (_) {
        pesan = _pesanBelumBatal;
      }
    }
    segarkanData();
    if (!mounted) return;
    _keluar = Timer(_jedaKeluar, () => _keBeranda(pesan));
  }

  /// Layar dibuka untuk pesanan yang sudah tidak menunggu pembayaran.
  void _bukanMenunggu() {
    if (!mounted) return;
    final status = widget.pemesanan['status'] as String?;
    if (status == 'dibayar' || status == 'check_in') {
      _keBerhasil();
      return;
    }
    _keBeranda(status == 'dibatalkan' &&
            lewatBatasBayar(widget.pemesanan, _sekarang())
        ? _pesanKedaluwarsa
        : 'Belum ada pesanan aktif. Silakan pesan slot parkir terlebih dahulu.');
  }

  void _keBerhasil() {
    if (!mounted) return;
    _hitung?.cancel();
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => PembayaranBerhasilScreen(id: _id)),
    );
  }

  void _keBeranda(String pesan) {
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    kembaliKeKerangka(context, 0);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(pesan),
        behavior: SnackBarBehavior.floating,
      ));
  }

  Future<void> _bayar() async {
    if (lewatBatasBayar(widget.pemesanan, _sekarang())) {
      _waktuHabis();
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final f = widget.layar.bayar;
      if (f != null) {
        await f(_id, _durasi);
      } else {
        await PemesananService().bayar(_id, _durasi, metode: 'QRIS');
      }
      segarkanData();
      _keBerhasil();
    } catch (e) {
      _gagal(e);
    }
  }

  void _gagal(Object e) {
    if (!mounted) return;
    setState(() {
      _error = PemesananService.pesanError(e);
      _loading = false;
    });
    if (_habis) _batalOtomatis();
  }

  Future<void> _batalkan() async {
    final ya = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        _dialog = ctx;
        return AlertDialog(
          title: const Text('Batalkan pembayaran?'),
          content: const Text('Pesanan ini akan dibatalkan dan slot dilepas.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Tidak'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Ya, batalkan'),
            ),
          ],
        );
      },
    );
    _dialog = null;
    if (ya != true || !mounted || _habis) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await _batalkanPesanan();
      _hitung?.cancel();
      segarkanData();
      _keBeranda('Pesanan dibatalkan.');
    } catch (e) {
      _gagal(e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.pemesanan;
    final tarif = tarifPerJamDari(p);
    final total = tarif == null ? null : tarif * _durasi;
    final batas = batasBayar(p);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (batas != null && p['status'] == 'menunggu_bayar') ...[
          _kotakBatas(batas),
          const SizedBox(height: 20),
        ],
        if (_error != null) ...[
          BannerPesan(_error!),
          const SizedBox(height: 20),
        ],
        _subjudul('Rincian tagihan'),
        KartuBaris([
          BarisInfo.teks('Kode pesanan', kodePesanan(p), tebal: true),
          ...barisPesanan(p),
          BarisInfo(
            'Status',
            PilStatus(labelStatusPesanan(p['status'] as String?),
                latar: AppColors.primerSoft, warna: AppColors.primer),
          ),
        ]),
        const SizedBox(height: 16),
        const Text('Lama parkir',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
        const SizedBox(height: 8),
        _pilihanJam(),
        const SizedBox(height: 20),
        _subjudul('Metode pembayaran'),
        _kartuQris(),
        const SizedBox(height: 20),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: AppColors.permukaanAlt,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text('Total biaya ($_durasi jam)',
                    style: const TextStyle(
                        fontSize: 14, color: AppColors.slate500)),
              ),
              Text(
                total == null ? '-' : formatRupiah(total),
                style:
                    const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        TombolUtama(
          label: 'Konfirmasi Pembayaran',
          loading: _loading,
          onPressed: _habis ? null : _bayar,
        ),
        const SizedBox(height: 12),
        TombolGaris(
          label: 'Batalkan Pembayaran',
          onPressed: _loading || _habis ? null : _batalkan,
        ),
      ],
    );
  }

  Widget _subjudul(String teks) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Text(teks,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
      );

  Widget _kotakBatas(DateTime batas) {
    final sisa =
        _habis ? Duration.zero : sisaBayar(widget.pemesanan, _sekarang())!;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.primerSoft,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.primer),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  liveRegion: true,
                  child: Text(
                    _habis
                        ? 'Waktu pembayaran habis'
                        : 'Selesaikan pembayaran dalam',
                    style: const TextStyle(
                        fontSize: 14, fontWeight: FontWeight.w600),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Bayar sebelum pukul ${jamWib(batas)}, lewat dari itu pesanan dibatalkan otomatis.',
                  style: const TextStyle(
                      fontSize: 12, color: AppColors.slate500),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          Text(
            formatHitungMundur(sisa),
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w700,
              color: sisa.inSeconds <= 60 ? AppColors.merah : AppColors.primer,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }

  Widget _pilihanJam() {
    final kolom = MediaQuery.sizeOf(context).width >= 640 ? 6 : 3;
    return Column(
      children: [
        for (var awal = 1; awal <= 6; awal += kolom)
          Padding(
            padding: EdgeInsets.only(top: awal == 1 ? 0 : 8),
            child: Row(
              children: [
                for (var j = awal; j < awal + kolom; j++) ...[
                  if (j > awal) const SizedBox(width: 8),
                  Expanded(child: _pilJam(j)),
                ],
              ],
            ),
          ),
      ],
    );
  }

  Widget _pilJam(int jam) {
    final aktif = _durasi == jam;
    final sudut = BorderRadius.circular(12);
    return Semantics(
      button: true,
      selected: aktif,
      child: Material(
        color: aktif ? AppColors.primerSoft : AppColors.permukaan,
        shape: RoundedRectangleBorder(
          borderRadius: sudut,
          side: BorderSide(color: aktif ? AppColors.primer : AppColors.garis),
        ),
        child: InkWell(
          borderRadius: sudut,
          onTap:
              _loading || _habis ? null : () => setState(() => _durasi = jam),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Text('$jam jam',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: aktif ? FontWeight.w600 : FontWeight.w500,
                )),
          ),
        ),
      ),
    );
  }

  Widget _kartuQris() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.permukaan,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.primer),
      ),
      child: Row(
        children: [
          const Icon(Icons.radio_button_checked,
              size: 20, color: AppColors.primer),
          const SizedBox(width: 16),
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.primerSoft,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.qr_code_2_rounded,
                size: 24, color: AppColors.primer),
          ),
          const SizedBox(width: 16),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('QRIS',
                    style:
                        TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                Text(
                  'Scan pakai e-wallet atau m-banking yang mendukung QRIS.',
                  style: TextStyle(fontSize: 12, color: AppColors.slate500),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
