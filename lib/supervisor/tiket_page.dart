import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:tunassiakanugrah/core/api.dart';
import 'package:tunassiakanugrah/core/motion.dart';
import 'package:tunassiakanugrah/core/theme.dart';
import 'package:tunassiakanugrah/core/ui.dart';
import 'package:tunassiakanugrah/core/utils/date_formatter.dart';
import 'package:tunassiakanugrah/supervisor/pemeliharaan_page.dart';
import 'package:tunassiakanugrah/utama/widgets/foto_fullscreen_viewer.dart';

/// Detail tiket pemeliharaan dan aksinya untuk supervisor umum: serahkan
/// ke TSA (dengan alasan), tarik ke Mandiri sebelum TSA menjadwalkan, minta
/// pembatalan ke TSA setelah dijadwalkan, tandai selesai (Mandiri), atau
/// konfirmasi/komplain hasil TSA.
/// Mengembalikan `true` lewat Navigator bila tiket berubah.
class TiketPage extends StatefulWidget {
  final int id;

  const TiketPage({super.key, required this.id});

  @override
  State<TiketPage> createState() => _TiketPageState();
}

class _TiketPageState extends State<TiketPage> {
  Map<String, dynamic>? _tiket;
  String? _galat;
  String? _proses;
  bool _berubah = false;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  Future<void> _muat() async {
    try {
      final data = (await Api.get('supervisor-umum/pemeliharaan/${widget.id}'))['data'];
      if (!mounted) return;
      setState(() {
        _tiket = data as Map<String, dynamic>;
        _galat = null;
      });
    } catch (e) {
      if (mounted) setState(() => _galat = e.toString());
    }
  }

  /// Jalankan aksi; bila berhasil, tampilkan pesan dan muat ulang tiket.
  Future<void> _aksi(String nama, Future<Map<String, dynamic>> Function() kirim) async {
    setState(() => _proses = nama);
    final hasil = await jalankan(context, kirim);
    if (!mounted) return;
    setState(() => _proses = null);
    if (hasil == null) return;
    _berubah = true;
    showPesan(context, hasil['message'] ?? 'Tersimpan');
    setState(() => _tiket = hasil['data'] as Map<String, dynamic>);
  }

