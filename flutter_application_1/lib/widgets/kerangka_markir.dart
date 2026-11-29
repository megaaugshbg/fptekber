import 'package:flutter/material.dart';

import '../screens/booking_screen.dart';
import '../services/auth_service.dart';
import '../theme/app_theme.dart';
import 'ikon_markir.dart';
import 'markir_widgets.dart';

/// Tab aktif kerangka utama: 0 Beranda, 1 Booking, 2 Profil.
/// Dibagi supaya layar yang di-push (mis. Konfirmasi) bisa memilih tab
/// tujuan sebelum kembali ke kerangka.
final ValueNotifier<int> tabAktif = ValueNotifier<int>(0);

/// Buka tab Booking pada sub-tab Aktif (bawaan) atau Riwayat.
void bukaBooking({bool riwayat = false}) {
  subTabBooking.value = riwayat ? 1 : 0;
  tabAktif.value = 1;
}

Future<void> keluarDariAplikasi(BuildContext context) async {
  try {
    await AuthService().keluar();
    // AuthGate otomatis kembali ke halaman Login.
    if (context.mounted) Navigator.of(context).popUntil((r) => r.isFirst);
  } catch (e) {
    if (context.mounted) pesanSnack(context, AuthService.pesanError(e));
  }
}

/// Navbar atas selebar layar, mengikuti navbar web PPPL.
/// Lebar: logo | cari | HOME RIWAYAT PROFIL | nama + Keluar.
/// HP: logo + ikon Keluar, kolom cari di baris kedua.
class NavbarAtas extends StatelessWidget {
  const NavbarAtas({
    super.key,
    this.cari,
    this.onCariBerubah,
    this.onCariKirim,
    this.nama,
    this.tab,
    this.onTab,
    this.transparan = false,
    this.menumpang = false,
  });

  /// Navbar Beranda yang melayang di atas isi: berbayang saat solid.
  final bool menumpang;

  /// Di atas foto: latar bening, isi terang, kolom cari disembunyikan.
  final bool transparan;

  Color get _warna => transparan ? AppColors.onPrimer : AppColors.primer;

  /// Jika null, kolom cari tidak ditampilkan.
  final TextEditingController? cari;
  final ValueChanged<String>? onCariBerubah;
  final ValueChanged<String>? onCariKirim;
  final String? nama;
  final int? tab;
  final ValueChanged<int>? onTab;

