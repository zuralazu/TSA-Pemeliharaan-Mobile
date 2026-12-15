import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:tunassiakanugrah/core/theme.dart';

/// Dialog peringatan bergaya iOS untuk hasil scan yang gagal.
class InfoDialog {
  const InfoDialog._();

  static Future<void> _tampil(
    BuildContext context, {
    required IconData ikon,
    required String judul,
    required String pesan,
    String tombol = 'Mengerti',
    VoidCallback? onButtonPressed,
  }) {
    HapticFeedback.heavyImpact();
    return showCupertinoDialog<void>(
      context: context,
      builder: (c) => CupertinoAlertDialog(
        title: Column(
          children: [
            Icon(ikon, color: Warna.merah, size: 40),
            const SizedBox(height: 8),
            Text(judul),
          ],
        ),
        content: Padding(padding: const EdgeInsets.only(top: 4), child: Text(pesan)),
        actions: [
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () {
              Navigator.pop(c);
              onButtonPressed?.call();
            },
            child: Text(tombol),
          ),
        ],
      ),
    );
  }

  /// Dialog error umum.
  static Future<void> showError(
    BuildContext context,
    String message, {
    String buttonLabel = 'Mengerti',
    VoidCallback? onButtonPressed,
  }) => _tampil(
    context,
    ikon: CupertinoIcons.exclamationmark_triangle_fill,
    judul: 'Tidak bisa dilanjutkan',
    pesan: message,
    tombol: buttonLabel,
    onButtonPressed: onButtonPressed,
  );

  /// Dialog akses ditolak.
  static Future<void> showAccessDenied(BuildContext context, String message, {VoidCallback? onButtonPressed}) =>
      _tampil(
        context,
        ikon: CupertinoIcons.lock_fill,
        judul: 'Akses ditolak',
        pesan: message,
        onButtonPressed: onButtonPressed,
      );
}
