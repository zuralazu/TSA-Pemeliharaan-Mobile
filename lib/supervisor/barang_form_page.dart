import 'package:flutter/material.dart';
import 'package:tunassiakanugrah/core/api.dart';
import 'package:tunassiakanugrah/supervisor/qr_dialog.dart';
import 'package:tunassiakanugrah/supervisor/ui.dart';

/// Tambah atau ubah barang APAR/HYDRANT perusahaan. Saat menambah, backend
/// membuat nomor identifikasi dan gambar QR, lalu QR ditampilkan untuk dicetak.
/// Mengembalikan `true` lewat Navigator bila data berubah.
class BarangFormPage extends StatefulWidget {
  /// Data barang yang diubah (dari detail barang); null untuk barang baru.
  final Map<String, dynamic>? barang;

  const BarangFormPage({super.key, this.barang});

  @override
  State<BarangFormPage> createState() => _BarangFormPageState();
}

class _BarangFormPageState extends State<BarangFormPage> {
  static const _kategori = ['APAR', 'HYDRANT'];

  final _formKey = GlobalKey<FormState>();
  late final Map<String, TextEditingController> _isian = {
    for (final field in ['nama_barang', 'tipe_barang', 'merek_barang', 'ukuran_barang', 'berat_barang', 'lokasi'])
      field: TextEditingController(text: widget.barang?[field]?.toString() ?? ''),
  };
  late String _kategoriTerpilih = _kategori.contains(widget.barang?['tipe_barang_kategori'])
      ? widget.barang!['tipe_barang_kategori']
      : 'APAR';
  /// Pilihan kondisi; kondisi lama barang (mis. hasil inspeksi) tetap tersedia.
  late final List<String> _kondisi = {
    'baik',
    'perlu cek',
    'korosif',
    'rusak',
    if (widget.barang?['kondisi'] != null) widget.barang!['kondisi'] as String,
  }.toList();
  late String _kondisiTerpilih = widget.barang?['kondisi'] ?? 'baik';
  bool _loading = false;

  bool get _ubah => widget.barang != null;

  @override
  void dispose() {
    for (final c in _isian.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _simpan() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);

    final body = <String, dynamic>{
      for (final e in _isian.entries) e.key: e.value.text.trim().isEmpty ? null : e.value.text.trim(),
      'tipe_barang_kategori': _kategoriTerpilih,
      'kondisi': _kondisiTerpilih,
    };

    final hasil = await jalankan(
      context,
      () => _ubah
          ? Api.put('supervisor-umum/barang/${widget.barang!['id_barang']}', body)
          : Api.post('supervisor-umum/barang', body),
    );

    if (!mounted) return;
    setState(() => _loading = false);
    if (hasil == null) return;

    showPesan(context, hasil['message'] ?? 'Barang tersimpan');
    if (!_ubah) {
      final data = hasil['data'] as Map<String, dynamic>;
      await tampilkanQr(context, nomor: data['nomor_identifikasi'], url: data['qr_code_url']);
    }
    if (mounted) Navigator.pop(context, true);
  }

  Widget _pilihan(String label, IconData icon, List<String> opsi, String nilai, ValueChanged<String> onChanged) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: DropdownButtonFormField<String>(
        value: nilai,
        decoration: dekorasiInput(label, icon),
        items: opsi.map((o) => DropdownMenuItem(value: o, child: Text(o))).toList(),
        onChanged: (v) => setState(() => onChanged(v!)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(title: Text(_ubah ? 'Ubah Barang' : 'Tambah Barang'), backgroundColor: Colors.white),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Isian(_isian['nama_barang']!, 'Nama Barang', Icons.inventory_2_outlined, wajib: true),
            _pilihan('Kategori *', Icons.category_outlined, _kategori, _kategoriTerpilih, (v) => _kategoriTerpilih = v),
            Isian(_isian['tipe_barang']!, 'Tipe (mis. CO2, Powder)', Icons.label_outline),
            Isian(_isian['merek_barang']!, 'Merek', Icons.sell_outlined),
            Isian(_isian['ukuran_barang']!, 'Ukuran', Icons.straighten),
            Isian(_isian['berat_barang']!, 'Berat (kg)', Icons.scale_outlined,
                keyboard: const TextInputType.numberWithOptions(decimal: true)),
            Isian(_isian['lokasi']!, 'Lokasi Penempatan', Icons.place_outlined),
            _pilihan('Kondisi', Icons.health_and_safety_outlined, _kondisi, _kondisiTerpilih, (v) => _kondisiTerpilih = v),
            if (!_ubah)
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Text('Nomor identifikasi dan QR code dibuat otomatis setelah disimpan.',
                    style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
              ),
            TombolSimpan(loading: _loading, onPressed: _simpan, label: _ubah ? 'Simpan Perubahan' : 'Tambah & Buat QR'),
          ],
        ),
      ),
    );
  }
}
