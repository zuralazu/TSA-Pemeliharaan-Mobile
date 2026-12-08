import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:tunassiakanugrah/core/api.dart';
import 'package:tunassiakanugrah/core/motion.dart';
import 'package:tunassiakanugrah/core/theme.dart';

/// Komponen kecil yang dipakai bersama halaman supervisor umum.

OverlayEntry? _pesanAktif;

/// Toast ala iOS yang turun dari atas layar. Ditaruh di overlay paling atas,
/// jadi tetap terlihat di atas bottom sheet dan dialog (SnackBar tertutup
/// oleh keduanya). Pesan baru menggantikan pesan yang sedang tampil.
void showPesan(BuildContext context, String pesan, {bool error = false}) {
  if (error) {
    HapticFeedback.heavyImpact();
  } else {
    HapticFeedback.lightImpact();
  }
  final overlay = Overlay.maybeOf(context, rootOverlay: true);
  if (overlay == null) return;

  _pesanAktif?.remove();
  late final OverlayEntry entri;
  entri = OverlayEntry(
    builder: (_) => _Toast(
      pesan: pesan,
      error: error,
      onSelesai: () {
        if (_pesanAktif != entri) return;
        entri.remove();
        _pesanAktif = null;
      },
    ),
  );
  _pesanAktif = entri;
  overlay.insert(entri);
}

class _Toast extends StatefulWidget {
  const _Toast({required this.pesan, required this.error, required this.onSelesai});

  final String pesan;
  final bool error;
  final VoidCallback onSelesai;

  @override
  State<_Toast> createState() => _ToastState();
}

