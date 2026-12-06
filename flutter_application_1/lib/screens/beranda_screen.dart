import 'package:flutter/material.dart';

import '../services/data_beranda.dart';
import '../services/data_pemesanan.dart';
import '../services/lokasi_pengguna.dart';
import '../services/lokasi_service.dart';
import '../services/pemesanan_service.dart';
import '../state/posisi_pengguna.dart';
import '../state/sesi_booking.dart';
import '../theme/app_theme.dart';
import '../widgets/beranda/carousel_mal.dart';
import '../widgets/beranda/hero_beranda.dart';
import '../widgets/beranda/kartu_pencarian.dart';
import '../widgets/beranda/riwayat_terakhir.dart';
import '../widgets/kerangka_markir.dart';
import '../widgets/komponen_pemesanan.dart' show SisaWaktuBayar;
import '../widgets/markir_widgets.dart';
import 'check_in_screen.dart';
import 'konfirmasi_pesanan_screen.dart';
import 'pilih_slot_screen.dart';
import 'riwayat_detail_screen.dart';

/// Jarak gulir sebelum navbar berubah menjadi solid.
const double _batasGulir = 40;

/// Lebar maksimal kartu pencarian, banner, dan keadaan kosong.
const double _lebarNyaman = 768;

class BerandaScreen extends StatefulWidget {
  const BerandaScreen({
    super.key,
    required this.profil,
    required this.cari,
    required this.kataKunci,
    required this.onCariBerubah,
    required this.onCariKirim,
    required this.onHapusPencarian,
    required this.navbar,
    this.nama,
    this.muatLokasi,
    this.muatAktif,
    this.muatRiwayat,
    this.ambilPosisi,
  });

  final Future<Map<String, dynamic>> profil;

  /// Mengalahkan nama dari [profil] (mis. setelah profil diubah).
  final String? nama;
  final TextEditingController cari;
  final String kataKunci;
  final ValueChanged<String> onCariBerubah;
  final ValueChanged<String> onCariKirim;
  final VoidCallback onHapusPencarian;

  /// Navbar yang menumpang di atas hero; transparan selama belum digulir.
  final Widget Function(bool transparan) navbar;

  /// Sumber data; bawaan layanan asli (diganti saat uji).
  final Future<List<Map<String, dynamic>>> Function(String kataKunci)?
      muatLokasi;
  final Future<Map<String, dynamic>?> Function()? muatAktif;
  final Future<List<Map<String, dynamic>>> Function()? muatRiwayat;
  final Future<Posisi> Function()? ambilPosisi;

  @override
  State<BerandaScreen> createState() => _BerandaScreenState();
}

class _BerandaScreenState extends State<BerandaScreen> {
  final _gulir = ScrollController();
  final _tergulir = ValueNotifier<bool>(false);

  /// Navbar dibuat solid selama dipakai lewat keyboard.
  final _fokusNavbar = ValueNotifier<bool>(false);

  /// Semua lokasi (untuk pilihan kota) dan hasil pencarian saat ini.
  /// Null selama belum pernah berhasil atau gagal dimuat.
  List<Map<String, dynamic>>? _semua;
  List<Map<String, dynamic>>? _hasil;
  bool _gagal = false;
  int _token = 0;

  /// Kota pilihan manual. Selama belum memilih manual, kota mengikuti GPS.
  String? _pilihanKota;
  bool _kotaManual = false;

  /// Chip "Terdekat" dimatikan: urut nama walau posisi diketahui.
  bool _urutNama = false;
  bool _mencariLokasi = false;
  String? _statusLokasi;

  late Future<Map<String, dynamic>?> _aktif;
  List<Map<String, dynamic>>? _riwayat;
  bool _riwayatGagal = false;

  @override
  void initState() {
    super.initState();
    _muatLokasi();
    _aktif = _ambilAktif();
    _muatRiwayat();
    _gulir.addListener(_saatDigulir);
    versiData.addListener(_muatPesanan);
    tabAktif.addListener(_saatTabBerubah);
    posisiPengguna.addListener(_saatPosisiBerubah);
    if (posisiPengguna.value == null && !lokasiOtomatisDiminta) {
      // Ditandai sebelum bertanya supaya tidak bertanya lagi.
      lokasiOtomatisDiminta = true;
      _mintaLokasi();
    }
  }

