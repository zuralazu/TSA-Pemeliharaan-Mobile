import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:tunassiakanugrah/core/api.dart';
import 'package:tunassiakanugrah/core/motion.dart';
import 'package:tunassiakanugrah/core/theme.dart';
import 'package:tunassiakanugrah/core/utils/date_formatter.dart';
import 'package:tunassiakanugrah/core/ui.dart';
import 'package:tunassiakanugrah/supervisor/pemeliharaan_page.dart';

/// Riwayat laporan inspeksi dari inspektor perusahaan. Laporan "Pending"
/// bisa diterima atau ditolak oleh supervisor umum.
class LaporanPage extends StatefulWidget {
  const LaporanPage({super.key});

  @override
  State<LaporanPage> createState() => _LaporanPageState();
}

Color warnaStatus(String? status) => switch (status) {
  'Diterima' => Warna.hijau,
  'Ditolak' => Warna.merah,
  _ => Warna.oranye,
};

String labelStatus(String? status) => status == 'Pending' ? 'Menunggu' : (status ?? '-');

class _LaporanPageState extends State<LaporanPage> {
  String _status = 'Pending';
  late Future<List<dynamic>> _daftar = _muat();

  Future<List<dynamic>> _muat() async => (await Api.get('supervisor-umum/laporan?status=$_status'))['data'] as List;

  void _refresh() => setState(() {
    _daftar = _muat();
  });