class _ToastState extends State<_Toast> with SingleTickerProviderStateMixin {
  late final _anim = AnimationController(vsync: this, duration: Gerak.sedang)..forward();
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(milliseconds: 2800), _tutup);
  }

  Future<void> _tutup() async {
    _timer?.cancel();
    if (!mounted) return;
    await _anim.reverse();
    widget.onSelesai();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final gerak = CurvedAnimation(parent: _anim, curve: Gerak.kurva, reverseCurve: Curves.easeIn);
    return Positioned(
      top: MediaQuery.paddingOf(context).top + 8,
      left: 16,
      right: 16,
      child: FadeTransition(
        opacity: gerak,
        child: SlideTransition(
          position: Tween(begin: const Offset(0, -0.6), end: Offset.zero).animate(gerak),
          child: Semantics(
            liveRegion: true,
            child: GestureDetector(
              onTap: _tutup,
              onVerticalDragEnd: (_) => _tutup(),
              child: Material(
                color: Warna.teks,
                elevation: 8,
                shadowColor: Colors.black.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(18),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  child: Row(
                    children: [
                      Icon(
                        widget.error
                            ? CupertinoIcons.exclamationmark_circle_fill
                            : CupertinoIcons.checkmark_circle_fill,
                        color: widget.error ? Warna.merah : Warna.hijau,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(widget.pesan, style: Teks.isi.copyWith(color: Colors.white)),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Jalankan [aksi] dan tampilkan pesan galat API bila gagal; mengembalikan
/// hasilnya atau null.
Future<T?> jalankan<T>(BuildContext context, Future<T> Function() aksi) async {
  try {
    return await aksi();
  } on ApiException catch (e) {
    if (context.mounted) showPesan(context, e.message, error: true);
  } catch (_) {
    if (context.mounted) {
      showPesan(context, 'Tidak dapat terhubung ke server.', error: true);
    }
  }
  return null;
}

/// Dialog konfirmasi ala iOS; [aksi] ditampilkan merah (destruktif).
Future<bool> konfirmasi(BuildContext context, String judul, String pesan, {String aksi = 'Hapus'}) async {
  final ya = await showCupertinoDialog<bool>(
    context: context,
    barrierDismissible: true,
    builder: (context) => CupertinoAlertDialog(
      title: Text(judul),
      content: Padding(padding: const EdgeInsets.only(top: 6), child: Text(pesan)),
      actions: [
        CupertinoDialogAction(onPressed: () => Navigator.pop(context, false), child: const Text('Batal')),
        CupertinoDialogAction(
          isDestructiveAction: true,
          onPressed: () => Navigator.pop(context, true),
          child: Text(aksi),
        ),
      ],
    ),
  );
  return ya == true;
}

/// Dekorasi isian; gaya (latar abu, tanpa garis) datang dari tema.
InputDecoration dekorasiInput(String label, IconData icon) =>
    InputDecoration(labelText: label, prefixIcon: Icon(icon, size: 20));

class Isian extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final IconData icon;
  final bool wajib;
  final bool rahasia;
  final TextInputType? keyboard;

  const Isian(
    this.controller,
    this.label,
    this.icon, {
    super.key,
    this.wajib = false,
    this.rahasia = false,
    this.keyboard,
  });

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: TextFormField(
      controller: controller,
      obscureText: rahasia,
      keyboardType: keyboard,
      style: Teks.isi,
      decoration: dekorasiInput(wajib ? '$label *' : label, icon),
      validator: wajib ? (v) => (v == null || v.trim().isEmpty) ? '$label wajib diisi' : null : null,
    ),
  );
}

class TombolSimpan extends StatelessWidget {
  final bool loading;
  final VoidCallback onPressed;
  final String label;
  final Color warna;

  const TombolSimpan({
    super.key,
    required this.loading,
    required this.onPressed,
    this.label = 'Simpan',
    this.warna = Warna.aksen,
  });

  @override
  Widget build(BuildContext context) => Tekan(
    onTap: loading ? null : onPressed,
    child: AnimatedContainer(
      duration: Gerak.cepat,
      height: 54,
      width: double.infinity,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: loading ? warna.withValues(alpha: 0.6) : warna,
        borderRadius: BorderRadius.circular(Ukuran.radiusTombol),
        boxShadow: [BoxShadow(color: warna.withValues(alpha: 0.3), blurRadius: 16, offset: const Offset(0, 6))],
      ),
      child: AnimatedSwitcher(
        duration: Gerak.cepat,
        child: loading
            ? const CupertinoActivityIndicator(color: Colors.white)
            : Text(
                label,
                style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700),
              ),
      ),
    ),
  );
}

/// Tampilan kosong / galat dengan tombol muat ulang.
class KeadaanKosong extends StatelessWidget {
  final IconData icon;
  final String pesan;
  final VoidCallback? onRetry;

  const KeadaanKosong({super.key, required this.icon, required this.pesan, this.onRetry});

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.symmetric(horizontal: 40),
    children: [
      const SizedBox(height: 100),
      Muncul(
        child: Column(
          children: [
            IkonKotak(icon, warna: Warna.teksSekunder, ukuran: 72),
            const SizedBox(height: 16),
            Text(pesan, textAlign: TextAlign.center, style: Teks.keterangan.copyWith(fontSize: 15)),
            if (onRetry != null) ...[
              const SizedBox(height: 8),
              CupertinoButton(onPressed: onRetry, child: const Text('Muat ulang')),
            ],
          ],
        ),
      ),
    ],
  );
}

/// Baris label–nilai dalam grup kartu, seperti daftar pengaturan iOS.
class BarisInfo extends StatelessWidget {
  final String label;
  final String nilai;
  final bool garis;

  const BarisInfo(this.label, this.nilai, {super.key, this.garis = true});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(vertical: 12),
    decoration: BoxDecoration(
      border: garis ? const Border(bottom: BorderSide(color: Warna.garis, width: 0.6)) : null,
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(width: 130, child: Text(label, style: Teks.keterangan.copyWith(fontSize: 14))),
        Expanded(
          child: Text(
            nilai,
            textAlign: TextAlign.right,
            style: Teks.isi.copyWith(fontWeight: FontWeight.w600),
          ),
        ),
      ],
    ),
  );
}

/// Grup baris dalam satu kartu putih, seperti daftar pengaturan iOS.
/// Garis pemisah otomatis disisipkan di antara [children].
class GrupIos extends StatelessWidget {
  final String? judul;
  final String? catatan;
  final List<Widget> children;

  const GrupIos({super.key, this.judul, this.catatan, required this.children});

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      if (judul != null)
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: Text(judul!.toUpperCase(), style: Teks.label),
        ),
      Container(
        decoration: BoxDecoration(
          color: Warna.kartu,
          borderRadius: BorderRadius.circular(Ukuran.radiusKartu),
          boxShadow: bayanganKartu,
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: [
            for (var i = 0; i < children.length; i++) ...[
              if (i > 0) const Divider(indent: 60, height: 0.6),
              children[i],
            ],
          ],
        ),
      ),
      if (catatan != null)
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: Text(catatan!, style: Teks.keterangan),
        ),
    ],
  );
}

