// lib/utama/shop_webview_halaman.dart
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:tunassiakanugrah/core/theme.dart';
import 'package:tunassiakanugrah/core/ui.dart';
import 'package:webview_flutter/webview_flutter.dart';

/// Toko online TSA di dalam aplikasi. Tombol kembali menavigasi riwayat
/// halaman web dulu sebelum menutup layar.
class ShopWebViewHalaman extends StatefulWidget {
  final String url;
  final String title;

  const ShopWebViewHalaman({super.key, this.url = 'https://tunassiakanugrah.com', this.title = 'Shop'});

  @override
  State<ShopWebViewHalaman> createState() => _ShopWebViewHalamanState();
}

class _ShopWebViewHalamanState extends State<ShopWebViewHalaman> {
  late final WebViewController _controller;
  double _progress = 0;
  bool _isLoading = true;
  bool _gagalMemuat = false;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onProgress: (p) => mounted ? setState(() => _progress = p / 100) : null,
          onPageStarted: (_) => mounted
              ? setState(() {
                  _isLoading = true;
                  _gagalMemuat = false;
                })
              : null,
          onPageFinished: (_) => mounted ? setState(() => _isLoading = false) : null,
          onWebResourceError: (e) {
            // Hanya kegagalan halaman utama yang menampilkan layar error.
            if (e.isForMainFrame == false || !mounted) return;
            setState(() {
              _isLoading = false;
              _gagalMemuat = true;
            });
          },
        ),
      )
      ..loadRequest(Uri.parse(widget.url));
  }

  Future<void> _kembali() async {
    if (await _controller.canGoBack()) {
      await _controller.goBack();
    } else if (mounted) {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _kembali();
      },
      child: Scaffold(
        backgroundColor: Warna.kartu,
        appBar: AppBar(
          backgroundColor: Warna.kartu,
          title: Text(widget.title),
          leading: CupertinoButton(
            padding: EdgeInsets.zero,
            onPressed: _kembali,
            child: const Icon(CupertinoIcons.back, size: 26),
          ),
          actions: [
            CupertinoButton(onPressed: () => _controller.reload(), child: const Icon(CupertinoIcons.refresh, size: 22)),
          ],
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(2),
            child: AnimatedOpacity(
              duration: const Duration(milliseconds: 250),
              opacity: _isLoading && !_gagalMemuat ? 1 : 0,
              child: LinearProgressIndicator(
                value: _progress == 0 ? null : _progress,
                minHeight: 2,
                backgroundColor: Colors.transparent,
                color: Warna.aksen,
              ),
            ),
          ),
        ),
        body: _gagalMemuat
            ? KeadaanKosong(
                icon: CupertinoIcons.wifi_slash,
                pesan: 'Gagal memuat halaman. Periksa koneksi internet kamu, lalu coba lagi.',
                onRetry: () {
                  setState(() => _gagalMemuat = false);
                  _controller.reload();
                },
              )
            : WebViewWidget(controller: _controller),
      ),
    );
  }
}
