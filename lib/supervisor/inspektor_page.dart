import 'package:flutter/material.dart';
import 'package:tunassiakanugrah/core/api.dart';
import 'package:tunassiakanugrah/core/validators.dart';
import 'package:tunassiakanugrah/supervisor/ui.dart';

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

  void _refresh() => setState(() => _daftar = _muat());

  Future<void> _form([Map<String, dynamic>? inspektor]) async {
    final berubah = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => _InspektorForm(inspektor: inspektor)),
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
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text(
          'Akun Inspektor',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _form(),
        icon: const Icon(Icons.person_add_alt_1),
        label: const Text('Tambah'),
      ),
      body: RefreshIndicator(
        onRefresh: () async => _refresh(),
        child: FutureBuilder<List<dynamic>>(
          future: _daftar,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return KeadaanKosong(
                icon: Icons.cloud_off,
                pesan: snapshot.error.toString(),
                onRetry: _refresh,
              );
            }
            final daftar = snapshot.data!;
            if (daftar.isEmpty) {
              return const KeadaanKosong(
                icon: Icons.group_outlined,
                pesan:
                    'Belum ada inspektor.\nTambahkan akun agar inspektor bisa login dan melakukan inspeksi.',
              );
            }
            return ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
              itemCount: daftar.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, i) {
                final insp = daftar[i] as Map<String, dynamic>;
                return Card(
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(color: Colors.grey.shade200),
                  ),
                  child: ListTile(
                    onTap: () => _form(insp),
                    leading: CircleAvatar(
                      backgroundColor: Colors.blue.shade50,
                      child: Icon(
                        Icons.engineering,
                        color: Colors.blue.shade700,
                      ),
                    ),
                    title: Text(
                      insp['username'],
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text('${insp['email']}\n${insp['no_hp'] ?? '-'}'),
                    isThreeLine: true,
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline, color: Colors.red),
                      onPressed: () => _hapus(insp),
                    ),
                  ),
                );
              },
            );
          },
        ),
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
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: Text(_ubah ? 'Ubah Inspektor' : 'Tambah Inspektor'),
        backgroundColor: Colors.white,
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: TextFormField(
                controller: _username,
                decoration: dekorasiInput(
                  'Username (untuk login) *',
                  Icons.person_outline,
                ),
                validator: validasiUsername,
              ),
            ),
            Isian(
              _email,
              'Email',
              Icons.email_outlined,
              wajib: true,
              keyboard: TextInputType.emailAddress,
            ),
            Isian(
              _noHp,
              'No. HP',
              Icons.phone_outlined,
              wajib: true,
              keyboard: TextInputType.phone,
            ),
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: TextFormField(
                controller: _password,
                obscureText: true,
                decoration: dekorasiInput(
                  _ubah ? 'Password baru (opsional)' : 'Password *',
                  Icons.lock_outline,
                ),
                validator: (v) {
                  if ((v ?? '').isEmpty) {
                    return _ubah ? null : 'Password wajib diisi';
                  }
                  return v!.length < 8 ? 'Password minimal 8 karakter' : null;
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(bottom: 20),
              child: TextFormField(
                controller: _konfirmasi,
                obscureText: true,
                decoration: dekorasiInput('Ulangi Password', Icons.lock_reset),
                validator: (v) =>
                    v != _password.text ? 'Password tidak sama' : null,
              ),
            ),
            TombolSimpan(loading: _loading, onPressed: _simpan),
          ],
        ),
      ),
    );
  }
}
