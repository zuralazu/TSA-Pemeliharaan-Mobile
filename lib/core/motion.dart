import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:tunassiakanugrah/core/theme.dart';

/// Kurva dan durasi motion aplikasi: cepat di awal, mendarat lembut.
abstract final class Gerak {
  static const kurva = Curves.easeOutCubic;
  static const pegas = Curves.easeOutBack;
  static const cepat = Duration(milliseconds: 180);
  static const sedang = Duration(milliseconds: 320);
  static const lambat = Duration(milliseconds: 520);
}

/// Pembungkus yang mengecil sedikit saat ditekan dan memberi getar halus,
/// menggantikan efek riak Android.
class Tekan extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final double skala;
  final bool getar;

  const Tekan({
    super.key,
    required this.child,
    this.onTap,
    this.skala = 0.96,
    this.getar = true,
  });

  @override
  State<Tekan> createState() => _TekanState();
}

class _TekanState extends State<Tekan> {
  bool _ditekan = false;

  void _set(bool v) {
    if (widget.onTap != null && _ditekan != v) setState(() => _ditekan = v);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => _set(true),
      onTapUp: (_) => _set(false),
      onTapCancel: () => _set(false),
      onTap: widget.onTap == null
          ? null
          : () {
              if (widget.getar) HapticFeedback.selectionClick();
              widget.onTap!();
            },
      child: AnimatedScale(
        scale: _ditekan ? widget.skala : 1,
        duration: Gerak.cepat,
        curve: Gerak.kurva,
        child: AnimatedOpacity(
          opacity: _ditekan ? 0.85 : 1,
          duration: Gerak.cepat,
          child: widget.child,
        ),
      ),
    );
  }
}

/// Muncul dengan fade + geser naik. Beri [urutan] berbeda pada item daftar
/// agar muncul berurutan (staggered).
class Muncul extends StatefulWidget {
  final Widget child;
  final int urutan;
  final double geser;

  const Muncul({
    super.key,
    required this.child,
    this.urutan = 0,
    this.geser = 24,
  });

  @override
  State<Muncul> createState() => _MunculState();
}

class _MunculState extends State<Muncul> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: Gerak.lambat);
  late final _a = CurvedAnimation(parent: _c, curve: Gerak.kurva);

  @override
  void initState() {
    super.initState();
    Future.delayed(Duration(milliseconds: 45 * widget.urutan.clamp(0, 12)), () {
      if (mounted) _c.forward();
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _a,
    builder: (_, child) => Opacity(
      opacity: _a.value,
      child: Transform.translate(
        offset: Offset(0, widget.geser * (1 - _a.value)),
        child: child,
      ),
    ),
    child: widget.child,
  );
}

/// Angka yang menghitung naik dari 0 ke [nilai].
class AngkaNaik extends StatelessWidget {
  final int nilai;
  final TextStyle gaya;

  const AngkaNaik(this.nilai, {super.key, this.gaya = Teks.angka});

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: nilai.toDouble()),
    duration: const Duration(milliseconds: 900),
    curve: Curves.easeOutExpo,
    builder: (_, v, __) => Text('${v.round()}', style: gaya),
  );
}

/// Ganti konten dengan fade + sedikit zoom (fade-through), untuk pergantian tab.
class GantiHalus extends StatelessWidget {
  final Widget child;

  const GantiHalus({super.key, required this.child});

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
    duration: Gerak.sedang,
    switchInCurve: Gerak.kurva,
    switchOutCurve: Curves.easeIn,
    transitionBuilder: (child, a) => FadeTransition(
      opacity: a,
      child: ScaleTransition(
        scale: Tween(begin: 0.98, end: 1.0).animate(a),
        child: child,
      ),
    ),
    child: child,
  );
}

/// Kartu putih membulat dengan bayangan halus ala iOS.
class KartuIos extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color warna;

  const KartuIos({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.onTap,
    this.warna = Warna.kartu,
  });

  @override
  Widget build(BuildContext context) {
    final kartu = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: warna,
        borderRadius: BorderRadius.circular(Ukuran.radiusKartu),
        boxShadow: bayanganKartu,
      ),
      child: child,
    );
    return onTap == null
        ? kartu
        : Tekan(onTap: onTap, skala: 0.98, child: kartu);
  }
}

/// Ikon dalam kotak membulat berwarna lembut, seperti ikon pengaturan iOS.
class IkonKotak extends StatelessWidget {
  final IconData ikon;
  final Color warna;
  final double ukuran;

