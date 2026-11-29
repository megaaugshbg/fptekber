import 'package:flutter/material.dart';

import '../services/auth_service.dart';
import '../services/validasi_akun.dart';
import '../theme/app_theme.dart';
import '../widgets/auth_layout.dart';
import '../widgets/form_akun.dart';
import '../widgets/markir_widgets.dart';
import 'registrasi_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _auth = AuthService();

  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _hapusError(String _) {
    if (_error != null) setState(() => _error = null);
  }

  Future<void> _masuk() async {
    if (_loading) return;
    setState(() => _error = null);
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      await _auth.masuk(email: _email.text.trim(), password: _password.text);
      // AuthGate sudah berganti ke Beranda; tutup layar di atasnya.
      if (mounted) Navigator.of(context).popUntil((r) => r.isFirst);
    } catch (e) {
      if (mounted) setState(() => _error = AuthService.pesanError(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthLayout(
      child: Form(
        key: _formKey,
        child: AutofillGroup(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                sapaanWib(DateTime.now()),
                textAlign: TextAlign.center,
                style:
                    const TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 4),
              const Text(
                'Masuk untuk mulai cari parkir.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14, color: AppColors.slate500),
              ),
              const SizedBox(height: 32),
              FieldAkun(
                label: 'Alamat email',
                hint: 'nama@email.com',
                controller: _email,
                autofocus: true,
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.email],
                validator: cekEmail,
                errorServer: _error,
                onChanged: _hapusError,
              ),
              const SizedBox(height: 16),
              FieldAkun(
                label: 'Password',
                hint: 'Masukkan password',
                controller: _password,
                password: true,
                autofillHints: const [AutofillHints.password],
                validator: cekPasswordMasuk,
                onChanged: _hapusError,
                terakhir: true,
                onKirim: _masuk,
              ),
              const SizedBox(height: 16),
              TombolUtama(label: 'Masuk', loading: _loading, onPressed: _masuk),
              const SizedBox(height: 24),
              TautanAkun(
                teks: 'Belum punya akun?',
                tautan: 'Daftar',
                onTap: () => Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (_) => const RegistrasiScreen()),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
