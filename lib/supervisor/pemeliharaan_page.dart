import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:tunassiakanugrah/core/api.dart';
import 'package:tunassiakanugrah/core/motion.dart';
import 'package:tunassiakanugrah/core/theme.dart';
import 'package:tunassiakanugrah/core/ui.dart';
import 'package:tunassiakanugrah/core/utils/date_formatter.dart';
import 'package:tunassiakanugrah/supervisor/tiket_page.dart';

/// Warna status tiket pemeliharaan.
Color warnaStatusTiket(String? status) => switch (status) {
  'Menunggu TSA' => Warna.oranye,
  'Dijadwalkan' => Warna.teal,
  'Dikerjakan' || 'Dikerjakan mandiri' => Warna.ungu,
  'Menunggu konfirmasi' => Warna.aksen,
  'Selesai' => Warna.hijau,
  _ => Warna.teksSekunder,
};

/// Warna status unit: Perlu tindakan = merah, Dalam pemeliharaan = ungu.
Color warnaStatusUnit(String? status) => switch (status) {
  'Perlu tindakan' => Warna.merah,
  'Dalam pemeliharaan' => Warna.ungu,
  _ => Warna.hijau,
};

IconData ikonJenisTiket(String? jenis) => switch (jenis) {
  'Ganti' => CupertinoIcons.arrow_2_squarepath,
  'Perbaikan' => CupertinoIcons.wrench_fill,
  _ => CupertinoIcons.drop_fill,
};

/// Pemeliharaan perusahaan: unit yang perlu diajukan (laporannya sudah
/// diterima), tiket yang masih berjalan, dan yang selesai.
class PemeliharaanPage extends StatefulWidget {
  const PemeliharaanPage({super.key});

  @override
  State<PemeliharaanPage> createState() => _PemeliharaanPageState();
}

class _PemeliharaanPageState extends State<PemeliharaanPage> {
  String _status = 'perlu';
  late Future<List<dynamic>> _daftar = _muat();

  Future<List<dynamic>> _muat() async =>
      (await Api.get(
            _status == 'perlu'
                ? 'supervisor-umum/pemeliharaan/perlu-diajukan'
                : 'supervisor-umum/pemeliharaan?status=$_status',
          ))['data']
          as List;

  void _refresh() {
    setState(() {
      _daftar = _muat();
    });
  }

  Future<void> _buka(Map<String, dynamic> tiket) async {
    final berubah = await Navigator.push<bool>(
      context,
      CupertinoPageRoute(builder: (_) => TiketPage(id: tiket['id'] as int)),
    );
    if (berubah == true) _refresh();
  }

