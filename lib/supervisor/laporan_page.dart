import 'package:flutter/material.dart';
import 'package:tunassiakanugrah/core/api.dart';
import 'package:tunassiakanugrah/core/utils/date_formatter.dart';
import 'package:tunassiakanugrah/supervisor/ui.dart';

/// Riwayat laporan inspeksi dari inspektor perusahaan. Laporan "Pending"
/// bisa diterima atau ditolak oleh supervisor umum.
class LaporanPage extends StatelessWidget {
  const LaporanPage({super.key});

  static const _status = ['Pending', 'Diterima', 'Ditolak'];

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: _status.length,
      child: Scaffold(
        backgroundColor: Colors.grey[50],
        appBar: AppBar(
          automaticallyImplyLeading: false,
          title: const Text(
            'Laporan Inspeksi',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          backgroundColor: Colors.white,
          bottom: TabBar(
            tabs: [
              for (final s in _status)
                Tab(text: s == 'Pending' ? 'Menunggu' : s),
            ],
          ),
        ),
        body: TabBarView(
          children: [for (final s in _status) _DaftarLaporan(status: s)],
        ),
      ),
    );
  }
}

Color warnaStatus(String? status) => switch (status) {
  'Diterima' => Colors.green,
  'Ditolak' => Colors.red,
  _ => Colors.orange,
};

class _DaftarLaporan extends StatefulWidget {
  final String status;

  const _DaftarLaporan({required this.status});

  @override
  State<_DaftarLaporan> createState() => _DaftarLaporanState();
}

class _DaftarLaporanState extends State<_DaftarLaporan>
    with AutomaticKeepAliveClientMixin {
  late Future<List<dynamic>> _daftar = _muat();

  Future<List<dynamic>> _muat() async =>
      (await Api.get('supervisor-umum/laporan?status=${widget.status}'))['data']
          as List;

  void _refresh() => setState(() => _daftar = _muat());

  @override
  bool get wantKeepAlive => true;

  Future<void> _buka(Map<String, dynamic> laporan) async {
    final berubah = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _DetailLaporan(laporan: laporan),
    );
    if (berubah == true) _refresh();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return RefreshIndicator(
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
              icon: Icons.assignment_outlined,
              pesan: 'Tidak ada laporan.',
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: daftar.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (context, i) {
              final l = daftar[i] as Map<String, dynamic>;
              return Card(
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(color: Colors.grey.shade200),
                ),
                child: ListTile(
                  onTap: () => _buka(l),
                  leading: CircleAvatar(
                    backgroundColor: warnaStatus(l['status']).withValues(alpha: 0.12),
                    child: Icon(
                      l['tipe_barang'] == 'HYDRANT'
                          ? Icons.water_drop_outlined
                          : Icons.fire_extinguisher,
                      color: warnaStatus(l['status']),
                    ),
                  ),
                  title: Text(
                    l['nama_barang'] ?? '-',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    '${DateFormatter.formatTanggal(l['tanggal_inspeksi'])} • ${l['username'] ?? '-'}\n'
                    'Kondisi: ${l['kondisi_fisik'] ?? '-'} • Tindakan: ${l['tindakan'] ?? '-'}',
                  ),
                  isThreeLine: true,
                  trailing: const Icon(Icons.chevron_right),
                ),
              );
            },
          );
        },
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
  bool _loading = false;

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
    setState(() => _loading = true);
    final hasil = await jalankan(
      context,
      () =>
          Api.post('supervisor-umum/laporan/${widget.laporan['id']}/validasi', {
            'status': status,
            if (_catatan.text.trim().isNotEmpty)
              'catatan_validasi': _catatan.text.trim(),
          }),
    );
    if (!mounted) return;
    setState(() => _loading = false);
    if (hasil != null) {
      showPesan(context, 'Laporan $status');
      Navigator.pop(context, true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = widget.laporan;
    final baris = <String, dynamic>{
      'Tanggal': DateFormatter.formatTanggal(l['tanggal_inspeksi']),
      'Inspektor': l['username'],
      'QR': l['qr_code'],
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

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.85,
      maxChildSize: 0.95,
      builder: (context, scroll) => ListView(
        controller: scroll,
        padding: EdgeInsets.fromLTRB(
          20,
          12,
          20,
          20 + MediaQuery.of(context).viewInsets.bottom,
        ),
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Text(
                  l['nama_barang'] ?? '-',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Chip(
                label: Text(
                  l['status'] ?? '-',
                  style: const TextStyle(color: Colors.white),
                ),
                backgroundColor: warnaStatus(l['status']),
              ),
            ],
          ),
          if (l['foto_url'] != null) ...[
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: Image.network(
                l['foto_url'],
                height: 200,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const SizedBox.shrink(),
              ),
            ),
          ],
          const SizedBox(height: 12),
          for (final e in baris.entries)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 130,
                    child: Text(
                      e.key,
                      style: TextStyle(color: Colors.grey.shade600),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      e.value.toString(),
                      style: const TextStyle(fontWeight: FontWeight.w500),
                    ),
                  ),
                ],
              ),
            ),
          if (l['status'] == 'Pending') ...[
            const SizedBox(height: 16),
            TextField(
              controller: _catatan,
              maxLines: 2,
              decoration: dekorasiInput(
                'Catatan (wajib bila ditolak)',
                Icons.notes,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.red,
                      minimumSize: const Size(0, 50),
                    ),
                    onPressed: _loading ? null : () => _validasi('Ditolak'),
                    icon: const Icon(Icons.close),
                    label: const Text('Tolak'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.green,
                      minimumSize: const Size(0, 50),
                    ),
                    onPressed: _loading ? null : () => _validasi('Diterima'),
                    icon: const Icon(Icons.check),
                    label: const Text('Terima'),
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
