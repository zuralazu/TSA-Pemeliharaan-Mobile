import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

class FotoFullscreenViewer extends StatelessWidget {
  final String url;

  const FotoFullscreenViewer({super.key, required this.url});

  /// Helper untuk membuka viewer dari halaman mana saja.
  static void show(BuildContext context, String url) {
    Navigator.of(context).push(
      PageRouteBuilder(
        opaque: false,
        barrierColor: Colors.black87,
        pageBuilder: (_, __, ___) => FotoFullscreenViewer(url: url),
        transitionsBuilder: (_, anim, __, child) => FadeTransition(opacity: anim, child: child),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          Center(
            child: InteractiveViewer(
              minScale: 0.8,
              maxScale: 4,
              child: Image.network(
                url,
                fit: BoxFit.contain,
                errorBuilder: (_, __, ___) => const Icon(CupertinoIcons.photo, color: Colors.white54, size: 48),
                loadingBuilder: (context, child, progress) {
                  if (progress == null) return child;
                  return const Center(child: CupertinoActivityIndicator(color: Colors.white, radius: 14));
                },
              ),
            ),
          ),
          Positioned(
            top: 8,
            right: 8,
            child: SafeArea(
              child: CupertinoButton(
                padding: const EdgeInsets.all(8),
                onPressed: () => Navigator.of(context).pop(),
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.18), shape: BoxShape.circle),
                  child: const Icon(CupertinoIcons.xmark, color: Colors.white, size: 20),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
