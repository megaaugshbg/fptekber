/// Logika Profil tanpa UI: isi tampilan, validasi, dan payload simpan.
library;

const judulProfil = 'Profil';
const subProfil = 'Data akun.';
const pesanProfilTersimpan = 'Profil berhasil disimpan.';

/// Kunci kolom tabel profiles yang boleh diubah pengguna.
const kunciNama = 'nama';
const kunciNoTelp = 'no_telp';

/// Teks untuk nilai kosong, sama dengan PPPL.
const teksKosong = '-';

String _teks(Object? v) => (v ?? '').toString().trim();

/// Nama dari baris profiles (kosong bila belum ada).
String namaDariProfil(Map<String, dynamic>? p) => _teks(p?[kunciNama]);

/// Email dari baris profiles.
String emailDariProfil(Map<String, dynamic>? p) => _teks(p?['email']);

/// Nomor telepon dari baris profiles; boleh kosong.
String noTelpDariProfil(Map<String, dynamic>? p) => _teks(p?[kunciNoTelp]);

/// Nilai untuk ditampilkan: "-" bila kosong.
String tampilanProfil(String nilai) =>
    nilai.trim().isEmpty ? teksKosong : nilai.trim();

String? cekNamaProfil(String? v) {
  final t = (v ?? '').trim();
  if (t.isEmpty) return 'Nama wajib diisi.';
  if (t.length > 100) return 'Nama maksimal 100 karakter.';
  return null;
}

/// Nomor HP boleh kosong. Bila diisi: 8-15 digit, boleh diawali "+".
String? cekNoTelpProfil(String? v) {
  final t = (v ?? '').trim();
  if (t.isEmpty) return null;
  return RegExp(r'^\+?\d{8,15}$').hasMatch(t)
      ? null
      : 'Nomor HP tidak valid (8-15 digit).';
}

/// Payload simpan: HANYA nama dan no_telp. Update yang menyentuh kolom lain
/// ditolak seluruhnya oleh database. Nomor kosong dikirim sebagai null.
Map<String, dynamic> payloadSimpanProfil({
  required String nama,
  required String noTelp,
}) {
  final telp = noTelp.trim();
  return {
    kunciNama: nama.trim(),
    kunciNoTelp: telp.isEmpty ? null : telp,
  };
}
