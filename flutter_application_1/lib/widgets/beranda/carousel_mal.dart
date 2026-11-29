import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';

import '../../services/data_beranda.dart';
import '../../theme/app_theme.dart';
import '../markir_widgets.dart';
import 'kartu_mal.dart';
import 'muncul.dart';

const double _jarak = 16;
const double _ruangAtas = 4;
const double _ruangBawah = 16;

/// Putaran yang tersedia di sisi kiri sebelum posisi awal. Cukup besar
/// sehingga ujungnya tidak tercapai, tanpa perlu melompatkan posisi.
const int _putaranAwal = 1000;

/// Deretan kartu mal selebar layar yang digeser ke samping; berputar tanpa
/// ujung bila kartunya cukup banyak.
class CarouselMal extends StatelessWidget {
  const CarouselMal({
    super.key,
    required this.data,
    required this.onTap,
    required this.sisi,
  });

  final List<Map<String, dynamic>> data;
  final ValueChanged<Map<String, dynamic>> onTap;

  /// Jarak tepi halaman; kartu pertama sejajar dengan judul.
  final double sisi;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final lebarKartu = lebarKartuMal(MediaQuery.sizeOf(context).width);
        final putar = modeBerputar(
          jumlah: data.length,
          lebarKartu: lebarKartu,
          jarak: _jarak,
          lebarTampil: c.maxWidth,
        );
        return _Isi(
          // Posisi gulir dihitung ulang bila ukuran atau mode berubah.
          key: ValueKey('$putar-$lebarKartu-${data.length}'),
          data: data,
          onTap: onTap,
          sisi: sisi,
          putar: putar,
          lebarKartu: lebarKartu,
          lebarTampil: c.maxWidth,
        );
      },
    );
  }
}

/// Gulir yang selalu berhenti di tepi kartu.
class _BerhentiDiKartu extends ScrollPhysics {
  const _BerhentiDiKartu({required this.langkah, super.parent});

  final double langkah;

  @override
  _BerhentiDiKartu applyTo(ScrollPhysics? ancestor) =>
      _BerhentiDiKartu(langkah: langkah, parent: buildParent(ancestor));

  @override
  Simulation? createBallisticSimulation(
    ScrollMetrics position,
    double velocity,
  ) {
    if (position.outOfRange) {
      return super.createBallisticSimulation(position, velocity);
    }
    final toleransi = toleranceFor(position);
    // Perkiraan titik henti alami, lalu dibulatkan ke kartu terdekat.
    final henti = velocity.abs() < toleransi.velocity
        ? position.pixels
        : FrictionSimulation(0.135, position.pixels, velocity).finalX;
    var tujuan = (henti / langkah).round() * langkah;
    final maks = position.maxScrollExtent;
    if (maks.isFinite && (maks - henti).abs() < (tujuan - henti).abs()) {
      tujuan = maks;
    }
    tujuan = math.max(position.minScrollExtent, math.min(maks, tujuan));
    if ((tujuan - position.pixels).abs() < toleransi.distance) return null;
    return ScrollSpringSimulation(
      spring,
      position.pixels,
      tujuan,
      velocity,
      tolerance: toleransi,
    );
  }

  @override
  bool get allowImplicitScrolling => false;
}

class _Isi extends StatefulWidget {
  const _Isi({
    super.key,
    required this.data,
    required this.onTap,
    required this.sisi,
    required this.putar,
    required this.lebarKartu,
    required this.lebarTampil,
  });

  final List<Map<String, dynamic>> data;
  final ValueChanged<Map<String, dynamic>> onTap;
  final double sisi;
  final bool putar;
  final double lebarKartu;
  final double lebarTampil;

  @override
  State<_Isi> createState() => _IsiState();
}

class _IsiState extends State<_Isi> {
  late final double _langkah = widget.lebarKartu + _jarak;
  late final ScrollController _gulir = ScrollController(
    initialScrollOffset:
        widget.putar ? _putaranAwal * widget.data.length * _langkah : 0,
  );
  final _fokus = FocusNode(debugLabel: 'carousel mal');

  /// Animasi masuk hanya sekali, tidak diulang saat kartu dibangun lagi.
  bool _sudahMuncul = false;
  late final Timer _batasMuncul;

  @override
  void initState() {
    super.initState();
    _batasMuncul =
        Timer(const Duration(seconds: 1), () => _sudahMuncul = true);
  }

  @override
  void dispose() {
    _batasMuncul.cancel();
    _gulir.dispose();
    _fokus.dispose();
    super.dispose();
  }

  void _geser(int arah) {
    if (!_gulir.hasClients) return;
    final p = _gulir.position;
    var tujuan = ((p.pixels / _langkah).round() + arah) * _langkah;
    tujuan = tujuan.clamp(p.minScrollExtent, p.maxScrollExtent);
    if (MediaQuery.disableAnimationsOf(context)) {
      _gulir.jumpTo(tujuan);
    } else {
      _gulir.animateTo(
        tujuan,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeInOut,
      );
    }
  }

