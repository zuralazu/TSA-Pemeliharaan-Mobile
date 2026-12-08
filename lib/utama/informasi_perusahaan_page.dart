import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:tunassiakanugrah/core/motion.dart';
import 'package:tunassiakanugrah/core/theme.dart';
import 'package:tunassiakanugrah/core/ui.dart';
import 'package:url_launcher/url_launcher.dart';

/// Profil PT Tunas Siak Anugrah, untuk inspektor internal TSA.
class InformasiPerusahaanPage extends StatelessWidget {
  const InformasiPerusahaanPage({super.key});

  Future<void> _buka(BuildContext context, Uri uri) async {
    final ok = await canLaunchUrl(uri) && await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && context.mounted) showPesan(context, 'Tidak ada aplikasi untuk membuka tautan ini.', error: true);
  }

  static const _misi = [
    'Melayani dan menanggapi setiap pelanggan dengan kompetensi tinggi.',
    'Memberikan solusi sesuai kebutuhan dengan loyalitas luar biasa.',
    'Inovatif dalam setiap aspek layanan.',
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Tentang Perusahaan')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(Ukuran.tepi, 8, Ukuran.tepi, 40),
        children: [
          Muncul(
            child: Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(Ukuran.radiusKartu),
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF3395FF), Warna.aksen],
                ),
                boxShadow: [
                  BoxShadow(color: Warna.aksen.withValues(alpha: 0.3), blurRadius: 24, offset: const Offset(0, 10)),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Icon(CupertinoIcons.building_2_fill, color: Colors.white, size: 30),
                  ),
                  const SizedBox(height: 16),
                  Text('PT Tunas Siak Anugrah', style: Teks.judul.copyWith(color: Colors.white)),
                  const SizedBox(height: 4),
                  Text(
                    'Pengadaan barang & jasa keselamatan · Sejak 2020',
                    style: Teks.keterangan.copyWith(color: Colors.white.withValues(alpha: 0.85)),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          const Muncul(
            urutan: 1,
            child: _Bagian(
              judul: 'Profil',
              child: Text(
                'PT Tunas Siak Anugrah (TSA) berdiri di Pekanbaru pada 21 September 2020. Sebelumnya berbentuk CV, '
                'kini PT TSA bergerak di bidang pengadaan barang dan jasa, dengan dedikasi terhadap kualitas '
                'layanan dan keselamatan.',
                style: TextStyle(fontFamily: 'PlusJakartaSans', fontSize: 15, height: 1.5, color: Warna.teks),
              ),
            ),
          ),
          const SizedBox(height: 24),
          const Muncul(
            urutan: 2,
            child: _Bagian(
              judul: 'Visi',
              child: Text(
                'Menjadi jasa dan pelayanan dengan standar nasional dan internasional.',
                style: TextStyle(fontFamily: 'PlusJakartaSans', fontSize: 15, height: 1.5, color: Warna.teks),
              ),
            ),
          ),
          const SizedBox(height: 24),
          Muncul(
            urutan: 3,
            child: _Bagian(
              judul: 'Misi',
              child: Column(
                children: [
                  for (final (i, m) in _misi.indexed)
                    Padding(
                      padding: EdgeInsets.only(top: i == 0 ? 0 : 12),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 24,
                            height: 24,
                            alignment: Alignment.center,
                            decoration: const BoxDecoration(color: Warna.aksenLembut, shape: BoxShape.circle),
                            child: Text('${i + 1}',
                                style: Teks.keterangan.copyWith(color: Warna.aksen, fontWeight: FontWeight.w800)),
                          ),
                          const SizedBox(width: 12),
                          Expanded(child: Text(m, style: Teks.isi.copyWith(height: 1.45))),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          const Muncul(
            urutan: 4,
            child: GrupIos(
              judul: 'Bidang Usaha',
              children: [
                BarisMenu(
                  ikon: CupertinoIcons.cart_fill,
                  warna: Warna.hijau,
                  judul: 'Pengadaan Barang',
                  keterangan: 'Barang besar & kecil, racking gudang, alat proteksi kebakaran dan K3',
                ),
                BarisMenu(
                  ikon: CupertinoIcons.hand_raised_fill,
                  warna: Warna.teal,
                  judul: 'Jasa',
                  keterangan: 'Layanan pendukung keselamatan kerja dan inspeksi',
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Muncul(
            urutan: 5,
            child: GrupIos(
              judul: 'Kontak',
              children: [
                BarisMenu(
                  ikon: CupertinoIcons.location_solid,
                  warna: Warna.merah,
                  judul: 'Alamat',
                  keterangan:
                      'Jl. Tengku Maharatu I Blok D No.05, Kel. Maharani, Kec. Rumbai Barat, Pekanbaru - Riau 28264',
                ),
                BarisMenu(
                  ikon: CupertinoIcons.phone_fill,
                  warna: Warna.hijau,
                  judul: 'Telepon',
                  keterangan: '0811 760 4545 / 0811 576 976',
                  onTap: () => _buka(context, Uri.parse('tel:08117604545')),
                ),
                BarisMenu(
                  ikon: CupertinoIcons.mail_solid,
                  warna: Warna.aksen,
                  judul: 'Email',
                  keterangan: 'tunassiakanugrah@gmail.com',
                  onTap: () => _buka(context, Uri.parse('mailto:tunassiakanugrah@gmail.com')),
                ),
                BarisMenu(
                  ikon: CupertinoIcons.globe,
                  warna: Warna.ungu,
                  judul: 'Website',
                  keterangan: 'tunassiakanugrah.web.indotraning.com',
                  onTap: () => _buka(context, Uri.parse('https://tunassiakanugrah.web.indotraning.com')),
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),
          const Center(child: Text('© 2020–2026 PT Tunas Siak Anugrah', style: Teks.keterangan)),
        ],
      ),
    );
  }
}

class _Bagian extends StatelessWidget {
  final String judul;
  final Widget child;

  const _Bagian({required this.judul, required this.child});

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Text(judul.toUpperCase(), style: Teks.label),
          ),
          KartuIos(padding: const EdgeInsets.all(18), child: child),
        ],
      );
}