  Future<String?> _mintaAlasan({
    required String judul,
    required String keterangan,
    required String label,
    required String tombol,
    required Color warna,
    List<String> pilihan = const [],
  }) => showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    builder: (_) => _LembarAlasan(
      judul: judul,
      keterangan: keterangan,
      label: label,
      tombol: tombol,
      warna: warna,
      pilihan: pilihan,
    ),
  );

  /// Mandiri ke TSA wajib beralasan, misalnya isi ulang sendiri tidak aman.
  Future<void> _serahkanKeTsa() async {
    final alasan = await _mintaAlasan(
      judul: 'Serahkan ke TSA',
      keterangan: 'Pilih kenapa pekerjaan ini tidak bisa dikerjakan sendiri. TSA membaca alasan ini.',
      label: 'Keterangan tambahan',
      tombol: 'Serahkan ke TSA',
      warna: Warna.aksen,
      pilihan: const ['Alat/bahan kurang', 'Tidak aman dikerjakan sendiri', 'Lainnya'],
    );
    if (alasan == null || !mounted) return;
    await _aksi(
      'pengerjaan',
      () => Api.put('supervisor-umum/pemeliharaan/${widget.id}/pengerjaan', {'pengerjaan': 'TSA', 'alasan': alasan}),
    );
  }

  /// TSA ke Mandiri hanya langsung selama TSA belum menjadwalkan.
  Future<void> _kerjakanMandiri() async {
    if (!await konfirmasi(
      context,
      'Kerjakan Mandiri?',
      'TSA belum menjadwalkan tiket ini, jadi perusahaan bisa langsung mengerjakannya sendiri.',
      aksi: 'Kerjakan Mandiri',
    )) {
      return;
    }
    if (!mounted) return;
    await _aksi(
      'pengerjaan',
      () => Api.put('supervisor-umum/pemeliharaan/${widget.id}/pengerjaan', {'pengerjaan': 'Mandiri'}),
    );
  }

  /// Setelah TSA menjadwalkan, penarikan ke Mandiri butuh persetujuan TSA.
  Future<void> _ajukanPembatalan() async {
    final alasan = await _mintaAlasan(
      judul: 'Ajukan Pembatalan',
      keterangan: 'TSA sudah menjadwalkan tiket ini. Tiket pindah ke Mandiri setelah TSA menyetujui.',
      label: 'Alasan pembatalan',
      tombol: 'Kirim ke TSA',
      warna: Warna.merah,
    );
    if (alasan == null || !mounted) return;
    await _aksi('batal', () => Api.post('supervisor-umum/pemeliharaan/${widget.id}/batal', {'alasan': alasan}));
  }

  Future<void> _tandaiSelesai() async {
    final hasil = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _LembarSelesai(tiket: _tiket!),
    );
    if (hasil == null || !mounted) return;
    _berubah = true;
    showPesan(context, hasil['message'] ?? 'Pemeliharaan selesai');
    setState(() => _tiket = hasil['data'] as Map<String, dynamic>);
  }

  Future<void> _komplain() async {
    final alasan = await _mintaAlasan(
      judul: 'Ajukan Komplain',
      keterangan: 'Tiket dikembalikan ke TSA untuk dikerjakan ulang.',
      label: 'Alasan komplain',
      tombol: 'Kirim Komplain',
      warna: Warna.merah,
    );
    if (alasan == null || !mounted) return;
    await _aksi('komplain', () => Api.post('supervisor-umum/pemeliharaan/${widget.id}/komplain', {'alasan': alasan}));
  }

  @override
  Widget build(BuildContext context) {
    final t = _tiket;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.pop(context, _berubah);
      },
      child: Scaffold(
        appBar: AppBar(title: Text(t?['nomor'] ?? 'Tiket')),
        bottomNavigationBar: t == null ? null : _aksiBawah(t),
        body: t == null
            ? (_galat == null
                  ? const Memuat()
                  : KeadaanKosong(icon: CupertinoIcons.wifi_slash, pesan: _galat!, onRetry: _muat))
            : RefreshIndicator.adaptive(onRefresh: _muat, child: _isi(t)),
      ),
    );
  }

  Widget _isi(Map<String, dynamic> t) {
    final warna = warnaStatusTiket(t['status']);
    final rincian = <(String, String?)>[
      ('Unit', t['qr_code']),
      ('Lokasi', t['lokasi']),
      ('Pengerjaan', t['pengerjaan'] == 'Mandiri' ? 'Mandiri' : 'PT TSA'),
      ('Dibuat', t['dibuat']),
      ('Jadwal TSA', t['tanggal_jadwal']),
      ('Mulai dikerjakan', t['tanggal_mulai']),
      ('Selesai', t['tanggal_selesai']),
      ('Tanggal isi ulang', t['tanggal_isi_ulang']),
      ('Kedaluwarsa', t['tanggal_kedaluwarsa']),
    ].where((e) => e.$2 != null && e.$2!.isNotEmpty).toList();
    final catatan = <(String, String?)>[
      ('Inspeksi', t['catatan_laporan']),
      ('Alasan ke TSA', t['alasan_ke_tsa']),
      ('Pengerjaan', t['catatan_selesai']),
    ].where((e) => e.$2 != null && e.$2!.isNotEmpty).toList();
    final foto = t['foto_bukti_url'] as String?;

    return ListView(
      padding: const EdgeInsets.fromLTRB(Ukuran.tepi, 8, Ukuran.tepi, 32),
      children: [
        Muncul(
          child: KartuIos(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                IkonKotak(ikonJenisTiket(t['jenis']), warna: warna, ukuran: 72),
                const SizedBox(height: 14),
                Text(t['jenis'] ?? '-', style: Teks.judul),
                const SizedBox(height: 4),
                Text(t['nama_barang'] ?? '-', textAlign: TextAlign.center, style: Teks.keterangan),
                const SizedBox(height: 14),
                LabelStatus(t['status'] ?? '-', warna),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Muncul(urutan: 1, child: KartuInfo(_penjelasan(t), warna: warna)),
        if (t['permintaan_batal'] != null) ...[
          const SizedBox(height: 12),
          KartuInfo(
            'Menunggu persetujuan TSA untuk dikerjakan mandiri. Alasan Anda: ${t['permintaan_batal']}',
            ikon: CupertinoIcons.hourglass,
            warna: Warna.oranye,
          ),
        ],
        if (t['catatan_tolak_batal'] != null) ...[
          const SizedBox(height: 12),
          KartuInfo(
            'TSA menolak pembatalan: ${t['catatan_tolak_batal']}',
            ikon: CupertinoIcons.xmark_circle_fill,
            warna: Warna.merah,
          ),
        ],
        if (t['catatan_komplain'] != null) ...[
          const SizedBox(height: 12),
          KartuInfo(
            'Komplain Anda: ${t['catatan_komplain']}',
            ikon: CupertinoIcons.exclamationmark_bubble_fill,
            warna: Warna.merah,
          ),
        ],
        const SizedBox(height: 24),
        Muncul(
          urutan: 2,
          child: _Grup(
            judul: 'Rincian',
            children: [for (final (i, e) in rincian.indexed) BarisInfo(e.$1, e.$2!, garis: i < rincian.length - 1)],
          ),
        ),
        if (catatan.isNotEmpty) ...[
          const SizedBox(height: 24),
          Muncul(
            urutan: 3,
            child: _Grup(
              judul: 'Catatan',
              children: [for (final (i, e) in catatan.indexed) BarisInfo(e.$1, e.$2!, garis: i < catatan.length - 1)],
            ),
          ),
        ],
        if (foto != null) ...[
          const SizedBox(height: 24),
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Text('FOTO BUKTI', style: Teks.label),
          ),
          Tekan(
            onTap: () => FotoFullscreenViewer.show(context, foto),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(Ukuran.radiusKartu),
              child: Image.network(
                foto,
                height: 200,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(
                  height: 120,
                  color: Warna.isian,
                  alignment: Alignment.center,
                  child: const Icon(CupertinoIcons.photo, color: Warna.teksSekunder, size: 36),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  String _penjelasan(Map<String, dynamic> t) => switch (t['status']) {
    'Menunggu TSA' => 'Tiket sudah dikirim ke PT TSA. Anda mendapat notifikasi saat TSA menjadwalkannya.',
    'Dijadwalkan' => 'TSA akan mengerjakan pada ${t['tanggal_jadwal']}.',
    'Dikerjakan' => 'TSA sedang mengerjakan. Unit tidak bisa diinspeksi sampai pemeliharaan selesai.',
    'Dikerjakan mandiri' => 'Kerjakan pemeliharaan unit ini, lalu tandai selesai dengan foto bukti.',
    'Menunggu konfirmasi' => 'TSA sudah selesai. Cek hasilnya di lokasi, lalu konfirmasi atau ajukan komplain.',
    'Selesai' => 'Pemeliharaan selesai. Unit kembali aktif dan perlu diinspeksi ulang.',
    _ => 'Status tiket: ${t['status']}.',
  };

  Widget? _aksiBawah(Map<String, dynamic> t) {
    final status = t['status'];
    final tombol = <Widget>[
      if (status == 'Dikerjakan mandiri')
        TombolSimpan(loading: false, label: 'Tandai Selesai', warna: Warna.hijau, onPressed: _tandaiSelesai),
      if (status == 'Menunggu konfirmasi') ...[
        TombolSimpan(
          loading: _proses == 'konfirmasi',
          label: 'Konfirmasi Selesai',
          warna: Warna.hijau,
          onPressed: () => _aksi('konfirmasi', () => Api.post('supervisor-umum/pemeliharaan/${widget.id}/konfirmasi')),
        ),
        TombolSekunder(label: 'Ajukan Komplain', ikon: CupertinoIcons.exclamationmark_bubble, onPressed: _komplain),
      ],
      if (t['bisa_ubah_pengerjaan'] == true)
        TombolSekunder(
          label: t['pengerjaan'] == 'Mandiri' ? 'Serahkan ke TSA' : 'Kerjakan Mandiri',
          ikon: CupertinoIcons.arrow_right_arrow_left,
          onPressed: t['pengerjaan'] == 'Mandiri' ? _serahkanKeTsa : _kerjakanMandiri,
        ),
      if (t['bisa_ajukan_pembatalan'] == true)
        TombolSekunder(
          label: 'Ajukan Pembatalan ke TSA',
          ikon: CupertinoIcons.arrow_uturn_left,
          onPressed: _ajukanPembatalan,
        ),
    ];
    if (tombol.isEmpty) return null;
    return Container(
      decoration: const BoxDecoration(
        color: Warna.kartu,
        border: Border(top: BorderSide(color: Warna.garis, width: 0.6)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final (i, w) in tombol.indexed) ...[if (i > 0) const SizedBox(height: 10), w],
            ],
          ),
        ),
      ),
    );
  }
}

/// Form penyelesaian tiket Mandiri: foto bukti, tanggal isi ulang dan
/// kedaluwarsa (wajib untuk isi ulang), serta catatan.
class _LembarSelesai extends StatefulWidget {
  final Map<String, dynamic> tiket;

  const _LembarSelesai({required this.tiket});

  @override
  State<_LembarSelesai> createState() => _LembarSelesaiState();
}

class _LembarSelesaiState extends State<_LembarSelesai> {
  final _catatan = TextEditingController();
  File? _foto;
  late final bool _isiUlang = widget.tiket['jenis'] == 'Isi Ulang';
  late DateTime? _tanggalIsi = _isiUlang ? DateUtils.dateOnly(DateTime.now()) : null;
  late DateTime? _kedaluwarsa = _tanggalIsi == null
      ? null
      : DateTime(_tanggalIsi!.year + 1, _tanggalIsi!.month, _tanggalIsi!.day);
  bool _loading = false;

  @override
  void dispose() {
    _catatan.dispose();
    super.dispose();
  }

  Future<void> _pilihFoto() async {
    final sumber = await showCupertinoModalPopup<ImageSource>(
      context: context,
      builder: (ctx) => CupertinoActionSheet(
        title: const Text('Foto bukti pemeliharaan'),
        actions: [
          CupertinoActionSheetAction(
            onPressed: () => Navigator.pop(ctx, ImageSource.camera),
            child: const Text('Ambil foto'),
          ),
          CupertinoActionSheetAction(
            onPressed: () => Navigator.pop(ctx, ImageSource.gallery),
            child: const Text('Pilih dari galeri'),
          ),
        ],
        cancelButton: CupertinoActionSheetAction(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
      ),
    );
    if (sumber == null) return;
    final file = await ImagePicker().pickImage(source: sumber, imageQuality: 80, maxWidth: 1600);
    if (file != null && mounted) setState(() => _foto = File(file.path));
  }

  Future<void> _pilihTanggal({required bool kedaluwarsa}) async {
    final hariIni = DateUtils.dateOnly(DateTime.now());
    final awal = kedaluwarsa ? (_tanggalIsi ?? hariIni).add(const Duration(days: 1)) : DateTime(hariIni.year - 1);
    final akhir = kedaluwarsa ? DateTime(hariIni.year + 10) : hariIni;
    var nilai = (kedaluwarsa ? _kedaluwarsa : _tanggalIsi) ?? (kedaluwarsa ? awal : hariIni);
    if (nilai.isBefore(awal)) nilai = awal;
    if (nilai.isAfter(akhir)) nilai = akhir;
    final dipilih = await showDatePicker(
      context: context,
      initialDate: nilai,
      firstDate: awal,
      lastDate: akhir,
      helpText: kedaluwarsa ? 'Tanggal kedaluwarsa' : 'Tanggal isi ulang',
    );
    if (dipilih == null || !mounted) return;
    setState(() {
      if (kedaluwarsa) {
        _kedaluwarsa = dipilih;
      } else {
        _tanggalIsi = dipilih;
        if (_kedaluwarsa != null && !_kedaluwarsa!.isAfter(dipilih)) {
          _kedaluwarsa = DateTime(dipilih.year + 1, dipilih.month, dipilih.day);
        }
      }
    });
  }

  Future<void> _simpan() async {
    if (_foto == null) {
      showPesan(context, 'Tambahkan foto bukti.', error: true);
      return;
    }
    if (_isiUlang && (_tanggalIsi == null || _kedaluwarsa == null)) {
      showPesan(context, 'Isi tanggal isi ulang dan kedaluwarsa.', error: true);
      return;
    }
    setState(() => _loading = true);
    final hasil = await jalankan(
      context,
      () => Api.multipart(
        'supervisor-umum/pemeliharaan/${widget.tiket['id']}/selesai',
        fields: {
          if (_tanggalIsi != null) 'tanggal_isi_ulang': DateFormatter.formatYMD(_tanggalIsi!),
          if (_kedaluwarsa != null) 'tanggal_kedaluwarsa': DateFormatter.formatYMD(_kedaluwarsa!),
          if (_catatan.text.trim().isNotEmpty) 'catatan': _catatan.text.trim(),
        },
        files: {'foto': _foto!.path},
      ),
    );
    if (!mounted) return;
    setState(() => _loading = false);
    if (hasil != null) Navigator.pop(context, hasil);
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(20, 0, 20, 24 + MediaQuery.of(context).viewInsets.bottom),
    child: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Tandai Selesai', style: Teks.judul),
          const SizedBox(height: 4),
          Text('${widget.tiket['jenis']} · ${widget.tiket['qr_code']}', style: Teks.keterangan),
          const SizedBox(height: 20),
          Tekan(
            onTap: _pilihFoto,
            child: Container(
              height: 160,
              width: double.infinity,
              decoration: BoxDecoration(color: Warna.isian, borderRadius: BorderRadius.circular(Ukuran.radiusKartu)),
              clipBehavior: Clip.antiAlias,
              child: _foto == null
                  ? const Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(CupertinoIcons.camera_fill, color: Warna.aksen, size: 32),
                        SizedBox(height: 8),
                        Text('Tambah foto bukti', style: Teks.isi),
                      ],
                    )
                  : Image.file(_foto!, fit: BoxFit.cover),
            ),
          ),
          if (_tanggalIsi != null || _isiUlang) ...[
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _KolomTanggal(
                    label: 'Isi ulang',
                    tanggal: _tanggalIsi,
                    onTap: () => _pilihTanggal(kedaluwarsa: false),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _KolomTanggal(
                    label: 'Kedaluwarsa',
                    tanggal: _kedaluwarsa,
                    onTap: () => _pilihTanggal(kedaluwarsa: true),
                  ),
                ),
              ],
            ),
          ] else ...[
            const SizedBox(height: 12),
            CupertinoButton(
              padding: EdgeInsets.zero,
              onPressed: () => setState(() {
                _tanggalIsi = DateUtils.dateOnly(DateTime.now());
                _kedaluwarsa = DateTime(_tanggalIsi!.year + 1, _tanggalIsi!.month, _tanggalIsi!.day);
              }),
              child: const Text('+ Catat tanggal kedaluwarsa alat baru'),
            ),
          ],
          const SizedBox(height: 16),
          TextField(
            controller: _catatan,
            maxLines: 2,
            style: Teks.isi,
            decoration: dekorasiInput('Catatan (opsional)', CupertinoIcons.text_alignleft),
          ),
          const SizedBox(height: 20),
          TombolSimpan(loading: _loading, label: 'Simpan', warna: Warna.hijau, onPressed: _simpan),
        ],
      ),
    ),
  );
}