  @override
  void dispose() {
    versiData.removeListener(_muatPesanan);
    tabAktif.removeListener(_saatTabBerubah);
    posisiPengguna.removeListener(_saatPosisiBerubah);
    _gulir.dispose();
    _tergulir.dispose();
    _fokusNavbar.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant BerandaScreen old) {
    super.didUpdateWidget(old);
    if (old.kataKunci != widget.kataKunci) _muatLokasi();
  }

  void _saatDigulir() => _tergulir.value = _gulir.offset > _batasGulir;

  void _saatPosisiBerubah() {
    if (mounted) setState(() {});
  }

  /// [ulang]: tombol "Gunakan lokasi saya" (kota kembali mengikuti GPS).
  /// [urutJarak]: chip "Terdekat" (langsung urut jarak).
  /// Permintaan otomatis tidak menampilkan pesan apa pun.
  Future<void> _mintaLokasi({bool ulang = false, bool urutJarak = false}) async {
    if (_mencariLokasi) return;
    final tampil = ulang || urutJarak;
    _mencariLokasi = true;
    if (tampil) setState(() => _statusLokasi = 'Mencari lokasimu…');
    try {
      final p = await (widget.ambilPosisi ?? ambilPosisiPengguna)();
      if (mounted) {
        setState(() {
          _statusLokasi = null;
          if (ulang) _kotaManual = false;
          if (urutJarak) _urutNama = false;
        });
      }
      posisiPengguna.value = p;
    } on LokasiGagal catch (e) {
      if (mounted && tampil) setState(() => _statusLokasi = e.pesan);
    } finally {
      _mencariLokasi = false;
    }
  }

  void _tekanTerdekat() {
    if (posisiPengguna.value == null) {
      _mintaLokasi(urutJarak: true);
    } else {
      setState(() => _urutNama = !_urutNama);
    }
  }

  Future<List<Map<String, dynamic>>> _ambilLokasi(String kata) {
    final muat = widget.muatLokasi;
    if (muat != null) return muat(kata);
    return LokasiService().cariLokasi(kataKunci: kata);
  }

  Future<void> _muatLokasi() async {
    final token = ++_token;
    final kata = widget.kataKunci;
    try {
      final hasil = await _ambilLokasi(kata);
      final semua =
          kata.isEmpty ? hasil : (_semua ?? await _ambilLokasi(''));
      if (!mounted || token != _token) return;
      setState(() {
        _hasil = hasil;
        _semua = semua;
        _gagal = false;
      });
    } catch (_) {
      if (!mounted || token != _token) return;
      setState(() => _gagal = true);
    }
  }

  /// Pesanan aktif hanya pelengkap: kalau gagal, banner tidak ditampilkan.
  Future<Map<String, dynamic>?> _ambilAktif() async {
    try {
      final muat = widget.muatAktif;
      return await (muat != null ? muat() : PemesananService().pesananAktif());
    } catch (_) {
      return null;
    }
  }