  KeyEventResult _tombol(FocusNode _, KeyEvent e) {
    if (e is KeyUpEvent) return KeyEventResult.ignored;
    if (e.logicalKey == LogicalKeyboardKey.arrowLeft) {
      _geser(-1);
    } else if (e.logicalKey == LogicalKeyboardKey.arrowRight) {
      _geser(1);
    } else {
      return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  Widget _kartu(int i) {
    final l = widget.data[i];
    final kartu = Padding(
      padding: const EdgeInsets.only(right: _jarak),
      child: KartuMal(data: l, onTap: () => widget.onTap(l)),
    );
    return _sudahMuncul ? kartu : Muncul(urutan: i, child: kartu);
  }

  @override
  Widget build(BuildContext context) {
    final n = widget.data.length;
    final sisi = widget.sisi;
    final isi = 2 * sisi + n * _langkah - _jarak;
    final melebihi = widget.putar || isi > widget.lebarTampil + 0.5;
    final lebarLayar = MediaQuery.sizeOf(context).width;
    final panah = melebihi && lebarLayar >= batasDesktop;
    // Semua kartu setinggi kartu yang paling tinggi.
    final tinggi = widget.data
        .map((l) => KartuMal.tinggi(context, l, widget.lebarKartu))
        .reduce(math.max);
    final total = tinggi + _ruangAtas + _ruangBawah;
    final jorok = sisi - (lebarLayar >= 1024 ? 16 : 8);

    return Focus(
      focusNode: _fokus,
      onKeyEvent: _tombol,
      child: Listener(
        onPointerDown: (_) => _fokus.requestFocus(),
        child: SizedBox(
          height: total,
          child: Stack(
            children: [
              Positioned.fill(
                child: ScrollConfiguration(
                  behavior: ScrollConfiguration.of(context).copyWith(
                    scrollbars: false,
                    dragDevices: {
                      PointerDeviceKind.touch,
                      PointerDeviceKind.mouse,
                      PointerDeviceKind.trackpad,
                      PointerDeviceKind.stylus,
                    },
                  ),
                  child: ListView.builder(
                    controller: _gulir,
                    scrollDirection: Axis.horizontal,
                    physics: _BerhentiDiKartu(
                      langkah: _langkah,
                      parent: const ClampingScrollPhysics(),
                    ),
                    padding: EdgeInsets.fromLTRB(
                      sisi,
                      _ruangAtas,
                      math.max(0, sisi - _jarak),
                      _ruangBawah,
                    ),
                    itemExtent: _langkah,
                    itemCount: widget.putar ? null : n,
                    itemBuilder: (_, i) => _kartu(i % n),
                  ),
                ),
              ),
              if (panah) ...[
                _panah(kiri: true, jorok: jorok, atas: total / 2 - 22),
                _panah(kiri: false, jorok: jorok, atas: total / 2 - 22),
              ],
            ],
          ),
        ),
      ),
    );
  }

  /// Berputar: selalu tampil. Tanpa putaran: hilang di ujung.
  Widget _panah({
    required bool kiri,
    required double jorok,
    required double atas,
  }) {
    return Positioned(
      left: kiri ? jorok : null,
      right: kiri ? null : jorok,
      top: atas,
      child: ListenableBuilder(
        listenable: _gulir,
        builder: (context, _) {
          var aktif = true;
          if (!widget.putar) {
            // Sebelum ukuran diketahui, posisinya pasti di awal.
            final p = _gulir.hasClients &&
                    _gulir.position.hasContentDimensions
                ? _gulir.position
                : null;
            aktif = p == null
                ? !kiri
                : kiri
                    ? p.pixels > p.minScrollExtent + 2
                    : p.pixels < p.maxScrollExtent - 2;
          }
          return Visibility(
            visible: aktif,
            maintainSize: true,
            maintainAnimation: true,
            maintainState: true,
            child: IconButton(
              tooltip: kiri ? 'Geser ke kiri' : 'Geser ke kanan',
              onPressed: () => _geser(kiri ? -1 : 1),
              constraints:
                  const BoxConstraints.tightFor(width: 44, height: 44),
              style: IconButton.styleFrom(
                backgroundColor: AppColors.permukaan,
                foregroundColor: AppColors.primer,
                side: const BorderSide(color: AppColors.garis),
                elevation: 6,
                shadowColor: Colors.black26,
              ),
              icon: Icon(
                kiri
                    ? Icons.chevron_left_rounded
                    : Icons.chevron_right_rounded,
                size: 20,
              ),
            ),
          );
        },
      ),
    );
  }
}
