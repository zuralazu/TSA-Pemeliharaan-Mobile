import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:tunassiakanugrah/config/env.dart';
import 'package:tunassiakanugrah/core/api.dart';
import 'package:tunassiakanugrah/core/motion.dart';
import 'package:tunassiakanugrah/core/session.dart';
import 'package:tunassiakanugrah/core/theme.dart';
import 'package:tunassiakanugrah/core/ui.dart';
import 'package:tunassiakanugrah/model/user.dart';
import 'package:tunassiakanugrah/utama/dasbor_halaman.dart';

/// Ganti akun cepat hanya ada di build debug yang punya DEV_MASUK_KUNCI.
/// Build rilis tidak pernah menampilkannya, dan server produksi tidak
/// mendaftarkan rutenya.
bool get gantiAkunDevAktif => kDebugMode && (Env.devKunci?.isNotEmpty ?? false);

/// Lembar daftar akun Supervisor Umum dan inspektor semua perusahaan; mengetuk
/// satu akun langsung masuk sebagai akun itu tanpa password.
Future<void> gantiAkunDev(BuildContext context) async {
  final user = await showModalBottomSheet<User>(
    context: context,
    isScrollControlled: true,
    builder: (_) => const _LembarAkunDev(),
  );
  if (user == null || !context.mounted) return;
  await Session.save(user);
  if (!context.mounted) return;
  HapticFeedback.lightImpact();
  Navigator.pushAndRemoveUntil(context, CupertinoPageRoute(builder: (_) => const DasborHalaman()), (_) => false);
}

class _LembarAkunDev extends StatefulWidget {
  const _LembarAkunDev();

  @override
  State<_LembarAkunDev> createState() => _LembarAkunDevState();
}

class _LembarAkunDevState extends State<_LembarAkunDev> {
  late final Future<List<dynamic>> _akun = Api.get('dev/akun').then((r) => r['data'] as List);
  int? _masuk;

  Future<void> _pilih(Map<String, dynamic> akun) async {
    setState(() => _masuk = akun['id'] as int);
    final hasil = await jalankan(context, () => Api.post('dev/masuk-sebagai/${akun['id']}'));
    if (!mounted) return;
    if (hasil == null) {
      setState(() => _masuk = null);
      return;
    }
    final json = Map<String, dynamic>.from(hasil['user'])..['access_token'] = hasil['access_token'];
    Navigator.pop(context, User.fromJson(json));
  }

  @override
  Widget build(BuildContext context) => DraggableScrollableSheet(
    expand: false,
    initialChildSize: 0.7,
    maxChildSize: 0.95,
    builder: (context, scroll) => FutureBuilder<List<dynamic>>(
      future: _akun,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) return const Memuat();
        if (snapshot.hasError) {
          return KeadaanKosong(icon: CupertinoIcons.lock_slash, pesan: snapshot.error.toString());
        }
        final akun = snapshot.data!.cast<Map<String, dynamic>>();
        return ListView(
          controller: scroll,
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
          children: [
            const Text('Ganti akun (dev)', style: Teks.judul),
            const SizedBox(height: 4),
            const Text('Hanya ada di build debug. Ketuk akun untuk masuk tanpa password.', style: Teks.keterangan),
            const SizedBox(height: 16),
            for (final (i, a) in akun.indexed) ...[
              if (i == 0 || akun[i - 1]['perusahaan'] != a['perusahaan'])
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 12, 4, 8),
                  child: Text((a['perusahaan'] ?? 'Tanpa perusahaan').toString().toUpperCase(), style: Teks.label),
                ),
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: KartuIos(
                  onTap: _masuk == null ? () => _pilih(a) : null,
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      IkonKotak(
                        a['role'] == 'supervisor_umum' ? CupertinoIcons.briefcase_fill : CupertinoIcons.person_fill,
                        warna: a['role'] == 'supervisor_umum' ? Warna.aksen : Warna.ungu,
                        ukuran: 40,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${a['username']} · ${a['role'] == 'supervisor_umum' ? 'Supervisor Umum' : 'Inspektor'}',
                              style: Teks.isi.copyWith(fontWeight: FontWeight.w700),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              a['email'] ?? '-',
                              style: Teks.keterangan,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      if (_masuk == a['id'])
                        const CupertinoActivityIndicator()
                      else
                        const Icon(CupertinoIcons.chevron_right, size: 18, color: Warna.teksTersier),
                    ],
                  ),
                ),
              ),
            ],
          ],
        );
      },
    ),
  );
}
