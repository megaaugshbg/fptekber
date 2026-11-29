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
  });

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
            const LogoMarkir(height: 60),
            const SizedBox(width: 24),
            Expanded(
              child: Row(
                children: [
                  if (kolomCari != null) ...[
                    Flexible(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 384),
                        child: kolomCari,
                      ),
                    ),
                    const SizedBox(width: 24),
                  ],
                  if (tab != null && onTab != null) _menuUtama(),
                ],
              ),
            ),
            const SizedBox(width: 24),
            if (nama != null) ...[
              ConstrainedBox(
                // Di layar sempit nama dipendekkan agar kolom cari tetap terpakai.
                constraints: BoxConstraints(maxWidth: lebar < 1024 ? 80 : 160),
                child: Text(
                  nama!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontSize: 14, color: AppColors.slate500),
                ),
              ),
              const SizedBox(width: 12),
            ],
            OutlinedButton(
              onPressed: () => keluarDariAplikasi(context),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(0, 34),
                padding: const EdgeInsets.symmetric(horizontal: 16),
                side: const BorderSide(color: AppColors.garis),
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
                const LogoMarkir(height: 42),
                const Spacer(),
                IconButton(
                  tooltip: 'Keluar',
                  constraints:
                      const BoxConstraints.tightFor(width: 40, height: 40),
                  padding: EdgeInsets.zero,
                  hoverColor: AppColors.permukaanAlt,
                  icon: const IkonMarkir(BentukIkon.keluar,
                      warna: AppColors.primer, ukuran: 20, tebal: 2),
                  onPressed: () => keluarDariAplikasi(context),
                ),
              ],
            ),
            if (kolomCari != null) ...[
              const SizedBox(height: 12),
              kolomCari,
            ],
          ],
        ),
      );
    }

    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: AppColors.permukaan,
        border: Border(bottom: BorderSide(color: AppColors.garis)),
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
  Widget _menuUtama() {
    return ValueListenableBuilder<int>(
      valueListenable: subTabBooking,
      builder: (context, sub, _) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _MenuNav('Home', aktif: tab == 0, onTap: () => onTab!(0)),
          const SizedBox(width: 24),
          _MenuNav(
            'Riwayat',
            aktif: tab == 1 && sub == 1,
            onTap: () {
              subTabBooking.value = 1;
              onTab!(1);
            },
          ),
          const SizedBox(width: 24),
          _MenuNav('Profil', aktif: tab == 2, onTap: () => onTab!(2)),
        ],
      ),
    );
  }
}

/// Satu menu: huruf kapital, tebal, aktif bergaris bawah.
class _MenuNav extends StatefulWidget {
  const _MenuNav(this.label, {required this.aktif, required this.onTap});

  final String label;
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
        ? AppColors.primer
        : _hover
            ? AppColors.primer.withValues(alpha: 0.3)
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
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.35,
            color: AppColors.primer,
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
