import 'package:flutter_application_1/services/paginasi.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> _p(int id) => {'id': id};

void main() {
  final a = [_p(9), _p(6), _p(3)];
  final b = [_p(8), _p(5), _p(2)];

  test('urut terbaru di atas dan terpotong per halaman', () {
    expect(gabungHalaman(a, b, 0, 4).map((e) => e['id']), [9, 8, 6, 5]);
    expect(gabungHalaman(a, b, 4, 4).map((e) => e['id']), [3, 2]);
  });

  test('melewati akhir daftar menghasilkan kosong', () {
    expect(gabungHalaman(a, b, 10, 4), isEmpty);
  });
}