  @override
  Widget build(BuildContext context) {
    final lebar = MediaQuery.sizeOf(context).width;
    final desktop = lebar >= batasDesktop;
    // Lebar menengah: logo dan jarak dirapatkan, nama disembunyikan,
    // supaya kolom cari tidak menyusut.
    final sempit = lebar < 1024;
    final jarak = sempit ? 16.0 : 24.0;
    final kolomCari = cari == null
        ? null
        : _KolomCari(
            controller: cari!,
            onBerubah: onCariBerubah,
            onKirim: onCariKirim,
          );

    final Widget isi;
    if (desktop) {
      isi = SizedBox(
        height: 80,
        child: Row(
          children: [
            LogoMarkir(height: sempit ? 48 : 60, krem: transparan),
            SizedBox(width: jarak),
            Expanded(
              child: Row(
                children: [
                  if (kolomCari != null) ...[
                    // Menu menempel setelah kolom cari, seperti saat solid.
                    Flexible(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 384),
                        // Tempatnya tetap dipesan agar menu tidak melompat.
                        child: Visibility(
                          visible: !transparan,
                          maintainSize: true,
                          maintainAnimation: true,
                          maintainState: true,
                          child: kolomCari,
                        ),
                      ),
                    ),
                    SizedBox(width: jarak),
                  ],
                  if (tab != null && onTab != null)
                    _MenuTengah(
                      tengah: transparan,
                      child: _menuUtama(jarak),
                    ),
                ],
              ),
            ),
            SizedBox(width: jarak),
            if (nama != null && !sempit) ...[
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 160),
                child: Text(
                  nama!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14,
                    color: transparan
                        ? AppColors.onPrimer.withValues(alpha: 0.85)
                        : AppColors.slate500,
                  ),
                ),
              ),
              const SizedBox(width: 12),
            ],
            OutlinedButton(
              onPressed: () => keluarDariAplikasi(context),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(0, 34),
                padding: const EdgeInsets.symmetric(horizontal: 16),
                foregroundColor: _warna,
                side: BorderSide(
                  color: transparan
                      ? AppColors.onPrimer.withValues(alpha: 0.5)
                      : AppColors.garis,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                textStyle: const TextStyle(
                    fontFamily: fontUtama,
                    fontSize: 14,
                    fontWeight: FontWeight.w500),
              ),
              child: const Text('Keluar'),
            ),
          ],
        ),
      );
    } else {
      isi = Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                LogoMarkir(height: 42, krem: transparan),
                const Spacer(),
                IconButton(
                  tooltip: 'Keluar',
                  constraints:
                      const BoxConstraints.tightFor(width: 40, height: 40),
                  padding: EdgeInsets.zero,
                  hoverColor: transparan
                      ? AppColors.onPrimer.withValues(alpha: 0.15)
                      : AppColors.permukaanAlt,
                  icon: IkonMarkir(BentukIkon.keluar,
                      warna: _warna, ukuran: 20, tebal: 2),
                  onPressed: () => keluarDariAplikasi(context),
                ),
              ],
            ),
            if (kolomCari != null && !transparan) ...[
              const SizedBox(height: 12),
              kolomCari,
            ],
          ],
        ),
      );
    }

    return AnimatedContainer(
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 200),
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.permukaan
            .withValues(alpha: transparan ? 0 : (menumpang ? 0.95 : 1)),
        boxShadow: menumpang
            ? [
                BoxShadow(
                  color: Colors.black.withValues(alpha: transparan ? 0 : 0.05),
                  blurRadius: 3,
                  offset: const Offset(0, 1),
                ),
              ]
            : null,
        border: Border(
          bottom: BorderSide(
            color: AppColors.garis.withValues(alpha: transparan ? 0 : 1),
          ),
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: !desktop ? 16 : (lebar >= 1024 ? 48 : 32),
          ),
          child: isi,
        ),
      ),
    );
  }

  /// Menu desktop. RIWAYAT membuka halaman Booking pada tab Riwayat.
  Widget _menuUtama(double jarak) {
    return ValueListenableBuilder<int>(
      valueListenable: subTabBooking,
      builder: (context, sub, _) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _MenuNav('Home',
              warna: _warna, aktif: tab == 0, onTap: () => onTab!(0)),
          SizedBox(width: jarak),
          _MenuNav(
            'Riwayat',
            warna: _warna,
            aktif: tab == 1 && sub == 1,
            onTap: () {
              subTabBooking.value = 1;
              onTab!(1);
            },
          ),
          SizedBox(width: jarak),
          _MenuNav('Profil',
              warna: _warna, aktif: tab == 2, onTap: () => onTab!(2)),
        ],
      ),
    );
  }
}

/// Menggeser menu ke tengah layar saat [tengah], dengan animasi.
class _MenuTengah extends StatefulWidget {
  const _MenuTengah({required this.tengah, required this.child});

  final bool tengah;
  final Widget child;

  @override
  State<_MenuTengah> createState() => _MenuTengahState();
}

class _MenuTengahState extends State<_MenuTengah> {
  double _geser = 0;

  /// Jarak dari posisi asli (tanpa geseran) ke tengah layar.
  void _ukur() {
    if (!mounted) return;
    final kotak = context.findRenderObject() as RenderBox?;
    if (kotak == null || !kotak.hasSize) return;
    final kiri = kotak.localToGlobal(Offset.zero).dx;
    final geser =
        MediaQuery.sizeOf(context).width / 2 - (kiri + kotak.size.width / 2);
    if ((geser - _geser).abs() > 0.5) setState(() => _geser = geser);
  }

  @override
  Widget build(BuildContext context) {
    // Diukur ulang tiap dibangun: lebar layar atau menu bisa berubah.
    MediaQuery.sizeOf(context);
    WidgetsBinding.instance.addPostFrameCallback((_) => _ukur());
    return TweenAnimationBuilder<double>(
      tween: Tween(end: widget.tengah ? _geser : 0),
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 500),
      curve: const Cubic(0.22, 0.61, 0.36, 1),
      child: widget.child,
      builder: (context, x, anak) =>
          Transform.translate(offset: Offset(x, 0), child: anak),
    );
  }
}

