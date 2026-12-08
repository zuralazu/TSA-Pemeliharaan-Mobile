import 'package:flutter/material.dart';
import 'package:tunassiakanugrah/core/theme.dart';
import 'package:flutter/cupertino.dart';
import 'package:tunassiakanugrah/core/api.dart';
import 'package:tunassiakanugrah/core/motion.dart';
import 'package:tunassiakanugrah/supervisor/qr_dialog.dart';
import 'package:tunassiakanugrah/core/ui.dart';

/// Tambah atau ubah barang APAR/HYDRANT perusahaan. Field mengikuti form
/// barang di web. Backend membuat satu QR per unit ("{id}-001", ...), lalu QR
/// ditampilkan untuk dicetak. Mengembalikan `true` lewat Navigator bila data
/// berubah.
class BarangFormPage extends StatefulWidget {
  /// Data barang yang diubah (dari detail barang); null untuk barang baru.
  final Map<String, dynamic>? barang;

  const BarangFormPage({super.key, this.barang});

  @override
  State<BarangFormPage> createState() => _BarangFormPageState();
}

class _BarangFormPageState extends State<BarangFormPage> {
  static const _kategori = ['APAR', 'HYDRANT'];

  static const _jenis = {
    'APAR': ['Portable', 'Trolley', 'Thermatic'],
    'HYDRANT': ['Pilar', 'Box', 'Valve', 'Selang', 'Nozzle'],
  };

  static const _media = {
    'APAR': ['CO2', 'Powder', 'Foam', 'Air', 'Clean Agent'],
    'HYDRANT': ['Air', 'Foam'],
  };

  static const _kondisiDasar = ['baik', 'perlu cek', 'korosif', 'rusak'];

  final _formKey = GlobalKey<FormState>();
  late final Map<String, TextEditingController> _isian = {
    for (final field in [
      'nama_barang',
      'merek_barang',
      'ukuran_barang',
      'berat_barang',
      'satuan',
      'lokasi',
    ])
      field: TextEditingController(
        text:
            widget.barang?[field]?.toString() ??
            (field == 'satuan' ? 'unit' : ''),
      ),
  };
  late final _jumlah = TextEditingController(
    text: '${widget.barang?['jumlah_barang'] ?? 1}',
  );

  late String _kategoriTerpilih =
      _kategori.contains(widget.barang?['tipe_barang_kategori'])
      ? widget.barang!['tipe_barang_kategori']
      : 'APAR';
  late String? _jenisTerpilih = widget.barang?['jenis_barang'];
  late String? _mediaTerpilih = widget.barang?['media'];
  late String _kondisiTerpilih = widget.barang?['kondisi'] ?? 'baik';
  bool _loading = false;

  bool get _ubah => widget.barang != null;

  /// Opsi dropdown; nilai lama yang tidak ada di daftar tetap ditampilkan.
  List<String> _opsi(List<String> dasar, String? nilai) =>
      {...dasar, if (nilai != null && nilai.isNotEmpty) nilai}.toList();

  @override
  void dispose() {
    for (final c in [..._isian.values, _jumlah]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _simpan() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);

    final body = <String, dynamic>{
      for (final e in _isian.entries)
        e.key: e.value.text.trim().isEmpty ? null : e.value.text.trim(),
      if (!_ubah) 'tipe_barang_kategori': _kategoriTerpilih,
      'jumlah_barang': int.parse(_jumlah.text.trim()),
      'jenis_barang': _jenisTerpilih,
      'media': _mediaTerpilih,
      'kondisi': _kondisiTerpilih,
    };

    final hasil = await jalankan(
      context,
      () => _ubah
          ? Api.put(
              'supervisor-umum/barang/${widget.barang!['id_barang']}',
              body,
            )
          : Api.post('supervisor-umum/barang', body),
    );

    if (!mounted) return;
    setState(() => _loading = false);
    if (hasil == null) return;

    showPesan(context, hasil['message'] ?? 'Barang tersimpan');
    final data = hasil['data'] as Map<String, dynamic>;
    final qrBaru = (data['qr_codes'] as List? ?? [])
        .skip(_ubah ? (widget.barang!['jumlah_barang'] ?? 0) as int : 0)
        .toList();
    if (qrBaru.isNotEmpty) await tampilkanDaftarQr(context, qrBaru);
    if (mounted) Navigator.pop(context, true);
  }

