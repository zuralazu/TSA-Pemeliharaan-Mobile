import 'dart:convert';
import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:tunassiakanugrah/auth/register_request.dart';
import 'package:tunassiakanugrah/config/env.dart';
import 'package:tunassiakanugrah/core/motion.dart';
import 'package:tunassiakanugrah/core/theme.dart';
import 'package:tunassiakanugrah/core/ui.dart';
import 'package:tunassiakanugrah/core/validators.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _formKey = GlobalKey<FormState>();
  final _companyName = TextEditingController();
  final _companyEmail = TextEditingController();
  final _companyPhone = TextEditingController();
  final _companyAddress = TextEditingController();
  final _contactName = TextEditingController();
  final _username = TextEditingController();
  final _password = TextEditingController();
  final _passwordConfirmation = TextEditingController();

  XFile? _logo;
  int _step = 0;
  bool _isLoading = false;
  String? _logoError;

  @override
  void dispose() {
    _companyName.dispose();
    _companyEmail.dispose();
    _companyPhone.dispose();
    _companyAddress.dispose();
    _contactName.dispose();
    _username.dispose();
    _password.dispose();
    _passwordConfirmation.dispose();
    super.dispose();
  }

  String? _required(String? value) => value == null || value.trim().isEmpty ? 'Bagian ini wajib diisi' : null;

  String? _validEmail(String? value) {
    final requiredError = _required(value);
    if (requiredError != null) return requiredError;
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(value!.trim())) {
      return 'Masukkan email yang valid';
    }
    return null;
  }

  String? _validPassword(String? value) {
    final requiredError = _required(value);
    if (requiredError != null) return requiredError;
    if (value!.length < 8) return 'Password minimal 8 karakter';
    return null;
  }

  String? _matchingPassword(String? value) {
    final requiredError = _required(value);
    if (requiredError != null) return requiredError;
    if (value != _password.text) return 'Konfirmasi password tidak cocok';
    return null;
  }

  Future<void> _pickLogo() async {
    final image = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (!mounted || image == null) return;

    setState(() {
      _logo = image;
      _logoError = null;
    });
  }

  void _nextStep() {
    final isFormValid = _formKey.currentState?.validate() ?? false;
    setState(() {
      _logoError = _logo == null ? 'Logo perusahaan wajib dipilih' : null;
    });
    if (!isFormValid || _logo == null) return;
    setState(() => _step = 1);
  }

  Future<void> _register() async {
    final isFormValid = _formKey.currentState?.validate() ?? false;
    setState(() {
      _logoError = _logo == null ? 'Logo perusahaan wajib dipilih' : null;
    });
    if (!isFormValid || _logo == null) return;

    setState(() => _isLoading = true);

    try {
      final request = await buildCompanyRegistrationRequest(
        uri: Uri.parse('${Env.baseUrl}/api/register'),
        username: _username.text.trim(),
        email: _companyEmail.text.trim(),
        password: _password.text,
        passwordConfirmation: _passwordConfirmation.text,
        companyName: _companyName.text.trim(),
        companyPhone: _companyPhone.text.trim(),
        companyAddress: _companyAddress.text.trim(),
        contactName: _contactName.text.trim(),
        logoPath: _logo!.path,
      );
      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      if (!mounted) return;

      if (response.statusCode == 201) {
        final responseData = json.decode(response.body);
        HapticFeedback.heavyImpact();
        showPesan(context, responseData['message'] ?? 'Registrasi berhasil. Silakan login.');
        Navigator.pushReplacementNamed(context, '/login');
      } else if (response.statusCode == 422) {
        showPesan(context, _validationMessage(json.decode(response.body)), error: true);
      } else {
        showPesan(context, 'Registrasi gagal (${response.statusCode}). Coba lagi.', error: true);
      }
    } catch (e) {
      debugPrint('Registrasi gagal: $e');
      if (!mounted) return;
      showPesan(context, 'Tidak dapat terhubung ke server. Coba lagi.', error: true);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  String _validationMessage(dynamic errorData) {
    if (errorData is Map<String, dynamic>) {
      final errors = errorData['errors'];
      if (errors is Map) {
        for (final value in errors.values) {
          if (value is List && value.isNotEmpty) return value.first.toString();
          if (value is String) return value;
        }
      }
      if (errorData['message'] is String) return errorData['message'];
    }
    return 'Data pendaftaran belum valid. Periksa kembali isian Anda.';
  }

  // ── Tampilan ──────────────────────────────────────────────────────────────

  Widget _field({
    required Key key,
    required TextEditingController controller,
    required String label,
    required IconData icon,
    required String? Function(String?) validator,
    TextInputType keyboardType = TextInputType.text,
    int maxLines = 1,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: TextFormField(
      key: key,
      controller: controller,
      validator: validator,
      keyboardType: keyboardType,
      maxLines: maxLines,
      style: Teks.isi,
      decoration: dekorasiInput(label, icon),
    ),
  );

  Widget _stepper() {
    Widget titik(int i, String label) {
      final aktif = _step >= i;
      return Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AnimatedContainer(
              duration: Gerak.sedang,
              curve: Gerak.kurva,
              height: 6,
              decoration: BoxDecoration(
                color: aktif ? Warna.aksen : Warna.garis,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              style: Teks.keterangan.copyWith(
                color: aktif ? Warna.aksen : Warna.teksSekunder,
                fontWeight: aktif ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ],
        ),
      );
    }

    return Row(children: [titik(0, 'Perusahaan'), const SizedBox(width: 8), titik(1, 'Akun supervisor')]);
  }

  Widget _buildLogoPicker() {
    final hasError = _logoError != null;
    final tint = hasError ? Warna.merah : Warna.aksen;
    return Column(
      children: [
        Tekan(
          key: const Key('logo-picker-button'),
          onTap: _pickLogo,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              AnimatedContainer(
                duration: Gerak.sedang,
                width: 104,
                height: 104,
                decoration: BoxDecoration(
                  color: Warna.lembut(tint),
                  borderRadius: BorderRadius.circular(30),
                  border: Border.all(color: tint.withValues(alpha: hasError ? 0.8 : 0.25), width: 2),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(28),
                  child: AnimatedSwitcher(
                    duration: Gerak.sedang,
                    child: _logo == null
                        ? Icon(CupertinoIcons.building_2_fill, key: const ValueKey('empty-logo'), color: tint, size: 42)
                        : Image.file(
                            File(_logo!.path),
                            key: ValueKey(_logo!.path),
                            fit: BoxFit.cover,
                            width: 104,
                            height: 104,
                          ),
                  ),
                ),
              ),
              Positioned(
                right: -4,
                bottom: -4,
                child: Container(
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(
                    color: Warna.aksen,
                    shape: BoxShape.circle,
                    border: Border.all(color: Warna.kartu, width: 3),
                  ),
                  child: const Icon(CupertinoIcons.camera_fill, color: Colors.white, size: 16),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Text(_logo == null ? 'Pilih logo perusahaan' : 'Ketuk untuk ganti logo', style: Teks.keterangan),
        if (hasError)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(_logoError!, style: Teks.keterangan.copyWith(color: Warna.merah)),
          ),
      ],
    );
  }

  Widget _buildCompanyStep() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _buildLogoPicker(),
      const SizedBox(height: 20),
      _field(
        key: const Key('company-name'),
        controller: _companyName,
        label: 'Nama Perusahaan',
        icon: CupertinoIcons.building_2_fill,
        validator: _required,
      ),
      _field(
        key: const Key('company-email'),
        controller: _companyEmail,
        label: 'Email Perusahaan',
        icon: CupertinoIcons.mail,
        keyboardType: TextInputType.emailAddress,
        validator: _validEmail,
      ),
      _field(
        key: const Key('company-phone'),
        controller: _companyPhone,
        label: 'Nomor Telepon',
        icon: CupertinoIcons.phone,
        keyboardType: TextInputType.phone,
        validator: _required,
      ),
      _field(
        key: const Key('company-address'),
        controller: _companyAddress,
        label: 'Alamat Perusahaan',
        icon: CupertinoIcons.location,
        validator: _required,
        maxLines: 2,
      ),
      _field(
        key: const Key('contact-name'),
        controller: _contactName,
        label: 'Nama Penanggung Jawab',
        icon: CupertinoIcons.person,
        validator: _required,
      ),
    ],
  );

  Widget _buildSupervisorStep() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const KartuInfo(
        'Akun ini mendapat akses Supervisor Umum: kelola alat, QR, inspektor, dan validasi laporan.',
        ikon: CupertinoIcons.checkmark_shield_fill,
      ),
      const SizedBox(height: 16),
      _field(
        key: const Key('supervisor-username'),
        controller: _username,
        label: 'Username Supervisor',
        icon: CupertinoIcons.person_crop_circle,
        validator: validasiUsername,
      ),
      IsianSandi(_password, 'Password', key: const Key('register-password'), validator: _validPassword),
      IsianSandi(
        _passwordConfirmation,
        'Konfirmasi Password',
        key: const Key('register-password-confirmation'),
        validator: _matchingPassword,
        aksi: TextInputAction.done,
      ),
    ],
  );

  Widget _buildStepActions() {
    if (_step == 0) {
      return TombolSimpan(key: const Key('register-next'), loading: false, label: 'Lanjutkan', onPressed: _nextStep);
    }
    return Row(
      children: [
        Tekan(
          key: const Key('register-back'),
          onTap: () => setState(() => _step = 0),
          child: Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              color: Warna.kartu,
              borderRadius: BorderRadius.circular(Ukuran.radiusTombol),
              border: Border.all(color: Warna.garis, width: 1.5),
            ),
            child: const Icon(CupertinoIcons.back, color: Warna.aksen),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: TombolSimpan(
            key: const Key('register-submit'),
            loading: _isLoading,
            label: 'Buat Akun',
            onPressed: _register,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Daftar Perusahaan')),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(Ukuran.tepi, 8, Ukuran.tepi, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Muncul(child: _stepper()),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: AnimatedSwitcher(
                      duration: Gerak.cepat,
                      // Selebar penuh supaya judul rata kiri (bawaan AnimatedSwitcher menaruhnya di tengah).
                      child: SizedBox(
                        key: ValueKey(_step),
                        width: double.infinity,
                        child: Text(_step == 0 ? 'Identitas Perusahaan' : 'Akun Supervisor Umum', style: Teks.judul),
                      ),
                    ),
                  ),
                  Text(_step == 0 ? 'Langkah 1 dari 2' : 'Langkah 2 dari 2', style: Teks.label),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                _step == 0
                    ? 'Lengkapi profil perusahaan dan unggah logonya.'
                    : 'Buat akun untuk supervisor perusahaan.',
                style: Teks.keterangan,
              ),
              const SizedBox(height: 20),
              KartuIos(
                padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
                child: AnimatedSize(
                  duration: Gerak.sedang,
                  curve: Gerak.kurva,
                  alignment: Alignment.topCenter,
                  child: AnimatedSwitcher(
                    duration: Gerak.sedang,
                    transitionBuilder: (child, animation) => FadeTransition(
                      opacity: animation,
                      child: SlideTransition(
                        position: Tween<Offset>(begin: const Offset(0.05, 0), end: Offset.zero).animate(animation),
                        child: child,
                      ),
                    ),
                    child: KeyedSubtree(
                      key: ValueKey(_step),
                      child: _step == 0 ? _buildCompanyStep() : _buildSupervisorStep(),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              _buildStepActions(),
              const SizedBox(height: 8),
              Wrap(
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  const Text('Sudah punya akun?', style: Teks.keterangan),
                  CupertinoButton(
                    key: const Key('register-to-login'),
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    onPressed: () => Navigator.pushReplacementNamed(context, '/login'),
                    child: const Text('Login', style: TextStyle(fontWeight: FontWeight.w700)),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
