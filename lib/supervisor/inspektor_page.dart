import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:tunassiakanugrah/core/api.dart';
import 'package:tunassiakanugrah/core/motion.dart';
import 'package:tunassiakanugrah/core/theme.dart';
import 'package:tunassiakanugrah/core/validators.dart';
import 'package:tunassiakanugrah/core/ui.dart';

/// Daftar akun inspektor perusahaan: tambah, ubah, dan hapus.
class InspektorPage extends StatefulWidget {
  const InspektorPage({super.key});

  @override
  State<InspektorPage> createState() => _InspektorPageState();
}

class _InspektorPageState extends State<InspektorPage> {
  late Future<List<dynamic>> _daftar = _muat();

  Future<List<dynamic>> _muat() async =>
      (await Api.get('supervisor-umum/inspektor'))['inspectors'] as List;

  void _refresh() => setState(() {
    _daftar = _muat();
  });

  Future<void> _form([Map<String, dynamic>? inspektor]) async {
    final berubah = await Navigator.push<bool>(
      context,
      CupertinoPageRoute(builder: (_) => _InspektorForm(inspektor: inspektor)),
    );
    if (berubah == true) _refresh();
  }

  Future<void> _hapus(Map<String, dynamic> inspektor) async {
    if (!await konfirmasi(
      context,
      'Hapus Inspektor',
      'Akun "${inspektor['username']}" tidak akan bisa login lagi. Lanjutkan?',
    )) {
      return;
    }
    if (!mounted) return;
    final hasil = await jalankan(
      context,
      () => Api.delete('supervisor-umum/inspektor/${inspektor['id']}'),
    );
    if (hasil != null && mounted) {
      showPesan(context, hasil['message']);
      _refresh();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Warna.latar,
      body: Column(
        children: [
          JudulBesar(
            'Inspektor',
            sub: 'Akun tim lapangan',
            aksi: TombolTambah(onTap: () => _form(), semantik: 'Tambah inspektor'),
          ),
          Expanded(
            child: RefreshIndicator.adaptive(
              onRefresh: () async => _refresh(),
              child: FutureBuilder<List<dynamic>>(
                future: _daftar,
                builder: (context, snapshot) {
                  if (snapshot.connectionState != ConnectionState.done)
                    return const Memuat();
                  if (snapshot.hasError) {
                    return KeadaanKosong(
                      icon: CupertinoIcons.wifi_slash,
                      pesan: snapshot.error.toString(),
                      onRetry: _refresh,
                    );
                  }
                  final daftar = snapshot.data!;
                  if (daftar.isEmpty) {
                    return const KeadaanKosong(
                      icon: CupertinoIcons.person_2,
                      pesan:
                          'Belum ada inspektor.\nTambahkan akun agar inspektor bisa login dan melakukan inspeksi.',
                    );
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(
                      Ukuran.tepi,
                      8,
                      Ukuran.tepi,
                      110,
                    ),
                    itemCount: daftar.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, i) {
                      final insp = daftar[i] as Map<String, dynamic>;
                      final nama = (insp['username'] ?? '?').toString();
                      return Muncul(
                        urutan: i,
                        child: KartuIos(
                          onTap: () => _form(insp),
                          padding: const EdgeInsets.all(14),
                          child: Row(
                            children: [
                              CircleAvatar(
                                radius: 24,
                                backgroundColor: Warna.lembut(Warna.ungu),
                                child: Text(
                                  nama.substring(0, 1).toUpperCase(),
                                  style: Teks.subjudul.copyWith(
                                    color: Warna.ungu,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      nama,
                                      style: Teks.isi.copyWith(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      insp['email'] ?? '-',
                                      style: Teks.keterangan,
                                    ),
                                    Text(
                                      insp['no_hp'] ?? '-',
                                      style: Teks.keterangan,
                                    ),
                                  ],
                                ),
                              ),
                              Tekan(
                                onTap: () => _hapus(insp),
                                child: const IkonKotak(
                                  CupertinoIcons.trash,
                                  warna: Warna.merah,
                                  ukuran: 40,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _InspektorForm extends StatefulWidget {
  final Map<String, dynamic>? inspektor;

  const _InspektorForm({this.inspektor});

  @override
  State<_InspektorForm> createState() => _InspektorFormState();
}

class _InspektorFormState extends State<_InspektorForm> {
  final _formKey = GlobalKey<FormState>();
  late final _username = TextEditingController(
    text: widget.inspektor?['username'],
  );
  late final _email = TextEditingController(text: widget.inspektor?['email']);
  late final _noHp = TextEditingController(text: widget.inspektor?['no_hp']);
  final _password = TextEditingController();
  final _konfirmasi = TextEditingController();
  bool _loading = false;

  bool get _ubah => widget.inspektor != null;

  @override
  void dispose() {
    for (final c in [_username, _email, _noHp, _password, _konfirmasi]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _simpan() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);

    final body = {
      'username': _username.text.trim(),
      'email': _email.text.trim(),
      'no_hp': _noHp.text.trim(),
      if (_password.text.isNotEmpty) ...{
        'password': _password.text,
        'password_confirmation': _konfirmasi.text,
      },
    };
    final hasil = await jalankan(
      context,
      () => _ubah
          ? Api.put(
              'supervisor-umum/inspektor/${widget.inspektor!['id']}',
              body,
            )
          : Api.post('supervisor-umum/inspektor', body),
    );

    if (!mounted) return;
    setState(() => _loading = false);
    if (hasil != null) {
      showPesan(context, hasil['message']);
      Navigator.pop(context, true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final nama = _username.text.trim();
    return Scaffold(
      appBar: AppBar(title: Text(_ubah ? 'Ubah Inspektor' : 'Tambah Inspektor')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(Ukuran.tepi),
          children: [
            Muncul(
              child: Column(
                children: [
                  AvatarInisial(nama, radius: 40, warna: Warna.ungu),
                  const SizedBox(height: 10),
                  Text(
                    _ubah ? 'Akun inspektor' : 'Akun inspektor baru',
                    style: Teks.keterangan,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Muncul(
              urutan: 1,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(left: 4, bottom: 10),
                    child: Text('DATA AKUN', style: Teks.label),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: TextFormField(
                      controller: _username,
                      style: Teks.isi,
                      onChanged: (_) => setState(() {}),
                      decoration: dekorasiInput('Nama pengguna (tampil di laporan) *', CupertinoIcons.person),
                      validator: validasiUsername,
                    ),
                  ),
                  Isian(
                    _email,
                    'Email (untuk login)',
                    CupertinoIcons.mail,
                    wajib: true,
                    keyboard: TextInputType.emailAddress,
                  ),
                  Isian(_noHp, 'No. HP', CupertinoIcons.phone, wajib: true, keyboard: TextInputType.phone),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Muncul(
              urutan: 2,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(left: 4, bottom: 10),
                    child: Text('PASSWORD', style: Teks.label),
                  ),
                  IsianSandi(
                    _password,
                    _ubah ? 'Password baru (opsional)' : 'Password *',
                    validator: (v) => (v ?? '').isEmpty && _ubah ? null : validasiSandiBaru(v),
                  ),
                  IsianSandi(
                    _konfirmasi,
                    'Ulangi password',
                    validator: (v) => v != _password.text ? 'Password tidak sama' : null,
                  ),
                  if (_ubah)
                    const Padding(
                      padding: EdgeInsets.only(bottom: 8),
                      child: Text('Kosongkan bila password tidak diganti.', style: Teks.keterangan),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            TombolSimpan(loading: _loading, onPressed: _simpan, label: _ubah ? 'Simpan Perubahan' : 'Buat Akun'),
          ],
        ),
      ),
    );
  }
}