  Future<void> _muatRiwayat() async {
    try {
      final muat = widget.muatRiwayat;
      final data = await (muat != null
          ? muat()
          : PemesananService().daftarRiwayat(perHalaman: 3));
      if (!mounted) return;
      setState(() {
        _riwayat = data;
        _riwayatGagal = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _riwayatGagal = true);
    }
  }

  void _muatPesanan() {
    if (!mounted) return;
    setState(() {
      _aktif = _ambilAktif();
    });
    _muatRiwayat();
  }

  void _saatTabBerubah() {
    if (tabAktif.value == 0) _muatPesanan();
  }

  /// Banner pesanan aktif menuju layar yang sesuai status.
  void _bukaAktif(Map<String, dynamic> p) {
    switch (aksiBooking(p['status'] as String?)) {
      case AksiBooking.lanjutBayar:
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => KonfirmasiPesananScreen(pemesanan: p),
          ),
        );
      case AksiBooking.checkIn:
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => CheckInScreen(pemesanan: p)),
        );
      case AksiBooking.parkirBerlangsung:
        bukaBooking();
      case AksiBooking.tidakAda:
        break;
    }
  }

  Future<void> _bukaSlot(Map<String, dynamic> lokasi) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => PilihSlotScreen(lokasi: lokasi)),
    );
    if (!mounted) return;
    _muatLokasi();
    _muatPesanan();
  }

  @override
  Widget build(BuildContext context) {
    final lebar = MediaQuery.sizeOf(context).width;
    final md = lebar >= batasDesktop;
    final sisi = lebar >= 1024 ? 48.0 : (md ? 32.0 : 16.0);
    // Hero memanjang di belakang navbar.
    final tinggiHero =
        MediaQuery.paddingOf(context).top + (md ? 500.0 : 360.0);
    // Bagian kartu pencarian yang menumpang di atas hero.
    final tumpang = md ? 96.0 : 80.0;
    final antarBagian = SizedBox(height: md ? 32 : 24);

    final semua = _semua ?? const <Map<String, dynamic>>[];
    final posisi = posisiPengguna.value;
    final kota = daftarKota(semua);
    final kotaGps =
        posisi == null ? null : kotaTerdekat(semua, posisi.lat, posisi.lng);
    final dipilih = kotaAktif(kota, _kotaManual ? _pilihanKota : kotaGps);

    Widget isi(Widget anak) => Padding(
          padding: EdgeInsets.symmetric(horizontal: sisi),
          child: anak,
        );

    return Stack(
      children: [
        Positioned.fill(
          child: SingleChildScrollView(
            controller: _gulir,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Stack(
                  children: [
                    Positioned(
                      top: 0,
                      left: 0,
                      right: 0,
                      height: tinggiHero,
                      child: _hero(dipilih),
                    ),
                    Padding(
                      padding: EdgeInsets.only(top: tinggiHero - tumpang),
                      child: isi(
                        Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(
                                maxWidth: _lebarNyaman),
                            child: KartuPencarian(
                              controller: widget.cari,
                              onBerubah: widget.onCariBerubah,
                              onKirim: widget.onCariKirim,
                              kota: kota,
                              kotaDipilih: dipilih,
                              onPilihKota: (k) => setState(() {
                                _pilihanKota = k;
                                _kotaManual = true;
                              }),
                              adaPosisi: posisi != null,
                              urutJarak: posisi != null && !_urutNama,
                              onTerdekat: _tekanTerdekat,
                              onGunakanLokasi: () => _mintaLokasi(ulang: true),
                              statusLokasi: _statusLokasi,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: md ? 40 : 32),
                isi(_bannerAktif()),
                isi(_judul(dipilih)),
                const SizedBox(height: 16),
                _daftar(dipilih, sisi),
                antarBagian,
                isi(
                  Align(
                    alignment: Alignment.centerLeft,
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                          maxWidth: md ? 576 : double.infinity),
                      child: RiwayatTerakhir(
                        data: _riwayat,
                        gagal: _riwayatGagal,
                        onLihatSemua: () => bukaBooking(riwayat: true),
                        onBuka: _bukaRiwayat,
                      ),
                    ),
                  ),
                ),
                SizedBox(height: md ? 40 : 24),
              ],
            ),
          ),
        ),
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: Focus(
            canRequestFocus: false,
            skipTraversal: true,
            onFocusChange: (fokus) => _fokusNavbar.value = fokus &&
                FocusManager.instance.highlightMode ==
                    FocusHighlightMode.traditional,
            child: ListenableBuilder(
              listenable: Listenable.merge([_tergulir, _fokusNavbar]),
              builder: (context, _) => widget
                  .navbar(!_tergulir.value && !_fokusNavbar.value),
            ),
          ),
        ),
      ],
    );
  }

  void _bukaRiwayat(Map<String, dynamic> p) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => RiwayatDetailScreen(pemesanan: p)),
    );
  }

  Widget _hero(String? kota) {
    return FutureBuilder<Map<String, dynamic>>(
      future: widget.profil,
      builder: (context, snap) {
        final depan =
            namaDepan(widget.nama ?? (snap.data?['nama'] as String?));
        return HeroBeranda(
          kota: kota == kotaLainnya ? null : kota,
          sapaan: depan.isEmpty ? 'Hey' : 'Hey, $depan',
        );
      },
    );
  }

  Widget _bannerAktif() {
    return FutureBuilder<Map<String, dynamic>?>(
      future: _aktif,
      builder: (context, snap) {
        final p = snap.data;
        if (p == null) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.only(bottom: 24),
          child: Material(
            color: AppColors.permukaanAlt,
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => _bukaAktif(p),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    const Icon(Icons.confirmation_number_outlined, size: 20),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text.rich(
                            TextSpan(children: [
                              const TextSpan(text: 'Kamu punya pesanan aktif '),
                              TextSpan(
                                text: kodePesanan(p),
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700),
                              ),
                            ]),
                            style: const TextStyle(fontSize: 14),
                          ),
                          if (p['status'] == 'menunggu_bayar')
                            SisaWaktuBayar(
                                key: ValueKey(p['id']), pemesanan: p),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right_rounded),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  /// Lokasi kota terpilih. Bila posisi diketahui: diberi jarak dan urut dari
  /// yang terdekat (kecuali chip Terdekat dimatikan). Selain itu yang buka
  /// lebih dulu lalu urut nama.
  List<Map<String, dynamic>> _tampil(String? kota) {
    final data = saringKota(_hasil ?? const [], kota);
    final p = posisiPengguna.value;
    if (p == null) return urutkanMal(data, DateTime.now());
    final berjarak = beriJarak(data, p.lat, p.lng);
    return _urutNama
        ? urutkanMal(berjarak, DateTime.now())
        : urutkanJarak(berjarak);
  }

  Widget _judul(String? kota) {
    final cari = widget.kataKunci;
    final md = MediaQuery.sizeOf(context).width >= batasDesktop;
    final n = _gagal ? 0 : _tampil(kota).length;
    const abu = TextStyle(fontSize: 14, color: AppColors.slate500);

    Widget? kanan;
    if (cari.isNotEmpty) {
      kanan = Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 4,
        children: [
          Text.rich(
            TextSpan(children: [
              const TextSpan(text: 'Hasil untuk “'),
              TextSpan(
                text: cari,
                style: const TextStyle(
                    fontWeight: FontWeight.w600, color: AppColors.primer),
              ),
              const TextSpan(text: '” ·'),
            ]),
            style: abu,
          ),
          InkWell(
            onTap: widget.onHapusPencarian,
            child: const Text(
              'Hapus pencarian',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                decoration: TextDecoration.underline,
              ),
            ),
          ),
        ],
      );
    } else if (n > 0) {
      kanan = Text('$n lokasi', style: abu);
    }

    return SizedBox(
      width: double.infinity,
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.end,
        spacing: 16,
        runSpacing: 4,
        children: [
          Text(
            kota == null || kota == kotaLainnya ? 'Mal Parkir' : 'Mal di $kota',
            style: TextStyle(
                fontSize: md ? 24 : 20, fontWeight: FontWeight.w700),
          ),
          ?kanan,
        ],
      ),
    );
  }

  Widget _daftar(String? kota, double sisi) {
    if (_hasil == null && !_gagal) {
      return const Padding(
        padding: EdgeInsets.all(32),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    final data = _tampil(kota);
    if (!_gagal && data.isNotEmpty) {
      return CarouselMal(
        key: ValueKey('$kota|${widget.kataKunci}|'
            '${posisiPengguna.value}|$_urutNama'),
        data: data,
        sisi: sisi,
        onTap: _bukaSlot,
      );
    }
    final tidakCocok = !_gagal && widget.kataKunci.isNotEmpty;
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: sisi),
      child: Align(
        alignment: Alignment.centerLeft,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: _lebarNyaman),
          child: tidakCocok
              ? _kosong(
                  'Tidak ada mal yang cocok',
                  'Coba kata kunci lain atau pilih kota lain.',
                  tombol: 'Tampilkan semua mal',
                )
              : _kosong(
                  'Data lahan parkir belum tersedia',
                  'Silakan coba lagi nanti.',
                ),
        ),
      ),
    );
  }

  Widget _kosong(String judul, String sub, {String? tombol}) {
    return CustomPaint(
      foregroundPainter: DashedBorderPainter(warna: AppColors.garis),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 48),
        decoration: BoxDecoration(
          color: AppColors.permukaan,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Column(
          children: [
            Text(judul,
                textAlign: TextAlign.center,
                style:
                    const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
            const SizedBox(height: 4),
            Text(sub,
                textAlign: TextAlign.center,
                style: const TextStyle(
                    fontSize: 14, color: AppColors.slate500)),
            if (tombol != null) ...[
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: widget.onHapusPencarian,
                style: const ButtonStyle(
                  minimumSize: WidgetStatePropertyAll(Size(0, 40)),
                  padding: WidgetStatePropertyAll(
                      EdgeInsets.symmetric(horizontal: 20)),
                ),
                child: Text(tombol),
              ),
            ],
          ],
        ),
      ),
    );
  }
}