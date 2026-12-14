import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:tunassiakanugrah/core/api.dart';
import 'package:tunassiakanugrah/core/motion.dart';
import 'package:tunassiakanugrah/core/session.dart';
import 'package:tunassiakanugrah/core/theme.dart';
import 'package:tunassiakanugrah/core/ui.dart';
import 'package:tunassiakanugrah/core/validators.dart';
import 'package:tunassiakanugrah/dev/ganti_akun_dev.dart';
import 'package:tunassiakanugrah/model/user.dart';
import 'package:tunassiakanugrah/utama/dasbor_halaman.dart';

/// Login supervisor umum dan inspektor.
class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _loading = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);

    final hasil = await jalankan(
      context,
      () => Api.post('login-android', {'email': _email.text.trim(), 'password': _password.text}),
    );
    if (!mounted) return;
    if (hasil == null) {
      setState(() => _loading = false);
      return;
    }

    final userJson = Map<String, dynamic>.from(hasil['user'])..['access_token'] = hasil['access_token'];
    await Session.save(User.fromJson(userJson));
    if (!mounted) return;
    HapticFeedback.lightImpact();
    Navigator.pushAndRemoveUntil(context, CupertinoPageRoute(builder: (_) => const DasborHalaman()), (route) => false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(
        top: false,
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
            children: [
              const Muncul(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _Logo(),
                    SizedBox(height: 24),
                    Text('Selamat datang\nkembali', style: Teks.judulBesar),
                    SizedBox(height: 8),
                    Text('Masuk untuk mengelola dan menginspeksi APAR & Hydrant.', style: Teks.keterangan),
                  ],
                ),
              ),
              const SizedBox(height: 32),
              Muncul(
                urutan: 1,
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: TextFormField(
                        controller: _email,
                        style: Teks.isi,
                        textInputAction: TextInputAction.next,
                        keyboardType: TextInputType.emailAddress,
                        autocorrect: false,
                        decoration: dekorasiInput('Email', CupertinoIcons.mail),
                        validator: validasiEmail,
                      ),
                    ),
                    IsianSandi(
                      _password,
                      'Password',
                      aksi: TextInputAction.done,
                      validator: (v) => (v == null || v.isEmpty) ? 'Password wajib diisi' : null,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Muncul(
                urutan: 2,
                child: TombolSimpan(loading: _loading, label: 'Login', onPressed: _login),
              ),
              const SizedBox(height: 12),
              Muncul(
                urutan: 3,
                child: Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    const Text('Perusahaan belum terdaftar?', style: Teks.keterangan),
                    CupertinoButton(
                      key: const Key('login-to-register'),
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      onPressed: () => Navigator.pushNamed(context, '/register'),
                      child: const Text('Daftar', style: TextStyle(fontWeight: FontWeight.w700)),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              const Muncul(
                urutan: 4,
                child: KartuInfo(
                  'Akun inspektor dibuat oleh supervisor perusahaan kamu. Hubungi mereka bila lupa password.',
                  ikon: CupertinoIcons.person_crop_circle_badge_checkmark,
                ),
              ),
              if (gantiAkunDevAktif)
                CupertinoButton(
                  onPressed: () => gantiAkunDev(context),
                  child: const Text('Masuk cepat (dev)', style: TextStyle(fontWeight: FontWeight.w700)),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Logo aplikasi: kotak gradasi dengan ikon api.
class _Logo extends StatelessWidget {
  const _Logo();

  @override
  Widget build(BuildContext context) => Container(
    width: 64,
    height: 64,
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFFFF6B5E), Warna.merah],
      ),
      borderRadius: BorderRadius.circular(20),
      boxShadow: [BoxShadow(color: Warna.merah.withValues(alpha: 0.35), blurRadius: 18, offset: const Offset(0, 8))],
    ),
    child: const Icon(CupertinoIcons.flame_fill, color: Colors.white, size: 34),
  );
}
