import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:tunassiakanugrah/core/api.dart';
import 'package:tunassiakanugrah/core/motion.dart';
import 'package:tunassiakanugrah/core/theme.dart';

/// Komponen kecil yang dipakai bersama halaman supervisor umum.

void showPesan(BuildContext context, String pesan, {bool error = false}) {
  if (error) {
    HapticFeedback.heavyImpact();
  } else {
    HapticFeedback.lightImpact();
  }
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              error
                  ? CupertinoIcons.exclamationmark_circle_fill
                  : CupertinoIcons.checkmark_circle_fill,
              color: error ? Warna.merah : Warna.hijau,
            ),
            const SizedBox(width: 10),
            Expanded(child: Text(pesan)),
          ],
        ),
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

/// Dialog konfirmasi ala iOS; [aksi] ditampilkan merah (destruktif).
Future<bool> konfirmasi(
  BuildContext context,
  String judul,
  String pesan, {
  String aksi = 'Hapus',
}) async {
  final ya = await showCupertinoDialog<bool>(
    context: context,
    barrierDismissible: true,
    builder: (context) => CupertinoAlertDialog(
      title: Text(judul),
      content: Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Text(pesan),
      ),
      actions: [
        CupertinoDialogAction(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Batal'),
        ),
        CupertinoDialogAction(
          isDestructiveAction: true,
          onPressed: () => Navigator.pop(context, true),
          child: Text(aksi),
        ),
      ],
    ),
  );
  return ya == true;
}

/// Dekorasi isian; gaya (latar abu, tanpa garis) datang dari tema.
InputDecoration dekorasiInput(String label, IconData icon) =>
    InputDecoration(labelText: label, prefixIcon: Icon(icon, size: 20));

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
    padding: const EdgeInsets.only(bottom: 12),
    child: TextFormField(
      controller: controller,
      obscureText: rahasia,
      keyboardType: keyboard,
      style: Teks.isi,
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
  final Color warna;

  const TombolSimpan({
    super.key,
    required this.loading,
    required this.onPressed,
    this.label = 'Simpan',
    this.warna = Warna.aksen,
  });

  @override
  Widget build(BuildContext context) => Tekan(
    onTap: loading ? null : onPressed,
    child: AnimatedContainer(
      duration: Gerak.cepat,
      height: 54,
      width: double.infinity,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: loading ? warna.withValues(alpha: 0.6) : warna,
        borderRadius: BorderRadius.circular(Ukuran.radiusTombol),
        boxShadow: [
          BoxShadow(
            color: warna.withValues(alpha: 0.3),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: AnimatedSwitcher(
        duration: Gerak.cepat,
        child: loading
            ? const CupertinoActivityIndicator(color: Colors.white)
            : Text(
                label,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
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
    padding: const EdgeInsets.symmetric(horizontal: 40),
    children: [
      const SizedBox(height: 100),
      Muncul(
        child: Column(
          children: [
            IkonKotak(icon, warna: Warna.teksSekunder, ukuran: 72),
            const SizedBox(height: 16),
            Text(
              pesan,
              textAlign: TextAlign.center,
              style: Teks.keterangan.copyWith(fontSize: 15),
            ),
            if (onRetry != null) ...[
              const SizedBox(height: 8),
              CupertinoButton(
                onPressed: onRetry,
                child: const Text('Muat ulang'),
              ),
            ],
          ],
        ),
      ),
    ],
  );
}

/// Baris label–nilai dalam grup kartu, seperti daftar pengaturan iOS.
class BarisInfo extends StatelessWidget {
  final String label;
  final String nilai;
  final bool garis;

  const BarisInfo(this.label, this.nilai, {super.key, this.garis = true});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(vertical: 12),
    decoration: BoxDecoration(
      border: garis
          ? const Border(bottom: BorderSide(color: Warna.garis, width: 0.6))
          : null,
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 130,
          child: Text(label, style: Teks.keterangan.copyWith(fontSize: 14)),
        ),
        Expanded(
          child: Text(
            nilai,
            textAlign: TextAlign.right,
            style: Teks.isi.copyWith(fontWeight: FontWeight.w600),
          ),
        ),
      ],
    ),
  );
}
