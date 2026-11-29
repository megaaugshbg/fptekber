import 'package:flutter/material.dart';

/// Ikon garis yang disalin dari SVG web PPPL (viewBox 24 x 24).
enum BentukIkon { beranda, booking, profil, keluar, cari }

class IkonMarkir extends StatelessWidget {
  const IkonMarkir(
    this.bentuk, {
    super.key,
    required this.warna,
    this.ukuran = 24,
    this.tebal = 1.6,
    this.terisi = false,
  });

  final BentukIkon bentuk;
  final Color warna;
  final double ukuran;
  final double tebal;
  final bool terisi;

  @override
  Widget build(BuildContext context) => CustomPaint(
        size: Size.square(ukuran),
        painter: _IkonPainter(bentuk, warna, tebal, terisi),
      );
}

class _IkonPainter extends CustomPainter {
  _IkonPainter(this.bentuk, this.warna, this.tebal, this.terisi);

  final BentukIkon bentuk;
  final Color warna;
  final double tebal;
  final bool terisi;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24);
    final path = _path();
    if (terisi) canvas.drawPath(path, Paint()..color = warna);
    canvas.drawPath(
      path,
      Paint()
        ..color = warna
        ..style = PaintingStyle.stroke
        ..strokeWidth = tebal,
    );
  }

  Path _path() => switch (bentuk) {
        BentukIkon.beranda => _beranda(),
        BentukIkon.booking => _booking(),
        BentukIkon.profil => _profil(),
        BentukIkon.keluar => _keluar(),
        BentukIkon.cari => _cari(),
      };

  Path _beranda() => Path()
    ..moveTo(12, 3)
    ..lineTo(2, 12)
    ..lineTo(5, 12)
    ..lineTo(5, 20)
    ..lineTo(10, 20)
    ..lineTo(10, 15)
    ..lineTo(14, 15)
    ..lineTo(14, 20)
    ..lineTo(19, 20)
    ..lineTo(19, 12)
    ..lineTo(22, 12)
    ..close();

  Path _booking() {
    const r = Radius.circular(2);
    return Path()
      ..moveTo(4, 5)
      ..arcToPoint(const Offset(6, 3), radius: r)
      ..lineTo(18, 3)
      ..arcToPoint(const Offset(20, 5), radius: r)
      ..lineTo(20, 8)
      ..arcToPoint(const Offset(20, 12), radius: r, clockwise: false)
      ..lineTo(20, 15)
      ..arcToPoint(const Offset(18, 17), radius: r)
      ..lineTo(6, 17)
      ..arcToPoint(const Offset(4, 15), radius: r)
      ..lineTo(4, 12)
      ..arcToPoint(const Offset(4, 8), radius: r, clockwise: false)
      ..close()
      ..moveTo(10, 5)
      ..lineTo(10, 7)
      ..moveTo(10, 10)
      ..lineTo(10, 12)
      ..moveTo(10, 15)
      ..lineTo(10, 17);
  }

  Path _profil() {
    const kecil = Radius.circular(3);
    const a = Radius.circular(7.4);
    const b = Radius.circular(7.5);
    final p = Path()
      ..moveTo(12, 15)
      ..arcToPoint(const Offset(12, 9),
          radius: kecil, largeArc: true, clockwise: false)
      ..arcToPoint(const Offset(12, 15), radius: kecil, clockwise: false)
      ..close()
      ..moveTo(19.4, 12)
      ..arcToPoint(const Offset(19.3, 10.8), radius: a, clockwise: false)
      ..relativeLineTo(2, -1.6)
      ..relativeLineTo(-2, -3.4)
      ..relativeLineTo(-2.4, 1)
      ..relativeArcToPoint(const Offset(-2, -1.2),
          radius: b, clockwise: false)
      ..lineTo(14.5, 3)
      ..relativeLineTo(-5, 0)
      ..relativeLineTo(-0.4, 2.6)
      ..relativeArcToPoint(const Offset(-2, 1.2), radius: b, clockwise: false)
      ..relativeLineTo(-2.4, -1)
      ..relativeLineTo(-2, 3.4)
      ..relativeLineTo(2, 1.6)
      ..relativeArcToPoint(const Offset(0, 2.4), radius: a, clockwise: false)
      ..relativeLineTo(-2, 1.6)
      ..relativeLineTo(2, 3.4)
      ..relativeLineTo(2.4, -1)
      ..relativeArcToPoint(const Offset(2, 1.2), radius: b, clockwise: false)
      ..relativeLineTo(0.4, 2.6)
      ..relativeLineTo(5, 0)
      ..relativeLineTo(0.4, -2.6)
      ..relativeArcToPoint(const Offset(2, -1.2), radius: b, clockwise: false)
      ..relativeLineTo(2.4, 1)
      ..relativeLineTo(2, -3.4)
      ..relativeLineTo(-2, -1.6)
      ..relativeCubicTo(0.1, -0.4, 0.1, -0.8, 0.1, -1.2)
      ..close();
    return p;
  }

  Path _keluar() {
    const r = Radius.circular(2);
    return Path()
      ..moveTo(15, 3)
      ..lineTo(19, 3)
      ..arcToPoint(const Offset(21, 5), radius: r)
      ..lineTo(21, 19)
      ..arcToPoint(const Offset(19, 21), radius: r)
      ..lineTo(15, 21)
      ..moveTo(10, 17)
      ..lineTo(5, 12)
      ..lineTo(10, 7)
      ..moveTo(5, 12)
      ..lineTo(17, 12);
  }

  Path _cari() => Path()
    ..addOval(Rect.fromCircle(center: const Offset(11, 11), radius: 7))
    ..moveTo(20, 20)
    ..lineTo(16.5, 16.5);

  @override
  bool shouldRepaint(_IkonPainter old) =>
      old.bentuk != bentuk ||
      old.warna != warna ||
      old.tebal != tebal ||
      old.terisi != terisi;
}
