import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:tunassiakanugrah/core/motion.dart';
import 'package:tunassiakanugrah/core/theme.dart';
import 'package:tunassiakanugrah/core/ui.dart';
import 'package:tunassiakanugrah/pemeliharaan/form_laporan.dart';

/// Ringkasan alat hasil scan beserta status jadwal inspeksinya. "Mulai
/// Inspeksi" hanya aktif bila unit sudah jatuh tempo.
class PreviewBarangDialog extends StatelessWidget {
  final Map<String, dynamic> data;
  final String qrCode;
  final Map<String, dynamic> inspectionStatus;
  final VoidCallback onBatal;

  const PreviewBarangDialog({
    super.key,
    required this.data,
    required this.qrCode,
    required this.inspectionStatus,
    required this.onBatal,
  });

  @override
  Widget build(BuildContext context) {
    final siap = inspectionStatus['is_due'] == true;
    final dipelihara = inspectionStatus['dalam_pemeliharaan'] == true;
    final hydrant = (data['tipe_barang_kategori'] ?? '').toString().toUpperCase() == 'HYDRANT';
    final warnaJenis = hydrant ? Warna.aksen : Warna.merah;
    final warnaStatus = siap ? Warna.hijau : (dipelihara ? Warna.ungu : Warna.oranye);

    final info = <(String, String?)>[
      ('Kategori', hydrant ? 'Hydrant' : 'APAR'),
      ('Jenis', data['jenis_barang']?.toString()),
      ('Media', data['media']?.toString()),
      ('Lokasi', data['lokasi_barang']?.toString()),
      ('Terakhir inspeksi', inspectionStatus['last_inspection']?.toString()),
      ('Jadwal berikutnya', inspectionStatus['next_inspection']?.toString()),
    ].where((e) => e.$2 != null && e.$2!.isNotEmpty).toList();

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 20),
      backgroundColor: Warna.kartu,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Muncul(
              geser: 12,
              child: Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [warnaJenis.withValues(alpha: 0.8), warnaJenis],
                  ),
                  borderRadius: BorderRadius.circular(22),
                  boxShadow: [
                    BoxShadow(color: warnaJenis.withValues(alpha: 0.35), blurRadius: 16, offset: const Offset(0, 8)),
                  ],
                ),
                child: Icon(
                  hydrant ? CupertinoIcons.drop_fill : CupertinoIcons.flame_fill,
                  color: Colors.white,
                  size: 34,
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(data['nama_barang']?.toString() ?? '-', textAlign: TextAlign.center, style: Teks.judul),
            const SizedBox(height: 4),
            Text(qrCode, style: Teks.keterangan),
            const SizedBox(height: 16),
            Muncul(
              urutan: 1,
              geser: 12,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: Warna.lembut(warnaStatus), borderRadius: BorderRadius.circular(16)),
                child: Row(
                  children: [
                    Icon(
                      siap
                          ? CupertinoIcons.checkmark_seal_fill
                          : (dipelihara ? CupertinoIcons.wrench_fill : CupertinoIcons.clock_fill),
                      color: warnaStatus,
                      size: 26,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            inspectionStatus['status_text']?.toString() ??
                                (siap ? 'Siap inspeksi' : 'Belum waktunya inspeksi'),
                            style: Teks.isi.copyWith(fontWeight: FontWeight.w700, color: warnaStatus),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            siap
                                ? 'Lanjutkan ke form laporan untuk mencatat hasil pemeriksaan.'
                                : dipelihara
                                ? 'Unit sedang dipelihara. Inspeksi setelah pemeliharaan selesai.'
                                : 'Unit ini sudah diinspeksi dan belum jatuh tempo.',
                            style: Teks.keterangan,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            Muncul(
              urutan: 2,
              geser: 12,
              child: Column(
                children: [for (final (i, e) in info.indexed) BarisInfo(e.$1, e.$2!, garis: i < info.length - 1)],
              ),
            ),
            const SizedBox(height: 16),
            if (siap)
              TombolSimpan(
                loading: false,
                label: 'Mulai Inspeksi',
                onPressed: () {
                  Navigator.of(context).pop();
                  Navigator.push(
                    context,
                    CupertinoPageRoute(
                      builder: (_) => FormulirLaporanHalaman(
                        idAlat: data['id_barang'].toString(),
                        namaAlat: data['nama_barang'] ?? '-',
                        tipeBarang: data['tipe_barang_kategori'],
                        lokasiAlat: data['lokasi_barang'] ?? '-',
                        qrCodeData: qrCode,
                      ),
                    ),
                  );
                },
              ),
            CupertinoButton(onPressed: onBatal, child: Text(siap ? 'Batal' : 'Scan alat lain')),
          ],
        ),
      ),
    );
  }
}
