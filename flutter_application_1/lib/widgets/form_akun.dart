import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_theme.dart';

/// Baris teks 20px pada ukuran 14, sehingga tinggi field 20 + 2 x 12.
const double _tinggiBaris = 20 / 14;
const double _tinggiField = 44;

/// Border input dengan ring tipis primer saat fokus.
class _BorderRing extends OutlineInputBorder {
  const _BorderRing({
    super.borderSide = const BorderSide(color: AppColors.primer),
    super.borderRadius = const BorderRadius.all(Radius.circular(8)),
  });

  @override
  _BorderRing copyWith({
    BorderSide? borderSide,
    BorderRadius? borderRadius,
    double? gapPadding,
  }) =>
      _BorderRing(
        borderSide: borderSide ?? this.borderSide,
        borderRadius: borderRadius ?? this.borderRadius,
      );

  // Tanpa interpolasi supaya ring tidak hilang saat transisi border.
  @override
  ShapeBorder? lerpFrom(ShapeBorder? a, double t) => this;

  @override
  ShapeBorder? lerpTo(ShapeBorder? b, double t) => b;

  @override
  void paint(
    Canvas canvas,
    Rect rect, {
    double? gapStart,
    double gapExtent = 0.0,
    double gapPercentage = 0.0,
    TextDirection? textDirection,
  }) {
    canvas.drawRRect(
      borderRadius.toRRect(rect).inflate(1),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = AppColors.primer.withValues(alpha: 0.2),
    );
    super.paint(canvas, rect,
        gapStart: gapStart,
        gapExtent: gapExtent,
        gapPercentage: gapPercentage,
        textDirection: textDirection);
  }
}

/// Dekorasi field akun seperti PPPL: putih, border slate-200, sudut 8,
/// ring primer saat fokus.
InputDecoration dekorasiAkun({
  String? hint,
  Widget? suffixIcon,
  Widget? prefixIcon,
}) {
  const radius = BorderRadius.all(Radius.circular(8));
  OutlineInputBorder b(Color warna) => OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(color: warna),
      );
  const ring = _BorderRing(borderRadius: radius);
  return InputDecoration(
    hintText: hint,
    filled: true,
    fillColor: AppColors.permukaan,
    hoverColor: Colors.transparent,
    isDense: true,
    // Tinggi sama di web, desktop, dan HP.
    visualDensity: VisualDensity.standard,
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    hintStyle: const TextStyle(
        fontSize: 14, height: _tinggiBaris, color: AppColors.slate500),
    errorStyle: const TextStyle(fontSize: 12, color: AppColors.merah),
    errorMaxLines: 3,
    suffixIcon: suffixIcon,
    prefixIcon: prefixIcon,
    prefixIconConstraints: const BoxConstraints(),
    suffixIconConstraints: const BoxConstraints(minHeight: 40, minWidth: 44),
    border: b(AppColors.slate200),
    enabledBorder: b(AppColors.slate200),
    focusedBorder: ring,
    errorBorder: b(AppColors.merah),
    focusedErrorBorder: ring,
  );
}

/// Field dengan label di atas. Dengan [password], ada tombol tampil/sembunyi.
class FieldAkun extends StatefulWidget {
  const FieldAkun({
    super.key,
    required this.label,
    required this.controller,
    this.keterangan,
    this.hint,
    this.validator,
    this.password = false,
    this.keyboardType,
    this.inputFormatters,
    this.autofillHints,
    this.textCapitalization = TextCapitalization.none,
    this.terakhir = false,
    this.onKirim,
    this.onChanged,
    this.errorServer,
    this.awalan,
    this.autofocus = false,
  });

  final String label;

  /// Teks kecil abu setelah label.
  final String? keterangan;
  final String? hint;
  final TextEditingController controller;
  final FormFieldValidator<String>? validator;
  final bool password;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final Iterable<String>? autofillHints;
  final TextCapitalization textCapitalization;

  /// Field terakhir: Enter mengirim form lewat [onKirim].
  final bool terakhir;
  final VoidCallback? onKirim;
  final ValueChanged<String>? onChanged;

  /// Pesan error dari server, tampil di bawah field.
  final String? errorServer;

  /// Teks tetap di kiri field, mis. "+62".
  final String? awalan;
  final bool autofocus;

  @override
  State<FieldAkun> createState() => _FieldAkunState();
}

class _FieldAkunState extends State<FieldAkun> {
  bool _sembunyi = true;

