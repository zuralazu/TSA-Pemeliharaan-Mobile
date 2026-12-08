import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lottie/lottie.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tunassiakanugrah/core/motion.dart';
import 'package:tunassiakanugrah/core/theme.dart';
import 'package:tunassiakanugrah/core/ui.dart';

/// Perkenalan saat aplikasi pertama dibuka. Selesai atau dilewati, tanda
/// `intro_seen` disimpan supaya tidak muncul lagi.
class IntroOnboardingPage extends StatefulWidget {
  const IntroOnboardingPage({super.key});

  @override
  State<IntroOnboardingPage> createState() => _IntroOnboardingPageState();
}

class _IntroOnboardingPageState extends State<IntroOnboardingPage> {
  static const _pages = [
    _IntroContent(
      title: 'Selamat datang di APK Tracker',
      description: 'Cara mudah menjaga alat proteksi kebakaran selalu siap digunakan.',
      icon: CupertinoIcons.flame_fill,
      warna: Warna.merah,
    ),
    _IntroContent(
      title: 'Kelola APAR dan Hydrant',
      description: 'Lihat aset, lokasi, dan status setiap unit dalam satu daftar.',
      icon: CupertinoIcons.cube_box_fill,
      warna: Warna.oranye,
    ),
    _IntroContent(
      title: 'Inspeksi dengan QR',
      description: 'Pindai QR pada alat untuk membuka data dan form pemeriksaannya.',
      icon: CupertinoIcons.qrcode_viewfinder,
      warna: Warna.aksen,
    ),
    _IntroContent(
      title: 'Catat setiap pemeriksaan',
      description: 'Riwayat inspeksi tersimpan dan divalidasi supervisor perusahaan.',
      icon: CupertinoIcons.checkmark_seal_fill,
      warna: Warna.hijau,
    ),
  ];

  final _controller = PageController();
  int _pageIndex = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _finish(String route) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('intro_seen', true);
    if (!mounted) return;
    Navigator.pushReplacementNamed(context, route);
  }

  void _next() => _controller.nextPage(duration: Gerak.lambat, curve: Gerak.kurva);

  @override
  Widget build(BuildContext context) {
    final isLastPage = _pageIndex == _pages.length - 1;
    final warna = _pages[_pageIndex].warna;

    return Scaffold(
      body: AnimatedContainer(
        duration: Gerak.lambat,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Warna.lembut(warna), Warna.latar, Warna.latar],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              Align(
                alignment: Alignment.centerRight,
                child: CupertinoButton(onPressed: () => _finish('/entry'), child: const Text('Lewati')),
              ),
              Expanded(
                child: PageView.builder(
                  key: const Key('intro-pages'),
                  controller: _controller,
                  itemCount: _pages.length,
                  onPageChanged: (index) {
                    HapticFeedback.selectionClick();
                    setState(() => _pageIndex = index);
                  },
                  itemBuilder: (context, index) {
                    final page = _pages[index];
                    return AnimatedBuilder(
                      animation: _controller,
                      builder: (context, child) {
                        // Efek parallax: ilustrasi mengecil dan memudar saat digeser.
                        final posisi = _controller.hasClients && _controller.position.haveDimensions
                            ? (_controller.page ?? 0) - index
                            : 0.0;
                        final t = (1 - posisi.abs()).clamp(0.0, 1.0);
                        return Opacity(
                          opacity: 0.3 + 0.7 * t,
                          child: Transform.scale(scale: 0.85 + 0.15 * t, child: child),
                        );
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 28),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            SizedBox(
                              height: 280,
                              child: Stack(
                                alignment: Alignment.center,
                                children: [
                                  if (index == 0)
                                    Lottie.asset('assets/animations/onboarding_scan.json', fit: BoxFit.contain),
                                  _Ilustrasi(icon: page.icon, warna: page.warna),
                                ],
                              ),
                            ),
                            const SizedBox(height: 28),
                            Text(page.title, textAlign: TextAlign.center, style: Teks.judul.copyWith(fontSize: 26)),
                            const SizedBox(height: 12),
                            Text(
                              page.description,
                              textAlign: TextAlign.center,
                              style: Teks.isi.copyWith(color: Warna.teksSekunder, height: 1.5),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  _pages.length,
                  (index) => AnimatedContainer(
                    duration: Gerak.sedang,
                    curve: Gerak.kurva,
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    width: index == _pageIndex ? 24 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: index == _pageIndex ? warna : Warna.teksTersier,
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 22, 24, 24),
                child: AnimatedSwitcher(
                  duration: Gerak.sedang,
                  child: isLastPage
                      ? Column(
                          key: const ValueKey('akhir'),
                          children: [
                            TombolSimpan(
                              key: const Key('intro-register'),
                              loading: false,
                              label: 'Register',
                              onPressed: () => _finish('/register'),
                            ),
                            const SizedBox(height: 10),
                            TombolSekunder(
                              key: const Key('intro-login'),
                              label: 'Login',
                              onPressed: () => _finish('/login'),
                            ),
                          ],
                        )
                      : TombolSimpan(
                          key: const ValueKey('lanjut'),
                          loading: false,
                          label: 'Lanjutkan',
                          warna: warna,
                          onPressed: _next,
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _IntroContent {
  const _IntroContent({required this.title, required this.description, required this.icon, required this.warna});

  final String title;
  final String description;
  final IconData icon;
  final Color warna;
}

class _Ilustrasi extends StatelessWidget {
  const _Ilustrasi({required this.icon, required this.warna});

  final IconData icon;
  final Color warna;

  @override
  Widget build(BuildContext context) => Container(
    width: 168,
    height: 168,
    decoration: BoxDecoration(
      color: Warna.kartu,
      borderRadius: BorderRadius.circular(48),
      boxShadow: [BoxShadow(color: warna.withValues(alpha: 0.25), blurRadius: 40, offset: const Offset(0, 18))],
    ),
    child: Center(
      child: Container(
        width: 104,
        height: 104,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [warna.withValues(alpha: 0.75), warna],
          ),
          borderRadius: BorderRadius.circular(32),
        ),
        child: Icon(icon, size: 56, color: Colors.white),
      ),
    ),
  );
}
