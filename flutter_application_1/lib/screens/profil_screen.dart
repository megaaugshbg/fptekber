import 'package:flutter/material.dart';

import '../services/auth_service.dart';
import '../services/data_profil.dart';
import '../theme/app_theme.dart';
import '../widgets/kerangka_markir.dart';
import '../widgets/komponen_pemesanan.dart';
import '../widgets/markir_widgets.dart';

/// Halaman Profil (tab ke-3). Sama dengan PPPL: kartu "Data akun" berisi
/// Nama, Email, dan Nomor HP. Nama dan Nomor HP bisa diubah, Email hanya baca.
class ProfilScreen extends StatefulWidget {
  const ProfilScreen({super.key, this.onNamaBerubah});

  /// Dipanggil setelah nama tersimpan, supaya navbar dan Beranda ikut berubah.
  final ValueChanged<String>? onNamaBerubah;

  @override
  State<ProfilScreen> createState() => _ProfilScreenState();
}

class _ProfilScreenState extends State<ProfilScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nama = TextEditingController();
  final _noTelp = TextEditingController();

  String _namaTersimpan = '';
  String _email = '';
  String _noTelpTersimpan = '';

  bool _memuat = true;
  bool _menyimpan = false;
  bool _mengubah = false;
  Object? _error;
  String? _sukses;
  String? _errorSimpan;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  @override
  void dispose() {
    _nama.dispose();
    _noTelp.dispose();
    super.dispose();
  }

  Future<void> _muat() async {
    setState(() {
      _memuat = true;
      _error = null;
    });
    try {
      final p = await AuthService().ambilProfil();
      if (!mounted) return;
      setState(() {
        _namaTersimpan = namaDariProfil(p);
        _email = emailDariProfil(p);
        _noTelpTersimpan = noTelpDariProfil(p);
        _memuat = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e;
        _memuat = false;
      });
    }
  }

  void _mulaiUbah() {
    _nama.text = _namaTersimpan;
    _noTelp.text = _noTelpTersimpan;
    setState(() {
      _mengubah = true;
      _sukses = null;
      _errorSimpan = null;
    });
  }

  void _batalUbah() => setState(() {
        _mengubah = false;
        _errorSimpan = null;
      });

  Future<void> _simpan() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _menyimpan = true;
      _errorSimpan = null;
    });
    try {
      final nama = _nama.text.trim();
      final telp = _noTelp.text.trim();
      await AuthService().ubahProfil(nama: nama, noTelp: telp);
      if (!mounted) return;
      setState(() {
        _namaTersimpan = nama;
        _noTelpTersimpan = telp;
        _mengubah = false;
        _menyimpan = false;
        _sukses = pesanProfilTersimpan;
      });
      widget.onNamaBerubah?.call(nama);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _menyimpan = false;
        _errorSimpan = AuthService.pesanError(e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final desktop = MediaQuery.sizeOf(context).width >= batasDesktop;
    final sisi = desktop ? 24.0 : 16.0;
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 768),
        child: ListView(
          padding: EdgeInsets.fromLTRB(sisi, desktop ? 32 : 20, sisi, 24),
          children: [
            const JudulLayar(judulProfil, subProfil),
            if (_sukses != null) ...[
              BannerPesan(_sukses!, error: false),
              const SizedBox(height: 16),
            ],
            ..._isi(),
          ],
        ),
      ),
    );
  }

  List<Widget> _isi() {
    if (_memuat) {
      return const [
        Padding(
          padding: EdgeInsets.all(48),
          child: Center(child: CircularProgressIndicator()),
        ),
      ];
    }
    if (_error != null) {
      return [
        BannerPesan(AuthService.pesanError(_error!)),
        const SizedBox(height: 12),
        TextButton(onPressed: _muat, child: const Text('Coba lagi')),
      ];
    }
    return [
      KartuPutih(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Data akun',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
            const SizedBox(height: 12),
            if (_mengubah) _formUbah() else _baca(),
          ],
        ),
      ),
      const SizedBox(height: 16),
      OutlinedButton(
        onPressed: () => keluarDariAplikasi(context),
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.merah,
          side: const BorderSide(color: AppColors.merah200, width: 2),
        ),
        child: const Text('Keluar'),
      ),
    ];
  }

  Widget _baca() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        KartuBaris([
          BarisInfo.teks('Nama', tampilanProfil(_namaTersimpan), tebal: true),
          BarisInfo.teks('Email', tampilanProfil(_email), tebal: true),
          BarisInfo.teks('Nomor HP', tampilanProfil(_noTelpTersimpan),
              tebal: true, terakhir: true),
        ]),
        const SizedBox(height: 16),
        TombolUtama(label: 'Ubah data', onPressed: _mulaiUbah),
      ],
    );
  }

  Widget _formUbah() {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_errorSimpan != null) ...[
            BannerPesan(_errorSimpan!),
            const SizedBox(height: 12),
          ],
          LabelField(
            'Nama',
            child: TextFormField(
              controller: _nama,
              textInputAction: TextInputAction.next,
              validator: cekNamaProfil,
            ),
          ),
          const SizedBox(height: 14),
          LabelField(
            'Email',
            child: TextFormField(
              initialValue: _email,
              enabled: false,
            ),
          ),
          const SizedBox(height: 14),
          LabelField(
            'Nomor HP',
            child: TextFormField(
              controller: _noTelp,
              keyboardType: TextInputType.phone,
              validator: cekNoTelpProfil,
            ),
          ),
          const SizedBox(height: 16),
          TombolUtama(
            label: 'Simpan',
            loading: _menyimpan,
            onPressed: _simpan,
          ),
          const SizedBox(height: 10),
          TombolOutline(
            label: 'Batal',
            onPressed: _menyimpan ? null : _batalUbah,
          ),
        ],
      ),
    );
  }
}