/// Baris menu dalam [GrupIos]: ikon kotak, judul, keterangan, dan panah.
class BarisMenu extends StatelessWidget {
  final IconData ikon;
  final Color warna;
  final String judul;
  final String? keterangan;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool destruktif;

  const BarisMenu({
    super.key,
    required this.ikon,
    required this.judul,
    this.warna = Warna.aksen,
    this.keterangan,
    this.trailing,
    this.onTap,
    this.destruktif = false,
  });

  @override
  Widget build(BuildContext context) => Tekan(
    onTap: onTap,
    skala: 0.98,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          IkonKotak(ikon, warna: warna, ukuran: 34),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  judul,
                  style: Teks.isi.copyWith(fontWeight: FontWeight.w600, color: destruktif ? Warna.merah : Warna.teks),
                ),
                if (keterangan != null) ...[
                  const SizedBox(height: 2),
                  Text(keterangan!, style: Teks.keterangan, maxLines: 2, overflow: TextOverflow.ellipsis),
                ],
              ],
            ),
          ),
          trailing ??
              (onTap == null || destruktif
                  ? const SizedBox.shrink()
                  : const Icon(CupertinoIcons.chevron_right, size: 17, color: Warna.teksTersier)),
        ],
      ),
    ),
  );
}

/// Isian password dengan tombol lihat/sembunyikan.
class IsianSandi extends StatefulWidget {
  final TextEditingController controller;
  final String label;
  final FormFieldValidator<String>? validator;
  final TextInputAction? aksi;

  const IsianSandi(this.controller, this.label, {super.key, this.validator, this.aksi});

  @override
  State<IsianSandi> createState() => _IsianSandiState();
}

class _IsianSandiState extends State<IsianSandi> {
  bool _sembunyi = true;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: TextFormField(
      controller: widget.controller,
      obscureText: _sembunyi,
      style: Teks.isi,
      textInputAction: widget.aksi,
      decoration: InputDecoration(
        labelText: widget.label,
        prefixIcon: const Icon(CupertinoIcons.lock, size: 20),
        suffixIcon: IconButton(
          icon: Icon(_sembunyi ? CupertinoIcons.eye : CupertinoIcons.eye_slash, size: 20),
          color: Warna.teksSekunder,
          onPressed: () => setState(() => _sembunyi = !_sembunyi),
        ),
      ),
      validator: widget.validator,
    ),
  );
}

/// Aturan password baru; sama dengan backend (minimal 8 karakter).
String? validasiSandiBaru(String? v) {
  if (v == null || v.isEmpty) return 'Password wajib diisi';
  if (v.length < 8) return 'Password minimal 8 karakter';
  return null;
}

/// Kartu keterangan berwarna lembut (info / peringatan).
class KartuInfo extends StatelessWidget {
  final IconData ikon;
  final String teks;
  final Color warna;

  const KartuInfo(this.teks, {super.key, this.ikon = CupertinoIcons.info_circle_fill, this.warna = Warna.aksen});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(color: Warna.lembut(warna), borderRadius: BorderRadius.circular(16)),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(ikon, color: warna, size: 20),
        const SizedBox(width: 10),
        Expanded(
          child: Text(teks, style: Teks.keterangan.copyWith(color: Warna.teks, height: 1.4)),
        ),
      ],
    ),
  );
}

/// Avatar bulat berisi huruf awal nama.
class AvatarInisial extends StatelessWidget {
  final String nama;
  final double radius;
  final Color warna;
  final String? fotoUrl;

  const AvatarInisial(this.nama, {super.key, this.radius = 24, this.warna = Warna.aksen, this.fotoUrl});

  @override
  Widget build(BuildContext context) {
    final inisial = Center(
      child: Text(
        nama.trim().isEmpty ? '?' : nama.trim().substring(0, 1).toUpperCase(),
        style: Teks.judul.copyWith(color: warna, fontSize: radius * 0.8),
      ),
    );
    return Container(
      width: radius * 2,
      height: radius * 2,
      decoration: BoxDecoration(color: Warna.lembut(warna), shape: BoxShape.circle),
      clipBehavior: Clip.antiAlias,
      // Inisial tampil selama foto dimuat dan bila foto gagal dimuat.
      child: fotoUrl == null
          ? inisial
          : Image.network(
              fotoUrl!,
              fit: BoxFit.cover,
              frameBuilder: (_, child, frame, sinkron) => frame == null && !sinkron ? inisial : child,
              errorBuilder: (_, __, ___) => inisial,
            ),
    );
  }
}

