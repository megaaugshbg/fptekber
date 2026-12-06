import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';
import '../ikon_markir.dart';
import '../markir_widgets.dart';

/// Kartu pencarian: pemilih kota, kolom cari, tombol Cari, dan chip filter.
class KartuPencarian extends StatelessWidget {
  const KartuPencarian({
    super.key,
    required this.controller,
    required this.onBerubah,
    required this.onKirim,
    required this.kota,
    required this.kotaDipilih,
    required this.onPilihKota,
    this.adaPosisi = false,
    this.urutJarak = false,
    this.onTerdekat,
    this.onGunakanLokasi,
    this.statusLokasi,
  });

  final TextEditingController controller;
  final ValueChanged<String> onBerubah;
  final ValueChanged<String> onKirim;

  /// Kosong menyembunyikan pemilih kota.
  final List<String> kota;
  final String? kotaDipilih;
  final ValueChanged<String> onPilihKota;

  /// Posisi GPS sudah diketahui; chip "Terdekat" menjadi saklar urutan.
  final bool adaPosisi;

  /// Daftar sedang diurutkan dari yang terdekat.
  final bool urutJarak;
  final VoidCallback? onTerdekat;

  /// Tombol "Gunakan lokasi saya" di pemilih kota.
  final VoidCallback? onGunakanLokasi;

  /// Pesan proses atau kegagalan membaca lokasi.
  final String? statusLokasi;

  @override
  Widget build(BuildContext context) {
    final lebarLayar = MediaQuery.sizeOf(context).width;
    final md = lebarLayar >= batasDesktop;
    final pemilih = kota.isEmpty
        ? null
        : _PemilihKota(
            kota: kota,
            dipilih: kotaDipilih!,
            onPilih: onPilihKota,
            onGunakanLokasi: onGunakanLokasi,
          );

    final kolom = Focus(
      canRequestFocus: false,
      skipTraversal: true,
      child: Builder(
        builder: (context) {
          final fokus = Focus.of(context).hasFocus;
          return Container(
            height: 46,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: AppColors.latar,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: fokus ? AppColors.primer : AppColors.garis,
              ),
              boxShadow: fokus
                  ? [
                      BoxShadow(
                        color: AppColors.primer.withValues(alpha: 0.2),
                        spreadRadius: 2,
                      ),
                    ]
                  : null,
            ),
            child: Row(
              children: [
                const IkonMarkir(BentukIkon.cari,
                    warna: AppColors.slate400, ukuran: 20, tebal: 2),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: controller,
                    onChanged: onBerubah,
                    onSubmitted: onKirim,
                    textInputAction: TextInputAction.search,
                    maxLength: 100,
                    style: const TextStyle(
                        fontSize: 14, color: AppColors.primer),
                    decoration: const InputDecoration(
                      hintText: 'Cari mal atau lokasi parkir…',
                      hintStyle: TextStyle(color: AppColors.slate400),
                      counterText: '',
                      isCollapsed: true,
                      contentPadding: EdgeInsets.zero,
                      filled: false,
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );

    final tombol = ElevatedButton(
      onPressed: () => onKirim(controller.text),
      style: ButtonStyle(
        minimumSize: const WidgetStatePropertyAll(Size(0, 44)),
        padding: const WidgetStatePropertyAll(
            EdgeInsets.symmetric(horizontal: 28)),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
        textStyle: const WidgetStatePropertyAll(TextStyle(
            fontFamily: fontUtama,
            fontSize: 14,
            fontWeight: FontWeight.w600)),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      child: const Text('Cari'),
    );

    // Di bawah 640 tombol turun ke baris sendiri.
    final form = lebarLayar >= 640
        ? Row(
            children: [
              Expanded(child: kolom),
              const SizedBox(width: 12),
              tombol,
            ],
          )
        : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [kolom, const SizedBox(height: 12), tombol],
          );

    return Container(
      padding: EdgeInsets.all(md ? 20 : 16),
      decoration: BoxDecoration(
        color: AppColors.permukaan,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.garis),
        boxShadow: const [
          BoxShadow(
            color: AppColors.bayangan,
            blurRadius: 25,
            spreadRadius: -5,
            offset: Offset(0, 20),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (md && pemilih != null)
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.only(right: 16),
                  decoration: const BoxDecoration(
                    border: Border(right: BorderSide(color: AppColors.garis)),
                  ),
                  child: pemilih,
                ),
                const SizedBox(width: 12),
                Expanded(child: form),
              ],
            )
          else ...[
            if (pemilih != null) ...[
              Align(alignment: Alignment.centerLeft, child: pemilih),
              const SizedBox(height: 12),
            ],
            form,
          ],
          const SizedBox(height: 16),
          const Divider(height: 1),
          const SizedBox(height: 16),
          _ChipFilter(
            adaPosisi: adaPosisi,
            urutJarak: urutJarak,
            onTerdekat: onTerdekat,
          ),
          if (statusLokasi != null) ...[
            const SizedBox(height: 8),
            Semantics(
              liveRegion: true,
              child: Text(
                statusLokasi!,
                style:
                    const TextStyle(fontSize: 12, color: AppColors.slate500),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Nilai menu khusus untuk "Gunakan lokasi saya".
const _nilaiGps = '\u0000gps';

/// Teks "pin Kota panah" yang membuka daftar kota.
class _PemilihKota extends StatelessWidget {
  const _PemilihKota({
    required this.kota,
    required this.dipilih,
    required this.onPilih,
    this.onGunakanLokasi,
  });

  final List<String> kota;
  final String dipilih;
  final ValueChanged<String> onPilih;
  final VoidCallback? onGunakanLokasi;

  @override
  Widget build(BuildContext context) {
    final tinggiMaks = MediaQuery.sizeOf(context).height * 0.5;
    return PopupMenuButton<String>(
      tooltip: 'Pilih kota',
      onSelected: (v) =>
          v == _nilaiGps ? onGunakanLokasi?.call() : onPilih(v),
      position: PopupMenuPosition.under,
      offset: const Offset(0, 8),
      color: AppColors.permukaan,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.garis),
      ),
      constraints: BoxConstraints(
        minWidth: 256,
        maxWidth: 256,
        maxHeight: tinggiMaks < 288 ? tinggiMaks : 288,
      ),
      itemBuilder: (_) => <PopupMenuEntry<String>>[
        if (onGunakanLokasi != null) ...[
          const PopupMenuItem(
            value: _nilaiGps,
            height: 44,
            child: Row(
              children: [
                Icon(Icons.my_location_rounded,
                    size: 16, color: AppColors.primer),
                SizedBox(width: 8),
                Text(
                  'Gunakan lokasi saya',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primer,
                  ),
                ),
              ],
            ),
          ),
          const PopupMenuDivider(height: 1),
        ],
        for (final k in kota)
          PopupMenuItem(
            value: k,
            height: 40,
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    k,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight:
                          k == dipilih ? FontWeight.w600 : FontWeight.w400,
                      color: k == dipilih
                          ? AppColors.primer
                          : AppColors.slate500,
                    ),
                  ),
                ),
                if (k == dipilih)
                  const Icon(Icons.check_rounded,
                      size: 16, color: AppColors.primer),
              ],
            ),
          ),
      ],
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.location_on, size: 20, color: AppColors.primer),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                dipilih,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style:
                    const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              ),
            ),
            const SizedBox(width: 6),
            const Icon(Icons.expand_more_rounded,
                size: 18, color: AppColors.primer),
          ],
        ),
      ),
    );
  }
}

