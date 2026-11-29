import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'form_akun.dart';
import 'markir_widgets.dart';

/// Kerangka Login/Registrasi, mengikuti layouts/guest PPPL.
/// HP: satu kolom, kartu melengkung menempel ke bawah, logo di atas kartu.
/// Lebar (>= 1024): panel primer di kiri, kartu form di kanan.
class AuthLayout extends StatelessWidget {
  const AuthLayout({super.key, required this.child});

  /// PPPL memakai breakpoint lg di halaman ini, bukan [batasDesktop].
  static const double _batasDuaKolom = 1024;

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.latar,
      body: SafeArea(
        child: Stack(
          // Isi selebar layar supaya kartu berada di tengah.
          fit: StackFit.expand,
          children: [
            LayoutBuilder(
              builder: (context, c) => c.maxWidth >= _batasDuaKolom
                  ? _lebar(c)
                  : _sempit(c),
            ),
            // Kembali ke Landing.
            if (Navigator.canPop(context))
              const Align(
                alignment: Alignment.topLeft,
                child: Padding(
                  padding: EdgeInsets.all(8),
                  child: BackButton(color: AppColors.primer),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _sempit(BoxConstraints c) {
    return SingleChildScrollView(
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: c.maxHeight),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            const SizedBox(height: 56),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 448),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 40),
                decoration: BoxDecoration(
                  color: AppColors.permukaan,
                  borderRadius:
                      const BorderRadius.vertical(top: Radius.circular(24)),
                  border: Border.all(color: AppColors.garis),
                  boxShadow: bayanganKartu,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Center(
                      child: MunculNaik(
                        tunda: Duration(milliseconds: 100),
                        durasi: Duration(milliseconds: 600),
                        child: LogoMarkir(height: 120),
                      ),
                    ),
                    const SizedBox(height: 8),
                    child,
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _lebar(BoxConstraints c) {
    return SingleChildScrollView(
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: c.maxHeight),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1152),
            child: Padding(
              padding: const EdgeInsets.all(40),
              child: Row(
                children: [
                  const Expanded(child: _PanelKiri()),
                  const SizedBox(width: 48),
                  Expanded(
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 448),
                        child: KartuPutih(
                          radius: 24,
                          padding: const EdgeInsets.all(40),
                          child: child,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PanelKiri extends StatelessWidget {
  const _PanelKiri();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 640,
      padding: const EdgeInsets.all(40),
      alignment: Alignment.bottomLeft,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        // Tanpa foto, gradasi PPPL di atas panel primer tampak primer penuh.
        color: AppColors.primer,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const MunculNaik(
            tunda: Duration(milliseconds: 100),
            durasi: Duration(milliseconds: 600),
            child: LogoMarkir(height: 130, krem: true),
          ),
          const SizedBox(height: 8),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 384),
            child: Text(
              'Pesan slot parkir sebelum berangkat, datang tinggal scan.',
              style: TextStyle(
                color: AppColors.onPrimer.withValues(alpha: 0.9),
                fontSize: 18,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
