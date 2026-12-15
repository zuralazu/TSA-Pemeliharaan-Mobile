import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Warna aplikasi, mengikuti palet sistem iOS: latar abu sangat terang,
/// kartu putih, satu warna aksen biru, dan warna status yang lembut.
abstract final class Warna {
  static const latar = Color(0xFFF2F2F7);
  static const kartu = Color(0xFFFFFFFF);
  static const isian = Color(0xFFEFEFF4);
  static const garis = Color(0xFFE5E5EA);

  static const teks = Color(0xFF1C1C1E);
  static const teksSekunder = Color(0xFF8E8E93);
  static const teksTersier = Color(0xFFC7C7CC);

  static const aksen = Color(0xFF007AFF);
  static const aksenLembut = Color(0xFFE5F0FF);

  static const hijau = Color(0xFF34C759);
  static const oranye = Color(0xFFFF9500);
  static const merah = Color(0xFFFF3B30);
  static const ungu = Color(0xFF5856D6);
  static const teal = Color(0xFF30B0C7);

  /// Warna lembut (latar ikon/badge) untuk warna status [c].
  static Color lembut(Color c) => c.withValues(alpha: 0.12);

  /// Warna kondisi barang: baik = hijau, korosif/perlu cek = oranye, rusak = merah.
  static Color kondisi(String? kondisi) {
    final k = (kondisi ?? '').toLowerCase();
    if (const ['baik', 'bagus', 'good', 'oke', 'ok', 'diterima'].contains(k)) return hijau;
    if (const ['rusak', 'bad', 'ditolak', 'stuck', 'macet'].contains(k)) return merah;
    if (k.isEmpty) return teksSekunder;
    return oranye;
  }
}

/// Jarak dan sudut yang dipakai berulang.
abstract final class Ukuran {
  static const radiusKartu = 20.0;
  static const radiusTombol = 14.0;
  static const tepi = 20.0;
}

/// Gaya teks ala iOS (Large Title, Headline, Footnote, ...).
abstract final class Teks {
  static const _f = 'PlusJakartaSans';

  static const judulBesar = TextStyle(
    fontFamily: _f,
    fontSize: 32,
    fontWeight: FontWeight.w800,
    letterSpacing: -0.8,
    color: Warna.teks,
    height: 1.1,
  );
  static const judul = TextStyle(
    fontFamily: _f,
    fontSize: 22,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.4,
    color: Warna.teks,
  );
  static const subjudul = TextStyle(
    fontFamily: _f,
    fontSize: 17,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.2,
    color: Warna.teks,
  );
  static const isi = TextStyle(
    fontFamily: _f,
    fontSize: 15,
    fontWeight: FontWeight.w500,
    color: Warna.teks,
  );
  static const keterangan = TextStyle(
    fontFamily: _f,
    fontSize: 13,
    fontWeight: FontWeight.w500,
    color: Warna.teksSekunder,
  );
  static const label = TextStyle(
    fontFamily: _f,
    fontSize: 12,
    fontWeight: FontWeight.w700,
    letterSpacing: 0.6,
    color: Warna.teksSekunder,
  );
  static const angka = TextStyle(
    fontFamily: _f,
    fontSize: 34,
    fontWeight: FontWeight.w800,
    letterSpacing: -1,
    color: Warna.teks,
    height: 1,
  );
}

/// Bayangan kartu: sangat halus, seperti kartu iOS.
const bayanganKartu = [
  BoxShadow(color: Color(0x0F000000), blurRadius: 24, offset: Offset(0, 8)),
  BoxShadow(color: Color(0x08000000), blurRadius: 4, offset: Offset(0, 1)),
];

