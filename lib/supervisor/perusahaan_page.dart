import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:tunassiakanugrah/core/api.dart';
import 'package:tunassiakanugrah/core/motion.dart';
import 'package:tunassiakanugrah/core/session.dart';
import 'package:tunassiakanugrah/core/theme.dart';
import 'package:tunassiakanugrah/core/ui.dart';
import 'package:tunassiakanugrah/model/user.dart';

/// Identitas perusahaan pelanggan. Inspektor hanya melihat; supervisor umum
/// bisa mengubahnya.
class PerusahaanPage extends StatefulWidget {
  const PerusahaanPage({super.key});

  @override
  State<PerusahaanPage> createState() => _PerusahaanPageState();
}

class _PerusahaanPageState extends State<PerusahaanPage> {
  late Future<User> _user = _muat();

  /// Ambil data terbaru dari server dan simpan ke sesi.
  Future<User> _muat() async {
    final json = (await Api.get('user'))['user'] as Map<String, dynamic>;
    await Session.update(json);
    return User.fromJson(json);
  }

  void _refresh() => setState(() {
        _user = _muat();
      });

  Future<void> _ubah(Perusahaan p) async {
    final berubah = await Navigator.push<bool>(
      context,
      CupertinoPageRoute(builder: (_) => _UbahPerusahaanPage(perusahaan: p)),
    );
    if (berubah == true) _refresh();
  }

  static String _isi(String? v) => (v == null || v.isEmpty) ? '-' : v;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<User>(
      future: _user,
      builder: (context, snapshot) {
        final user = snapshot.data;
        final p = user?.perusahaan ?? const Perusahaan();
        return Scaffold(
          appBar: AppBar(
            title: const Text('Perusahaan'),
            actions: [
              if (user?.isSupervisorUmum ?? false)
                CupertinoButton(onPressed: () => _ubah(p), child: const Text('Ubah')),
            ],
          ),
          body: switch (snapshot) {
            _ when snapshot.connectionState != ConnectionState.done => const Memuat(),
            _ when snapshot.hasError =>
              KeadaanKosong(icon: CupertinoIcons.wifi_slash, pesan: snapshot.error.toString(), onRetry: _refresh),
            _ => ListView(
                padding: const EdgeInsets.fromLTRB(Ukuran.tepi, 8, Ukuran.tepi, 40),
                children: [
                  Muncul(
                    child: Column(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(4),
                          decoration: const BoxDecoration(
                            color: Warna.kartu,
                            shape: BoxShape.circle,
                            boxShadow: bayanganKartu,
                          ),
                          child: AvatarInisial(_isi(p.namaInstansi), radius: 52, fotoUrl: p.fotoUrl),
                        ),
                        const SizedBox(height: 16),
                        Text(_isi(p.namaInstansi), textAlign: TextAlign.center, style: Teks.judul),
                        const SizedBox(height: 4),
                        Text(
                          user!.isSupervisorUmum ? 'Kamu pengelola perusahaan ini' : 'Perusahaan tempat kamu bertugas',
                          style: Teks.keterangan,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 28),
                  Muncul(
                    urutan: 1,
                    child: GrupIos(
                      judul: 'Identitas',
                      children: [
                        BarisMenu(
                          ikon: CupertinoIcons.location_solid,
                          warna: Warna.merah,
                          judul: 'Alamat',
                          keterangan: _isi(p.lokasiInstansi),
                        ),
                        BarisMenu(
                          ikon: CupertinoIcons.person_fill,
                          warna: Warna.ungu,
                          judul: 'Nama Kontak',
                          keterangan: _isi(p.namaKontak),
                        ),
                        BarisMenu(
                          ikon: CupertinoIcons.phone_fill,
                          warna: Warna.hijau,
                          judul: 'Telepon',
                          keterangan: _isi(p.noHp),
                        ),
                      ],
                    ),
                  ),
                  if (user.isSupervisorUmum) ...[
                    const SizedBox(height: 24),
                    Muncul(
                      urutan: 2,
                      child: TombolSimpan(
                        loading: false,
                        label: 'Ubah Identitas Perusahaan',
                        onPressed: () => _ubah(p),
                      ),
                    ),
                  ],
                ],
              ),
          },
        );
      },
    );
  }
}

