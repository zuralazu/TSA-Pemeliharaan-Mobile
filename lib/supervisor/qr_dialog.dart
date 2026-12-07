import 'package:flutter/material.dart';
import 'package:tunassiakanugrah/core/theme.dart';
import 'package:flutter/cupertino.dart';
import 'package:url_launcher/url_launcher.dart';

/// Menampilkan QR barang; tombol "Buka" membuka gambar PNG di browser
/// untuk diunduh, dibagikan, atau dicetak.
Future<void> tampilkanQr(
  BuildContext context, {
  required String nomor,
  String? url,
}) {
  return showDialog(
    context: context,
    builder: (context) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: const Text('QR Code Barang'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (url != null)
            Image.network(
              url,
              width: 220,
              height: 220,
              errorBuilder: (_, __, ___) =>
                  const Icon(Icons.broken_image_outlined, size: 80),
            )
          else
            const Icon(Icons.qr_code_2, size: 120),
          const SizedBox(height: 12),
          SelectableText(
            nomor,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text(
            'Cetak dan tempel QR ini pada alat.',
            style: TextStyle(color: Warna.teksSekunder, fontSize: 12),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Tutup'),
        ),
        if (url != null)
          FilledButton.icon(
            icon: const Icon(Icons.download_rounded),
            label: const Text('Buka / Unduh'),
            onPressed: () =>
                launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication),
          ),
      ],
    ),
  );
}

/// Menampilkan QR setiap unit barang; geser untuk melihat unit berikutnya.
/// [qrCodes] berisi map `nomor_identifikasi` dan `qr_code_url` dari backend.
Future<void> tampilkanDaftarQr(BuildContext context, List<dynamic> qrCodes) {
  if (qrCodes.length == 1) {
    final qr = qrCodes.first as Map<String, dynamic>;
    return tampilkanQr(
      context,
      nomor: qr['nomor_identifikasi'],
      url: qr['qr_code_url'],
    );
  }
  return showDialog(
    context: context,
    builder: (context) => _DaftarQrDialog(qrCodes.cast<Map<String, dynamic>>()),
  );
}

class _DaftarQrDialog extends StatefulWidget {
  final List<Map<String, dynamic>> qrCodes;

  const _DaftarQrDialog(this.qrCodes);

  @override
  State<_DaftarQrDialog> createState() => _DaftarQrDialogState();
}

class _DaftarQrDialogState extends State<_DaftarQrDialog> {
  int _indeks = 0;

  @override
  Widget build(BuildContext context) {
    final qr = widget.qrCodes[_indeks];
    final String? url = qr['qr_code_url'];
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Text('QR Unit ${_indeks + 1} dari ${widget.qrCodes.length}'),
      content: SizedBox(
        width: 260,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              height: 220,
              child: PageView.builder(
                itemCount: widget.qrCodes.length,
                onPageChanged: (i) => setState(() => _indeks = i),
                itemBuilder: (_, i) {
                  final String? u = widget.qrCodes[i]['qr_code_url'];
                  return u == null
                      ? const Icon(Icons.qr_code_2, size: 120)
                      : Image.network(
                          u,
                          errorBuilder: (_, __, ___) =>
                              const Icon(Icons.broken_image_outlined, size: 80),
                        );
                },
              ),
            ),
            const SizedBox(height: 12),
            SelectableText(
              qr['nomor_identifikasi'] ?? '-',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text(
              'Geser untuk unit lain. Tempel tiap QR pada unitnya.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Warna.teksSekunder, fontSize: 12),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Tutup'),
        ),
        if (url != null)
          FilledButton.icon(
            icon: const Icon(Icons.download_rounded),
            label: const Text('Buka / Unduh'),
            onPressed: () =>
                launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication),
          ),
      ],
    );
  }
}