  Future<void> _ajukan(Map<String, dynamic> laporan) async {
    if (await ajukanPemeliharaan(context, qrCode: laporan['qr_code'], laporan: laporan)) _refresh();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pemeliharaan')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(Ukuran.tepi, 4, Ukuran.tepi, 8),
            child: SizedBox(
              width: double.infinity,
              child: CupertinoSlidingSegmentedControl<String>(
                groupValue: _status,
                backgroundColor: Warna.isian,
                children: const {
                  'perlu': Padding(padding: EdgeInsets.symmetric(vertical: 6), child: Text('Perlu diajukan')),
                  'terbuka': Padding(padding: EdgeInsets.symmetric(vertical: 6), child: Text('Berjalan')),
                  'selesai': Padding(padding: EdgeInsets.symmetric(vertical: 6), child: Text('Selesai')),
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
                      icon: CupertinoIcons.wrench,
                      pesan: switch (_status) {
                        'perlu' => 'Tidak ada unit yang menunggu pengajuan pemeliharaan.',
                        'terbuka' => 'Tidak ada unit yang sedang dipelihara.',
                        _ => 'Belum ada pemeliharaan yang selesai.',
                      },
                    );
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(Ukuran.tepi, 8, Ukuran.tepi, 40),
                    itemCount: daftar.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, i) {
                      final t = daftar[i] as Map<String, dynamic>;
                      return Muncul(
                        key: ValueKey('${_status}_${t['id'] ?? t['id_laporan']}'),
                        urutan: i,
                        child: _status == 'perlu'
                            ? KartuPerluDiajukan(laporan: t, onTap: () => _ajukan(t))
                            : KartuTiket(tiket: t, onTap: () => _buka(t)),
                      );
                    },
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Ringkasan satu tiket: jenis, unit, pengerjaan, dan statusnya.
class KartuTiket extends StatelessWidget {
  final Map<String, dynamic> tiket;
  final VoidCallback? onTap;

  const KartuTiket({super.key, required this.tiket, this.onTap});

  @override
  Widget build(BuildContext context) {
    final t = tiket;
    final warna = warnaStatusTiket(t['status']);
    final keterangan = [
      t['pengerjaan'] == 'Mandiri' ? 'Mandiri' : 'Oleh TSA',
      if (t['tanggal_jadwal'] != null && t['status'] == 'Dijadwalkan') 'Jadwal ${t['tanggal_jadwal']}',
      if (t['status'] == 'Selesai' && t['tanggal_selesai'] != null) t['tanggal_selesai'],
    ].join(' · ');
    return KartuIos(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          IkonKotak(ikonJenisTiket(t['jenis']), warna: warna, ukuran: 48),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${t['jenis']} · ${t['nama_barang'] ?? '-'}',
                  style: Teks.isi.copyWith(fontWeight: FontWeight.w700),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 3),
                Text(t['qr_code'] ?? '-', style: Teks.keterangan, maxLines: 1, overflow: TextOverflow.ellipsis),
                const SizedBox(height: 8),
                Row(
                  children: [
                    LabelStatus(t['status'] ?? '-', warna),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(keterangan, style: Teks.keterangan, maxLines: 1, overflow: TextOverflow.ellipsis),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (onTap != null) ...[
            const SizedBox(width: 8),
            const Icon(CupertinoIcons.chevron_right, size: 18, color: Warna.teksTersier),
          ],
        ],
      ),
    );
  }
}

/// Unit yang laporannya sudah diterima dan menunggu pengajuan pemeliharaan.
class KartuPerluDiajukan extends StatelessWidget {
  final Map<String, dynamic> laporan;
  final VoidCallback onTap;

  const KartuPerluDiajukan({super.key, required this.laporan, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final l = laporan;
    return KartuIos(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          IkonKotak(ikonJenisTiket(l['jenis']), warna: Warna.merah, ukuran: 48),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${l['jenis']} · ${l['nama_barang'] ?? '-'}',
                  style: Teks.isi.copyWith(fontWeight: FontWeight.w700),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 3),
                Text(l['qr_code'] ?? '-', style: Teks.keterangan, maxLines: 1, overflow: TextOverflow.ellipsis),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const LabelStatus('Perlu diajukan', Warna.merah),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Inspeksi ${DateFormatter.formatTanggal(l['tanggal_inspeksi'])}',
                        style: Teks.keterangan,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          const Icon(CupertinoIcons.chevron_right, size: 18, color: Warna.teksTersier),
        ],
      ),
    );
  }
}

/// Pil kecil berwarna untuk status.
class LabelStatus extends StatelessWidget {
  final String teks;
  final Color warna;

  const LabelStatus(this.teks, this.warna, {super.key});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(color: Warna.lembut(warna), borderRadius: BorderRadius.circular(20)),
    child: Text(
      teks,
      textAlign: TextAlign.center,
      style: Teks.keterangan.copyWith(color: warna, fontWeight: FontWeight.w700, fontSize: 12),
    ),
  );
}

/// Pilihan pengerjaan Mandiri/TSA beserta penjelasannya.
class PilihanPengerjaan extends StatelessWidget {
  final String? nilai;
  final ValueChanged<String?> onChanged;

  const PilihanPengerjaan({super.key, required this.nilai, required this.onChanged});

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      PilihanPil(
        judul: 'Siapa yang mengerjakan?',
        opsi: const ['Mandiri', 'TSA'],
        nilai: nilai,
        onChanged: onChanged,
        bisaKosong: false,
      ),
      if (nilai != null) ...[
        const SizedBox(height: 8),
        Text(
          nilai == 'Mandiri'
              ? 'Perusahaan mengerjakan sendiri, lalu Anda menandai selesai dengan foto bukti.'
              : 'Tiket dikirim ke PT TSA. TSA menjadwalkan dan mengerjakan, lalu Anda mengonfirmasi hasilnya.',
          style: Teks.keterangan,
        ),
      ],
    ],
  );
}

