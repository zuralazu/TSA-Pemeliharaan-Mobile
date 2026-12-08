import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:tunassiakanugrah/core/api.dart';
import 'package:tunassiakanugrah/core/motion.dart';
import 'package:tunassiakanugrah/core/theme.dart';
import 'package:tunassiakanugrah/core/ui.dart';
import 'package:tunassiakanugrah/core/utils/date_formatter.dart';

/// Pengingat inspeksi untuk alat milik perusahaan user.
class NotifikasiPage extends StatefulWidget {
  const NotifikasiPage({super.key});

  @override
  State<NotifikasiPage> createState() => _NotifikasiPageState();
}

class _NotifikasiPageState extends State<NotifikasiPage> {
  late Future<List<dynamic>> _daftar = _muat();

  Future<List<dynamic>> _muat() async {
    try {
      final data = (await Api.get('notifikasi'))['data'] as List;
      return data;
    } on ApiException catch (e) {
      if (e.unauthenticated && mounted) {
        Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
      }
      rethrow;
    }
  }

  Future<void> _refresh() async {
    final baru = _muat();
    setState(() {
      _daftar = baru;
    });
    await baru.catchError((_) => <dynamic>[]);
  }

  static (IconData, Color) _gaya(String? tipe) => switch (tipe) {
        'success' => (CupertinoIcons.checkmark_seal_fill, Warna.hijau),
        'danger' => (CupertinoIcons.xmark_octagon_fill, Warna.merah),
        'warning' => (CupertinoIcons.exclamationmark_triangle_fill, Warna.oranye),
        'info' => (CupertinoIcons.paperplane_fill, Warna.aksen),
        _ => (CupertinoIcons.calendar, Warna.aksen),
      };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Notifikasi')),
      body: RefreshIndicator.adaptive(
        onRefresh: _refresh,
        child: FutureBuilder<List<dynamic>>(
          future: _daftar,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) return const Memuat();
            if (snapshot.hasError) {
              return KeadaanKosong(icon: CupertinoIcons.wifi_slash, pesan: snapshot.error.toString(), onRetry: _refresh);
            }
            final daftar = snapshot.data!;
            if (daftar.isEmpty) {
              return const KeadaanKosong(
                icon: CupertinoIcons.bell_slash,
                pesan: 'Belum ada pengingat.\nSemua alat masih dalam jadwal inspeksi.',
              );
            }
            return ListView.separated(
              padding: const EdgeInsets.fromLTRB(Ukuran.tepi, 8, Ukuran.tepi, 32),
              itemCount: daftar.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, i) {
                final n = daftar[i] as Map<String, dynamic>;
                final (ikon, warna) = _gaya(n['tipe']);
                final barang = (n['barang'] as Map?) ?? {};
                return Muncul(
                  urutan: i,
                  child: KartuIos(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        IkonKotak(ikon, warna: warna),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      n['judul'] ?? 'Notifikasi',
                                      style: Teks.isi.copyWith(fontWeight: FontWeight.w700),
                                    ),
                                  ),
                                  if (n['baru'] == true)
                                    Container(
                                      width: 9,
                                      height: 9,
                                      decoration: const BoxDecoration(color: Warna.aksen, shape: BoxShape.circle),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(n['deskripsi'] ?? '-', style: Teks.keterangan.copyWith(height: 1.4)),
                              const SizedBox(height: 8),
                              Text(
                                [
                                  DateFormatter.formatTanggal(n['tanggal']),
                                  if ((barang['lokasi'] ?? '').toString().isNotEmpty &&
                                      barang['lokasi'] != 'Tidak Diketahui')
                                    barang['lokasi'],
                                ].join(' · '),
                                style: Teks.label.copyWith(letterSpacing: 0.2),
                              ),
                            ],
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
    );
  }
}
