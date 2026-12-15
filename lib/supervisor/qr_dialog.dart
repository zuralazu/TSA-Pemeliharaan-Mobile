import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:tunassiakanugrah/core/motion.dart';
import 'package:tunassiakanugrah/core/theme.dart';
import 'package:tunassiakanugrah/core/ui.dart';
import 'package:url_launcher/url_launcher.dart';

/// Menampilkan QR satu barang; tombol "Buka / Unduh" membuka PNG di browser
/// untuk diunduh, dibagikan, atau dicetak.
Future<void> tampilkanQr(BuildContext context, {required String nomor, String? url}) =>
    tampilkanDaftarQr(context, [
      {'nomor_identifikasi': nomor, 'qr_code_url': url},
    ]);

/// Menampilkan QR setiap unit barang dalam lembar bawah; geser untuk unit
/// berikutnya. [qrCodes] berisi map `nomor_identifikasi` dan `qr_code_url`.
Future<void> tampilkanDaftarQr(BuildContext context, List<dynamic> qrCodes) => showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => _LembarQr(qrCodes.cast<Map<String, dynamic>>()),
    );

class _LembarQr extends StatefulWidget {
  final List<Map<String, dynamic>> qrCodes;

  const _LembarQr(this.qrCodes);

  @override
  State<_LembarQr> createState() => _LembarQrState();
}

class _LembarQrState extends State<_LembarQr> {
  int _indeks = 0;

  @override
  Widget build(BuildContext context) {
    final jumlah = widget.qrCodes.length;
    final qr = widget.qrCodes[_indeks];
    final String nomor = qr['nomor_identifikasi'] ?? '-';
    final String? url = qr['qr_code_url'];

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(Ukuran.tepi, 0, Ukuran.tepi, Ukuran.tepi),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(jumlah == 1 ? 'QR Code Alat' : 'QR Unit ${_indeks + 1} dari $jumlah', style: Teks.subjudul),
            const SizedBox(height: 4),
            Text(
              jumlah == 1 ? 'Cetak dan tempel QR ini pada alat.' : 'Geser untuk unit lain. Tempel tiap QR pada unitnya.',
              textAlign: TextAlign.center,
              style: Teks.keterangan,
            ),
            const SizedBox(height: 20),
            SizedBox(
              height: 250,
              child: PageView.builder(
                itemCount: jumlah,
                onPageChanged: (i) {
                  HapticFeedback.selectionClick();
                  setState(() => _indeks = i);
                },
                itemBuilder: (_, i) {
                  final String? u = widget.qrCodes[i]['qr_code_url'];
                  return Center(
                    child: Container(
                      width: 250,
                      height: 250,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: Warna.garis),
                        boxShadow: bayanganKartu,
                      ),
                      child: u == null
                          ? const Icon(CupertinoIcons.qrcode, size: 120, color: Warna.teksSekunder)
                          : Image.network(
                              u,
                              loadingBuilder: (_, child, p) => p == null ? child : const Memuat(),
                              errorBuilder: (_, __, ___) =>
                                  const Icon(CupertinoIcons.exclamationmark_triangle, size: 60, color: Warna.oranye),
                            ),
                    ),
                  );
                },
              ),
            ),
            if (jumlah > 1) ...[
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < jumlah && i < 12; i++)
                    AnimatedContainer(
                      duration: Gerak.sedang,
                      curve: Gerak.kurva,
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      width: i == _indeks ? 18 : 7,
                      height: 7,
                      decoration: BoxDecoration(
                        color: i == _indeks ? Warna.aksen : Warna.teksTersier,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                ],
              ),
            ],
            const SizedBox(height: 16),
            Tekan(
              onTap: () {
                Clipboard.setData(ClipboardData(text: nomor));
                showPesan(context, 'Nomor QR disalin');
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(color: Warna.isian, borderRadius: BorderRadius.circular(12)),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(nomor, style: Teks.isi.copyWith(fontWeight: FontWeight.w700)),
                    const SizedBox(width: 8),
                    const Icon(CupertinoIcons.doc_on_doc, size: 16, color: Warna.teksSekunder),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            if (url != null)
              TombolSimpan(
                loading: false,
                label: 'Buka / Unduh QR',
                onPressed: () => launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication),
              ),
            CupertinoButton(onPressed: () => Navigator.pop(context), child: const Text('Tutup')),
          ],
        ),
      ),
    );
  }
}
