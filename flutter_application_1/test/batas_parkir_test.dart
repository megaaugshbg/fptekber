import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_application_1/services/batas_parkir.dart';
import 'package:flutter_application_1/services/data_pemesanan.dart';

Map<String, dynamic> _p({int? jam = 2, String? masuk = '2026-03-05T00:00:00Z'}) => {
      'status': 'check_in',
      'check_in_at': ?masuk,
      'slot': {
        'lokasi': {'tarif_per_jam': 5000},
      },
      'pembayaran': [
        if (jam != null) {'id': 3, 'jumlah': 5000 * jam},
      ],
    };

final _masuk = DateTime.utc(2026, 3, 5);

void main() {
  group('batasParkir', () {
    test('waktu masuk + jam yang dibayar', () {
      expect(batasParkir(_p()), _masuk.add(const Duration(hours: 2)));
    });
    test('tanpa data durasi dihitung 1 jam', () {
      expect(jamParkirDibayar(_p(jam: null)), 1);
      expect(batasParkir(_p(jam: null)), _masuk.add(const Duration(hours: 1)));
    });
    test('tanpa waktu masuk: tidak diketahui', () {
      expect(batasParkir(_p(masuk: null)), isNull);
      expect(sisaParkir(_p(masuk: null), _masuk), isNull);
    });
  });

  group('sisaParkir', () {
    test('sebelum, tepat di, dan sesudah batas', () {
      expect(sisaParkir(_p(), _masuk.add(const Duration(minutes: 30))),
          const Duration(hours: 1, minutes: 30));
      expect(sisaParkir(_p(), _masuk.add(const Duration(hours: 2))),
          Duration.zero);
      expect(sisaParkir(_p(), _masuk.add(const Duration(hours: 5))),
          Duration.zero);
    });
  });

  group('teks', () {
    test('format jj:mm:dd', () {
      expect(formatHitungMundurJam(const Duration(hours: 1, minutes: 5, seconds: 9)),
          '01:05:09');
      expect(formatHitungMundurJam(Duration.zero), '00:00:00');
      expect(formatHitungMundurJam(const Duration(seconds: -4)), '00:00:00');
    });
    test('pesan batas', () {
      expect(pesanBatasParkir(const Duration(minutes: 11)), '');
      expect(pesanBatasParkir(const Duration(minutes: 10)),
          'Waktu hampir habis (kurang dari 10 menit).');
      expect(pesanBatasParkir(Duration.zero),
          'Waktu parkir sudah habis. Segera lakukan check-out.');
    });
    test('label status alur', () {
      expect(labelStatusAlur('menunggu_bayar'), 'Terpesan');
      expect(labelStatusAlur('dibayar'), 'Sudah dibayar');
      expect(labelStatusAlur('check_in'), 'Sudah check in');
      expect(labelStatusAlur('selesai'), 'Selesai');
    });
  });
}
