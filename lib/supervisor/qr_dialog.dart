import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

/// Menampilkan QR barang; tombol "Buka" membuka gambar PNG di browser
/// untuk diunduh, dibagikan, atau dicetak.
Future<void> tampilkanQr(BuildContext context, {required String nomor, String? url}) {
  return showDialog(
    context: context,
    builder: (context) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: const Text('QR Code Barang'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (url != null)
            Image.network(url, width: 220, height: 220,
                errorBuilder: (_, __, ___) => const Icon(Icons.broken_image_outlined, size: 80))
          else
            const Icon(Icons.qr_code_2, size: 120),
          const SizedBox(height: 12),
          SelectableText(nomor, style: const TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          Text('Cetak dan tempel QR ini pada alat.', style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Tutup')),
        if (url != null)
          FilledButton.icon(
            icon: const Icon(Icons.download_rounded),
            label: const Text('Buka / Unduh'),
            onPressed: () => launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication),
          ),
      ],
    ),
  );
}
