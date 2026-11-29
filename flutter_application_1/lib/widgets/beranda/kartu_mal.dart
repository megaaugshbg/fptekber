import 'package:flutter/material.dart';

import '../../services/data_beranda.dart';
import '../../services/validasi_akun.dart';
import '../../theme/app_theme.dart';

const _gayaNama = TextStyle(
  fontFamily: fontUtama,
  fontSize: 16,
  height: 1.375,
  fontWeight: FontWeight.w600,
  letterSpacing: 0,
);

const _skalaAbu = ColorFilter.matrix([
  0.2126, 0.7152, 0.0722, 0, 0, //
  0.2126, 0.7152, 0.0722, 0, 0,
  0.2126, 0.7152, 0.0722, 0, 0,
  0, 0, 0, 1, 0,
]);

/// "Area · 10:00 - 22:00"; salah satunya boleh tidak ada.
String _barisInfo(Map<String, dynamic> d) =>
    [areaDari(d), ?jamOperasional(d)].where((t) => t.isNotEmpty).join(' · ');

/// Kartu satu mal: foto, nama, area dan jam, jumlah slot kosong.
class KartuMal extends StatefulWidget {
  const KartuMal({super.key, required this.data, required this.onTap});

  final Map<String, dynamic> data;
  final VoidCallback onTap;

  /// Tinggi isi kartu selebar [lebar], ikut skala teks pengguna.
  static double tinggi(
    BuildContext context,
    Map<String, dynamic> d,
    double lebar,
  ) {
    final skala = MediaQuery.textScalerOf(context);
    final pelukis = TextPainter(
      text: TextSpan(text: (d['nama'] as String?) ?? '-', style: _gayaNama),
      textDirection: TextDirection.ltr,
      textScaler: skala,
      maxLines: 2,
    )..layout(maxWidth: lebar - 34);
    final tinggiNama = pelukis.height;
    pelukis.dispose();

    var t = lebar * 10 / 16 + 34 + tinggiNama; // foto, jarak dalam, garis tepi
    if (_barisInfo(d).isNotEmpty) t += 6 + skala.scale(12) * 1.34;
    if (sedangTutup(d, DateTime.now())) t += 6 + skala.scale(12) * 1.34;
    t += 10 + skala.scale(14) * 1.43;
    if (d['jarak_km'] != null) t += 6 + skala.scale(12) * 1.34;
    return t + 2;
  }

  @override
  State<KartuMal> createState() => _KartuMalState();
}

class _KartuMalState extends State<KartuMal> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final d = widget.data;
    final nama = (d['nama'] as String?) ?? '-';
    final slot = (d['slot_tersedia'] as int?) ?? 0;
    final jarak = d['jarak_km'] as double?;
    final info = _barisInfo(d);
    final tutup = keteranganTutup(d, DateTime.now());
    final lama = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 250);

    Widget foto = _foto(context, d, nama);
    if (tutup != null) {
      foto = Opacity(
        opacity: 0.6,
        child: ColorFiltered(colorFilter: _skalaAbu, child: foto),
      );
    }

    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: AnimatedContainer(
        duration: lama,
        transform: Matrix4.translationValues(0, _hover ? -2 : 0, 0),
        decoration: BoxDecoration(
          color: AppColors.permukaan,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: _hover ? 0.1 : 0.05),
              blurRadius: _hover ? 6 : 2,
              offset: Offset(0, _hover ? 4 : 1),
            ),
          ],
        ),
        foregroundDecoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.garis),
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(16),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: widget.onTap,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AspectRatio(
                  aspectRatio: 16 / 10,
                  child: ColoredBox(
                    color: AppColors.permukaanAlt,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        ClipRect(
                          child: AnimatedScale(
                            scale: _hover ? 1.05 : 1,
                            duration: lama * 2,
                            curve: Curves.easeOut,
                            child: foto,
                          ),
                        ),
                        if (tutup != null)
                          const Positioned(
                            top: 12,
                            left: 12,
                            child: _LabelTutup(),
                          ),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        nama,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: _gayaNama,
                      ),
                      if (info.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(
                          info,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 12,
                              height: 1.34,
                              color: AppColors.slate500),
                        ),
                      ],
                      if (tutup != null) ...[
                        const SizedBox(height: 6),
                        _BarisIkon(Icons.schedule_rounded, tutup),
                      ],
                      const SizedBox(height: 10),
                      Text.rich(
                        slot > 0
                            ? TextSpan(children: [
                                TextSpan(
                                  text: '$slot',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w600),
                                ),
                                const TextSpan(
                                  text: ' slot kosong',
                                  style: TextStyle(color: AppColors.slate500),
                                ),
                              ])
                            : const TextSpan(
                                text: 'Slot penuh',
                                style: TextStyle(color: AppColors.slate500),
                              ),
                        maxLines: 1,
                        style: const TextStyle(fontSize: 14, height: 1.43),
                      ),
                      if (jarak != null) ...[
                        const SizedBox(height: 6),
                        _BarisIkon(
                          Icons.near_me_outlined,
                          '${jarak.toStringAsFixed(1).replaceAll('.', ',')} km '
                          'dari lokasimu',
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Bila foto utama gagal: coba foto menurut nama, lalu foto bawaan.
  Widget _foto(BuildContext context, Map<String, dynamic> d, String nama) {
    final lebarCache =
        (404 * MediaQuery.devicePixelRatioOf(context)).round().clamp(1, 1000);
    final jalur = <String>{
      fotoLokasi(d),
      fotoMal(nama),
      'assets/images/mal/default.png',
    }.toList();

    Widget gambar(int i) {
      if (i >= jalur.length) {
        return const Icon(Icons.local_parking_rounded,
            size: 44, color: AppColors.primer);
      }
      final sumber = jalur[i];
      final ImageProvider penyedia = sumber.startsWith('http')
          ? NetworkImage(sumber)
          : AssetImage(sumber) as ImageProvider;
      return Image(
        image: ResizeImage(penyedia, width: lebarCache),
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
        semanticLabel: nama,
        errorBuilder: (_, _, _) => gambar(i + 1),
      );
    }

    return gambar(0);
  }
}

class _BarisIkon extends StatelessWidget {
  const _BarisIkon(this.ikon, this.teks);

  final IconData ikon;
  final String teks;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(ikon, size: 14, color: AppColors.primer),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            teks,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
                fontSize: 12, height: 1.34, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }
}

class _LabelTutup extends StatelessWidget {
  const _LabelTutup();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.primer,
        borderRadius: BorderRadius.circular(999),
      ),
      child: const Text(
        'Tutup',
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: AppColors.onPrimer,
        ),
      ),
    );
  }
}
