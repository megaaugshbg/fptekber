import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'markir_widgets.dart';

/// Warna garis petak: primer 22%.
const _garisPetak = Color(0x38111178);
const _sisiPetak = BorderSide(color: _garisPetak, width: 2);

/// Di bawah lebar ini denah memakai ukuran ringkas.
const double _lebarRingkas = 640;

/// Denah satu lantai: dua kolom petak dengan lorong di tengah.
class DenahSlot extends StatelessWidget {
  const DenahSlot({
    super.key,
    required this.slot,
    required this.dipilih,
    required this.onPilih,
  });

  /// Slot satu lantai, sudah urut kode.
  final List<Map<String, dynamic>> slot;

  /// Id slot yang dipilih.
  final int? dipilih;
  final ValueChanged<int> onPilih;

  @override
  Widget build(BuildContext context) {
    final ringkas = MediaQuery.sizeOf(context).width <= _lebarRingkas;
    final tengah = (slot.length / 2).ceil();

    Widget kolom(List<Map<String, dynamic>> isi, {required bool kiri}) =>
        Expanded(
          child: Container(
            decoration: BoxDecoration(
              border: Border(
                top: _sisiPetak,
                left: kiri ? _sisiPetak : BorderSide.none,
                right: kiri ? BorderSide.none : _sisiPetak,
              ),
            ),
            child: Column(
              children: [
                for (final s in isi)
                  _Petak(
                    slot: s,
                    kiri: kiri,
                    ringkas: ringkas,
                    dipilih: dipilih == (s['id'] as num).toInt(),
                    onPilih: onPilih,
                  ),
              ],
            ),
          ),
        );

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          kolom(slot.sublist(0, tengah), kiri: true),
          SizedBox(
            width: ringkas ? 40 : 90,
            child: const GarisVertikalPutus(),
          ),
          kolom(slot.sublist(tengah), kiri: false),
        ],
      ),
    );
  }
}

class _Petak extends StatelessWidget {
  const _Petak({
    required this.slot,
    required this.kiri,
    required this.ringkas,
    required this.dipilih,
    required this.onPilih,
  });

  final Map<String, dynamic> slot;
  final bool kiri;
  final bool ringkas;
  final bool dipilih;
  final ValueChanged<int> onPilih;

  @override
  Widget build(BuildContext context) {
    final id = (slot['id'] as num).toInt();
    final kode = (slot['kode_slot'] ?? '').toString();
    final terisi = slot['status'] != 'tersedia';
    final ukuranMobil = ringkas ? const Size(70, 33) : const Size(104, 49);

    Widget mobil(Color warna) => Transform.flip(
          flipX: !kiri,
          child: CustomPaint(size: ukuranMobil, painter: _Mobil(warna)),
        );

    return Semantics(
      button: true,
      enabled: !terisi,
      selected: dipilih,
      label: 'Slot $kode, ${terisi ? 'terisi' : 'tersedia'}',
      child: Container(
        height: ringkas ? 84 : 104,
        decoration: const BoxDecoration(border: Border(bottom: _sisiPetak)),
        child: Material(
          color: dipilih ? AppColors.primerSoft : Colors.transparent,
          child: InkWell(
            onTap: terisi ? null : () => onPilih(id),
            hoverColor: AppColors.primerSoft,
            child: Stack(
              children: [
                if (terisi) Center(child: mobil(AppColors.slate500)),
                if (dipilih)
                  Center(
                    child: _Terpilih(
                      key: ValueKey(id),
                      mobil: mobil(AppColors.primer),
                    ),
                  ),
                Positioned(
                  bottom: 8,
                  left: kiri ? 10 : null,
                  right: kiri ? null : 10,
                  child: ExcludeSemantics(
                    child: Text(
                      kode,
                      style: TextStyle(
                        fontSize: ringkas ? 12 : 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primer
                            .withValues(alpha: terisi ? 0.45 : 1),
                      ),
                    ),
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

/// Mobil yang meluncur masuk ke petak, lalu tulisan "Terpilih".
class _Terpilih extends StatelessWidget {
  const _Terpilih({super.key, required this.mobil});

  final Widget mobil;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 500),
      builder: (context, t, _) {
        // Mobil: 0-450 ms, turun melewati posisi lalu kembali.
        final m = const Cubic(0.2, 0.8, 0.2, 1)
            .transform((t / 0.9).clamp(0.0, 1.0));
        final geser = m < 0.6 ? -24 + 27 * (m / 0.6) : 3 * (1 - (m - 0.6) / 0.4);
        // Tulisan: mulai 150 ms, selama 350 ms.
        final teks = Curves.easeOut.transform(((t - 0.3) / 0.7).clamp(0.0, 1.0));
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Opacity(
              opacity: (m / 0.6).clamp(0.0, 1.0),
              child: Transform.translate(
                  offset: Offset(0, geser), child: mobil),
            ),
            const SizedBox(height: 4),
            Opacity(
              opacity: teks,
              child: Transform.translate(
                offset: Offset(0, 4 * (1 - teks)),
                child: const Text('Terpilih',
                    style:
                        TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Mobil tampak atas, menghadap kanan (kotak gambar 120 x 56).
class _Mobil extends CustomPainter {
  const _Mobil(this.warna);

  final Color warna;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 120, size.height / 56);
    Paint cat(Color c, [double a = 1]) => Paint()..color = c.withValues(alpha: a);
    RRect kotak(double x, double y, double w, double h, double r) =>
        RRect.fromLTRBR(x, y, x + w, y + h, Radius.circular(r));

    for (final x in [26.0, 82.0]) {
      for (final y in [1.0, 48.0]) {
        canvas.drawRRect(kotak(x, y, 20, 7, 3.5), cat(warna, 0.9));
      }
    }
    canvas.drawRRect(kotak(4, 6, 112, 44, 16), cat(warna));

    const kaca = AppColors.permukaan;
    canvas.drawPath(
      Path()
        ..moveTo(80, 12)
        ..lineTo(99, 16)
        ..quadraticBezierTo(104, 28, 99, 40)
        ..lineTo(80, 44)
        ..close(),
      cat(kaca, 0.85),
    );
    canvas.drawPath(
      Path()
        ..moveTo(32, 14)
        ..lineTo(22, 17)
        ..quadraticBezierTo(18, 28, 22, 39)
        ..lineTo(32, 42)
        ..close(),
      cat(kaca, 0.55),
    );
    canvas.drawRRect(kotak(34, 13, 44, 30, 7), cat(kaca, 0.22));
  }

  @override
  bool shouldRepaint(_Mobil old) => old.warna != warna;
}
