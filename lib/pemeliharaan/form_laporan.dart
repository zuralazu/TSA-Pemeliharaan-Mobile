// lib/pemeliharaan/form_laporan.dart
import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:tunassiakanugrah/config/env.dart';
import 'package:tunassiakanugrah/core/api.dart';
import 'package:tunassiakanugrah/core/motion.dart';
import 'package:tunassiakanugrah/core/theme.dart';
import 'package:tunassiakanugrah/core/ui.dart';
import 'package:tunassiakanugrah/core/utils/date_formatter.dart';
import 'package:tunassiakanugrah/core/utils/report_photo_url.dart';
import 'package:tunassiakanugrah/utama/widgets/foto_fullscreen_viewer.dart';

/// Form laporan inspeksi satu unit APAR/HYDRANT. Opsi tiap pemeriksaan
/// sama dengan aturan backend (`LaporanAPKController::rulesPerTipe`).
class FormulirLaporanHalaman extends StatefulWidget {
  final String idAlat;
  final String tipeBarang;
  final String lokasiAlat;
  final String qrCodeData;
  final String namaAlat;

  const FormulirLaporanHalaman({
    super.key,
    required this.idAlat,
    required this.tipeBarang,
    required this.lokasiAlat,
    required this.qrCodeData,
    required this.namaAlat,
  });

  @override
  State<FormulirLaporanHalaman> createState() => _FormulirLaporanHalamanState();
}

/// Satu pemeriksaan komponen: label tampilan, field API, dan opsinya.
typedef _Komponen = ({String label, String field, List<String> opsi});

class _FormulirLaporanHalamanState extends State<FormulirLaporanHalaman> {
  static const _kondisiFisik = ['Good', 'Korosif', 'Bad'];

  static const List<_Komponen> _komponenApar = [
    (label: 'Selang', field: 'selang', opsi: ['Good', 'Bad', 'Crack']),
    (label: 'Pressure Gauge', field: 'pressure_gauge', opsi: ['Good', 'Bad']),
    (label: 'Safety Pin', field: 'safety_pin', opsi: ['Good', 'Crack']),
  ];

  static const List<_Komponen> _komponenHydrant = [
    (label: 'Tekanan Air', field: 'tekanan_air', opsi: ['Good', 'Low', 'Bad']),
    (label: 'Katup', field: 'katup', opsi: ['Good', 'Bad', 'Stuck']),
    (label: 'Selang Hydrant', field: 'selang_hydrant', opsi: ['Good', 'Bad', 'Crack']),
  ];

  late final _lokasi = TextEditingController(text: widget.lokasiAlat == '-' ? '' : widget.lokasiAlat);
  final _catatan = TextEditingController();
  DateTime _tanggal = DateTime.now();
  File? _foto;
  String? _kondisi;
  String? _tindakan;
  final _nilaiKomponen = <String, String>{};
  Map<String, dynamic>? _terakhir;
  bool _mengirim = false;

  String get _tipe {
    final t = '${widget.tipeBarang} ${widget.idAlat}'.toUpperCase();
    if (t.contains('HYDRANT') || t.contains('HYD')) return 'HYDRANT';
    if (t.contains('APAR') || t.contains('APACO')) return 'APAR';
    return 'UNKNOWN';
  }

  bool get _hydrant => _tipe == 'HYDRANT';
  Color get _warna => _hydrant ? Warna.aksen : Warna.merah;
  List<_Komponen> get _komponen => _hydrant ? _komponenHydrant : _komponenApar;
  List<String> get _opsiTindakan =>
      _hydrant ? const ['Good', 'Broken', 'Repair'] : const ['Good', 'Isi Ulang', 'Ganti'];

  /// Tindakan yang mewajibkan catatan (sama dengan backend).
  bool get _catatanWajib => _tindakan == (_hydrant ? 'Repair' : 'Ganti');

  /// Jumlah isian wajib yang sudah terisi dan totalnya, untuk progres.
  (int, int) get _progres {
    final wajib = [
      _lokasi.text.trim().isNotEmpty,
      _kondisi != null,
      ..._komponen.map((k) => _nilaiKomponen.containsKey(k.field)),
      _tindakan != null,
      if (_catatanWajib) _catatan.text.trim().isNotEmpty,
    ];
    return (wajib.where((b) => b).length, wajib.length);
  }

