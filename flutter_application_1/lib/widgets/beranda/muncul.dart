import 'package:flutter/material.dart';

/// Animasi masuk: memudar sambil naik sedikit, berurutan menurut [urutan].
/// Langsung tampil bila pengguna mematikan animasi.
class Muncul extends StatelessWidget {
  const Muncul({super.key, required this.child, this.urutan = 0});

  final Widget child;
  final int urutan;

  static const _lama = 420;
  static const _jeda = 60;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    final jeda = _jeda * urutan.clamp(0, 4);
    final total = _lama + jeda;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: total),
      curve: Interval(jeda / total, 1,
          curve: const Cubic(0.22, 0.61, 0.36, 1)),
      child: child,
      builder: (context, t, anak) => Opacity(
        opacity: t,
        child: Transform.translate(offset: Offset(0, 14 * (1 - t)), child: anak),
      ),
    );
  }
}
