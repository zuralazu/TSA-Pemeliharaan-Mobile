import 'package:flutter/material.dart';
import 'package:tunassiakanugrah/core/api.dart';

/// Komponen kecil yang dipakai bersama halaman supervisor umum.

void showPesan(BuildContext context, String pesan, {bool error = false}) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(pesan),
      backgroundColor: error ? Colors.red.shade600 : Colors.green.shade600,
      behavior: SnackBarBehavior.floating,
    ),
  );
}

/// Jalankan [aksi] dan tampilkan pesan galat API bila gagal; mengembalikan
/// hasilnya atau null.
Future<T?> jalankan<T>(BuildContext context, Future<T> Function() aksi) async {
  try {
    return await aksi();
  } on ApiException catch (e) {
    if (context.mounted) showPesan(context, e.message, error: true);
  } catch (_) {
    if (context.mounted) {
      showPesan(context, 'Tidak dapat terhubung ke server.', error: true);
    }
  }
  return null;
}

Future<bool> konfirmasi(
  BuildContext context,
  String judul,
  String pesan, {
  String aksi = 'Hapus',
}) async {
  final ya = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Text(judul),
      content: Text(pesan),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Batal'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: Colors.red),
          onPressed: () => Navigator.pop(context, true),
          child: Text(aksi),
        ),
      ],
    ),
  );
  return ya == true;
}

InputDecoration dekorasiInput(String label, IconData icon) => InputDecoration(
  labelText: label,
  prefixIcon: Icon(icon),
  filled: true,
  fillColor: Colors.white,
  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
  enabledBorder: OutlineInputBorder(
    borderRadius: BorderRadius.circular(14),
    borderSide: BorderSide(color: Colors.grey.shade300),
  ),
);

class Isian extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final IconData icon;
  final bool wajib;
  final bool rahasia;
  final TextInputType? keyboard;

  const Isian(
    this.controller,
    this.label,
    this.icon, {
    super.key,
    this.wajib = false,
    this.rahasia = false,
    this.keyboard,
  });

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: TextFormField(
      controller: controller,
      obscureText: rahasia,
      keyboardType: keyboard,
      decoration: dekorasiInput(wajib ? '$label *' : label, icon),
      validator: wajib
          ? (v) => (v == null || v.trim().isEmpty) ? '$label wajib diisi' : null
          : null,
    ),
  );
}

class TombolSimpan extends StatelessWidget {
  final bool loading;
  final VoidCallback onPressed;
  final String label;

  const TombolSimpan({
    super.key,
    required this.loading,
    required this.onPressed,
    this.label = 'Simpan',
  });

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    height: 52,
    child: FilledButton(
      style: FilledButton.styleFrom(
        backgroundColor: Colors.blue.shade700,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      onPressed: loading ? null : onPressed,
      child: loading
          ? const SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Colors.white,
              ),
            )
          : Text(
              label,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
    ),
  );
}

/// Tampilan kosong / galat dengan tombol muat ulang.
class KeadaanKosong extends StatelessWidget {
  final IconData icon;
  final String pesan;
  final VoidCallback? onRetry;

  const KeadaanKosong({
    super.key,
    required this.icon,
    required this.pesan,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) => ListView(
    children: [
      const SizedBox(height: 120),
      Icon(icon, size: 64, color: Colors.grey.shade400),
      const SizedBox(height: 12),
      Text(
        pesan,
        textAlign: TextAlign.center,
        style: TextStyle(color: Colors.grey.shade600),
      ),
      if (onRetry != null)
        Center(
          child: TextButton(
            onPressed: onRetry,
            child: const Text('Muat ulang'),
          ),
        ),
    ],
  );
}
