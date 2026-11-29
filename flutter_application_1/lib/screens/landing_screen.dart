import 'package:flutter/material.dart';

import '../services/lokasi_service.dart';
import '../services/validasi_akun.dart';
import '../theme/app_theme.dart';
import '../widgets/form_akun.dart';
import '../widgets/markir_widgets.dart';
import 'login_screen.dart';
import 'registrasi_screen.dart';

const double _lebarIsi = 1152;

/// Halaman depan untuk pengunjung yang belum login.
class LandingScreen extends StatefulWidget {
  const LandingScreen({super.key, this.muatLokasi});

  /// Sumber data mal; bawaan LokasiService().daftarLokasi (diganti saat uji).
  final Future<List<Map<String, dynamic>>> Function()? muatLokasi;

  @override
  State<LandingScreen> createState() => _LandingScreenState();
}

class _LandingScreenState extends State<LandingScreen> {
  /// Kosong bila gagal: bagian mal dan angka disembunyikan tanpa error.
  late final Future<List<Map<String, dynamic>>> _mal = _muat();

  Future<List<Map<String, dynamic>>> _muat() async {
    try {
      return await (widget.muatLokasi ?? LokasiService().daftarLokasi)();
    } catch (_) {
      return const [];
    }
  }

  void _buka(Widget layar) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => layar));

  void _masuk() => _buka(const LoginScreen());
  void _daftar() => _buka(const RegistrasiScreen());

  bool get _desktop => MediaQuery.sizeOf(context).width >= batasDesktop;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _mal,
        builder: (context, snap) {
          final mal = snap.data ?? const <Map<String, dynamic>>[];
          return SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _hero(mal),
                _fitur(),
                if (mal.isNotEmpty) _daftarMal(mal.take(6).toList()),
                _ajakan(),
              ],
            ),
          );
        },
      ),
    );
  }

  /// Isi di tengah dengan lebar maksimal dan jarak samping seperti PPPL.
  Widget _bagian({required Widget child, double atas = 0, double bawah = 0}) {
    final sisi = _desktop ? 32.0 : 16.0;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: _lebarIsi),
        child: Padding(
          padding: EdgeInsets.fromLTRB(sisi, atas, sisi, bawah),
          child: SizedBox(width: double.infinity, child: child),
        ),
      ),
    );
  }

  // ---------- Navbar + hero ----------

  Widget _hero(List<Map<String, dynamic>> mal) {
    final lebar = MediaQuery.sizeOf(context).width;
    final kota = mal
        .map((m) => (m['kota'] ?? '').toString().trim())
        .where((k) => k.isNotEmpty)
        .toSet();

    final tombol = [
      _TombolHero(label: 'Mulai Sekarang', isi: true, onTap: _daftar),
      _TombolHero(label: 'Sudah punya akun? Masuk', onTap: _masuk),
    ];

    return ColoredBox(
      color: AppColors.primer,
      child: Stack(
        children: [
          Positioned.fill(
            child: Image.asset(
              'assets/images/mal/CITO.jpg',
              fit: BoxFit.cover,
              excludeFromSemantics: true,
              errorBuilder: (_, _, _) => const SizedBox(),
            ),
          ),
          Positioned.fill(
            child: ColoredBox(color: AppColors.primer.withValues(alpha: 0.7)),
          ),
          SafeArea(
            bottom: false,
            child: Column(
              children: [
                _navbar(),
                // Navbar setinggi 76, jadi sisa jarak atas PPPL (128/176).
                _bagian(
                  atas: _desktop ? 100 : 52,
                  bawah: _desktop ? 128 : 96,
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 672),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 4),
                            decoration: BoxDecoration(
                              color:
                                  AppColors.onPrimer.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: const Text(
                              'Parkir mal tanpa muter-muter',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppColors.onPrimer,
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          Semantics(
                            header: true,
                            child: Text(
                              'Pesan slot parkir sebelum berangkat.',
                              style: TextStyle(
                                fontSize: _desktop ? 60 : 36,
                                height: _desktop ? 1.2 : 1.25,
                                letterSpacing: _desktop ? -1.5 : -0.9,
                                fontWeight: FontWeight.w700,
                                color: AppColors.onPrimer,
                              ),
                            ),
                          ),
                          const SizedBox(height: 20),
                          Text(
                            'Pilih mal, pilih slot di denah, bayar pakai QRIS. '
                            'Sampai di lokasi tinggal check in dan langsung parkir.',
                            style: TextStyle(
                              fontSize: _desktop ? 18 : 16,
                              height: 1.5,
                              color: AppColors.onPrimer.withValues(alpha: 0.9),
                            ),
                          ),
                          const SizedBox(height: 32),
                          if (lebar >= 640)
                            Wrap(spacing: 12, runSpacing: 12, children: tombol)
                          else
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                tombol[0],
                                const SizedBox(height: 12),
                                tombol[1],
                              ],
                            ),
                          if (mal.isNotEmpty) ...[
                            const SizedBox(height: 40),
                            Wrap(
                              spacing: 32,
                              children: [
                                _angka('Mal tersedia', mal.length),
                                if (kota.isNotEmpty)
                                  _angka('Kota', kota.length),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _navbar() {
    final bentuk =
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(12));
    const teks = TextStyle(
        fontFamily: fontUtama, fontSize: 14, fontWeight: FontWeight.w600);
    const padding = EdgeInsets.symmetric(horizontal: 16, vertical: 10);
    return _bagian(
      atas: 16,
      bawah: 16,
      child: Row(
        children: [
          const LogoMarkir(height: 44, krem: true),
          const Spacer(),
          TextButton(
            onPressed: _masuk,
            style: TextButton.styleFrom(
              foregroundColor: AppColors.onPrimer,
              overlayColor: AppColors.permukaan,
              padding: padding,
              shape: bentuk,
              textStyle: teks,
            ),
            child: const Text('Masuk'),
          ),
          const SizedBox(width: 8),
          TextButton(
            onPressed: _daftar,
            style: TextButton.styleFrom(
              backgroundColor: AppColors.onPrimer,
              foregroundColor: AppColors.primer,
              padding: padding,
              shape: bentuk,
              textStyle: teks,
            ),
            child: const Text('Daftar'),
          ),
        ],
      ),
    );
  }

  Widget _angka(String label, int nilai) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: TextStyle(
                  fontSize: 12,
                  color: AppColors.onPrimer.withValues(alpha: 0.75))),
          Text('$nilai',
              style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  color: AppColors.onPrimer)),
        ],
      );

  // ---------- Fitur ----------

  Widget _judulBagian(String judul, String sub) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(judul,
              style: TextStyle(
                  fontSize: _desktop ? 30 : 24, fontWeight: FontWeight.w700)),
        ),
        const SizedBox(height: 8),
        Text(sub,
            style: TextStyle(
                fontSize: _desktop ? 16 : 14, color: AppColors.slate500)),
      ],
    );
  }

  Widget _fitur() {
    const fitur = [
      (
        Icons.grid_view_rounded,
        'Pilih slot di denah',
        'Lihat slot yang kosong secara langsung, lalu pilih sendiri dari denah.'
      ),
      (
        Icons.qr_code_2_rounded,
        'Bayar pakai QRIS',
        'Tentukan durasi parkir lalu bayar dengan QRIS sebelum sampai.'
      ),
      (
        Icons.qr_code_scanner_rounded,
        'Check in & check out dengan QR',
        'Pindai kode QR saat masuk dan keluar dari area parkir.'
      ),
      (
        Icons.history_rounded,
        'Riwayat booking',
        'Booking yang selesai atau dibatalkan tersimpan dan bisa dilihat lagi.'
      ),
    ];
    return _bagian(
      atas: _desktop ? 96 : 64,
      bawah: _desktop ? 96 : 64,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _judulBagian('Satu aplikasi, semua urusan parkirmu',
              'Dari pesan slot sampai keluar parkir, cukup lewat Markir.In.'),
          const SizedBox(height: 32),
          _Grid(
            kolom: (w) => w >= 1024 ? 4 : (w >= 640 ? 2 : 1),
            anak: [
              for (final (i, f) in fitur.indexed)
                MunculNaik(
                  tunda: Duration(milliseconds: 60 * i),
                  child: Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: AppColors.permukaan,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: AppColors.garis),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: AppColors.primerSoft,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Icon(f.$1, size: 24, color: AppColors.primer),
                        ),
                        const SizedBox(height: 16),
                        Text(f.$2,
                            style: const TextStyle(
                                fontSize: 16, fontWeight: FontWeight.w600)),
                        const SizedBox(height: 4),
                        Text(f.$3,
                            style: const TextStyle(
                                fontSize: 14,
                                height: 1.45,
                                color: AppColors.slate500)),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  // ---------- Daftar mal ----------

  Widget _daftarMal(List<Map<String, dynamic>> mal) {
    return _bagian(
      bawah: _desktop ? 96 : 64,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _judulBagian('Sudah tersedia di',
              'Beberapa mal yang sudah bisa dipesan lewat Markir.In.'),
          const SizedBox(height: 32),
          _Grid(
            kolom: (w) => w >= 1024 ? 3 : (w >= 640 ? 2 : 1),
            anak: [for (final m in mal) _kartuMal(m)],
          ),
        ],
      ),
    );
  }

  Widget _kartuMal(Map<String, dynamic> m) {
    final nama = (m['nama'] ?? '-').toString();
    final area = (m['area'] ?? '').toString().trim();
    final kota = (m['kota'] ?? '').toString().trim();
    var tempat = [area, kota].where((t) => t.isNotEmpty).join(', ');
    if (tempat.isEmpty) tempat = (m['alamat'] ?? '').toString();

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.permukaan,
        borderRadius: BorderRadius.circular(24),
      ),
      foregroundDecoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.garis),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Image.asset(
            fotoMal(nama),
            height: 176,
            width: double.infinity,
            fit: BoxFit.cover,
            semanticLabel: nama,
            errorBuilder: (_, _, _) => Container(
              height: 176,
              color: AppColors.permukaanAlt,
              alignment: Alignment.center,
              child: const Icon(Icons.local_parking_rounded,
                  size: 44, color: AppColors.primer),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(nama,
                    style: const TextStyle(fontWeight: FontWeight.w600)),
                Text(tempat,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 14, color: AppColors.slate500)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ---------- Ajakan ----------

  Widget _ajakan() {
    final teks = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Pusing cari parkir di mall?',
            style: TextStyle(
                fontSize: _desktop ? 30 : 24,
                fontWeight: FontWeight.w700,
                color: AppColors.onPrimer)),
        const SizedBox(height: 8),
        Text('Daftar gratis, langsung bisa pesan slot pertamamu.',
            style: TextStyle(
                fontSize: _desktop ? 16 : 14,
                color: AppColors.onPrimer.withValues(alpha: 0.85))),
      ],
    );
    final tombol =
        _TombolHero(label: 'Daftar Gratis', isi: true, onTap: _daftar);

    return _bagian(
      bawah: _desktop ? 96 : 64,
      child: Container(
        padding: EdgeInsets.all(_desktop ? 48 : 32),
        decoration: BoxDecoration(
          color: AppColors.primer,
          borderRadius: BorderRadius.circular(24),
        ),
        child: _desktop
            ? Row(
                children: [
                  Expanded(child: teks),
                  const SizedBox(width: 24),
                  tombol,
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [teks, const SizedBox(height: 24), tombol],
              ),
      ),
    );
  }
}

