import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:tunassiakanugrah/core/motion.dart';
import 'package:tunassiakanugrah/core/session.dart';
import 'package:tunassiakanugrah/core/theme.dart';
import 'package:tunassiakanugrah/core/ui.dart';
import 'package:tunassiakanugrah/dev/ganti_akun_dev.dart';
import 'package:tunassiakanugrah/model/user.dart';
import 'package:tunassiakanugrah/supervisor/perusahaan_page.dart';
import 'package:tunassiakanugrah/utama/informasi_perusahaan_page.dart';
import 'package:tunassiakanugrah/utama/notifikasi_page.dart';
import 'package:tunassiakanugrah/utama/ubah_akun_page.dart';

/// Tab Profil: identitas akun, pengaturan, dan logout.
class KelolaAkunPage extends StatefulWidget {
  const KelolaAkunPage({super.key});

  @override
  State<KelolaAkunPage> createState() => _KelolaAkunPageState();
}

class _KelolaAkunPageState extends State<KelolaAkunPage> {
  User? _user;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  Future<void> _muat() async {
    final user = await Session.user();
    if (mounted) setState(() => _user = user);
  }

  Future<void> _buka(Widget halaman) async {
    await Navigator.push(context, CupertinoPageRoute(builder: (_) => halaman));
    await _muat();
  }

  Future<void> _logout() async {
    final ya = await konfirmasi(context, 'Keluar dari akun?', 'Kamu perlu login lagi untuk memakai aplikasi.',
        aksi: 'Logout');
    if (!ya) return;
    await Session.keluar();
    if (mounted) Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
  }

  @override
  Widget build(BuildContext context) {
    final u = _user;
    if (u == null) return const Memuat();
    final perusahaan = u.perusahaan;

    return ListView(
      padding: const EdgeInsets.fromLTRB(Ukuran.tepi, 0, Ukuran.tepi, 120),
      children: [
        const JudulBesar('Profil', sub: 'Akun kamu', padding: EdgeInsets.fromLTRB(0, 12, 0, 8)),
        const SizedBox(height: 8),
        Muncul(
          child: KartuIos(
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                AvatarInisial(u.username, radius: 32),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(u.username, style: Teks.judul, maxLines: 1, overflow: TextOverflow.ellipsis),
                      const SizedBox(height: 2),
                      Text(u.email, style: Teks.keterangan, maxLines: 1, overflow: TextOverflow.ellipsis),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration:
                            BoxDecoration(color: Warna.aksenLembut, borderRadius: BorderRadius.circular(20)),
                        child: Text(u.roleLabel,
                            style: Teks.keterangan.copyWith(color: Warna.aksen, fontWeight: FontWeight.w700)),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),
        Muncul(
          urutan: 1,
          child: GrupIos(
            judul: 'Perusahaan',
            children: [
              BarisMenu(
                ikon: CupertinoIcons.building_2_fill,
                warna: Warna.oranye,
                judul: perusahaan?.namaInstansi ?? 'PT Tunas Siak Anugrah',
                keterangan: perusahaan == null
                    ? 'Profil perusahaan penyedia layanan'
                    : u.isSupervisorUmum
                        ? 'Lihat & ubah identitas perusahaan'
                        : 'Perusahaan tempat kamu bertugas',
                // Perusahaan pelanggan memakai datanya sendiri; inspektor TSA melihat profil PT TSA.
                onTap: () => _buka(perusahaan == null ? const InformasiPerusahaanPage() : const PerusahaanPage()),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        Muncul(
          urutan: 2,
          child: GrupIos(
            judul: 'Akun',
            children: [
              BarisMenu(
                ikon: CupertinoIcons.bell_fill,
                warna: Warna.merah,
                judul: 'Notifikasi',
                keterangan: 'Pengingat jadwal inspeksi alat',
                onTap: () => _buka(const NotifikasiPage()),
              ),
              BarisMenu(
                ikon: CupertinoIcons.lock_fill,
                warna: Warna.aksen,
                judul: 'Ubah Password',
                keterangan: 'Ganti password akun ini',
                onTap: () => _buka(const UbahAkunPage()),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        Muncul(
          urutan: 3,
          child: GrupIos(
            children: [
              if (gantiAkunDevAktif)
                BarisMenu(
                  ikon: CupertinoIcons.arrow_2_circlepath,
                  warna: Warna.ungu,
                  judul: 'Ganti akun (dev)',
                  onTap: () => gantiAkunDev(context),
                ),
              BarisMenu(
                ikon: CupertinoIcons.square_arrow_right,
                warna: Warna.merah,
                judul: 'Logout',
                destruktif: true,
                onTap: _logout,
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        const Center(child: Text('APK Tracker · Versi 1.0.0', style: Teks.keterangan)),
      ],
    );
  }
}
