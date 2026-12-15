import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:tunassiakanugrah/config/env.dart';
import 'package:tunassiakanugrah/core/api.dart';
import 'package:tunassiakanugrah/core/motion.dart';
import 'package:tunassiakanugrah/core/session.dart';
import 'package:tunassiakanugrah/core/theme.dart';
import 'package:tunassiakanugrah/core/ui.dart';
import 'package:tunassiakanugrah/core/utils/date_formatter.dart';
import 'package:tunassiakanugrah/core/utils/report_photo_url.dart';
import 'package:tunassiakanugrah/supervisor/barang_form_page.dart';
import 'package:tunassiakanugrah/supervisor/pemeliharaan_page.dart';
import 'package:tunassiakanugrah/supervisor/qr_dialog.dart';
import 'package:tunassiakanugrah/supervisor/tiket_page.dart';
import 'package:tunassiakanugrah/utama/widgets/foto_fullscreen_viewer.dart';

/// Detail satu unit alat (per QR) beserta laporan inspeksi terakhirnya.
/// Supervisor umum bisa melihat QR, mengubah, dan menghapus barangnya.
/// Mengembalikan `true` lewat Navigator bila barang berubah.
class InventoryDetailPage extends StatefulWidget {
  final String nomorIdentifikasi;

  const InventoryDetailPage({super.key, required this.nomorIdentifikasi});

  @override
  State<InventoryDetailPage> createState() => _InventoryDetailPageState();
}

class _InventoryDetailPageState extends State<InventoryDetailPage> {
  bool _isLoading = true;
  Map<String, dynamic>? _data;
  bool _supervisorUmum = false;

  /// True bila barang diubah di halaman ini; dikirim balik saat halaman ditutup.
  bool _berubah = false;

  @override
  void initState() {
    super.initState();
    fetchDetail();
  }

  Future<void> fetchDetail() async {
    final user = await Session.user();
    Map<String, dynamic>? data;
    try {
      data = (await Api.get('barang/detail/${Uri.encodeComponent(widget.nomorIdentifikasi)}'))['data'];
    } catch (_) {
      data = null;
    }
    if (!mounted) return;
    setState(() {
      _supervisorUmum = user?.isSupervisorUmum ?? false;
      _data = data;
      _isLoading = false;
    });
  }

  Future<void> _ubah() async {
    final berubah = await Navigator.push<bool>(
      context,
      CupertinoPageRoute(builder: (_) => BarangFormPage(barang: _data)),
    );
    if (berubah == true) {
      _berubah = true;
      fetchDetail();
    }
  }

  Future<void> _hapus() async {
    if (!await konfirmasi(
      context,
      'Hapus Barang',
      'Barang "${_data!['nama_barang']}" beserta ${_data!['jumlah_barang'] ?? 1} unit, '
          'semua QR, dan riwayat inspeksinya akan dihapus permanen.',
    )) {
      return;
    }
    if (!mounted) return;
    final hasil = await jalankan(context, () => Api.delete('supervisor-umum/barang/${_data!['id_barang']}'));
    if (hasil != null && mounted) {
      showPesan(context, hasil['message'] ?? 'Barang dihapus');
      Navigator.pop(context, true);
    }
  }

  Future<void> _bukaTiket(int id) async {
    final berubah = await Navigator.push<bool>(context, CupertinoPageRoute(builder: (_) => TiketPage(id: id)));
    if (berubah == true) {
      _berubah = true;
      fetchDetail();
    }
  }

  Future<void> _ajukan(Map<String, dynamic> d, bool hydrant) async {
    final laporan = d['perlu_pengajuan'] as Map<String, dynamic>?;
    if (await ajukanPemeliharaan(context, qrCode: d['qr_code'], hydrant: hydrant, laporan: laporan)) {
      _berubah = true;
      fetchDetail();
    }
  }

  static String? _teks(dynamic v) {
    final s = v?.toString().trim();
    return (s == null || s.isEmpty) ? null : s;
  }