  const IkonKotak(
    this.ikon, {
    super.key,
    this.warna = Warna.aksen,
    this.ukuran = 44,
  });

  @override
  Widget build(BuildContext context) => Container(
    width: ukuran,
    height: ukuran,
    decoration: BoxDecoration(
      color: Warna.lembut(warna),
      borderRadius: BorderRadius.circular(ukuran * 0.3),
    ),
    child: Icon(ikon, color: warna, size: ukuran * 0.52),
  );
}

/// Item tab bar kaca.
class ItemNav {
  final IconData ikon;
  final IconData ikonAktif;
  final String label;

  /// Angka di titik merah pada ikon; 0 berarti tidak ada badge.
  final int badge;

  const ItemNav(this.ikon, this.ikonAktif, this.label, {this.badge = 0});
}

/// Tab bar melayang berefek kaca (blur) dengan pill aktif yang bergeser.
class NavKaca extends StatelessWidget {
  final List<ItemNav> item;
  final int aktif;
  final ValueChanged<int> onTap;

  const NavKaca({
    super.key,
    required this.item,
    required this.aktif,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
          child: Container(
            height: 68,
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.78),
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: Colors.white.withValues(alpha: 0.9)),
            ),
            child: LayoutBuilder(
              builder: (context, c) {
                final lebar = c.maxWidth / item.length;
                return Stack(
                  children: [
                    AnimatedPositioned(
                      duration: Gerak.sedang,
                      curve: Gerak.pegas,
                      left: lebar * aktif,
                      top: 0,
                      bottom: 0,
                      width: lebar,
                      child: Container(
                        decoration: BoxDecoration(
                          color: Warna.aksenLembut,
                          borderRadius: BorderRadius.circular(22),
                        ),
                      ),
                    ),
                    Row(
                      children: [
                        for (var i = 0; i < item.length; i++)
                          Expanded(
                            child: Tekan(
                              skala: 0.9,
                              onTap: () => onTap(i),
                              child: _ItemNavKaca(
                                item: item[i],
                                aktif: i == aktif,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _ItemNavKaca extends StatelessWidget {
  final ItemNav item;
  final bool aktif;

  const _ItemNavKaca({required this.item, required this.aktif});

  @override
  Widget build(BuildContext context) {
    final warna = aktif ? Warna.aksen : Warna.teksSekunder;
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        AnimatedScale(
          scale: aktif ? 1.12 : 1,
          duration: Gerak.sedang,
          curve: Gerak.pegas,
          child: Badge(
            isLabelVisible: item.badge > 0,
            label: Text(item.badge > 99 ? '99+' : '${item.badge}'),
            backgroundColor: Warna.merah,
            child: Icon(
              aktif ? item.ikonAktif : item.ikon,
              color: warna,
              size: 24,
            ),
          ),
        ),
        const SizedBox(height: 2),
        AnimatedDefaultTextStyle(
          duration: Gerak.cepat,
          style: Teks.keterangan.copyWith(
            fontSize: 11,
            color: warna,
            fontWeight: aktif ? FontWeight.w700 : FontWeight.w500,
          ),
          child: Text(item.label, maxLines: 1, overflow: TextOverflow.ellipsis),
        ),
      ],
    );
  }
}

/// Judul besar ala iOS di atas halaman, dengan aksi opsional di kanan.
class JudulBesar extends StatelessWidget {
  final String judul;
  final String? sub;
  final Widget? aksi;

  /// Isi 0 di kiri-kanan bila induknya sudah memberi jarak tepi.
  final EdgeInsetsGeometry padding;

  const JudulBesar(
    this.judul, {
    super.key,
    this.sub,
    this.aksi,
    this.padding = const EdgeInsets.fromLTRB(Ukuran.tepi, 12, Ukuran.tepi, 8),
  });

  @override
  Widget build(BuildContext context) => Padding(
    padding: padding,
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (sub != null) Text(sub!.toUpperCase(), style: Teks.label),
              if (sub != null) const SizedBox(height: 4),
              Text(judul, style: Teks.judulBesar),
            ],
          ),
        ),
        if (aksi != null) aksi!,
      ],
    ),
  );
}

/// Judul bagian kecil (section header) ala iOS.
class JudulBagian extends StatelessWidget {
  final String teks;
  final Widget? aksi;

  const JudulBagian(this.teks, {super.key, this.aksi});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 24, 4, 10),
    child: Row(
      children: [
        Expanded(child: Text(teks, style: Teks.subjudul)),
        if (aksi != null) aksi!,
      ],
    ),
  );
}