  @override
  void initState() {
    super.initState();
    if (_tipe == 'UNKNOWN') {
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        await showCupertinoDialog(
          context: context,
          builder: (c) => CupertinoAlertDialog(
            title: const Text('Jenis tidak didukung'),
            content: const Text('Barang ini bukan APAR atau Hydrant.'),
            actions: [CupertinoDialogAction(onPressed: () => Navigator.pop(c), child: const Text('Kembali'))],
          ),
        );
        if (mounted) Navigator.pop(context);
      });
    }
    _muatTerakhir();
  }

  @override
  void dispose() {
    _lokasi.dispose();
    _catatan.dispose();
    super.dispose();
  }

  /// Laporan terakhir hanya sebagai referensi; jawaban tidak diisikan otomatis
  /// supaya setiap inspeksi benar-benar diperiksa ulang.
  Future<void> _muatTerakhir() async {
    try {
      final data = (await Api.get('laporan-apk/terakhir/${Uri.encodeComponent(widget.qrCodeData)}'))['data'];
      if (!mounted || data == null) return;
      setState(() {
        _terakhir = data;
        if (_lokasi.text.isEmpty) _lokasi.text = data['lokasi_alat'] ?? '';
      });
    } catch (_) {}
  }

  Future<void> _pilihTanggal() async {
    var pilihan = _tanggal;
    await showCupertinoModalPopup(
      context: context,
      builder: (c) => Container(
        height: 300,
        decoration: const BoxDecoration(
          color: Warna.kartu,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            children: [
              Row(
                children: [
                  CupertinoButton(onPressed: () => Navigator.pop(c), child: const Text('Batal')),
                  const Spacer(),
                  CupertinoButton(
                    onPressed: () {
                      setState(() => _tanggal = pilihan);
                      Navigator.pop(c);
                    },
                    child: const Text('Selesai', style: TextStyle(fontWeight: FontWeight.w700)),
                  ),
                ],
              ),
              Expanded(
                child: CupertinoDatePicker(
                  mode: CupertinoDatePickerMode.date,
                  initialDateTime: _tanggal,
                  maximumDate: DateTime.now(),
                  minimumDate: DateTime.now().subtract(const Duration(days: 30)),
                  onDateTimeChanged: (d) => pilihan = d,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _ambilFoto() async {
    final file = await ImagePicker().pickImage(source: ImageSource.camera, imageQuality: 80, maxWidth: 1600);
    if (file != null) setState(() => _foto = File(file.path));
  }

  Future<void> _kirim() async {
    final (terisi, total) = _progres;
    if (terisi < total) {
      final kurang = [
        if (_lokasi.text.trim().isEmpty) 'lokasi',
        if (_kondisi == null) 'kondisi fisik',
        for (final k in _komponen)
          if (!_nilaiKomponen.containsKey(k.field)) k.label.toLowerCase(),
        if (_tindakan == null) 'tindakan',
        if (_catatanWajib && _catatan.text.trim().isEmpty) 'catatan tindakan',
      ];
      showPesan(context, 'Lengkapi dulu: ${kurang.join(', ')}.', error: true);
      return;
    }

    setState(() => _mengirim = true);
    final hasil = await jalankan(
      context,
      () => Api.multipart(
        'laporan-apk',
        fields: {
          'qr_code_data': widget.qrCodeData.trim(),
          'tanggal_inspeksi': DateFormatter.formatYMD(_tanggal),
          'lokasi_alat': _lokasi.text.trim(),
          'kondisi_fisik': _kondisi!,
          'tindakan': _tindakan!,
          'catatan_tindakan': _catatan.text.trim(),
          ..._nilaiKomponen,
        },
        files: {if (_foto != null) 'foto': _foto!.path},
      ),
    );
    if (!mounted) return;
    setState(() => _mengirim = false);
    if (hasil == null) return;

    HapticFeedback.heavyImpact();
    await showCupertinoDialog(
      context: context,
      builder: (c) => CupertinoAlertDialog(
        title: const Padding(
          padding: EdgeInsets.only(bottom: 8),
          child: Icon(CupertinoIcons.checkmark_seal_fill, color: Warna.hijau, size: 48),
        ),
        content: const Text(
          'Laporan berhasil dikirim dan menunggu validasi supervisor.',
          style: TextStyle(fontSize: 15),
        ),
        actions: [CupertinoDialogAction(onPressed: () => Navigator.pop(c), child: const Text('Selesai'))],
      ),
    );
    if (mounted) Navigator.pushNamedAndRemoveUntil(context, '/dashboard', (route) => false);
  }

  @override
  Widget build(BuildContext context) {
    final (terisi, total) = _progres;
    return Scaffold(
      appBar: AppBar(title: const Text('Laporan Inspeksi')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(Ukuran.tepi, 8, Ukuran.tepi, 40),
        children: [
          Muncul(child: _kepala(terisi, total)),
          if (_terakhir != null) ...[
            const SizedBox(height: 16),
            Muncul(urutan: 1, child: _referensiTerakhir(_terakhir!)),
          ],
          _judul('Waktu & Tempat'),
          Muncul(
            urutan: 2,
            child: Column(
              children: [
                Tekan(
                  onTap: _pilihTanggal,
                  skala: 0.98,
                  child: AbsorbPointer(
                    child: TextField(
                      controller: TextEditingController(text: DateFormatter.formatTanggal(_tanggal.toIso8601String())),
                      style: Teks.isi,
                      decoration: dekorasiInput('Tanggal inspeksi', CupertinoIcons.calendar).copyWith(
                        suffixIcon: const Icon(CupertinoIcons.chevron_down, size: 16, color: Warna.teksSekunder),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _lokasi,
                  style: Teks.isi,
                  onChanged: (_) => setState(() {}),
                  decoration: dekorasiInput('Lokasi alat *', CupertinoIcons.location),
                ),
              ],
            ),
          ),
          _judul('Foto Bukti'),
          Muncul(urutan: 3, child: _kartuFoto()),
          _judul('Pemeriksaan'),
          Muncul(
            urutan: 4,
            child: KartuIos(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  PilihanPil(
                    judul: 'Kondisi fisik *',
                    opsi: _kondisiFisik,
                    nilai: _kondisi,
                    warnaOpsi: Warna.kondisi,
                    onChanged: (v) => setState(() => _kondisi = v),
                  ),
                  for (final k in _komponen)
                    PilihanPil(
                      judul: '${k.label} *',
                      opsi: k.opsi,
                      nilai: _nilaiKomponen[k.field],
                      warnaOpsi: Warna.kondisi,
                      onChanged: (v) => setState(() {
                        if (v == null) {
                          _nilaiKomponen.remove(k.field);
                        } else {
                          _nilaiKomponen[k.field] = v;
                        }
                      }),
                    ),
                ],
              ),
            ),
          ),
          _judul('Tindakan'),
          Muncul(
            urutan: 5,
            child: KartuIos(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  PilihanPil(
                    judul: 'Tindakan yang diperlukan *',
                    opsi: _opsiTindakan,
                    nilai: _tindakan,
                    warnaOpsi: (o) => o == 'Good' ? Warna.hijau : Warna.oranye,
                    onChanged: (v) => setState(() => _tindakan = v),
                  ),
                  TextField(
                    controller: _catatan,
                    maxLines: 3,
                    maxLength: 500,
                    style: Teks.isi,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      labelText: _catatanWajib ? 'Catatan tindakan *' : 'Catatan tindakan (opsional)',
                      alignLabelWithHint: true,
                      helperText: _catatanWajib ? 'Wajib diisi untuk tindakan $_tindakan.' : null,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          TombolSimpan(loading: _mengirim, label: 'Kirim Laporan', onPressed: _kirim, warna: _warna),
        ],
      ),
    );
  }

  Widget _judul(String teks) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
    child: Text(teks.toUpperCase(), style: Teks.label),
  );

  Widget _kepala(int terisi, int total) {
    final selesai = terisi == total;
    return KartuIos(
      padding: const EdgeInsets.all(18),
      child: Column(
        children: [
          Row(
            children: [
              IkonKotak(_hydrant ? CupertinoIcons.drop_fill : CupertinoIcons.flame_fill, warna: _warna, ukuran: 52),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(widget.namaAlat, style: Teks.subjudul, maxLines: 1, overflow: TextOverflow.ellipsis),
                    const SizedBox(height: 2),
                    Text(widget.qrCodeData, style: Teks.keterangan),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(end: terisi / total),
                    duration: Gerak.sedang,
                    curve: Gerak.kurva,
                    builder: (_, v, __) => LinearProgressIndicator(
                      value: v,
                      minHeight: 8,
                      backgroundColor: Warna.isian,
                      color: selesai ? Warna.hijau : _warna,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              AnimatedSwitcher(
                duration: Gerak.cepat,
                child: Text(
                  selesai ? 'Siap dikirim' : '$terisi/$total terisi',
                  key: ValueKey(terisi),
                  style: Teks.keterangan.copyWith(
                    fontWeight: FontWeight.w700,
                    color: selesai ? Warna.hijau : Warna.teksSekunder,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _referensiTerakhir(Map<String, dynamic> l) {
    final foto = l['foto'] as String?;
    final ditolak = l['status'] == 'Ditolak';
    final alasan = (l['catatan_validasi'] ?? '').toString().trim();
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: ditolak ? Warna.lembut(Warna.merah) : Warna.isian,
        borderRadius: BorderRadius.circular(Ukuran.radiusKartu),
      ),
      child: Row(
        children: [
          if (foto != null && foto.isNotEmpty) ...[
            Tekan(
              onTap: () => FotoFullscreenViewer.show(context, reportPhotoUrl(foto, Env.baseUrl)),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.network(
                  reportPhotoUrl(foto, Env.baseUrl),
                  width: 52,
                  height: 52,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => const SizedBox(width: 52, height: 52),
                ),
              ),
            ),
            const SizedBox(width: 12),
          ] else ...[
            const IkonKotak(CupertinoIcons.clock, warna: Warna.teksSekunder, ukuran: 44),
            const SizedBox(width: 12),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('INSPEKSI SEBELUMNYA', style: Teks.label),
                const SizedBox(height: 3),
                Text(
                  '${DateFormatter.formatTanggal(l['tanggal_inspeksi'])} · ${l['username'] ?? '-'}',
                  style: Teks.isi.copyWith(fontWeight: FontWeight.w600, fontSize: 14),
                ),
                Text('Kondisi ${l['kondisi_fisik'] ?? '-'} · Tindakan ${l['tindakan'] ?? '-'}', style: Teks.keterangan),
                if (ditolak) ...[
                  const SizedBox(height: 6),
                  Text(
                    alasan.isEmpty ? 'Ditolak supervisor, ulangi inspeksi.' : 'Ditolak: $alasan',
                    style: Teks.keterangan.copyWith(color: Warna.merah, fontWeight: FontWeight.w700),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _kartuFoto() {
    if (_foto == null) {
      return Tekan(
        onTap: _ambilFoto,
        child: Container(
          height: 150,
          width: double.infinity,
          decoration: BoxDecoration(
            color: Warna.kartu,
            borderRadius: BorderRadius.circular(Ukuran.radiusKartu),
            border: Border.all(color: Warna.lembut(_warna), width: 2),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IkonKotak(CupertinoIcons.camera_fill, warna: _warna, ukuran: 52),
              const SizedBox(height: 10),
              Text(
                'Ambil foto alat',
                style: Teks.isi.copyWith(fontWeight: FontWeight.w700, color: _warna),
              ),
              const SizedBox(height: 2),
              const Text('Opsional, tapi sangat membantu validasi', style: Teks.keterangan),
            ],
          ),
        ),
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(Ukuran.radiusKartu),
      child: Stack(
        children: [
          Image.file(_foto!, height: 220, width: double.infinity, fit: BoxFit.cover),
          Positioned(
            right: 10,
            top: 10,
            child: Row(
              children: [
                _TombolFoto(ikon: CupertinoIcons.camera_rotate, onTap: _ambilFoto),
                const SizedBox(width: 8),
                _TombolFoto(ikon: CupertinoIcons.trash, onTap: () => setState(() => _foto = null)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TombolFoto extends StatelessWidget {
  final IconData ikon;
  final VoidCallback onTap;

  const _TombolFoto({required this.ikon, required this.onTap});

  @override
  Widget build(BuildContext context) => Tekan(
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.all(9),
      decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.5), shape: BoxShape.circle),
      child: Icon(ikon, color: Colors.white, size: 18),
    ),
  );
}
