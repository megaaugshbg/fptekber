import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/auth_service.dart';
import '../services/validasi_akun.dart';
import '../theme/app_theme.dart';
import '../widgets/auth_layout.dart';
import '../widgets/form_akun.dart';
import '../widgets/markir_widgets.dart';
import 'login_screen.dart';

class RegistrasiScreen extends StatefulWidget {
  const RegistrasiScreen({super.key});

  @override
  State<RegistrasiScreen> createState() => _RegistrasiScreenState();
}

class _RegistrasiScreenState extends State<RegistrasiScreen> {
  final _auth = AuthService();
  final _formDaftar = GlobalKey<FormState>();
  final _formKode = GlobalKey<FormState>();

  final _namaDepan = TextEditingController();
  final _namaBelakang = TextEditingController();
  final _alamat = TextEditingController();
  final _email = TextEditingController();
  final _telp = TextEditingController();
  final _password = TextEditingController();
  final _konfirmasi = TextEditingController();
  final _kode = TextEditingController();

  String? _jenisKelamin;
  String? _error;
  bool _loading = false;
  bool _tahapKode = false; // false = isi formulir, true = isi kode verifikasi
  int _hitungMundur = 0;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    for (final c in [
      _namaDepan,
      _namaBelakang,
      _alamat,
      _email,
      _telp,
      _password,
      _konfirmasi,
      _kode,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  void _mulaiHitungMundur() {
    _timer?.cancel();
    setState(() => _hitungMundur = 60);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted || _hitungMundur <= 1) {
        t.cancel();
        if (mounted) setState(() => _hitungMundur = 0);
        return;
      }
      setState(() => _hitungMundur--);
    });
  }

  Future<void> _daftar() async {
    if (_loading) return;
    if (!_formDaftar.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await _auth.daftar(
        nama: gabungNama(_namaDepan.text, _namaBelakang.text),
        email: _email.text.trim(),
        noTelp: formatNoHp(_telp.text),
        password: _password.text,
        alamat: _alamat.text.trim(),
        jenisKelamin: _jenisKelamin,
      );
      if (!mounted) return;
      setState(() => _tahapKode = true);
      _mulaiHitungMundur();
      pesanSnack(context,
          'Kode verifikasi sudah dikirim ke ${_email.text.trim()}');
    } catch (e) {
      if (mounted) {
        setState(() => _error = AuthService.pesanError(e));
        // Banner ada di atas form yang panjang, jadi beri tahu juga di bawah.
        pesanSnack(context, AuthService.pesanError(e));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _verifikasi() async {
    if (_loading) return;
    if (!_formKode.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      await _auth.verifikasiKode(
        email: _email.text.trim(),
        kode: _kode.text.trim(),
      );
      if (!mounted) return;
      pesanSnack(context, 'Akun berhasil diverifikasi. Selamat datang!');
      // Sesi sudah aktif, AuthGate menampilkan Beranda di route paling bawah.
      Navigator.of(context).popUntil((route) => route.isFirst);
    } catch (e) {
      if (mounted) pesanSnack(context, AuthService.pesanError(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _kirimUlang() async {
    if (_hitungMundur > 0) return;
    try {
      await _auth.kirimUlangKode(_email.text.trim());
      if (!mounted) return;
      _mulaiHitungMundur();
      pesanSnack(context, 'Kode baru sudah dikirim');
    } catch (e) {
      if (mounted) pesanSnack(context, AuthService.pesanError(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthLayout(
      child: _tahapKode ? _formKodeWidget() : _formDaftarWidget(),
    );
  }

  Widget _judul(String judul, String sub) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            judul,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 4),
          Text(
            sub,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 14, color: AppColors.slate500),
          ),
        ],
      );

  Widget _formDaftarWidget() {
    const jarak = SizedBox(height: 16);
    return Form(
      key: _formDaftar,
      child: AutofillGroup(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _judul('Buat akun baru', 'Isi data diri kamu dengan benar ya.'),
            const SizedBox(height: 24),
            if (_error != null) ...[BannerPesan(_error!), jarak],
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: FieldAkun(
                    label: 'Nama depan',
                    controller: _namaDepan,
                    textCapitalization: TextCapitalization.words,
                    autofillHints: const [AutofillHints.givenName],
                    validator: cekNamaDepan,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FieldAkun(
                    label: 'Nama belakang',
                    controller: _namaBelakang,
                    textCapitalization: TextCapitalization.words,
                    autofillHints: const [AutofillHints.familyName],
                    validator: cekNamaBelakang,
                  ),
                ),
              ],
            ),
            jarak,
            FieldAkun(
              label: 'Alamat',
              controller: _alamat,
              autofillHints: const [AutofillHints.fullStreetAddress],
              validator: cekAlamat,
            ),
            jarak,
            PilihJenisKelamin(
              validator: cekJenisKelamin,
              onPilih: (v) => _jenisKelamin = v,
            ),
            jarak,
            FieldAkun(
              label: 'Nomor HP',
              hint: '81234567890',
              awalan: '+62',
              controller: _telp,
              keyboardType: TextInputType.phone,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              validator: cekNoHp,
            ),
            jarak,
            FieldAkun(
              label: 'Alamat email',
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              autofillHints: const [AutofillHints.email],
              validator: cekEmail,
            ),
            jarak,
            FieldAkun(
              label: 'Password',
              keterangan: '(min. 8 karakter)',
              controller: _password,
              password: true,
              autofillHints: const [AutofillHints.newPassword],
              validator: cekPasswordBaru,
            ),
            jarak,
            FieldAkun(
              label: 'Verifikasi password',
              controller: _konfirmasi,
              password: true,
              validator: (v) => cekKonfirmasi(v, _password.text),
              terakhir: true,
              onKirim: _daftar,
            ),
            jarak,
            TombolUtama(label: 'Daftar', loading: _loading, onPressed: _daftar),
            const SizedBox(height: 24),
            TautanAkun(
              teks: 'Sudah punya akun?',
              tautan: 'Masuk',
              onTap: () => Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (_) => const LoginScreen()),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _formKodeWidget() {
    return Form(
      key: _formKode,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _judul('Masukkan kode verifikasi',
              'Kode 6 digit telah dikirim ke\n${_email.text.trim()}'),
          const SizedBox(height: 24),
          TextFormField(
            controller: _kode,
            autofocus: true,
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) => _verifikasi(),
            textAlign: TextAlign.center,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(6),
            ],
            style: const TextStyle(
              fontSize: 24,
              letterSpacing: 10,
              fontWeight: FontWeight.w700,
            ),
            decoration: dekorasiAkun(hint: '------').copyWith(
              fillColor: AppColors.permukaanAlt,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            ),
            validator: (v) => (v != null && RegExp(r'^\d{6}$').hasMatch(v))
                ? null
                : 'Kode harus 6 digit angka',
          ),
          const SizedBox(height: 16),
          TombolUtama(
            label: 'Verifikasi',
            loading: _loading,
            onPressed: _verifikasi,
          ),
          const SizedBox(height: 16),
          TextButton(
            onPressed: _hitungMundur > 0 ? null : _kirimUlang,
            child: Text(
              _hitungMundur > 0
                  ? 'Kirim ulang kode ($_hitungMundur dtk)'
                  : 'Kirim ulang kode',
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                decoration: TextDecoration.underline,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
