import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:tunassiakanugrah/core/api.dart';
import 'package:tunassiakanugrah/core/session.dart';
import 'package:tunassiakanugrah/model/user.dart';
import 'package:tunassiakanugrah/supervisor/ui.dart';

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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: const Text('Tentang Perusahaan'),
        backgroundColor: Colors.white,
      ),
      body: FutureBuilder<User>(
        future: _user,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return KeadaanKosong(
              icon: Icons.cloud_off,
              pesan: snapshot.error.toString(),
              onRetry: () => setState(() => _user = _muat()),
            );
          }
          final user = snapshot.data!;
          final p = user.perusahaan ?? const Perusahaan();
          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Center(
                child: CircleAvatar(
                  radius: 56,
                  backgroundColor: Colors.blue.shade50,
                  backgroundImage: p.fotoUrl != null
                      ? NetworkImage(p.fotoUrl!)
                      : null,
                  child: p.fotoUrl == null
                      ? Icon(
                          Icons.business,
                          size: 48,
                          color: Colors.blue.shade700,
                        )
                      : null,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                p.namaInstansi ?? '-',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 20),
              Card(
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(color: Colors.grey.shade200),
                ),
                child: Column(
                  children: [
                    _info(Icons.place_outlined, 'Alamat', p.lokasiInstansi),
                    _info(Icons.person_outline, 'Nama Kontak', p.namaKontak),
                    _info(Icons.phone_outlined, 'Telepon', p.noHp),
                  ],
                ),
              ),
              if (user.isSupervisorUmum) ...[
                const SizedBox(height: 24),
                TombolSimpan(
                  loading: false,
                  label: 'Ubah Identitas Perusahaan',
                  onPressed: () async {
                    final berubah = await Navigator.push<bool>(
                      context,
                      MaterialPageRoute(
                        builder: (_) => _UbahPerusahaanPage(perusahaan: p),
                      ),
                    );
                    if (berubah == true) setState(() => _user = _muat());
                  },
                ),
              ],
            ],
          );
        },
      ),
    );
  }

  Widget _info(IconData icon, String label, String? nilai) => ListTile(
    leading: Icon(icon, color: Colors.blue.shade700),
    title: Text(
      label,
      style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
    ),
    subtitle: Text(
      nilai?.isNotEmpty == true ? nilai! : '-',
      style: const TextStyle(
        fontSize: 15,
        color: Colors.black87,
        fontWeight: FontWeight.w500,
      ),
    ),
  );
}

class _UbahPerusahaanPage extends StatefulWidget {
  final Perusahaan perusahaan;

  const _UbahPerusahaanPage({required this.perusahaan});

  @override
  State<_UbahPerusahaanPage> createState() => _UbahPerusahaanPageState();
}

class _UbahPerusahaanPageState extends State<_UbahPerusahaanPage> {
  final _formKey = GlobalKey<FormState>();
  late final _nama = TextEditingController(
    text: widget.perusahaan.namaInstansi,
  );
  late final _alamat = TextEditingController(
    text: widget.perusahaan.lokasiInstansi,
  );
  late final _kontak = TextEditingController(
    text: widget.perusahaan.namaKontak,
  );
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
      showPesan(context, hasil['message']);
      Navigator.pop(context, true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: const Text('Ubah Identitas Perusahaan'),
        backgroundColor: Colors.white,
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Center(
              child: TextButton.icon(
                onPressed: () async {
                  final logo = await ImagePicker().pickImage(
                    source: ImageSource.gallery,
                    imageQuality: 85,
                  );
                  if (logo != null) setState(() => _logo = logo);
                },
                icon: const Icon(Icons.image_outlined),
                label: Text(
                  _logo == null ? 'Ganti logo perusahaan' : 'Logo baru dipilih',
                ),
              ),
            ),
            const SizedBox(height: 12),
            Isian(
              _nama,
              'Nama Perusahaan',
              Icons.business_outlined,
              wajib: true,
            ),
            Isian(_alamat, 'Alamat', Icons.place_outlined, wajib: true),
            Isian(_kontak, 'Nama Kontak', Icons.person_outline),
            Isian(
              _telepon,
              'Telepon',
              Icons.phone_outlined,
              keyboard: TextInputType.phone,
            ),
            const SizedBox(height: 8),
            TombolSimpan(loading: _loading, onPressed: _simpan),
          ],
        ),
      ),
    );
  }
}