/// Lembar pengajuan pemeliharaan untuk satu unit. Dengan [laporan] (laporan
/// diterima yang menunggu pengajuan), jenis pekerjaan mengikuti laporan dan
/// tiket ditautkan ke laporan itu; tanpa laporan, pengajuan manual (misalnya
/// dari pengingat kedaluwarsa). Mengembalikan `true` bila tiket dibuat.
Future<bool> ajukanPemeliharaan(
  BuildContext context, {
  required String qrCode,
  bool? hydrant,
  Map<String, dynamic>? laporan,
}) async =>
    await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (_) =>
          _LembarAjukan(qrCode: qrCode, hydrant: hydrant ?? qrCode.toUpperCase().contains('HYDRANT'), laporan: laporan),
    ) ==
    true;

class _LembarAjukan extends StatefulWidget {
  final String qrCode;
  final bool hydrant;
  final Map<String, dynamic>? laporan;

  const _LembarAjukan({required this.qrCode, required this.hydrant, this.laporan});

  @override
  State<_LembarAjukan> createState() => _LembarAjukanState();
}

class _LembarAjukanState extends State<_LembarAjukan> {
  late String? _jenis = widget.laporan?['jenis'] ?? (widget.hydrant ? 'Perbaikan' : 'Isi Ulang');
  String? _pengerjaan;
  final _catatan = TextEditingController();
  bool _loading = false;

  @override
  void dispose() {
    _catatan.dispose();
    super.dispose();
  }

  Future<void> _kirim() async {
    if (_jenis == null || _pengerjaan == null) {
      showPesan(context, 'Pilih jenis dan siapa yang mengerjakan.', error: true);
      return;
    }
    setState(() => _loading = true);
    final hasil = await jalankan(
      context,
      () => Api.post('supervisor-umum/pemeliharaan', {
        if (widget.laporan != null) 'id_laporan': widget.laporan!['id_laporan'] else 'qr_code': widget.qrCode,
        'jenis': _jenis,
        'pengerjaan': _pengerjaan,
        if (_catatan.text.trim().isNotEmpty) 'catatan': _catatan.text.trim(),
      }),
    );
    if (!mounted) return;
    setState(() => _loading = false);
    if (hasil != null) {
      showPesan(context, hasil['message'] ?? 'Tiket dibuat');
      Navigator.pop(context, true);
    }
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(20, 0, 20, 24 + MediaQuery.of(context).viewInsets.bottom),
    child: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Ajukan Pemeliharaan', style: Teks.judul),
          const SizedBox(height: 4),
          Text(widget.qrCode, style: Teks.keterangan),
          if (widget.laporan case final l?) ...[
            const SizedBox(height: 16),
            KartuInfo(
              'Dari laporan inspeksi ${DateFormatter.formatTanggal(l['tanggal_inspeksi'])} oleh ${l['username'] ?? '-'}: '
              'tindakan ${l['tindakan']}'
              '${(l['catatan_tindakan'] ?? '').toString().isEmpty ? '' : ' (${l['catatan_tindakan']})'}.',
              ikon: CupertinoIcons.doc_text_fill,
              warna: Warna.ungu,
            ),
          ],
          const SizedBox(height: 20),
          PilihanPil(
            judul: 'Jenis pekerjaan',
            opsi: widget.hydrant ? const ['Perbaikan', 'Ganti'] : const ['Isi Ulang', 'Ganti', 'Perbaikan'],
            nilai: _jenis,
            onChanged: (v) => setState(() => _jenis = v),
            bisaKosong: false,
          ),
          const SizedBox(height: 16),
          PilihanPengerjaan(nilai: _pengerjaan, onChanged: (v) => setState(() => _pengerjaan = v)),
          const SizedBox(height: 16),
          TextField(
            controller: _catatan,
            maxLines: 2,
            style: Teks.isi,
            decoration: dekorasiInput('Catatan (opsional)', CupertinoIcons.text_alignleft),
          ),
          const SizedBox(height: 20),
          TombolSimpan(loading: _loading, label: 'Ajukan', onPressed: _kirim),
        ],
      ),
    ),
  );
}