ThemeData temaAplikasi() {
  final skema = ColorScheme.fromSeed(
    seedColor: Warna.aksen,
    primary: Warna.aksen,
    surface: Warna.kartu,
    error: Warna.merah,
  );
  final tombol = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(Ukuran.radiusTombol),
  );
  const teksTombol = TextStyle(
    fontFamily: 'PlusJakartaSans',
    fontSize: 16,
    fontWeight: FontWeight.w700,
  );

  return ThemeData(
    useMaterial3: true,
    fontFamily: 'PlusJakartaSans',
    colorScheme: skema,
    scaffoldBackgroundColor: Warna.latar,
    // Tanpa efek riak (ripple) khas Android; umpan balik tekan memakai Tekan.
    splashFactory: NoSplash.splashFactory,
    highlightColor: Colors.transparent,
    // Transisi geser ala iOS di semua platform, termasuk swipe-back.
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: CupertinoPageTransitionsBuilder(),
        TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
      },
    ),
    // Tombol kembali berbentuk chevron ala iOS.
    actionIconTheme: ActionIconThemeData(
      backButtonIconBuilder: (_) => const Icon(CupertinoIcons.back, size: 26),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Warna.latar,
      surfaceTintColor: Colors.transparent,
      foregroundColor: Warna.aksen,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: true,
      titleTextStyle: Teks.subjudul,
      systemOverlayStyle: SystemUiOverlayStyle.dark,
    ),
    cardTheme: CardThemeData(
      color: Warna.kartu,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Ukuran.radiusKartu),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Warna.isian,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      labelStyle: Teks.keterangan.copyWith(fontSize: 15),
      floatingLabelStyle: Teks.keterangan.copyWith(color: Warna.aksen),
      prefixIconColor: Warna.teksSekunder,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(Ukuran.radiusTombol),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(Ukuran.radiusTombol),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(Ukuran.radiusTombol),
        borderSide: const BorderSide(color: Warna.aksen, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(Ukuran.radiusTombol),
        borderSide: const BorderSide(color: Warna.merah),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(Ukuran.radiusTombol),
        borderSide: const BorderSide(color: Warna.merah, width: 1.5),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: Warna.aksen,
        minimumSize: const Size(64, 54),
        shape: tombol,
        textStyle: teksTombol,
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: Warna.aksen,
        foregroundColor: Colors.white,
        elevation: 0,
        minimumSize: const Size(64, 54),
        shape: tombol,
        textStyle: teksTombol,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: Warna.aksen,
        minimumSize: const Size(64, 54),
        side: const BorderSide(color: Warna.garis, width: 1.5),
        shape: tombol,
        textStyle: teksTombol,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: Warna.aksen,
        textStyle: teksTombol.copyWith(fontSize: 15),
      ),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: Warna.aksen,
      foregroundColor: Colors.white,
      elevation: 0,
      highlightElevation: 0,
      extendedTextStyle: teksTombol,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: Warna.kartu,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      titleTextStyle: Teks.subjudul,
      contentTextStyle: Teks.isi.copyWith(color: Warna.teksSekunder),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: Warna.kartu,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: Warna.teks,
      contentTextStyle: Teks.isi.copyWith(color: Colors.white),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      insetPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
    ),
    tabBarTheme: TabBarThemeData(
      labelColor: Warna.teks,
      unselectedLabelColor: Warna.teksSekunder,
      labelStyle: Teks.isi.copyWith(fontWeight: FontWeight.w700),
      unselectedLabelStyle: Teks.isi,
      indicatorSize: TabBarIndicatorSize.tab,
      dividerColor: Colors.transparent,
      indicator: BoxDecoration(
        color: Warna.kartu,
        borderRadius: BorderRadius.circular(10),
        boxShadow: bayanganKartu,
      ),
    ),
    listTileTheme: const ListTileThemeData(
      titleTextStyle: Teks.isi,
      subtitleTextStyle: Teks.keterangan,
      iconColor: Warna.aksen,
    ),
    dividerTheme: const DividerThemeData(
      color: Warna.garis,
      thickness: 0.6,
      space: 1,
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: Warna.aksen,
    ),
    dropdownMenuTheme: const DropdownMenuThemeData(textStyle: Teks.isi),
  );
}

/// Scroll memantul ala iOS di semua platform, tanpa efek glow Android.
class ScrollIos extends ScrollBehavior {
  const ScrollIos();

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) =>
      const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics());

  @override
  Widget buildOverscrollIndicator(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) => child;
}

/// Indikator loading ala iOS.
class Memuat extends StatelessWidget {
  const Memuat({super.key});

  @override
  Widget build(BuildContext context) =>
      const Center(child: CupertinoActivityIndicator(radius: 14));
}
