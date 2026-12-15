import 'dart:ui';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:tunassiakanugrah/core/motion.dart';
import 'package:tunassiakanugrah/core/theme.dart';

/// Lapisan di atas kamera: area gelap dengan lubang bingkai, sudut bingkai
/// yang berdenyut, garis pindai, serta tombol kaca (tutup, flash, galeri,
/// ganti kamera). Bingkai berubah hijau saat [terdeteksi].
class QrScannerOverlay extends StatelessWidget {
  final Animation<double> animation;
  final bool isFlashOn;
  final bool terdeteksi;
  final VoidCallback onClose;
  final VoidCallback onToggleFlash;
  final VoidCallback onSwitchCamera;
  final VoidCallback onPickGallery;

  const QrScannerOverlay({
    super.key,
    required this.animation,
    required this.isFlashOn,
    required this.onClose,
    required this.onToggleFlash,
    required this.onSwitchCamera,
    required this.onPickGallery,
    this.terdeteksi = false,
  });

  static const _sisi = 260.0;

  @override
  Widget build(BuildContext context) {
    final warnaBingkai = terdeteksi ? Warna.hijau : Colors.white;
    return Stack(
      children: [
        // Area gelap dengan lubang di tengah.
        Positioned.fill(
          child: CustomPaint(painter: _LubangPainter(sisi: _sisi)),
        ),

        // Bingkai, sudut berdenyut, dan garis pindai.
        Center(
          child: AnimatedBuilder(
            animation: animation,
            builder: (context, _) {
              final denyut = terdeteksi
                  ? 1.0
                  : 1 + 0.025 * Curves.easeInOut.transform(animation.value);
              return Transform.scale(
                scale: denyut,
                child: SizedBox(
                  width: _sisi,
                  height: _sisi,
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: CustomPaint(
                          painter: _SudutPainter(warna: warnaBingkai),
                        ),
                      ),
                      if (!terdeteksi)
                        Positioned(
                          left: 18,
                          right: 18,
                          top: 12 + (_sisi - 30) * animation.value,
                          child: Container(
                            height: 3,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(2),
                              gradient: LinearGradient(
                                colors: [
                                  Warna.aksen.withValues(alpha: 0),
                                  Warna.aksen,
                                  Warna.aksen.withValues(alpha: 0),
                                ],
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Warna.aksen.withValues(alpha: 0.6),
                                  blurRadius: 12,
                                ),
                              ],
                            ),
                          ),
                        ),
                      if (terdeteksi)
                        const Center(
                          child: Icon(
                            CupertinoIcons.checkmark_circle_fill,
                            color: Warna.hijau,
                            size: 64,
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),

        // Atas: tutup, judul, flash.
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                _TombolKaca(ikon: CupertinoIcons.xmark, onTap: onClose),
                const Expanded(
                  child: Text(
                    'Scan QR Alat',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                _TombolKaca(
                  ikon: isFlashOn
                      ? CupertinoIcons.bolt_fill
                      : CupertinoIcons.bolt_slash,
                  aktif: isFlashOn,
                  onTap: onToggleFlash,
                ),
              ],
            ),
          ),
        ),

        // Bawah: petunjuk dan aksi.
        Align(
          alignment: Alignment.bottomCenter,
          child: SafeArea(
            minimum: const EdgeInsets.only(bottom: 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedSwitcher(
                  duration: Gerak.sedang,
                  child: Text(
                    terdeteksi
                        ? 'QR terbaca, memeriksa alat…'
                        : 'Arahkan kamera ke QR pada alat',
                    key: ValueKey(terdeteksi),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _TombolKaca(
                      ikon: CupertinoIcons.photo_on_rectangle,
                      label: 'Galeri',
                      onTap: onPickGallery,
                    ),
                    const SizedBox(width: 16),
                    _TombolKaca(
                      ikon: CupertinoIcons.camera_rotate,
                      label: 'Ganti Kamera',
                      onTap: onSwitchCamera,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _TombolKaca extends StatelessWidget {
  final IconData ikon;
  final String? label;
  final bool aktif;
  final VoidCallback onTap;

  const _TombolKaca({
    required this.ikon,
    required this.onTap,
    this.label,
    this.aktif = false,
  });

  @override
  Widget build(BuildContext context) {
    return Tekan(
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: AnimatedContainer(
            duration: Gerak.cepat,
            height: 48,
            padding: EdgeInsets.symmetric(horizontal: label == null ? 0 : 18),
            width: label == null ? 48 : null,
            decoration: BoxDecoration(
              color: aktif
                  ? Colors.white.withValues(alpha: 0.9)
                  : Colors.white.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(ikon, color: aktif ? Warna.teks : Colors.white, size: 22),
                if (label != null) ...[
                  const SizedBox(width: 8),
                  Text(
                    label!,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Latar gelap transparan dengan lubang persegi membulat di tengah.
class _LubangPainter extends CustomPainter {
  final double sisi;

  _LubangPainter({required this.sisi});

  @override
  void paint(Canvas canvas, Size size) {
    final lubang = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: size.center(Offset.zero),
        width: sisi,
        height: sisi,
      ),
      const Radius.circular(28),
    );
    final path = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(Offset.zero & size)
      ..addRRect(lubang);
    canvas.drawPath(
      path,
      Paint()..color = Colors.black.withValues(alpha: 0.55),
    );
  }

  @override
  bool shouldRepaint(covariant _LubangPainter old) => old.sisi != sisi;
}

/// Empat sudut bingkai pindai.
class _SudutPainter extends CustomPainter {
  final Color warna;

  _SudutPainter({required this.warna});

  @override
  void paint(Canvas canvas, Size size) {
    const p = 36.0;
    const r = 28.0;
    final paint = Paint()
      ..color = warna
      ..strokeWidth = 5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final w = size.width, h = size.height;
    // Kiri atas
    canvas.drawPath(
      Path()
        ..moveTo(0, p)
        ..lineTo(0, r)
        ..arcToPoint(const Offset(r, 0), radius: const Radius.circular(r))
        ..lineTo(p, 0),
      paint,
    );
    // Kanan atas
    canvas.drawPath(
      Path()
        ..moveTo(w - p, 0)
        ..lineTo(w - r, 0)
        ..arcToPoint(Offset(w, r), radius: const Radius.circular(r))
        ..lineTo(w, p),
      paint,
    );
    // Kanan bawah
    canvas.drawPath(
      Path()
        ..moveTo(w, h - p)
        ..lineTo(w, h - r)
        ..arcToPoint(Offset(w - r, h), radius: const Radius.circular(r))
        ..lineTo(w - p, h),
      paint,
    );
    // Kiri bawah
    canvas.drawPath(
      Path()
        ..moveTo(p, h)
        ..lineTo(r, h)
        ..arcToPoint(Offset(0, h - r), radius: const Radius.circular(r))
        ..lineTo(0, h - p),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _SudutPainter old) => old.warna != warna;
}
