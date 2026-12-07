import 'package:flutter/material.dart';
import 'package:tunassiakanugrah/core/api.dart';
import 'package:tunassiakanugrah/supervisor/qr_dialog.dart';
import 'package:tunassiakanugrah/supervisor/ui.dart';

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

  Widget _pilihan(
    String label,
    IconData icon,
    List<String> opsi,
    String? nilai,
    ValueChanged<String?>? onChanged,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: DropdownButtonFormField<String>(
        value: nilai,
        decoration: dekorasiInput(label, icon),
        items: opsi
            .map((o) => DropdownMenuItem(value: o, child: Text(o)))
            .toList(),
        onChanged: onChanged == null
            ? null
            : (v) => setState(() => onChanged(v)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: Text(_ubah ? 'Ubah Barang' : 'Tambah Barang'),
        backgroundColor: Colors.white,
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            // Kategori menentukan awalan ID barang, jadi tidak bisa diubah setelah dibuat.
            _pilihan(
              'Kategori *',
              Icons.category_outlined,
              _kategori,
              _kategoriTerpilih,
              _ubah
                  ? null
                  : (v) {
                      _kategoriTerpilih = v!;
                      _jenisTerpilih = null;
                      _mediaTerpilih = null;
                    },
            ),
            Isian(
              _isian['nama_barang']!,
              'Nama Barang',
              Icons.inventory_2_outlined,
              wajib: true,
            ),
            _pilihan(
              'Jenis Barang',
              Icons.label_outline,
              _opsi(_jenis[_kategoriTerpilih]!, _jenisTerpilih),
              _jenisTerpilih,
              (v) => _jenisTerpilih = v,
            ),
            _pilihan(
              'Media',
              Icons.science_outlined,
              _opsi(_media[_kategoriTerpilih]!, _mediaTerpilih),
              _mediaTerpilih,
              (v) => _mediaTerpilih = v,
            ),
            Isian(_isian['merek_barang']!, 'Merek', Icons.sell_outlined),
            Isian(
              _isian['ukuran_barang']!,
              'Ukuran (mis. 3Kg, 2.5 inch)',
              Icons.straighten,
            ),
            Isian(
              _isian['berat_barang']!,
              'Berat (kg)',
              Icons.scale_outlined,
              keyboard: const TextInputType.numberWithOptions(decimal: true),
            ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: TextFormField(
                      controller: _jumlah,
                      keyboardType: TextInputType.number,
                      decoration: dekorasiInput('Jumlah *', Icons.numbers),
                      validator: (v) {
                        final n = int.tryParse(v?.trim() ?? '');
                        if (n == null || n < 1) return 'Minimal 1';
                        if (n > 100) return 'Maksimal 100';
                        final lama = widget.barang?['jumlah_barang'];
                        if (lama is int && n < lama) {
                          return 'Tidak bisa dikurangi';
                        }
                        return null;
                      },
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Isian(
                    _isian['satuan']!,
                    'Satuan',
                    Icons.straighten_outlined,
                  ),
                ),
              ],
            ),
            _pilihan(
              'Kondisi',
              Icons.health_and_safety_outlined,
              _opsi(_kondisiDasar, _kondisiTerpilih),
              _kondisiTerpilih,
              (v) => _kondisiTerpilih = v!,
            ),
            Isian(_isian['lokasi']!, 'Lokasi Penempatan', Icons.place_outlined),
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Text(
                _ubah
                    ? 'Menambah jumlah akan membuat QR untuk unit barunya.'
                    : 'ID barang dan satu QR per unit dibuat otomatis setelah disimpan.',
                style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
              ),
            ),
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