/// Chip "Semua", lalu "Terdekat". Bila posisi sudah ada, daftar otomatis urut
/// jarak dan chip ini menjadi saklar (mati = urut nama). Bila belum, menekan
/// chip ini meminta izin lokasi.
class _ChipFilter extends StatelessWidget {
  const _ChipFilter({
    required this.adaPosisi,
    required this.urutJarak,
    this.onTerdekat,
  });

  final bool adaPosisi;
  final bool urutJarak;
  final VoidCallback? onTerdekat;

  Widget _chip(
    String label, {
    bool aktif = false,
    IconData? ikon,
    VoidCallback? onTap,
  }) {
    final teks = aktif ? AppColors.onPrimer : AppColors.primer;
    final radius = BorderRadius.circular(999);
    return Material(
      color: aktif ? AppColors.primer : AppColors.permukaan,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: BorderSide(color: aktif ? AppColors.primer : AppColors.garis),
      ),
      child: InkWell(
        onTap: onTap,
        customBorder: RoundedRectangleBorder(borderRadius: radius),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (ikon != null) ...[
                Icon(ikon, size: 16, color: teks),
                const SizedBox(width: 6),
              ],
              Text(
                label,
                style: TextStyle(
                    fontSize: 14, fontWeight: FontWeight.w500, color: teks),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final terdekat = _chip(
      'Terdekat',
      aktif: adaPosisi && urutJarak,
      ikon: Icons.near_me_outlined,
      onTap: onTerdekat,
    );
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _chip('Semua', aktif: true),
            const SizedBox(width: 12),
            const VerticalDivider(width: 1, color: AppColors.garis),
            const SizedBox(width: 12),
            adaPosisi
                ? Semantics(toggled: urutJarak, child: terdekat)
                : Tooltip(
                    message:
                        'Izinkan akses lokasi untuk mengurutkan dari yang terdekat',
                    child: terdekat,
                  ),
          ],
        ),
      ),
    );
  }
}