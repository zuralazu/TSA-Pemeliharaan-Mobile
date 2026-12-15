import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:tunassiakanugrah/core/api.dart';
import 'package:tunassiakanugrah/core/motion.dart';
import 'package:tunassiakanugrah/core/theme.dart';
import 'package:tunassiakanugrah/core/ui.dart';

/// Ganti password akun sendiri; backend memeriksa password lama.
class UbahAkunPage extends StatefulWidget {
  const UbahAkunPage({super.key});

  @override
  State<UbahAkunPage> createState() => _UbahAkunPageState();
}

class _UbahAkunPageState extends State<UbahAkunPage> {
  final _formKey = GlobalKey<FormState>();
  final _lama = TextEditingController();
  final _baru = TextEditingController();
  final _konfirmasi = TextEditingController();
  bool _loading = false;

  @override
  void dispose() {
    for (final c in [_lama, _baru, _konfirmasi]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _simpan() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    final hasil = await jalankan(
      context,
      () => Api.put('user/update', {
        'current_password': _lama.text,
        'password': _baru.text,
        'password_confirmation': _konfirmasi.text,
      }),
    );
    if (!mounted) return;
    setState(() => _loading = false);
    if (hasil != null) {
      showPesan(context, 'Password berhasil diperbarui');
      Navigator.pop(context, true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Ubah Password')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(Ukuran.tepi),
          children: [
            const Muncul(
              child: Column(
                children: [
                  IkonKotak(CupertinoIcons.lock_rotation, ukuran: 72),
                  SizedBox(height: 14),
                  Text('Buat password baru', style: Teks.judul),
                  SizedBox(height: 6),
                  Text(
                    'Masukkan password lama, lalu password baru minimal 8 karakter.',
                    textAlign: TextAlign.center,
                    style: Teks.keterangan,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),
            Muncul(
              urutan: 1,
              child: Column(
                children: [
                  IsianSandi(
                    _lama,
                    'Password lama',
                    aksi: TextInputAction.next,
                    validator: (v) => (v == null || v.isEmpty) ? 'Password lama wajib diisi' : null,
                  ),
                  IsianSandi(_baru, 'Password baru', aksi: TextInputAction.next, validator: validasiSandiBaru),
                  IsianSandi(
                    _konfirmasi,
                    'Ulangi password baru',
                    aksi: TextInputAction.done,
                    validator: (v) => v != _baru.text ? 'Password tidak sama' : null,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Muncul(
              urutan: 2,
              child: TombolSimpan(loading: _loading, label: 'Simpan Password', onPressed: _simpan),
            ),
          ],
        ),
      ),
    );
  }
}