/// Satu menu: huruf kapital, tebal, aktif bergaris bawah.
class _MenuNav extends StatefulWidget {
  const _MenuNav(
    this.label, {
    required this.warna,
    required this.aktif,
    required this.onTap,
  });

  final String label;
  final Color warna;
  final bool aktif;
  final VoidCallback onTap;

  @override
  State<_MenuNav> createState() => _MenuNavState();
}

class _MenuNavState extends State<_MenuNav> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final garis = widget.aktif
        ? widget.warna
        : _hover
            ? widget.warna.withValues(
                alpha: widget.warna == AppColors.onPrimer ? 0.5 : 0.3)
            : Colors.transparent;
    return InkWell(
      onTap: widget.onTap,
      onHover: (h) => setState(() => _hover = h),
      hoverColor: Colors.transparent,
      child: Container(
        padding: const EdgeInsets.only(bottom: 2),
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: garis, width: 2)),
        ),
        child: Text(
          widget.label.toUpperCase(),
          semanticsLabel: widget.label,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.35,
            color: widget.warna,
          ),
        ),
      ),
    );
  }
}

/// Kolom cari berbentuk pil dengan ring tipis saat fokus.
class _KolomCari extends StatelessWidget {
  const _KolomCari({required this.controller, this.onBerubah, this.onKirim});

  final TextEditingController controller;
  final ValueChanged<String>? onBerubah;
  final ValueChanged<String>? onKirim;

  @override
  Widget build(BuildContext context) {
    return Focus(
      canRequestFocus: false,
      skipTraversal: true,
      child: Builder(
        builder: (context) {
          final fokus = Focus.of(context).hasFocus;
          return Container(
            height: 38,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: AppColors.latar,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: fokus ? AppColors.primer : AppColors.garis,
              ),
              boxShadow: fokus
                  ? [
                      BoxShadow(
                        color: AppColors.primer.withValues(alpha: 0.2),
                        spreadRadius: 2,
                      ),
                    ]
                  : null,
            ),
            child: Row(
              children: [
                const IkonMarkir(BentukIkon.cari,
                    warna: AppColors.slate400, ukuran: 16, tebal: 2),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: controller,
                    onChanged: onBerubah,
                    onSubmitted: onKirim,
                    textInputAction: TextInputAction.search,
                    maxLength: 100,
                    style: const TextStyle(
                        fontSize: 14, color: AppColors.primer),
                    decoration: const InputDecoration(
                      hintText: 'Cari mal atau lokasi parkir…',
                      hintStyle: TextStyle(color: AppColors.slate400),
                      counterText: '',
                      isCollapsed: true,
                      contentPadding: EdgeInsets.zero,
                      filled: false,
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// Navigasi bawah (HP): Beranda, Booking, Profil.
class NavBawah extends StatelessWidget {
  const NavBawah({super.key, required this.index, required this.onTap});

  final int index;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.permukaan,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        border: Border(top: BorderSide(color: AppColors.garis)),
        boxShadow: [
          BoxShadow(
            color: AppColors.bayangan,
            blurRadius: 16,
            offset: Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.only(bottom: 8),
        child: Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Row(
            children: [
              _item(0, 'Beranda', BentukIkon.beranda),
              _item(1, 'Booking', BentukIkon.booking),
              _item(2, 'Profil', BentukIkon.profil),
            ],
          ),
        ),
      ),
    );
  }

  Widget _item(int i, String label, BentukIkon ikon) {
    final aktif = index == i;
    final warna = aktif ? AppColors.primer : AppColors.slate500;
    return Expanded(
      child: Semantics(
        selected: aktif,
        button: true,
        child: InkWell(
          onTap: () {
            // Menu Booking selalu membuka Booking Aktif.
            if (i == 1) subTabBooking.value = 0;
            onTap(i);
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                IkonMarkir(ikon, warna: warna, terisi: aktif),
                const SizedBox(height: 2),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 11,
                    color: warna,
                    fontWeight: aktif ? FontWeight.w600 : FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