/// Pilihan berbentuk pil (chip) yang bisa diketuk, pengganti dropdown untuk
/// opsi pendek. Ketuk pil terpilih lagi untuk mengosongkan bila [bisaKosong].
class PilihanPil extends StatelessWidget {
  final String judul;
  final List<String> opsi;
  final String? nilai;
  final ValueChanged<String?> onChanged;
  final Color warna;

  /// Warna per opsi (mis. warna kondisi); menimpa [warna].
  final Color Function(String)? warnaOpsi;
  final bool bisaKosong;

  const PilihanPil({
    super.key,
    required this.judul,
    required this.opsi,
    required this.nilai,
    required this.onChanged,
    this.warna = Warna.aksen,
    this.warnaOpsi,
    this.bisaKosong = true,
  });

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text(judul, style: Teks.keterangan.copyWith(fontWeight: FontWeight.w700)),
        ),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final o in opsi)
              _Pil(
                teks: o,
                aktif: o == nilai,
                warna: warnaOpsi?.call(o) ?? warna,
                onTap: () => onChanged(o == nilai && bisaKosong ? null : o),
              ),
          ],
        ),
      ],
    ),
  );
}

class _Pil extends StatelessWidget {
  final String teks;
  final bool aktif;
  final Color warna;
  final VoidCallback onTap;

  const _Pil({required this.teks, required this.aktif, required this.warna, required this.onTap});

  @override
  Widget build(BuildContext context) => Tekan(
    onTap: onTap,
    skala: 0.94,
    child: AnimatedContainer(
      duration: Gerak.sedang,
      curve: Gerak.kurva,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: aktif ? warna : Warna.kartu,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: aktif ? warna : Warna.garis, width: 1.2),
        boxShadow: aktif
            ? [BoxShadow(color: warna.withValues(alpha: 0.3), blurRadius: 10, offset: const Offset(0, 4))]
            : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedSize(
            duration: Gerak.cepat,
            child: aktif
                ? const Padding(
                    padding: EdgeInsets.only(right: 6),
                    child: Icon(CupertinoIcons.checkmark_alt, color: Colors.white, size: 16),
                  )
                : const SizedBox.shrink(),
          ),
          Text(
            teks,
            style: Teks.isi.copyWith(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: aktif ? Colors.white : Warna.teks,
            ),
          ),
        ],
      ),
    ),
  );
}

/// Tombol sekunder: latar putih bergaris, teks aksen.
class TombolSekunder extends StatelessWidget {
  final String label;
  final VoidCallback onPressed;
  final IconData? ikon;

  const TombolSekunder({super.key, required this.label, required this.onPressed, this.ikon});

  @override
  Widget build(BuildContext context) => Tekan(
    onTap: onPressed,
    child: Container(
      height: 54,
      width: double.infinity,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Warna.kartu,
        borderRadius: BorderRadius.circular(Ukuran.radiusTombol),
        border: Border.all(color: Warna.garis, width: 1.5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (ikon != null) ...[Icon(ikon, color: Warna.aksen, size: 20), const SizedBox(width: 8)],
          Text(
            label,
            style: const TextStyle(color: Warna.aksen, fontSize: 16, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    ),
  );
}

/// Tombol tambah bulat di sebelah judul besar, pengganti FAB yang tertutup
/// bilah navigasi melayang.
class TombolTambah extends StatelessWidget {
  final VoidCallback onTap;
  final String semantik;

  const TombolTambah({super.key, required this.onTap, this.semantik = 'Tambah'});

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: semantik,
    child: Tekan(
      onTap: onTap,
      child: Container(
        width: 44,
        height: 44,
        margin: const EdgeInsets.only(bottom: 6),
        decoration: BoxDecoration(
          color: Warna.aksen,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(color: Warna.aksen.withValues(alpha: 0.35), blurRadius: 12, offset: const Offset(0, 5)),
          ],
        ),
        child: const Icon(CupertinoIcons.add, color: Colors.white, size: 24),
      ),
    ),
  );
}
