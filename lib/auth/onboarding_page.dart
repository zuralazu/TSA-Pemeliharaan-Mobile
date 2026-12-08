import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:tunassiakanugrah/core/motion.dart';
import 'package:tunassiakanugrah/core/theme.dart';
import 'package:tunassiakanugrah/core/ui.dart';

/// Layar awal setelah intro: pilih daftar perusahaan atau login.
class OnboardingPage extends StatelessWidget {
  const OnboardingPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
          child: Column(
            children: [
              const Spacer(),
              Muncul(
                child: Container(
                  width: 120,
                  height: 120,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFFFF6B5E), Warna.merah],
                    ),
                    borderRadius: BorderRadius.circular(36),
                    boxShadow: [
                      BoxShadow(
                        color: Warna.merah.withValues(alpha: 0.35),
                        blurRadius: 30,
                        offset: const Offset(0, 14),
                      ),
                    ],
                  ),
                  child: const Icon(CupertinoIcons.flame_fill, size: 64, color: Colors.white),
                ),
              ),
              const SizedBox(height: 28),
              const Muncul(urutan: 1, child: Text('APK Tracker', style: Teks.judulBesar)),
              const SizedBox(height: 10),
              const Muncul(
                urutan: 2,
                child: Text(
                  'Pantau kesiapan APAR dan Hydrant perusahaan dalam satu aplikasi.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontFamily: 'PlusJakartaSans', fontSize: 16, height: 1.5, color: Warna.teksSekunder),
                ),
              ),
              const Spacer(),
              Muncul(
                urutan: 3,
                child: TombolSimpan(
                  key: const Key('return-register'),
                  loading: false,
                  label: 'Register',
                  onPressed: () => Navigator.pushNamed(context, '/register'),
                ),
              ),
              const SizedBox(height: 12),
              Muncul(
                urutan: 4,
                child: TombolSekunder(
                  key: const Key('return-login'),
                  label: 'Login',
                  onPressed: () => Navigator.pushNamed(context, '/login'),
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Daftar untuk perusahaan baru · Login untuk akun yang sudah ada',
                textAlign: TextAlign.center,
                style: Teks.keterangan,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
