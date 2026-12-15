import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:tunassiakanugrah/core/motion.dart';
import 'package:tunassiakanugrah/core/theme.dart';
import 'package:tunassiakanugrah/core/ui.dart';

/// Satu modul SOP pemeliharaan.
class Modul {
  final String judul;
  final String ringkasan;
  final IconData ikon;
  final Color warna;
  final List<String> langkah;

  const Modul({
    required this.judul,
    required this.ringkasan,
    required this.ikon,
    required this.warna,
    required this.langkah,
  });
}

/// Langkah SOP sebagai checklist. Centang hanya bantuan di layar ini
/// (tidak disimpan); hasil inspeksi tetap dicatat lewat form laporan.
class ModulDetailHalaman extends StatefulWidget {
  final Modul modul;

  const ModulDetailHalaman({super.key, required this.modul});

  static const daftar = [
    Modul(
      judul: 'Modul APAR',
      ringkasan: 'Tabung pemadam api ringan',
      ikon: CupertinoIcons.flame_fill,
      warna: Warna.merah,
      langkah: [
        'Periksa kondisi tabung: tidak ada karat, penyok, atau kebocoran.',
        'Periksa selang dan nozzle: tidak retak, tersumbat, atau rusak.',
        'Periksa pressure gauge: jarum harus berada di area hijau.',
        'Periksa safety pin dan segel: harus utuh dan tidak rusak.',
        'APAR jenis Powder: balikkan tabung untuk mencegah penggumpalan.',
        'APAR jenis Foam: pastikan cairan tidak mengeras atau kedaluwarsa.',
        'Catat tanggal pengecekan dan kondisi komponen.',
        'Lakukan isi ulang jika tekanan/media kurang.',
        'Ganti APAR yang kedaluwarsa atau rusak.',
        'Pastikan APAR di tempat yang mudah diakses dan terlihat jelas.',
      ],
    ),
    Modul(
      judul: 'Modul Fire Hydrant',
      ringkasan: 'Hydrant dan kelengkapannya',
      ikon: CupertinoIcons.drop_fill,
      warna: Warna.aksen,
      langkah: [
        'Periksa kondisi fisik hydrant dan area sekitar.',
        'Putar valve sedikit untuk memastikan tidak macet.',
        'Pastikan selang, nozzle, dan kunci tersedia dan baik.',
        'Periksa tekanan air dan lakukan uji tekanan berkala.',
        'Bersihkan hydrant dan area sekitarnya.',
        'Catat tanggal dan kondisi hydrant.',
        'Lakukan uji fungsi penuh setahun sekali.',
      ],
    ),
  ];

  @override
  State<ModulDetailHalaman> createState() => _ModulDetailHalamanState();
}

class _ModulDetailHalamanState extends State<ModulDetailHalaman> {
  final _selesai = <int>{};

  void _centang(int i) {
    setState(() => _selesai.contains(i) ? _selesai.remove(i) : _selesai.add(i));
    if (_selesai.length == widget.modul.langkah.length) HapticFeedback.mediumImpact();
  }

  @override
  Widget build(BuildContext context) {
    final m = widget.modul;
    final total = m.langkah.length;
    final progres = _selesai.length / total;

    return Scaffold(
      appBar: AppBar(title: Text(m.judul)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(Ukuran.tepi, 8, Ukuran.tepi, 40),
        children: [
          Muncul(
            child: KartuIos(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      IkonKotak(m.ikon, warna: m.warna, ukuran: 48),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(m.ringkasan, style: Teks.subjudul),
                            const SizedBox(height: 2),
                            AnimatedSwitcher(
                              duration: Gerak.cepat,
                              child: Text(
                                _selesai.length == total
                                    ? 'Semua langkah selesai 🎉'
                                    : '${_selesai.length} dari $total langkah dicentang',
                                key: ValueKey(_selesai.length),
                                style: Teks.keterangan,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(end: progres),
                      duration: Gerak.sedang,
                      curve: Gerak.kurva,
                      builder: (_, v, __) => LinearProgressIndicator(
                        value: v,
                        minHeight: 8,
                        backgroundColor: Warna.isian,
                        color: _selesai.length == total ? Warna.hijau : m.warna,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          const Padding(
            padding: EdgeInsets.only(left: 16, bottom: 8),
            child: Text('LANGKAH PEMELIHARAAN', style: Teks.label),
          ),
          for (var i = 0; i < total; i++) ...[
            Muncul(
              urutan: i + 1,
              child: _Langkah(
                nomor: i + 1,
                teks: m.langkah[i],
                warna: m.warna,
                selesai: _selesai.contains(i),
                onTap: () => _centang(i),
              ),
            ),
            const SizedBox(height: 10),
          ],
          const SizedBox(height: 8),
          const KartuInfo(
            'Centang di sini hanya panduan. Hasil pemeriksaan tetap dicatat lewat Scan QR dan form laporan.',
            ikon: CupertinoIcons.lightbulb_fill,
            warna: Warna.oranye,
          ),
        ],
      ),
    );
  }
}

class _Langkah extends StatelessWidget {
  final int nomor;
  final String teks;
  final Color warna;
  final bool selesai;
  final VoidCallback onTap;

  const _Langkah({
    required this.nomor,
    required this.teks,
    required this.warna,
    required this.selesai,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return KartuIos(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AnimatedContainer(
            duration: Gerak.sedang,
            curve: Gerak.pegas,
            width: 30,
            height: 30,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: selesai ? Warna.hijau : Warna.lembut(warna),
              shape: BoxShape.circle,
            ),
            child: AnimatedSwitcher(
              duration: Gerak.cepat,
              transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
              child: selesai
                  ? const Icon(CupertinoIcons.checkmark_alt, key: ValueKey(true), color: Colors.white, size: 18)
                  : Text(
                      '$nomor',
                      key: const ValueKey(false),
                      style: Teks.keterangan.copyWith(color: warna, fontWeight: FontWeight.w800),
                    ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 5),
              child: AnimatedDefaultTextStyle(
                duration: Gerak.cepat,
                style: Teks.isi.copyWith(
                  height: 1.45,
                  color: selesai ? Warna.teksSekunder : Warna.teks,
                  decoration: selesai ? TextDecoration.lineThrough : null,
                  decorationColor: Warna.teksSekunder,
                ),
                child: Text(teks),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
