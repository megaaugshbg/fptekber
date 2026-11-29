import 'package:flutter/material.dart';

import '../../screens/riwayat_screen.dart' show BadgeStatusRiwayat;
import '../../services/data_pemesanan.dart';
import '../../theme/app_theme.dart';
import '../markir_widgets.dart';

/// Pemesanan terakhir yang selesai atau dibatalkan.
class RiwayatTerakhir extends StatelessWidget {
  const RiwayatTerakhir({
    super.key,
    required this.data,
    required this.onLihatSemua,
    required this.onBuka,
    this.gagal = false,
  });

  /// Null selama dimuat.
  final List<Map<String, dynamic>>? data;
  final bool gagal;
  final VoidCallback onLihatSemua;
  final ValueChanged<Map<String, dynamic>> onBuka;

  @override
  Widget build(BuildContext context) {
    final md = MediaQuery.sizeOf(context).width >= batasDesktop;
    return Container(
      padding: EdgeInsets.all(md ? 24 : 20),
      decoration: BoxDecoration(
        color: AppColors.permukaan,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.garis),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text('Riwayat terakhir',
                    style:
                        TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
              ),
              const SizedBox(width: 12),
              InkWell(
                onTap: onLihatSemua,
                child: const Text(
                  'Lihat semua',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    decoration: TextDecoration.underline,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ..._isi(),
        ],
      ),
    );
  }

  List<Widget> _isi() {
    final d = data;
    if (gagal) {
      return const [
        Text('Riwayat belum bisa dimuat.',
            style: TextStyle(fontSize: 14, color: AppColors.slate500)),
      ];
    }
    if (d == null) {
      return const [
        Padding(
          padding: EdgeInsets.all(12),
          child: Center(child: CircularProgressIndicator()),
        ),
      ];
    }
    if (d.isEmpty) return const [_Kosong()];
    return [
      for (var i = 0; i < d.length; i++) ...[
        if (i > 0) const Divider(height: 1),
        _Baris(d[i], onTap: () => onBuka(d[i])),
      ],
    ];
  }
}

class _Kosong extends StatelessWidget {
  const _Kosong();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.permukaanAlt,
        borderRadius: BorderRadius.circular(16),
      ),
      child: const Row(
        children: [
          CircleAvatar(
            radius: 22,
            backgroundColor: AppColors.permukaan,
            child: Icon(Icons.history_rounded,
                size: 20, color: AppColors.primer),
          ),
          SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Belum ada riwayat booking',
                    style:
                        TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                SizedBox(height: 2),
                Text(
                  'Pesan slot dari daftar mal di atas, riwayatnya akan '
                  'muncul di sini.',
                  style: TextStyle(fontSize: 12, color: AppColors.slate500),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Baris extends StatelessWidget {
  const _Baris(this.data, {required this.onTap});

  final Map<String, dynamic> data;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    // Material sendiri supaya efek sorot tampil di atas latar kartu.
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        hoverColor: AppColors.permukaanAlt,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(namaLokasiDari(data),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 14, fontWeight: FontWeight.w600)),
                    Text(
                      '${tipeSlotDari(data)} · '
                      '${tampilWib(waktuRiwayat(data))}',
                      style: const TextStyle(
                          fontSize: 12, color: AppColors.slate500),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              BadgeStatusRiwayat(data['status'] as String?),
            ],
          ),
        ),
      ),
    );
  }
}