  Future<void> _buka(Map<String, dynamic> laporan) async {
    final berubah = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _DetailLaporan(laporan: laporan),
    );
    if (berubah == true) _refresh();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const JudulBesar('Laporan', sub: 'Validasi inspeksi'),
        Padding(
          padding: const EdgeInsets.fromLTRB(Ukuran.tepi, 8, Ukuran.tepi, 8),
          child: SizedBox(
            width: double.infinity,
            child: CupertinoSlidingSegmentedControl<String>(
              groupValue: _status,
              backgroundColor: Warna.isian,
              children: {
                for (final s in const ['Pending', 'Diterima', 'Ditolak'])
                  s: Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: Text(labelStatus(s))),
              },
              onValueChanged: (v) {
                _status = v!;
                _refresh();
              },
            ),
          ),
        ),
        Expanded(
          child: RefreshIndicator.adaptive(
            onRefresh: () async => _refresh(),
            child: FutureBuilder<List<dynamic>>(
              future: _daftar,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) return const Memuat();
                if (snapshot.hasError) {
                  return KeadaanKosong(
                    icon: CupertinoIcons.wifi_slash,
                    pesan: snapshot.error.toString(),
                    onRetry: _refresh,
                  );
                }
                final daftar = snapshot.data!;
                if (daftar.isEmpty) {
                  return KeadaanKosong(
                    icon: CupertinoIcons.doc_text,
                    pesan: _status == 'Pending' ? 'Semua laporan sudah divalidasi.' : 'Belum ada laporan.',
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(Ukuran.tepi, 8, Ukuran.tepi, 120),
                  itemCount: daftar.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (context, i) {
                    final l = daftar[i] as Map<String, dynamic>;
                    return Muncul(
                      key: ValueKey('${_status}_${l['id']}'),
                      urutan: i,
                      child: _KartuLaporan(laporan: l, onTap: () => _buka(l)),
                    );
                  },
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

class _KartuLaporan extends StatelessWidget {
  final Map<String, dynamic> laporan;
  final VoidCallback onTap;

  const _KartuLaporan({required this.laporan, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final l = laporan;
    final hydrant = l['tipe_barang'] == 'HYDRANT';
    final warna = warnaStatus(l['status']);
    return KartuIos(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          IkonKotak(
            hydrant ? CupertinoIcons.drop_fill : CupertinoIcons.flame_fill,
            warna: hydrant ? Warna.aksen : Warna.merah,
            ukuran: 48,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l['nama_barang'] ?? '-', style: Teks.isi.copyWith(fontWeight: FontWeight.w700)),
                const SizedBox(height: 3),
                Text(
                  '${DateFormatter.formatTanggal(l['tanggal_inspeksi'])} · ${l['username'] ?? '-'}',
                  style: Teks.keterangan,
                ),
                const SizedBox(height: 3),
                Text('Kondisi ${l['kondisi_fisik'] ?? '-'} · Tindakan ${l['tindakan'] ?? '-'}', style: Teks.keterangan),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(color: Warna.lembut(warna), borderRadius: BorderRadius.circular(20)),
            child: Text(
              labelStatus(l['status']),
              style: Teks.keterangan.copyWith(color: warna, fontWeight: FontWeight.w700, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailLaporan extends StatefulWidget {
  final Map<String, dynamic> laporan;

  const _DetailLaporan({required this.laporan});

  @override
  State<_DetailLaporan> createState() => _DetailLaporanState();
}

class _DetailLaporanState extends State<_DetailLaporan> {
  final _catatan = TextEditingController();
  String? _proses;

  /// Mandiri atau TSA, untuk laporan yang butuh isi ulang/ganti/perbaikan.
  String? _pengerjaan;

  bool get _butuhPemeliharaan => widget.laporan['butuh_pemeliharaan'] == true;

  @override
  void dispose() {
    _catatan.dispose();
    super.dispose();
  }

  Future<void> _validasi(String status) async {
    if (status == 'Ditolak' && _catatan.text.trim().isEmpty) {
      showPesan(context, 'Isi catatan alasan penolakan.', error: true);
      return;
    }
    if (status == 'Diterima' && _butuhPemeliharaan && _pengerjaan == null) {
      showPesan(context, 'Pilih siapa yang mengerjakan pemeliharaan.', error: true);
      return;
    }
    setState(() => _proses = status);
    final hasil = await jalankan(
      context,
      () => Api.post('supervisor-umum/laporan/${widget.laporan['id']}/validasi', {
        'status': status,
        if (_catatan.text.trim().isNotEmpty) 'catatan_validasi': _catatan.text.trim(),
        if (status == 'Diterima' && _pengerjaan != null) 'pengerjaan': _pengerjaan,
      }),
    );
    if (!mounted) return;
    setState(() => _proses = null);
    if (hasil != null) {
      showPesan(context, status == 'Diterima' ? (hasil['message'] ?? 'Laporan diterima') : 'Laporan ditolak');
      Navigator.pop(context, true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = widget.laporan;
    final baris = <String, dynamic>{
      'Tanggal': DateFormatter.formatTanggal(l['tanggal_inspeksi']),
      'Inspektor': l['username'],
      'Nomor QR': l['qr_code'],
      'Lokasi': l['lokasi_alat'],
      'Kondisi Fisik': l['kondisi_fisik'],
      'Tindakan': l['tindakan'],
      'Catatan Tindakan': l['catatan_tindakan'],
      'Selang': l['selang'],
      'Pressure Gauge': l['pressure_gauge'],
      'Safety Pin': l['safety_pin'],
      'Tekanan Air': l['tekanan_air'],
      'Katup': l['katup'],
      'Selang Hydrant': l['selang_hydrant'],
      'Catatan Validasi': l['catatan_validasi'],
    }..removeWhere((_, v) => v == null || v.toString().isEmpty);
    final warna = warnaStatus(l['status']);

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.85,
      maxChildSize: 0.95,
      builder: (context, scroll) => ListView(
        controller: scroll,
        padding: EdgeInsets.fromLTRB(20, 0, 20, 24 + MediaQuery.of(context).viewInsets.bottom),
        children: [
          Row(
            children: [
              Expanded(child: Text(l['nama_barang'] ?? '-', style: Teks.judul)),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(color: Warna.lembut(warna), borderRadius: BorderRadius.circular(20)),
                child: Text(
                  labelStatus(l['status']),
                  style: Teks.keterangan.copyWith(color: warna, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          if (l['foto_url'] != null) ...[
            const SizedBox(height: 16),
            Muncul(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(Ukuran.radiusKartu),
                child: Image.network(
                  l['foto_url'],
                  height: 200,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                ),
              ),
            ),
          ],
          const SizedBox(height: 16),
          Muncul(
            urutan: 1,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(color: Warna.latar, borderRadius: BorderRadius.circular(Ukuran.radiusKartu)),
              child: Column(
                children: [
                  for (final (i, e) in baris.entries.indexed)
                    BarisInfo(e.key, e.value.toString(), garis: i < baris.length - 1),
                ],
              ),
            ),
          ),
          if (l['status'] == 'Pending' && _butuhPemeliharaan) ...[
            const SizedBox(height: 16),
            KartuInfo(
              'Tindakan "${l['tindakan']}" butuh pemeliharaan. Bila diterima, '
              'tiket dibuat dan unit dikunci dari inspeksi sampai selesai.',
              ikon: CupertinoIcons.wrench_fill,
              warna: Warna.ungu,
            ),
            const SizedBox(height: 12),
            PilihanPengerjaan(nilai: _pengerjaan, onChanged: (v) => setState(() => _pengerjaan = v)),
          ],
          if (l['status'] == 'Pending') ...[
            const SizedBox(height: 16),
            TextField(
              controller: _catatan,
              maxLines: 2,
              style: Teks.isi,
              decoration: dekorasiInput('Catatan (wajib bila ditolak)', CupertinoIcons.text_alignleft),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: TombolSimpan(
                    loading: _proses == 'Ditolak',
                    warna: Warna.merah,
                    label: 'Tolak',
                    onPressed: () => _validasi('Ditolak'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TombolSimpan(
                    loading: _proses == 'Diterima',
                    warna: Warna.hijau,
                    label: 'Terima',
                    onPressed: () => _validasi('Diterima'),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
