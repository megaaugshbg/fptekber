import 'package:flutter/material.dart';

import '../screens/booking_screen.dart';
import '../services/auth_service.dart';
import 'kerangka_markir.dart';

/// Kata kunci yang dikirim dari navbar di luar kerangka utama.
/// ShellScreen mendengarkannya lalu mengosongkannya lagi.
final ValueNotifier<String?> permintaanCari = ValueNotifier<String?>(null);

/// Navbar penuh (logo, kolom cari, menu, nama, Keluar; versi HP) yang bisa
/// dipakai layar mana pun, cukup dengan `const NavbarPenuh()`.
///
/// Tanpa parameter: nama diambil dari profil, menu membuka tab di kerangka
/// utama, dan Enter pada kolom cari membuka hasilnya di Beranda.
class NavbarPenuh extends StatefulWidget {
  const NavbarPenuh({
    super.key,
    this.controller,
    this.onCariBerubah,
    this.onCariKirim,
    this.profil,
    this.nama,
    this.transparan = false,
    this.menumpang = false,
  });

  /// Navbar Beranda yang melayang di atas isi.
  final bool menumpang;

  /// Varian di atas foto: tanpa latar dan tanpa kolom cari.
  final bool transparan;

  final TextEditingController? controller;
  final ValueChanged<String>? onCariBerubah;
  final ValueChanged<String>? onCariKirim;

  /// Profil yang sudah dimuat pemanggil, supaya tidak diambil dua kali.
  final Future<Map<String, dynamic>>? profil;

  /// Mengalahkan nama dari [profil] (mis. setelah profil diubah).
  final String? nama;

  @override
  State<NavbarPenuh> createState() => _NavbarPenuhState();
}

class _NavbarPenuhState extends State<NavbarPenuh> {
  TextEditingController? _milikSendiri;
  late final Future<Map<String, dynamic>> _profil =
      widget.profil ?? AuthService().ambilProfil();

  TextEditingController get _cari =>
      widget.controller ?? (_milikSendiri ??= TextEditingController());

  @override
  void dispose() {
    _milikSendiri?.dispose();
    super.dispose();
  }

  void _bukaTab(int i) {
    tabAktif.value = i;
    Navigator.of(context).popUntil((r) => r.isFirst);
  }

  void _kirimCari(String teks) {
    permintaanCari.value = teks;
    _bukaTab(0);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, dynamic>>(
      future: _profil,
      builder: (context, snap) => ListenableBuilder(
        listenable: Listenable.merge([tabAktif, subTabBooking]),
        builder: (context, _) => NavbarAtas(
          cari: _cari,
          onCariBerubah: widget.onCariBerubah,
          onCariKirim: widget.onCariKirim ?? _kirimCari,
          nama: widget.nama ?? (snap.data?['nama'] as String?),
          tab: tabAktif.value,
          onTab: _bukaTab,
          transparan: widget.transparan,
          menumpang: widget.menumpang,
        ),
      ),
    );
  }
}
