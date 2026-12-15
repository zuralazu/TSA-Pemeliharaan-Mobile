import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:tunassiakanugrah/core/motion.dart';
import 'package:tunassiakanugrah/core/theme.dart';
import 'package:tunassiakanugrah/pemeliharaan/modul_detail_halaman.dart';

/// Tab Modul (inspektor): pilihan SOP pemeliharaan APAR dan Hydrant.
class ModulHalaman extends StatelessWidget {
  const ModulHalaman({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(Ukuran.tepi, 0, Ukuran.tepi, 120),
      children: [
        const JudulBesar('Modul', sub: 'SOP pemeliharaan', padding: EdgeInsets.fromLTRB(0, 12, 0, 8)),
        const SizedBox(height: 4),
        const Text('Pelajari langkah pemeliharaan sebelum inspeksi di lapangan.', style: Teks.keterangan),
        const SizedBox(height: 20),
        for (final (i, m) in ModulDetailHalaman.daftar.indexed) ...[
          if (i > 0) const SizedBox(height: 14),
          Muncul(urutan: i, child: _KartuModul(modul: m)),
        ],
      ],
    );
  }
}

class _KartuModul extends StatelessWidget {
  final Modul modul;

  const _KartuModul({required this.modul});

  @override
  Widget build(BuildContext context) {
    return KartuIos(
      padding: EdgeInsets.zero,
      onTap: () => Navigator.push(
        context,
        CupertinoPageRoute(builder: (_) => ModulDetailHalaman(modul: modul)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 112,
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(Ukuran.radiusKartu)),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [modul.warna.withValues(alpha: 0.85), modul.warna],
              ),
            ),
            child: Stack(
              children: [
                Positioned(
                  right: -10,
                  bottom: -24,
                  child: Icon(modul.ikon, size: 120, color: Colors.white.withValues(alpha: 0.18)),
                ),
                Align(
                  alignment: Alignment.topLeft,
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.22),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(modul.ikon, color: Colors.white, size: 26),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(modul.judul, style: Teks.subjudul),
                      const SizedBox(height: 3),
                      Text(modul.ringkasan, style: Teks.keterangan),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(color: Warna.lembut(modul.warna), borderRadius: BorderRadius.circular(20)),
                  child: Text(
                    '${modul.langkah.length} langkah',
                    style: Teks.keterangan.copyWith(color: modul.warna, fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
