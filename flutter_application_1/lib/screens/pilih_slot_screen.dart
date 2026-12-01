import 'dart:async';

import 'package:flutter/material.dart';

import '../services/data_beranda.dart';
import '../services/format_pemesanan.dart';
import '../services/lokasi_service.dart';
import '../services/pemesanan_service.dart';
import '../state/sesi_booking.dart';
import '../theme/app_theme.dart';
import '../widgets/denah_slot.dart';
import '../widgets/kerangka_markir.dart';
import '../widgets/komponen_pemesanan.dart';
import '../widgets/markir_widgets.dart';
import '../widgets/navbar_penuh.dart';
import 'pembayaran_screen.dart';

const _pesanDiambil =
    'Slot telah dipesan pengguna lain. Silakan pilih slot lain.';

class PilihSlotScreen extends StatefulWidget {
  const PilihSlotScreen({
    super.key,
    required this.lokasi,
    this.aliranSlot,
    this.pesan,
    this.sekarang,
  });

  /// Satu baris dari LokasiService.cariLokasi (id, nama, alamat, tarif_per_jam).
  final Map<String, dynamic> lokasi;

  /// Sumber data dan jam; bawaan layanan asli (diganti saat uji).
  final Stream<List<Map<String, dynamic>>>? aliranSlot;
  final Future<Map<String, dynamic>> Function(int slotId)? pesan;
  final DateTime Function()? sekarang;

  @override
  State<PilihSlotScreen> createState() => _PilihSlotScreenState();
}

class _PilihSlotScreenState extends State<PilihSlotScreen> {
  StreamSubscription<List<Map<String, dynamic>>>? _sub;

  List<Map<String, dynamic>>? _slot; // null = belum ada data
  Object? _errorStream;
  int? _dipilih; // id slot
  int _lantai = 0; // urutan lantai yang tampil
  String? _error;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    final aliran = widget.aliranSlot ??
        LokasiService().streamSlot((widget.lokasi['id'] as num).toInt());
    _sub = aliran.listen(
      (rows) {
        if (!mounted) return;
        setState(() {
          _slot = rows;
          _errorStream = null;
          // Slot yang dipilih direbut orang lain → batalkan pilihan.
          // Selama memesan, perubahan status berasal dari pesanan sendiri.
          if (_dipilih != null && !_loading) {
            final s = rows.where((r) => r['id'] == _dipilih);
            if (s.isEmpty || s.first['status'] != 'tersedia') {
              _dipilih = null;
              _error = _pesanDiambil;
            }
          }
        });
      },
      onError: (Object e) {
        if (mounted) setState(() => _errorStream = e);
      },
    );
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  bool _tersedia(Map<String, dynamic> s) => s['status'] == 'tersedia';

  void _pilih(int id) => setState(() {
        _error = null;
        _dipilih = id;
      });

