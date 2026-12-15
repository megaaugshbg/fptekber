/// Hitungan halaman untuk daftar (tanpa UI), supaya mudah diuji.
library;

/// Jumlah halaman; minimal 1 supaya "Halaman 1 dari 1" tetap masuk akal.
int jumlahHalaman(int total, int perHalaman) {
  if (total <= 0 || perHalaman <= 0) return 1;
  return (total + perHalaman - 1) ~/ perHalaman;
}

/// Teks di antara tombol, [halaman] dihitung dari 0.
String teksHalaman(int halaman, int total, int perHalaman) =>
    'Halaman ${halaman + 1} dari ${jumlahHalaman(total, perHalaman)}';

bool adaSebelumnya(int halaman) => halaman > 0;

bool adaBerikutnya(int halaman, int total, int perHalaman) =>
    halaman + 1 < jumlahHalaman(total, perHalaman);

/// Gabungkan dua daftar yang masing-masing sudah urut id turun (berisi paling
/// sedikit [dari] + [perHalaman] baris teratas), lalu ambil satu halaman.
List<Map<String, dynamic>> gabungHalaman(
  List<Map<String, dynamic>> a,
  List<Map<String, dynamic>> b,
  int dari,
  int perHalaman,
) {
  final semua = [...a, ...b]..sort(
      (x, y) => (y['id'] as num).compareTo(x['id'] as num),
    );
  if (dari >= semua.length) return [];
  final sampai = dari + perHalaman;
  return semua.sublist(dari, sampai > semua.length ? semua.length : sampai);
}