class _UbahPerusahaanPage extends StatefulWidget {
  final Perusahaan perusahaan;

  const _UbahPerusahaanPage({required this.perusahaan});

  @override
  State<_UbahPerusahaanPage> createState() => _UbahPerusahaanPageState();
}

class _UbahPerusahaanPageState extends State<_UbahPerusahaanPage> {
  final _formKey = GlobalKey<FormState>();
  late final _nama = TextEditingController(text: widget.perusahaan.namaInstansi);
  late final _alamat = TextEditingController(text: widget.perusahaan.lokasiInstansi);
  late final _kontak = TextEditingController(text: widget.perusahaan.namaKontak);
  late final _telepon = TextEditingController(text: widget.perusahaan.noHp);
  XFile? _logo;
  bool _loading = false;

  @override
  void dispose() {
    for (final c in [_nama, _alamat, _kontak, _telepon]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pilihLogo() async {
    final logo = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 85);
    if (logo != null) setState(() => _logo = logo);
  }

  Future<void> _simpan() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    final hasil = await jalankan(
      context,
      () => Api.multipart(
        'supervisor-umum/perusahaan',
        fields: {
          'nama_instansi': _nama.text.trim(),
          'lokasi_instansi': _alamat.text.trim(),
          'nama_kontak': _kontak.text.trim(),
          'no_hp': _telepon.text.trim(),
        },
        files: {if (_logo != null) 'foto_instansi': _logo!.path},
      ),
    );
    if (!mounted) return;
    setState(() => _loading = false);
    if (hasil != null) {
      showPesan(context, hasil['message'] ?? 'Identitas perusahaan disimpan');
      Navigator.pop(context, true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final fotoLama = widget.perusahaan.fotoUrl;
    return Scaffold(
      appBar: AppBar(title: const Text('Ubah Identitas')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(Ukuran.tepi),
          children: [
            Center(
              child: Tekan(
                onTap: _pilihLogo,
                child: Column(
                  children: [
                    Stack(
                      children: [
                        CircleAvatar(
                          radius: 48,
                          backgroundColor: Warna.aksenLembut,
                          backgroundImage: _logo != null
                              ? FileImage(_logoFile)
                              : (fotoLama != null ? NetworkImage(fotoLama) : null) as ImageProvider?,
                          child: _logo == null && fotoLama == null
                              ? const Icon(CupertinoIcons.building_2_fill, size: 40, color: Warna.aksen)
                              : null,
                        ),
                        Positioned(
                          right: 0,
                          bottom: 0,
                          child: Container(
                            padding: const EdgeInsets.all(7),
                            decoration: BoxDecoration(
                              color: Warna.aksen,
                              shape: BoxShape.circle,
                              border: Border.all(color: Warna.latar, width: 3),
                            ),
                            child: const Icon(CupertinoIcons.camera_fill, color: Colors.white, size: 16),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _logo == null ? 'Ganti logo' : 'Logo baru dipilih',
                      style: Teks.keterangan.copyWith(color: Warna.aksen, fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            Isian(_nama, 'Nama Perusahaan', CupertinoIcons.building_2_fill, wajib: true),
            Isian(_alamat, 'Alamat', CupertinoIcons.location, wajib: true),
            Isian(_kontak, 'Nama Kontak', CupertinoIcons.person),
            Isian(_telepon, 'Telepon', CupertinoIcons.phone, keyboard: TextInputType.phone),
            const SizedBox(height: 12),
            TombolSimpan(loading: _loading, onPressed: _simpan),
          ],
        ),
      ),
    );
  }

  File get _logoFile => File(_logo!.path);
}