  Widget _bagian(String judul, List<Widget> isi, {int urutan = 0}) => Muncul(
        urutan: urutan,
        child: Padding(
          padding: const EdgeInsets.only(bottom: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(left: 4, bottom: 10),
                child: Text(judul.toUpperCase(), style: Teks.label),
              ),
              ...isi,
            ],
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final hydrant = _kategoriTerpilih == 'HYDRANT';
    return Scaffold(
      appBar: AppBar(title: Text(_ubah ? 'Ubah Barang' : 'Tambah Barang')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(Ukuran.tepi),
          children: [
            _bagian('Kategori', [
              // Kategori menentukan awalan ID barang, jadi tidak bisa diubah setelah dibuat.
              IgnorePointer(
                ignoring: _ubah,
                child: Opacity(
                  opacity: _ubah ? 0.6 : 1,
                  child: SizedBox(
                    width: double.infinity,
                    child: CupertinoSlidingSegmentedControl<String>(
                      groupValue: _kategoriTerpilih,
                      backgroundColor: Warna.isian,
                      padding: const EdgeInsets.all(3),
                      children: const {
                        'APAR': _Segmen(CupertinoIcons.flame_fill, 'APAR'),
                        'HYDRANT': _Segmen(CupertinoIcons.drop_fill, 'Hydrant'),
                      },
                      onValueChanged: (v) => setState(() {
                        _kategoriTerpilih = v!;
                        _jenisTerpilih = null;
                        _mediaTerpilih = null;
                      }),
                    ),
                  ),
                ),
              ),
              if (_ubah) ...[
                const SizedBox(height: 8),
                const Text('Kategori tidak bisa diubah karena menjadi bagian ID barang.', style: Teks.keterangan),
              ],
            ]),
            _bagian('Identitas Alat', urutan: 1, [
              Isian(_isian['nama_barang']!, 'Nama Barang', CupertinoIcons.cube_box, wajib: true),
              Isian(_isian['merek_barang']!, 'Merek', CupertinoIcons.tag),
              const SizedBox(height: 4),
              PilihanPil(
                judul: 'Jenis',
                opsi: _opsi(_jenis[_kategoriTerpilih]!, _jenisTerpilih),
                nilai: _jenisTerpilih,
                warna: hydrant ? Warna.aksen : Warna.merah,
                onChanged: (v) => setState(() => _jenisTerpilih = v),
              ),
              PilihanPil(
                judul: 'Media',
                opsi: _opsi(_media[_kategoriTerpilih]!, _mediaTerpilih),
                nilai: _mediaTerpilih,
                warna: hydrant ? Warna.aksen : Warna.merah,
                onChanged: (v) => setState(() => _mediaTerpilih = v),
              ),
            ]),
            _bagian('Spesifikasi', urutan: 2, [
              Isian(_isian['ukuran_barang']!, 'Ukuran (mis. 3Kg, 2.5 inch)', CupertinoIcons.resize),
              Isian(
                _isian['berat_barang']!,
                'Berat (kg)',
                CupertinoIcons.gauge,
                keyboard: const TextInputType.numberWithOptions(decimal: true),
              ),
            ]),
            _bagian('Jumlah & Penempatan', urutan: 3, [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: TextFormField(
                        controller: _jumlah,
                        keyboardType: TextInputType.number,
                        style: Teks.isi,
                        decoration: dekorasiInput('Jumlah *', CupertinoIcons.number),
                        validator: (v) {
                          final n = int.tryParse(v?.trim() ?? '');
                          if (n == null || n < 1) return 'Minimal 1';
                          if (n > 100) return 'Maksimal 100';
                          final lama = widget.barang?['jumlah_barang'];
                          if (lama is int && n < lama) return 'Tidak bisa dikurangi';
                          return null;
                        },
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(child: Isian(_isian['satuan']!, 'Satuan', CupertinoIcons.square_stack_3d_up)),
                ],
              ),
              Isian(_isian['lokasi']!, 'Lokasi Penempatan', CupertinoIcons.location),
              const SizedBox(height: 4),
              PilihanPil(
                judul: 'Kondisi',
                opsi: _opsi(_kondisiDasar, _kondisiTerpilih),
                nilai: _kondisiTerpilih,
                warnaOpsi: Warna.kondisi,
                bisaKosong: false,
                onChanged: (v) => setState(() => _kondisiTerpilih = v!),
              ),
            ]),
            KartuInfo(
              _ubah
                  ? 'Menambah jumlah akan membuat QR untuk unit barunya. Jumlah tidak bisa dikurangi.'
                  : 'ID barang dan satu QR per unit dibuat otomatis setelah disimpan.',
              ikon: CupertinoIcons.qrcode,
            ),
            const SizedBox(height: 20),
            TombolSimpan(
              loading: _loading,
              onPressed: _simpan,
              label: _ubah ? 'Simpan Perubahan' : 'Tambah & Buat QR',
            ),
          ],
        ),
      ),
    );
  }
}

class _Segmen extends StatelessWidget {
  final IconData ikon;
  final String teks;

  const _Segmen(this.ikon, this.teks);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [Icon(ikon, size: 16), const SizedBox(width: 6), Text(teks, style: Teks.isi)],
        ),
      );
}
