import 'package:flutter/material.dart';

import '../../services/data_beranda.dart';
import '../../theme/app_theme.dart';
import '../markir_widgets.dart';

/// Latar foto kota dengan lapisan warna dan sapaan di tengah.
class HeroBeranda extends StatelessWidget {
  const HeroBeranda({super.key, required this.kota, required this.sapaan});

  /// Null (kota tidak diketahui) memakai foto Surabaya.
  final String? kota;
  final String sapaan;

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final lebar = mq.size.width >= batasDesktop;
    final slug = kota == null ? 'surabaya' : slugKota(kota!);
    // Pada layar sempit foto dipotong menurut tinggi, jadi perlu lebih lebar
    // daripada layarnya supaya tidak buram.
    final tinggiDua = lebar ? 1000.0 : 720.0;
    final lebarCache = ((mq.size.width > tinggiDua ? mq.size.width : tinggiDua) *
            mq.devicePixelRatio)
        .round()
        .clamp(1, 1600);
    const warna = AppColors.primer;
    const bayanganTeks = [
      Shadow(color: Color(0x33000000), blurRadius: 4, offset: Offset(0, 2)),
    ];

    return Stack(
      fit: StackFit.expand,
      children: [
        const ColoredBox(color: warna),
        _Foto(
          key: ValueKey(slug),
          jalur: ['assets/images/kota/$slug.jpg', 'assets/images/mal/CITO.jpg'],
          lebarCache: lebarCache,
        ),
        // 1. Rata di seluruh hero.
        ColoredBox(color: warna.withValues(alpha: 0.55)),
        // 2. Gradasi di atas supaya menu navbar transparan terbaca.
        Align(
          alignment: Alignment.topCenter,
          child: SizedBox(
            height: 128 + mq.padding.top,
            width: double.infinity,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    warna.withValues(alpha: 0.45),
                    warna.withValues(alpha: 0),
                  ],
                ),
              ),
            ),
          ),
        ),
        // 3. Makin pekat dari 40% tinggi ke bawah.
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                warna.withValues(alpha: 0),
                warna.withValues(alpha: 0.4),
              ],
              stops: const [0.4, 1],
            ),
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(
            16,
            mq.padding.top + (lebar ? 80 : 64),
            16,
            lebar ? 128 : 96,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                sapaan,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: lebar ? 60 : 36,
                  height: lebar ? 1 : 1.11,
                  letterSpacing: lebar ? -1.5 : -0.9,
                  fontWeight: FontWeight.w700,
                  color: AppColors.onPrimer,
                  shadows: bayanganTeks,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Mau parkir di mana hari ini?',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: lebar ? 20 : 16,
                  fontWeight: FontWeight.w500,
                  color: AppColors.onPrimer,
                  shadows: bayanganTeks,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Foto yang memudar masuk setelah selesai dimuat.
class _Foto extends StatelessWidget {
  const _Foto({super.key, required this.jalur, required this.lebarCache});

  /// Dicoba berurutan bila berkas sebelumnya gagal.
  final List<String> jalur;
  final int lebarCache;

  Widget _gambar(BuildContext context, int i) {
    if (i >= jalur.length) return const SizedBox.shrink();
    final diam = MediaQuery.disableAnimationsOf(context);
    return Image.asset(
      jalur[i],
      fit: BoxFit.cover,
      width: double.infinity,
      height: double.infinity,
      cacheWidth: lebarCache,
      excludeFromSemantics: true,
      frameBuilder: (context, child, frame, langsung) {
        if (langsung || diam) return child;
        return AnimatedOpacity(
          opacity: frame == null ? 0 : 1,
          duration: const Duration(milliseconds: 400),
          curve: Curves.easeOut,
          child: child,
        );
      },
      errorBuilder: (context, _, _) => _gambar(context, i + 1),
    );
  }

  @override
  Widget build(BuildContext context) => _gambar(context, 0);
}