  Future<void> _pesan() async {
    final id = _dipilih;
    if (id == null) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final hasil = await (widget.pesan ?? PemesananService().pesan)(id);
      segarkanData();
      if (!mounted) return;
      await Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => PembayaranScreen(pemesanan: hasil)),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = PemesananService.pesanError(e);
        _dipilih = null;
        _loading = false;
      });
    }
  }

  void _keBeranda() => kembaliKeKerangka(context, 0);

  String get _nama => (widget.lokasi['nama'] as String?) ?? '-';

  /// Keterangan tutup dari jam operasional, null bila buka atau tanpa data.
  String? get _tutup => keteranganTutup(
      widget.lokasi, (widget.sekarang ?? DateTime.now)());

  @override
  Widget build(BuildContext context) {
    final lebar = MediaQuery.sizeOf(context).width;
    final desktop = lebar >= batasDesktop;
    final dua = lebar >= 1024;
    final alamat = (widget.lokasi['alamat'] as String?) ?? '';
    final tutup = _tutup;

    final header = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TombolKembali('Kembali', onPressed: _keBeranda),
        const SizedBox(height: 4),
        Text('Pilih Slot Parkir',
            style: TextStyle(
                fontSize: desktop ? 30 : 24, fontWeight: FontWeight.w700)),
        const SizedBox(height: 4),
        Text('$_nama · $alamat',
            style:
                const TextStyle(fontSize: 14, color: AppColors.slate500)),
        if (_error != null) ...[
          const SizedBox(height: 16),
          BannerPesan(_error!),
        ],
        if (tutup != null) ...[
          const SizedBox(height: 16),
          _bannerTutup(tutup),
        ],
        const SizedBox(height: 20),
      ],
    );

    return Scaffold(
      body: Column(
        children: [
          const NavbarPenuh(),
          Expanded(
            child: SingleChildScrollView(
              padding: EdgeInsets.all(desktop ? 24 : 16),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1104),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      header,
                      if (dua)
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(child: _kartuDenah(desktop)),
                            const SizedBox(width: 24),
                            SizedBox(width: 380, child: _ringkasan(desktop)),
                          ],
                        )
                      else ...[
                        _kartuDenah(desktop),
                        const SizedBox(height: 24),
                        _ringkasan(desktop),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: desktop
          ? null
          : NavBawah(index: 0, onTap: (i) => kembaliKeKerangka(context, i)),
    );
  }

  Widget _bannerTutup(String keterangan) {
    const awalan = 'Buka pukul ';
    final lanjutan = keterangan.startsWith(awalan)
        ? 'Pemesanan dibuka pukul ${keterangan.substring(awalan.length)}.'
        : '$keterangan.';
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.primerSoft,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.garis),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.schedule_rounded,
                size: 20, color: AppColors.primer),
            const SizedBox(width: 12),
            Expanded(
              child: Text('Lokasi parkir sedang tutup. $lanjutan',
                  style: const TextStyle(
                      fontSize: 14, fontWeight: FontWeight.w500)),
            ),
          ],
        ),
      ),
    );
  }

  // ---------- Denah ----------

  Widget _kartuDenah(bool desktop) {
    final slot = _slot;
    final lantai = slot == null || slot.isEmpty ? null : kelompokLantai(slot);
    final nomor = lantai?.keys.toList() ?? const <int?>[];
    final urutan = nomor.isEmpty ? 0 : _lantai.clamp(0, nomor.length - 1);

    return KartuPutih(
      radius: 24,
      padding: EdgeInsets.all(desktop ? 28 : 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (nomor.isNotEmpty && nomor.first != null) ...[
            _navigasiLantai(nomor, urutan),
            const SizedBox(height: 4),
            Text(_nama,
                textAlign: TextAlign.center,
                style: const TextStyle(
                    fontSize: 14, color: AppColors.slate500)),
            const SizedBox(height: 14),
          ],
          _legenda(),
          const SizedBox(height: 20),
          _isiDenah(lantai == null ? null : lantai[nomor[urutan]]!),
        ],
      ),
    );
  }

  Widget _navigasiLantai(List<int?> nomor, int urutan) {
    final sempit = MediaQuery.sizeOf(context).width <= 640;
    Widget tombol(IconData ikon, String label, int tujuan) {
      final aktif = tujuan >= 0 && tujuan < nomor.length;
      return Opacity(
        opacity: aktif ? 1 : 0.5,
        child: IconButton(
          tooltip: label,
          onPressed: aktif ? () => setState(() => _lantai = tujuan) : null,
          icon: Icon(ikon),
          style: IconButton.styleFrom(
            fixedSize: const Size(42, 42),
            backgroundColor: AppColors.primer,
            foregroundColor: AppColors.onPrimer,
            disabledBackgroundColor: AppColors.permukaanAlt,
            disabledForegroundColor: AppColors.primer,
          ),
        ),
      );
    }

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        tombol(Icons.chevron_left_rounded, 'Lantai sebelumnya', urutan - 1),
        SizedBox(width: sempit ? 12 : 24),
        Flexible(
          child: ConstrainedBox(
            constraints: BoxConstraints(minWidth: sempit ? 130 : 160),
            child: Semantics(
              liveRegion: true,
              child: Text('Lantai ${nomor[urutan]}',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontSize: sempit ? 22 : 28,
                      fontWeight: FontWeight.w700)),
            ),
          ),
        ),
        SizedBox(width: sempit ? 12 : 24),
        tombol(Icons.chevron_right_rounded, 'Lantai berikutnya', urutan + 1),
      ],
    );
  }

  Widget _legenda() {
    final n = _slot?.where(_tersedia).length ?? 0;
    Widget item(Color isi, Color? garis, String label) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 14,
              height: 14,
              decoration: BoxDecoration(
                color: isi,
                borderRadius: BorderRadius.circular(2),
                border:
                    garis == null ? null : Border.all(color: garis, width: 1.5),
              ),
            ),
            const SizedBox(width: 6),
            Text(label,
                style: const TextStyle(
                    fontSize: 14, color: AppColors.slate500)),
          ],
        );
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 20,
      runSpacing: 8,
      children: [
        item(AppColors.slate500, null, 'Terisi'),
        item(AppColors.permukaan, AppColors.primer, 'Tersedia ($n)'),
        item(AppColors.primerSoft, AppColors.primer, 'Dipilih'),
      ],
    );
  }

  /// [slot] null = belum ada data atau lokasi tanpa slot.
  Widget _isiDenah(List<Map<String, dynamic>>? slot) {
    if (_errorStream != null && _slot == null) {
      return const BannerPesan('Denah slot gagal dimuat. Silakan coba lagi.');
    }
    if (_slot == null) {
      return const Padding(
        padding: EdgeInsets.all(32),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    final ringkas = MediaQuery.sizeOf(context).width <= 640;
    final pudar = TextStyle(
      fontSize: 14,
      height: 1.5,
      color: AppColors.primer.withValues(alpha: 0.7),
    );
    return Container(
      padding: ringkas
          ? const EdgeInsets.fromLTRB(10, 14, 10, 10)
          : const EdgeInsets.fromLTRB(22, 26, 22, 18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.garis),
      ),
      child: slot == null
          ? Text('Tidak ada slot parkir yang tersedia.',
              textAlign: TextAlign.center, style: pudar)
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                DenahSlot(slot: slot, dipilih: _dipilih, onPilih: _pilih),
                const SizedBox(height: 18),
                Text('↓\nPintu Masuk',
                    textAlign: TextAlign.center, style: pudar),
              ],
            ),
    );
  }

  // ---------- Ringkasan ----------

  Widget _ringkasan(bool desktop) {
    final tarif = widget.lokasi['tarif_per_jam'] as num?;
    final tersedia = _slot?.where(_tersedia).length;
    final pilihan = _slot?.where((s) => s['id'] == _dipilih).firstOrNull;
    final tutup = _tutup != null;

    String? slotDipilih;
    if (pilihan != null) {
      final kode = (pilihan['kode_slot'] ?? '').toString();
      final lantai = lantaiSlot(pilihan);
      slotDipilih = lantai == null ? kode : '$kode (Lantai $lantai)';
    }

    final baris = [
      ('Tempat', _nama),
      ('Tipe parkir', 'Normal'),
      ('Slot tersedia', tersedia?.toString() ?? '-'),
      if (slotDipilih != null) ('Slot dipilih', slotDipilih),
    ];

    return KartuPutih(
      radius: 24,
      padding: EdgeInsets.all(desktop ? 28 : 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.primer,
                borderRadius: BorderRadius.circular(999),
              ),
              child: const Text(
                'Ringkasan Pesanan',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.onPrimer,
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          for (var i = 0; i < baris.length; i++)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                border: i == 0
                    ? null
                    : const Border(top: BorderSide(color: AppColors.garis)),
              ),
              child: Row(
                children: [
                  Text(baris[i].$1,
                      style: const TextStyle(
                          fontSize: 14, color: AppColors.slate500)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(baris[i].$2,
                        textAlign: TextAlign.right,
                        style: const TextStyle(
                            fontSize: 14, fontWeight: FontWeight.w600)),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 20),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            children: [
              const Text('Tarif parkir',
                  style: TextStyle(color: AppColors.slate500)),
              Text(
                tarif == null ? '-' : '${formatRupiah(tarif)} / jam',
                style:
                    const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
              ),
            ],
          ),
          const SizedBox(height: 20),
          TombolUtama(
            label: 'Pesan Slot',
            loading: _loading,
            onPressed: _dipilih == null || tutup ? null : _pesan,
          ),
          if (tutup) ...[
            const SizedBox(height: 8),
            const Text('Lokasi sedang tutup',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
          ],
          const SizedBox(height: 12),
          TombolOutline(
            label: 'Batal',
            onPressed: _loading ? null : _keBeranda,
          ),
        ],
      ),
    );
  }
}