/// Tombol besar di atas latar primer: isi krem atau bergaris.
class _TombolHero extends StatelessWidget {
  const _TombolHero({required this.label, required this.onTap, this.isi = false});

  final String label;
  final VoidCallback onTap;
  final bool isi;

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: onTap,
      style: TextButton.styleFrom(
        backgroundColor: isi ? AppColors.onPrimer : Colors.transparent,
        foregroundColor: isi ? AppColors.primer : AppColors.onPrimer,
        overlayColor: isi ? AppColors.primer : AppColors.permukaan,
        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 18),
        side: isi
            ? null
            : BorderSide(color: AppColors.onPrimer.withValues(alpha: 0.6)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: TextStyle(
          fontFamily: fontUtama,
          fontSize: 14,
          fontWeight: isi ? FontWeight.w700 : FontWeight.w600,
        ),
      ),
      child: Text(label, textAlign: TextAlign.center),
    );
  }
}

/// Grid dengan jarak 16 dan tinggi kartu sama per baris.
class _Grid extends StatelessWidget {
  const _Grid({required this.kolom, required this.anak});

  /// Jumlah kolom dari lebar layar.
  final int Function(double lebarLayar) kolom;
  final List<Widget> anak;

  @override
  Widget build(BuildContext context) {
    final n = kolom(MediaQuery.sizeOf(context).width);
    return Column(
      children: [
        for (var i = 0; i < anak.length; i += n)
          Padding(
            padding: EdgeInsets.only(top: i == 0 ? 0 : 16),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var j = 0; j < n; j++) ...[
                    if (j > 0) const SizedBox(width: 16),
                    Expanded(
                      child: i + j < anak.length
                          ? anak[i + j]
                          : const SizedBox(),
                    ),
                  ],
                ],
              ),
            ),
          ),
      ],
    );
  }
}
