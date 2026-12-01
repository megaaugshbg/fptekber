import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_application_1/services/batas_bayar.dart';
import 'package:flutter_application_1/services/format_pemesanan.dart';

void main() {
  const p = {
    'id': 1,
    'status': 'menunggu_bayar',
    'created_at': '2026-03-05T00:00:00+00:00',
  };
  final batas = DateTime.utc(2026, 3, 5, 0, 5);
  const detik = Duration(seconds: 1);

  test('Batas bayar = created_at + 5 menit', () {
    expect(batasBayarMenit, 5);
    expect(batasBayar(p), batas);
  });

  test('Zona waktu dari data dipakai, tanpa zona dianggap UTC', () {
    expect(batasBayar({'created_at': '2026-03-05T07:00:00+07:00'}), batas);
    expect(batasBayar({'created_at': '2026-03-05 00:00:00'}), batas);
    expect(batasBayar({'created_at': null}), isNull);
  });

  test('Sisa waktu tidak pernah negatif', () {
    expect(sisaBayar(p, DateTime.utc(2026, 3, 5, 0, 1)),
        const Duration(minutes: 4));
    expect(sisaBayar(p, batas.add(detik)), Duration.zero);
    expect(sisaBayar({}, batas), isNull);
  });

  test('Kedaluwarsa: sebelum, tepat, dan sesudah batas', () {
    expect(lewatBatasBayar(p, batas.subtract(detik)), isFalse);
    expect(lewatBatasBayar(p, batas), isTrue);
    expect(lewatBatasBayar(p, batas.add(detik)), isTrue);
    expect(lewatBatasBayar({}, batas), isFalse);
  });

  test('Format mm:ss', () {
    expect(formatHitungMundur(const Duration(minutes: 5)), '05:00');
    expect(formatHitungMundur(const Duration(seconds: 65)), '01:05');
    expect(formatHitungMundur(const Duration(milliseconds: 1)), '00:01');
    expect(formatHitungMundur(Duration.zero), '00:00');
    expect(formatHitungMundur(const Duration(seconds: -3)), '00:00');
  });

  test('Jam WIB tidak bergantung zona perangkat', () {
    expect(jamWib(batas), '07:05 WIB');
    expect(jamWib(batas.toLocal()), '07:05 WIB');
    expect(jamWib(DateTime.utc(2026, 3, 5, 20, 9)), '03:09 WIB');
  });

  test('Hanya pesanan belum dibayar yang lewat batas yang dibersihkan', () {
    final kini = DateTime.utc(2026, 3, 5, 1);
    Map<String, dynamic> baris(int id, String status, String? dibuat) =>
        {'id': id, 'status': status, 'created_at': dibuat};
    expect(
      idPerluDibatalkan([
        baris(1, 'menunggu_bayar', '2026-03-05T00:00:00Z'),
        baris(2, 'menunggu_bayar', '2026-03-05T00:55:00Z'), // tepat batas
        baris(3, 'menunggu_bayar', '2026-03-05T00:55:01Z'), // masih berlaku
        baris(4, 'dibayar', '2026-03-05T00:00:00Z'),
        baris(5, 'check_in', '2026-03-05T00:00:00Z'),
        baris(6, 'menunggu_bayar', null),
      ], kini),
      [1, 2],
    );
  });

  test('Slot dikelompokkan per lantai hanya bila datanya ada', () {
    expect(kelompokLantai([{'id': 1}, {'id': 2}]).keys, [null]);
    final hasil = kelompokLantai([
      {'id': 1, 'lantai': 2},
      {'id': 2, 'lantai': 1},
      {'id': 3, 'lantai': '2'},
    ]);
    expect(hasil.keys, [1, 2]);
    expect(hasil[2]!.map((s) => s['id']), [1, 3]);
  });
}
