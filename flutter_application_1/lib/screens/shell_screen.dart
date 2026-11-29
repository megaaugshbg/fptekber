import 'dart:async';

import 'package:flutter/material.dart';

import '../services/auth_service.dart';
import '../widgets/kerangka_markir.dart';
import '../widgets/markir_widgets.dart';
import '../widgets/navbar_penuh.dart';
import 'beranda_screen.dart';
import 'booking_screen.dart';
import 'profil_screen.dart';

/// Kerangka setelah login: navbar atas, tab, dan navigasi bawah (HP).
class ShellScreen extends StatefulWidget {
  const ShellScreen({super.key});

  @override
  State<ShellScreen> createState() => _ShellScreenState();
}

class _ShellScreenState extends State<ShellScreen> {
  final _cari = TextEditingController();
  Timer? _debounce;
  String _kataKunci = '';
  String? _namaOverride;
  late final _profil = AuthService().ambilProfil();

  @override
  void initState() {
    super.initState();
    subTabBooking.value = 0;
    tabAktif.value = 0;
    permintaanCari.addListener(_terimaCari);
  }

  @override
  void dispose() {
    permintaanCari.removeListener(_terimaCari);
    _debounce?.cancel();
    _cari.dispose();
    super.dispose();
  }

  /// Tunggu 400 ms setelah user berhenti mengetik, baru cari.
  void _onCari(String teks) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      if (mounted) setState(() => _kataKunci = teks.trim());
    });
  }

  /// Enter di kolom cari: cari sekarang dan tampilkan hasil di Beranda.
  void _kirimCari(String teks) {
    _debounce?.cancel();
    setState(() => _kataKunci = teks.trim());
    tabAktif.value = 0;
  }

  /// Pencarian yang dikirim navbar di layar lain.
  void _terimaCari() {
    final teks = permintaanCari.value;
    if (teks == null) return;
    permintaanCari.value = null;
    _cari.text = teks;
    _kirimCari(teks);
  }

  void _hapusCari() {
    _debounce?.cancel();
    _cari.clear();
    setState(() => _kataKunci = '');
  }

  Widget _navbar({bool transparan = false, bool menumpang = false}) =>
      NavbarPenuh(
        controller: _cari,
        onCariBerubah: _onCari,
        onCariKirim: _kirimCari,
        profil: _profil,
        nama: _namaOverride,
        transparan: transparan,
        menumpang: menumpang,
      );

  @override
  Widget build(BuildContext context) {
    final desktop = MediaQuery.sizeOf(context).width >= batasDesktop;
    return ValueListenableBuilder<int>(
      valueListenable: tabAktif,
      builder: (context, tab, _) {
        return Scaffold(
          body: Column(
            children: [
              // Di Beranda navbar menumpang di atas hero (diatur di sana).
              tab == 0 ? const SizedBox.shrink() : _navbar(),
              Expanded(
                child: IndexedStack(
                  index: tab,
                  children: [
                    BerandaScreen(
                      profil: _profil,
                      nama: _namaOverride,
                      cari: _cari,
                      kataKunci: _kataKunci,
                      onCariBerubah: _onCari,
                      onCariKirim: _kirimCari,
                      onHapusPencarian: _hapusCari,
                      navbar: (transparan) =>
                          _navbar(transparan: transparan, menumpang: true),
                    ),
                    const BookingScreen(),
                    ProfilScreen(
                      onNamaBerubah: (namaBaru) {
                        if (mounted) setState(() => _namaOverride = namaBaru);
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
          bottomNavigationBar: desktop
              ? null
              : NavBawah(index: tab, onTap: (i) => tabAktif.value = i),
        );
      },
    );
  }
}