  @override
  Widget build(BuildContext context) {
    final input = TextFormField(
      controller: widget.controller,
      autofocus: widget.autofocus,
      obscureText: widget.password && _sembunyi,
      keyboardType: widget.keyboardType,
      inputFormatters: widget.inputFormatters,
      autofillHints: widget.autofillHints,
      textCapitalization: widget.textCapitalization,
      textInputAction:
          widget.terakhir ? TextInputAction.done : TextInputAction.next,
      onFieldSubmitted: widget.terakhir ? (_) => widget.onKirim?.call() : null,
      onChanged: widget.onChanged,
      validator: widget.validator,
      forceErrorText: widget.errorServer,
      style: const TextStyle(
          fontSize: 14, height: _tinggiBaris, color: AppColors.primer),
      decoration: dekorasiAkun(
        hint: widget.hint,
        prefixIcon: widget.awalan == null
            ? null
            : Container(
                // Disisakan 1px supaya border field tetap terlihat.
                height: _tinggiField - 2,
                margin: const EdgeInsets.fromLTRB(1, 1, 12, 1),
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: const BoxDecoration(
                  color: AppColors.permukaanAlt,
                  borderRadius:
                      BorderRadius.horizontal(left: Radius.circular(7)),
                  border: Border(
                      right: BorderSide(color: AppColors.slate200)),
                ),
                child: Center(
                  widthFactor: 1,
                  child: Text(widget.awalan!,
                      style: const TextStyle(
                          fontSize: 14, color: AppColors.slate500)),
                ),
              ),
        suffixIcon: widget.password
            // Tombol mata tidak ikut urutan Tab.
            ? ExcludeFocus(
                child: IconButton(
                  tooltip: _sembunyi ? 'Tampilkan' : 'Sembunyikan',
                  iconSize: 20,
                  icon: Icon(_sembunyi
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined),
                  onPressed: () => setState(() => _sembunyi = !_sembunyi),
                ),
              )
            : null,
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text.rich(
          TextSpan(
            text: widget.label,
            children: [
              if (widget.keterangan != null)
                TextSpan(
                  text: ' ${widget.keterangan}',
                  style: const TextStyle(
                      fontWeight: FontWeight.w400, color: AppColors.slate400),
                ),
            ],
          ),
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
        ),
        const SizedBox(height: 4),
        input,
      ],
    );
  }
}

/// Pilihan jenis kelamin berbentuk dua kartu radio.
class PilihJenisKelamin extends StatelessWidget {
  const PilihJenisKelamin(
      {super.key, required this.validator, required this.onPilih});

  final FormFieldValidator<String> validator;
  final ValueChanged<String> onPilih;

  @override
  Widget build(BuildContext context) {
    return FormField<String>(
      validator: validator,
      builder: (state) {
        Widget kartu(String nilai, String label) {
          final dipilih = state.value == nilai;
          return Expanded(
            child: Semantics(
              inMutuallyExclusiveGroup: true,
              checked: dipilih,
              child: Material(
                color: dipilih ? AppColors.primerSoft : AppColors.permukaan,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                  side: BorderSide(
                    color: dipilih
                        ? AppColors.primer
                        : state.hasError
                            ? AppColors.merah
                            : AppColors.slate200,
                  ),
                ),
                child: InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: () {
                    state.didChange(nilai);
                    onPilih(nilai);
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 14),
                    child: Text(
                      label,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          fontSize: 14, fontWeight: FontWeight.w500),
                    ),
                  ),
                ),
              ),
            ),
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Jenis kelamin',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
            const SizedBox(height: 4),
            Row(
              children: [
                kartu('laki-laki', 'Laki-laki'),
                const SizedBox(width: 12),
                kartu('perempuan', 'Perempuan'),
              ],
            ),
            if (state.hasError)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(state.errorText!,
                    style: const TextStyle(
                        fontSize: 12, color: AppColors.merah)),
              ),
          ],
        );
      },
    );
  }
}

/// Teks abu diikuti tautan bergaris bawah di akhir form.
class TautanAkun extends StatelessWidget {
  const TautanAkun({
    super.key,
    required this.teks,
    required this.tautan,
    required this.onTap,
  });

  final String teks;
  final String tautan;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text('$teks ',
            style: const TextStyle(fontSize: 14, color: AppColors.slate500)),
        InkWell(
          onTap: onTap,
          child: Text(
            tautan,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              decoration: TextDecoration.underline,
            ),
          ),
        ),
      ],
    );
  }
}

/// Muncul perlahan sambil naik 14px. Langsung tampil bila animasi dimatikan.
class MunculNaik extends StatefulWidget {
  const MunculNaik({
    super.key,
    required this.child,
    this.tunda = Duration.zero,
    this.durasi = const Duration(milliseconds: 420),
  });

  final Widget child;
  final Duration tunda;
  final Duration durasi;

  @override
  State<MunculNaik> createState() => _MunculNaikState();
}

class _MunculNaikState extends State<MunculNaik>
    with SingleTickerProviderStateMixin {
  late final _anim = AnimationController(vsync: this, duration: widget.durasi);
  late final _kurva = CurvedAnimation(
      parent: _anim, curve: const Cubic(0.22, 0.61, 0.36, 1));
  Timer? _timer;
  bool _mulai = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_mulai) return;
    _mulai = true;
    if (MediaQuery.disableAnimationsOf(context)) {
      _anim.value = 1;
    } else {
      _timer = Timer(widget.tunda, _anim.forward);
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _kurva.dispose();
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _kurva,
        builder: (context, child) => Opacity(
          opacity: _kurva.value,
          child: Transform.translate(
            offset: Offset(0, (1 - _kurva.value) * 14),
            child: child,
          ),
        ),
        child: widget.child,
      );
}