  @override
  Widget build(BuildContext context) {
    final d = _data;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.pop(context, _berubah);
      },
      child: Scaffold(
        appBar: AppBar(title: const Text('Detail Alat')),
        bottomNavigationBar: _supervisorUmum && d != null ? _aksiSupervisor(d) : null,
        body: _isLoading
            ? const Memuat()
            : d == null
            ? KeadaanKosong(
                icon: CupertinoIcons.exclamationmark_triangle,
                pesan: 'Data alat tidak ditemukan.',
                onRetry: () {
                  setState(() => _isLoading = true);
                  fetchDetail();
                },
              )
            : RefreshIndicator.adaptive(onRefresh: fetchDetail, child: _isi(d)),
      ),
    );
  }

  Widget _isi(Map<String, dynamic> d) {
    final hydrant = (d['tipe_barang_kategori'] ?? '').toString().toUpperCase() == 'HYDRANT';
    final warnaJenis = hydrant ? Warna.aksen : Warna.merah;
    final laporan = d['laporan_terakhir'] as Map<String, dynamic>?;
    final jumlah = d['jumlah_barang'];

    final info = <(String, String?)>[
      ('ID Barang', _teks(d['id_barang'])),
      ('Kategori', hydrant ? 'Hydrant' : 'APAR'),
      ('Jenis', _teks(d['jenis_barang'])),
      ('Media', _teks(d['media'])),
      ('Merek', _teks(d['merek_barang'])),
      ('Ukuran', _teks(d['ukuran_barang'])),
      ('Berat', _teks(d['berat_barang']) == null ? null : '${d['berat_barang']} kg'),
      ('Jumlah', jumlah == null ? null : '$jumlah ${d['satuan'] ?? 'unit'}'),
      ('Lokasi', _teks(d['lokasi'])),
      ('Isi ulang terakhir', _teks(d['tanggal_isi_ulang'])),
      ('Kedaluwarsa', _teks(d['tanggal_kedaluwarsa'])),
    ].where((e) => e.$2 != null).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(Ukuran.tepi, 8, Ukuran.tepi, 32),
      children: [
        // Kepala: ikon jenis, nama, nomor QR, dan kondisi.
        Muncul(
          child: KartuIos(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                Container(
                  width: 84,
                  height: 84,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [warnaJenis.withValues(alpha: 0.8), warnaJenis],
                    ),
                    borderRadius: BorderRadius.circular(26),
                    boxShadow: [
                      BoxShadow(color: warnaJenis.withValues(alpha: 0.35), blurRadius: 18, offset: const Offset(0, 8)),
                    ],
                  ),
                  child: Icon(
                    hydrant ? CupertinoIcons.drop_fill : CupertinoIcons.flame_fill,
                    color: Colors.white,
                    size: 40,
                  ),
                ),
                const SizedBox(height: 14),
                Text(d['nama_barang'] ?? '-', textAlign: TextAlign.center, style: Teks.judul),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(CupertinoIcons.qrcode, size: 14, color: Warna.teksSekunder),
                    const SizedBox(width: 4),
                    Flexible(child: Text(d['qr_code'] ?? widget.nomorIdentifikasi, style: Teks.keterangan)),
                  ],
                ),
                const SizedBox(height: 14),
                _Status(kondisi: d['kondisi']),
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),
        Muncul(
          urutan: 1,
          child: _Grup(
            judul: 'Informasi Alat',
            children: [for (final (i, e) in info.indexed) BarisInfo(e.$1, e.$2!, garis: i < info.length - 1)],
          ),
        ),
        ..._pemeliharaan(d, hydrant),
        const SizedBox(height: 24),
        Muncul(urutan: 2, child: _laporanTerakhir(laporan, hydrant)),
      ],
    );
  }

  /// Tiket pemeliharaan yang berjalan, atau tombol pengajuan untuk supervisor umum.
  List<Widget> _pemeliharaan(Map<String, dynamic> d, bool hydrant) {
    final tiket = d['tiket'] as Map<String, dynamic>?;
    if (tiket == null && !_supervisorUmum) return const [];
    return [
      const SizedBox(height: 24),
      Muncul(
        urutan: 2,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Text('PEMELIHARAAN', style: Teks.label),
            ),
            if (tiket != null) ...[
              KartuTiket(tiket: tiket, onTap: _supervisorUmum ? () => _bukaTiket(tiket['id'] as int) : null),
              const SizedBox(height: 8),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16),
                child: Text('Unit tidak bisa diinspeksi sampai pemeliharaan selesai.', style: Teks.keterangan),
              ),
            ] else ...[
              if (d['perlu_pengajuan'] case final p?) ...[
                KartuInfo(
                  'Laporan inspeksi sudah diterima: unit perlu ${p['jenis']}. Ajukan pemeliharaannya.',
                  ikon: CupertinoIcons.exclamationmark_triangle_fill,
                  warna: Warna.merah,
                ),
                const SizedBox(height: 12),
              ],
              TombolSekunder(
                label: 'Ajukan Pemeliharaan',
                ikon: CupertinoIcons.wrench,
                onPressed: () => _ajukan(d, hydrant),
              ),
            ],
          ],
        ),
      ),
    ];
  }

  Widget _laporanTerakhir(Map<String, dynamic>? l, bool hydrant) {
    if (l == null) {
      return const _Grup(
        judul: 'Inspeksi Terakhir',
        children: [
          Padding(
            padding: EdgeInsets.symmetric(vertical: 28),
            child: Column(
              children: [
                SizedBox(width: double.infinity),
                IkonKotak(CupertinoIcons.doc_text_search, warna: Warna.teksSekunder, ukuran: 56),
                SizedBox(height: 12),
                Text('Belum ada laporan', style: Teks.subjudul),
                SizedBox(height: 4),
                Text('Unit ini belum pernah diinspeksi.', style: Teks.keterangan),
              ],
            ),
          ),
        ],
      );
    }

    final foto = l['foto'] as String?;
    final komponen = hydrant
        ? [('Tekanan Air', l['tekanan_air']), ('Katup', l['katup']), ('Selang', l['selang_hydrant'])]
        : [('Selang', l['selang']), ('Pressure Gauge', l['pressure_gauge']), ('Safety Pin', l['safety_pin'])];
    final rincian = <(String, String?)>[
      ('Tanggal', DateFormatter.formatTanggal(l['tanggal_inspeksi'])),
      ('Petugas', _teks(l['username'])),
      ('Lokasi', _teks(l['lokasi_alat'])),
      ('Tindakan', _teks(l['tindakan'])),
      ('Catatan', _teks(l['catatan_tindakan'])),
    ].where((e) => e.$2 != null).toList();
    final status = l['status']?.toString();
    final warnaStatus = switch (status) {
      'Diterima' => Warna.hijau,
      'Ditolak' => Warna.merah,
      _ => Warna.oranye,
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: Row(
            children: [
              const Expanded(child: Text('INSPEKSI TERAKHIR', style: Teks.label)),
              if (status != null)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                  decoration: BoxDecoration(color: Warna.lembut(warnaStatus), borderRadius: BorderRadius.circular(20)),
                  child: Text(
                    status == 'Pending' ? 'Menunggu validasi' : status,
                    style: Teks.keterangan.copyWith(color: warnaStatus, fontWeight: FontWeight.w700, fontSize: 12),
                  ),
                ),
            ],
          ),
        ),
        KartuIos(
          padding: EdgeInsets.zero,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (foto != null && foto.isNotEmpty)
                Tekan(
                  onTap: () => FotoFullscreenViewer.show(context, reportPhotoUrl(foto, Env.baseUrl)),
                  child: ClipRRect(
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(Ukuran.radiusKartu)),
                    child: Stack(
                      children: [
                        Image.network(
                          reportPhotoUrl(foto, Env.baseUrl),
                          height: 200,
                          width: double.infinity,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Container(
                            height: 120,
                            color: Warna.isian,
                            alignment: Alignment.center,
                            child: const Icon(CupertinoIcons.photo, color: Warna.teksSekunder, size: 36),
                          ),
                        ),
                        Positioned(
                          right: 10,
                          bottom: 10,
                          child: Container(
                            padding: const EdgeInsets.all(7),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.45),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(CupertinoIcons.fullscreen, color: Colors.white, size: 16),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Text('Kondisi fisik', style: Teks.keterangan),
                        const Spacer(),
                        _ChipNilai(l['kondisi_fisik']?.toString()),
                      ],
                    ),
                    const SizedBox(height: 14),
                    const Text('KOMPONEN', style: Teks.label),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [for (final (nama, nilai) in komponen) _ChipNilai(nilai?.toString(), label: nama)],
                    ),
                    const SizedBox(height: 10),
                    for (final (i, e) in rincian.indexed) BarisInfo(e.$1, e.$2!, garis: i < rincian.length - 1),
                    if (_teks(l['catatan_validasi']) != null) ...[
                      const SizedBox(height: 12),
                      KartuInfo(
                        'Catatan supervisor: ${l['catatan_validasi']}',
                        ikon: CupertinoIcons.text_bubble_fill,
                        warna: warnaStatus,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// Aksi kelola barang, khusus supervisor umum.
  Widget _aksiSupervisor(Map<String, dynamic> d) => ClipRect(
    child: Container(
      decoration: const BoxDecoration(
        color: Warna.kartu,
        border: Border(top: BorderSide(color: Warna.garis, width: 0.6)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
          child: Row(
            children: [
              Expanded(
                child: _TombolAksi(
                  ikon: CupertinoIcons.qrcode,
                  label: 'QR',
                  onTap: () => tampilkanQr(context, nomor: d['qr_code'], url: d['qr_code_url']),
                ),
              ),
              Expanded(
                child: _TombolAksi(ikon: CupertinoIcons.pencil, label: 'Ubah', onTap: _ubah),
              ),
              Expanded(
                child: _TombolAksi(ikon: CupertinoIcons.trash, label: 'Hapus', warna: Warna.merah, onTap: _hapus),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _Grup extends StatelessWidget {
  final String judul;
  final List<Widget> children;

  const _Grup({required this.judul, required this.children});

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
        child: Text(judul.toUpperCase(), style: Teks.label),
      ),
      KartuIos(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        child: Column(children: children),
      ),
    ],
  );
}

class _Status extends StatelessWidget {
  final String? kondisi;

  const _Status({required this.kondisi});

  @override
  Widget build(BuildContext context) {
    final warna = Warna.kondisi(kondisi);
    final baik = warna == Warna.hijau;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(color: Warna.lembut(warna), borderRadius: BorderRadius.circular(20)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            baik ? CupertinoIcons.checkmark_seal_fill : CupertinoIcons.exclamationmark_triangle_fill,
            color: warna,
            size: 16,
          ),
          const SizedBox(width: 6),
          Text(
            'Kondisi ${kondisi ?? 'belum dicek'}',
            style: Teks.keterangan.copyWith(color: warna, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}

/// Chip nilai pemeriksaan (Good/Bad/Low/...) dengan warna sesuai kondisi.
class _ChipNilai extends StatelessWidget {
  final String? nilai;
  final String? label;

  const _ChipNilai(this.nilai, {this.label});

  @override
  Widget build(BuildContext context) {
    final kosong = nilai == null || nilai!.isEmpty;
    final warna = kosong ? Warna.teksSekunder : Warna.kondisi(nilai);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(color: Warna.lembut(warna), borderRadius: BorderRadius.circular(20)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(color: warna, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            label == null ? (nilai ?? '-') : '$label · ${nilai ?? '-'}',
            style: Teks.keterangan.copyWith(color: kosong ? Warna.teksSekunder : Warna.teks, fontSize: 12.5),
          ),
        ],
      ),
    );
  }
}

class _TombolAksi extends StatelessWidget {
  final IconData ikon;
  final String label;
  final Color warna;
  final VoidCallback onTap;

  const _TombolAksi({required this.ikon, required this.label, required this.onTap, this.warna = Warna.aksen});

  @override
  Widget build(BuildContext context) => Tekan(
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(ikon, color: warna, size: 24),
          const SizedBox(height: 4),
          Text(
            label,
            style: Teks.keterangan.copyWith(color: warna, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    ),
  );
}