class _KolomTanggal extends StatelessWidget {
  final String label;
  final DateTime? tanggal;
  final VoidCallback onTap;

  const _KolomTanggal({required this.label, required this.tanggal, required this.onTap});

  @override
  Widget build(BuildContext context) => Tekan(
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: Warna.isian, borderRadius: BorderRadius.circular(Ukuran.radiusTombol)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label.toUpperCase(), style: Teks.label),
          const SizedBox(height: 4),
          Row(
            children: [
              const Icon(CupertinoIcons.calendar, size: 16, color: Warna.aksen),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  tanggal == null ? 'Pilih' : DateFormatter.formatTanggal(DateFormatter.formatYMD(tanggal!)),
                  style: Teks.isi.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}

/// Lembar isian alasan wajib; mengembalikan teks alasan lewat Navigator.
class _LembarAlasan extends StatefulWidget {
  final String judul;
  final String keterangan;
  final String label;
  final String tombol;
  final Color warna;

  /// Alasan cepat. Pilihan terakhir ("Lainnya") mewajibkan isian teks;
  /// pilihan lain boleh ditambah keterangan.
  final List<String> pilihan;

  const _LembarAlasan({
    required this.judul,
    required this.keterangan,
    required this.label,
    required this.tombol,
    required this.warna,
    this.pilihan = const [],
  });

  @override
  State<_LembarAlasan> createState() => _LembarAlasanState();
}

class _LembarAlasanState extends State<_LembarAlasan> {
  final _alasan = TextEditingController();
  String? _pilihan;

  /// Alasan yang dikirim, atau pesan galat bila belum lengkap.
  (String?, String?) _hasil() {
    final teks = _alasan.text.trim();
    if (widget.pilihan.isEmpty) return teks.isEmpty ? (null, 'Tulis alasannya dulu.') : (teks, null);
    if (_pilihan == null) return (null, 'Pilih alasannya dulu.');
    if (_pilihan == widget.pilihan.last) {
      return teks.isEmpty ? (null, 'Tulis alasannya di keterangan.') : (teks, null);
    }
    return (teks.isEmpty ? _pilihan : '$_pilihan: $teks', null);
  }

  @override
  void dispose() {
    _alasan.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(20, 0, 20, 24 + MediaQuery.of(context).viewInsets.bottom),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(widget.judul, style: Teks.judul),
        const SizedBox(height: 4),
        Text(widget.keterangan, style: Teks.keterangan),
        const SizedBox(height: 16),
        if (widget.pilihan.isNotEmpty)
          PilihanPil(
            judul: 'Alasan',
            opsi: widget.pilihan,
            nilai: _pilihan,
            warna: widget.warna,
            onChanged: (v) => setState(() => _pilihan = v),
          ),
        TextField(
          controller: _alasan,
          maxLines: 3,
          autofocus: widget.pilihan.isEmpty,
          style: Teks.isi,
          maxLength: 500,
          decoration: dekorasiInput(
            widget.pilihan.isNotEmpty && _pilihan != widget.pilihan.last ? '${widget.label} (opsional)' : widget.label,
            CupertinoIcons.text_bubble,
          ),
        ),
        const SizedBox(height: 20),
        TombolSimpan(
          loading: false,
          label: widget.tombol,
          warna: widget.warna,
          onPressed: () {
            final (alasan, galat) = _hasil();
            if (galat != null) {
              showPesan(context, galat, error: true);
              return;
            }
            Navigator.pop(context, alasan);
          },
        ),
      ],
    ),
  );
}

/// Kartu berjudul berisi baris [BarisInfo].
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
