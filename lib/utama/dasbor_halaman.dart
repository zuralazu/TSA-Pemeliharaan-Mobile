// lib/utama/dasbor_halaman.dart
import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:tunassiakanugrah/auth/login_page.dart';
import 'package:tunassiakanugrah/core/api.dart';
import 'package:tunassiakanugrah/core/motion.dart';
import 'package:tunassiakanugrah/core/notif_lokal.dart';
import 'package:tunassiakanugrah/core/session.dart';
import 'package:tunassiakanugrah/core/theme.dart';
import 'package:tunassiakanugrah/model/ringkasan.dart';
import 'package:tunassiakanugrah/model/user.dart';
import 'package:tunassiakanugrah/pemeliharaan/modul_halaman.dart';
import 'package:tunassiakanugrah/pemeliharaan/qr_code.dart';
import 'package:tunassiakanugrah/supervisor/barang_form_page.dart';
import 'package:tunassiakanugrah/supervisor/inspektor_page.dart';
import 'package:tunassiakanugrah/supervisor/laporan_page.dart';
import 'package:tunassiakanugrah/supervisor/pemeliharaan_page.dart';
import 'package:tunassiakanugrah/utama/inventory_page.dart';
import 'package:tunassiakanugrah/utama/kelola_akun_page.dart';
import 'package:tunassiakanugrah/utama/shop_webview_halaman.dart';
import 'package:shared_preferences/shared_preferences.dart';

class DasborHalaman extends StatefulWidget {
  final int initialIndex;

  const DasborHalaman({super.key, this.initialIndex = 0});

  @override
  State<DasborHalaman> createState() => _DasborHalamanState();
}

class _DasborHalamanState extends State<DasborHalaman> with WidgetsBindingObserver {
  late int _indeksTerpilih = widget.initialIndex;

  /// Laporan yang menunggu validasi (badge tab Laporan supervisor umum).
  int _laporanMenunggu = 0;
  Timer? _pantauLaporan;
  User? _user;
  RingkasanDashboard? _ringkasan;
  bool _loadingRingkasan = true;
  String _jenis = 'APAR';

  /// Supervisor umum mengelola perusahaan; inspektor melakukan inspeksi.
  bool get _supervisorUmum => _user?.isSupervisorUmum ?? false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initData();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _pantauLaporan?.cancel();
    NotifLokal.onDiketuk = null;
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _supervisorUmum) _cekLaporan();
  }

  /// Supervisor umum: pantau laporan baru tiap 30 detik untuk badge dan
  /// notifikasi HP. Tanpa Firebase, notifikasi hanya muncul selama aplikasi
  /// masih hidup (di depan atau di latar belakang).
  Future<void> _mulaiPantauLaporan() async {
    NotifLokal.onDiketuk = (_) {
      if (mounted) setState(() => _indeksTerpilih = 2);
    };
    await NotifLokal.siapkan();
    await _cekLaporan();
    _pantauLaporan = Timer.periodic(const Duration(seconds: 30), (_) => _cekLaporan());
  }

  Future<void> _cekLaporan() async {
    try {
      final data = await Api.get('supervisor-umum/laporan/menunggu');
      if (!mounted) return;
      final jumlah = data['jumlah'] as int? ?? 0;
      setState(() => _laporanMenunggu = jumlah);

      final terbaru = data['terbaru'] as Map<String, dynamic>?;
      final idTerbaru = terbaru?['id'] as int? ?? 0;
      final prefs = await SharedPreferences.getInstance();
      final kunci = 'laporan_dinotif_${_user?.id}';
      final terakhir = prefs.getInt(kunci);
      // Pertama kali dipantau: simpan patokan saja (0 bila belum ada laporan
      // menunggu), supaya laporan lama tidak dinotifikasi ulang.
      if (terakhir == null || idTerbaru > terakhir) await prefs.setInt(kunci, idTerbaru);
      if (terakhir == null || idTerbaru <= terakhir) return;
      await NotifLokal.tampilkan(
        id: idTerbaru,
        judul: 'Laporan inspeksi baru',
        isi:
            '${terbaru!['nama_barang'] ?? 'Unit'} dilaporkan ${terbaru['username'] ?? 'inspektor'}. '
            '$jumlah laporan menunggu validasi.',
        payload: 'laporan',
      );
    } catch (_) {
      // Gagal memantau tidak boleh mengganggu layar; dicoba lagi di putaran berikutnya.
    }
  }

  Future<void> _initData() async {
    final user = await Session.user();
    if (!mounted) return;
    if (user == null) return _keLogin();
    setState(() => _user = user);
    if (user.isSupervisorUmum) _mulaiPantauLaporan();
    await _muatRingkasan();
  }

  void _keLogin() => Navigator.pushReplacement(context, CupertinoPageRoute(builder: (_) => LoginPage()));

  Future<void> _muatRingkasan() async {
    try {
      final data = RingkasanDashboard.fromJson(await Api.get('barang/ringkasan'));
      if (!mounted) return;
      setState(() {
        _ringkasan = data;
        _loadingRingkasan = false;
        if ((data.apar?.total ?? 0) == 0 && (data.hydrant?.total ?? 0) > 0) {
          _jenis = 'HYDRANT';
        }
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.unauthenticated) return _keLogin();
      setState(() => _loadingRingkasan = false);
    } catch (_) {
      if (mounted) setState(() => _loadingRingkasan = false);
    }
  }

  Future<void> _buka(Widget halaman) => Navigator.push(context, CupertinoPageRoute(builder: (_) => halaman));

  // ── Beranda ───────────────────────────────────────────────────────────────

  String get _sapaan {
    final jam = DateTime.now().hour;
    if (jam < 11) return 'Selamat pagi';
    if (jam < 15) return 'Selamat siang';
    if (jam < 18) return 'Selamat sore';
    return 'Selamat malam';
  }

  Widget _buildBeranda() {
    final r = _ringkasan;
    return RefreshIndicator.adaptive(
      onRefresh: _muatRingkasan,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(Ukuran.tepi, 8, Ukuran.tepi, 120),
        children: [
          _Header(sapaan: _sapaan, user: _user, onNotif: () => Navigator.pushNamed(context, '/notifikasi')),
          const SizedBox(height: 20),
          if (_loadingRingkasan)
            const SizedBox(height: 220, child: Memuat())
          else ...[
            Muncul(child: _KartuStatus(ringkasan: r)),
            if (_supervisorUmum) ...[
              const SizedBox(height: 12),
              Muncul(
                urutan: 1,
                child: _KartuPemeliharaan(
                  ringkasan: r,
                  onTap: () async {
                    await _buka(const PemeliharaanPage());
                    await _muatRingkasan();
                  },
                ),
              ),
            ],
            const JudulBagian('Per Jenis Alat'),
            Muncul(urutan: 1, child: _ringkasanJenis(r)),
          ],
          const JudulBagian('Aksi Cepat'),
          Row(
            children: [
              for (final (i, aksi) in (_supervisorUmum ? _aksiSupervisorUmum() : _aksiInspektor()).indexed) ...[
                if (i > 0) const SizedBox(width: 12),
                Expanded(
                  child: Muncul(urutan: 2 + i, child: aksi),
                ),
              ],
            ],
          ),
          const JudulBagian('Berita Terkini'),
          const Muncul(
            urutan: 5,
            child: _KartuBerita(
              kategori: 'Jadwal',
              warna: Warna.aksen,
              ikon: CupertinoIcons.speaker_2_fill,
              judul: 'Pengecekan rutin akan dilakukan minggu ini',
              ringkasan: 'Jadwal lengkap pengecekan akan diumumkan oleh supervisor.',
              tanggal: '3 Jul 2026',
            ),
          ),
          const SizedBox(height: 12),
          const Muncul(
            urutan: 6,
            child: _KartuBerita(
              kategori: 'SOP',
              warna: Warna.hijau,
              ikon: CupertinoIcons.doc_text_fill,
              judul: 'Perubahan SOP penggunaan APAR',
              ringkasan: 'Mulai bulan depan akan ada pelatihan khusus penggunaan alat.',
              tanggal: '1 Jul 2026',
            ),
          ),
        ],
      ),
    );
  }

  Widget _ringkasanJenis(RingkasanDashboard? r) {
    final data = _jenis == 'APAR' ? r?.apar : r?.hydrant;
    return Column(
      children: [
        SizedBox(
          width: double.infinity,
          child: CupertinoSlidingSegmentedControl<String>(
            groupValue: _jenis,
            backgroundColor: Warna.isian,
            padding: const EdgeInsets.all(3),
            children: const {
              'APAR': Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Text('APAR', style: Teks.isi),
              ),
              'HYDRANT': Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Text('Hydrant', style: Teks.isi),
              ),
            },
            onValueChanged: (v) => setState(() => _jenis = v!),
          ),
        ),
        const SizedBox(height: 12),
        GantiHalus(
          child: Row(
            key: ValueKey(_jenis),
            children: [
              Expanded(child: _MiniStat('Total', data?.total ?? 0, Warna.aksen, CupertinoIcons.cube_box_fill)),
              const SizedBox(width: 12),
              Expanded(child: _MiniStat('Baik', data?.baik ?? 0, Warna.hijau, CupertinoIcons.checkmark_seal_fill)),
              const SizedBox(width: 12),
              Expanded(
                child: _MiniStat(
                  'Perlu Cek',
                  data?.perluCek ?? 0,
                  Warna.oranye,
                  CupertinoIcons.exclamationmark_triangle_fill,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  List<Widget> _aksiInspektor() => [
    _AksiCepat(CupertinoIcons.qrcode_viewfinder, 'Scan QR', Warna.aksen, _scan),
    _AksiCepat(CupertinoIcons.book_fill, 'Modul', Warna.teal, () => setState(() => _indeksTerpilih = 3)),
    _AksiCepat(CupertinoIcons.bag_fill, 'Shop', Warna.ungu, () => _buka(const ShopWebViewHalaman())),
  ];

  List<Widget> _aksiSupervisorUmum() => [
    _AksiCepat(CupertinoIcons.plus_app_fill, 'Tambah\nBarang', Warna.aksen, () async {
      final berubah = await Navigator.push<bool>(context, CupertinoPageRoute(builder: (_) => const BarangFormPage()));
      if (berubah == true) await _muatRingkasan();
    }),
    _AksiCepat(
      CupertinoIcons.doc_checkmark_fill,
      'Validasi\nLaporan',
      Warna.hijau,
      () => setState(() => _indeksTerpilih = 2),
    ),
    _AksiCepat(CupertinoIcons.person_2_fill, 'Akun\nInspektor', Warna.ungu, () => setState(() => _indeksTerpilih = 3)),
  ];

  Future<void> _scan() async {
    final hasil = await Navigator.push(context, CupertinoPageRoute(builder: (_) => QrCodeHalaman()));
    if (hasil == 'refresh') {
      await _muatRingkasan();
      setState(() => _indeksTerpilih = 0);
    }
  }

  // ── Shell ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    if (_user == null) return const Scaffold(body: Memuat());

    return Scaffold(
      extendBody: true,
      body: SafeArea(
        bottom: false,
        child: GantiHalus(
          child: KeyedSubtree(key: ValueKey(_indeksTerpilih), child: _buildBody()),
        ),
      ),
      bottomNavigationBar: NavKaca(
        aktif: _indeksTerpilih,
        onTap: _onNavTap,
        item: [
          const ItemNav(CupertinoIcons.house, CupertinoIcons.house_fill, 'Beranda'),
          const ItemNav(CupertinoIcons.cube_box, CupertinoIcons.cube_box_fill, 'Inventaris'),
          if (_supervisorUmum) ...[
            ItemNav(CupertinoIcons.doc_text, CupertinoIcons.doc_text_fill, 'Laporan', badge: _laporanMenunggu),
            const ItemNav(CupertinoIcons.person_2, CupertinoIcons.person_2_fill, 'Inspektor'),
          ] else ...const [
            ItemNav(CupertinoIcons.qrcode_viewfinder, CupertinoIcons.qrcode_viewfinder, 'Scan'),
            ItemNav(CupertinoIcons.book, CupertinoIcons.book_fill, 'Modul'),
          ],
          const ItemNav(CupertinoIcons.person_crop_circle, CupertinoIcons.person_crop_circle_fill, 'Profil'),
        ],
      ),
    );
  }

  Widget _buildBody() {
    switch (_indeksTerpilih) {
      case 0:
        return _buildBeranda();
      case 1:
        return const InventoryPage();
      case 2 when _supervisorUmum:
        return LaporanPage(onBerubah: _cekLaporan);
      case 3 when _supervisorUmum:
        return const InspektorPage();
      case 3:
        return const ModulHalaman();
      case 4:
        return const KelolaAkunPage();
      default:
        return const SizedBox.shrink();
    }
  }

  Future<void> _onNavTap(int index) async {
    if (!_supervisorUmum && index == 2) return _scan();
    if (index == 0 && _indeksTerpilih != 0) _muatRingkasan();
    setState(() => _indeksTerpilih = index);
  }
}

// ── Komponen Beranda ────────────────────────────────────────────────────────

class _Header extends StatelessWidget {
  final String sapaan;
  final User? user;
  final VoidCallback onNotif;

  const _Header({required this.sapaan, required this.user, required this.onNotif});

  @override
  Widget build(BuildContext context) {
    final perusahaan = user?.perusahaan?.namaInstansi ?? 'PT Tunas Siak Anugrah';
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(sapaan.toUpperCase(), style: Teks.label),
              const SizedBox(height: 4),
              Text(user?.username ?? '-', style: Teks.judulBesar, maxLines: 1, overflow: TextOverflow.ellipsis),
              const SizedBox(height: 8),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(color: Warna.aksenLembut, borderRadius: BorderRadius.circular(20)),
                    child: Text(
                      user?.roleLabel ?? 'Inspektor',
                      style: Teks.keterangan.copyWith(color: Warna.aksen, fontWeight: FontWeight.w700),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(perusahaan, style: Teks.keterangan, maxLines: 1, overflow: TextOverflow.ellipsis),
                  ),
                ],
              ),
            ],
          ),
        ),
        Tekan(
          onTap: onNotif,
          child: Container(
            width: 46,
            height: 46,
            decoration: const BoxDecoration(color: Warna.kartu, shape: BoxShape.circle, boxShadow: bayanganKartu),
            child: const Icon(CupertinoIcons.bell, color: Warna.teks, size: 22),
          ),
        ),
      ],
    );
  }
}

/// Kartu status utama: total alat, bar proporsi kondisi, dan legenda.
class _KartuStatus extends StatelessWidget {
  final RingkasanDashboard? ringkasan;

  const _KartuStatus({required this.ringkasan});

  @override
  Widget build(BuildContext context) {
    final total = ringkasan?.total ?? 0;
    final baik = ringkasan?.baik ?? 0;
    final cek = ringkasan?.perluCek ?? 0;
    final rasio = total == 0 ? 0.0 : baik / total;

    return KartuIos(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const IkonKotak(CupertinoIcons.flame_fill, warna: Warna.merah, ukuran: 40),
              const SizedBox(width: 12),
              const Expanded(child: Text('Status Alat', style: Teks.subjudul)),
              Text(total == 0 ? '—' : '${(rasio * 100).round()}% siap', style: Teks.keterangan),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              AngkaNaik(total, gaya: Teks.angka.copyWith(fontSize: 48)),
              const SizedBox(width: 8),
              const Padding(
                padding: EdgeInsets.only(bottom: 6),
                child: Text('alat terdaftar', style: Teks.keterangan),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Container(
              height: 10,
              color: total == 0 ? Warna.isian : Warna.lembut(Warna.oranye),
              alignment: Alignment.centerLeft,
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: rasio),
                duration: const Duration(milliseconds: 1100),
                curve: Curves.easeOutCubic,
                builder: (_, v, __) => FractionallySizedBox(
                  widthFactor: v,
                  child: Container(
                    decoration: BoxDecoration(color: Warna.hijau, borderRadius: BorderRadius.circular(8)),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              _Legenda(Warna.hijau, 'Kondisi baik', baik),
              const SizedBox(width: 20),
              _Legenda(Warna.oranye, 'Perlu perhatian', cek),
            ],
          ),
        ],
      ),
    );
  }
}

/// Ringkasan pemeliharaan untuk supervisor umum; membuka daftar tiket.
class _KartuPemeliharaan extends StatelessWidget {
  final RingkasanDashboard? ringkasan;
  final VoidCallback onTap;

  const _KartuPemeliharaan({required this.ringkasan, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final diajukan = ringkasan?.perluDiajukan ?? 0;
    final menungguTsa = (ringkasan?.perluTindakan ?? 0) - diajukan;
    final dipelihara = ringkasan?.dalamPemeliharaan ?? 0;
    final konfirmasi = ringkasan?.menungguKonfirmasi ?? 0;
    final keterangan = diajukan + menungguTsa + dipelihara == 0
        ? 'Tidak ada unit yang sedang dipelihara'
        : [
            if (diajukan > 0) '$diajukan perlu diajukan',
            if (menungguTsa > 0) '$menungguTsa menunggu TSA',
            if (dipelihara > 0) '$dipelihara sedang dikerjakan',
          ].join(' · ');
    return KartuIos(
      onTap: onTap,
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          const IkonKotak(CupertinoIcons.wrench_fill, warna: Warna.ungu, ukuran: 44),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Pemeliharaan', style: Teks.subjudul),
                const SizedBox(height: 2),
                Text(keterangan, style: Teks.keterangan, maxLines: 1, overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
          if (konfirmasi > 0)
            Container(
              margin: const EdgeInsets.only(right: 8),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(color: Warna.aksen, borderRadius: BorderRadius.circular(20)),
              child: Text(
                '$konfirmasi perlu konfirmasi',
                style: Teks.keterangan.copyWith(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 12),
              ),
            ),
          const Icon(CupertinoIcons.chevron_right, size: 18, color: Warna.teksTersier),
        ],
      ),
    );
  }
}

class _Legenda extends StatelessWidget {
  final Color warna;
  final String label;
  final int nilai;

  const _Legenda(this.warna, this.label, this.nilai);

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Container(
        width: 8,
        height: 8,
        decoration: BoxDecoration(color: warna, shape: BoxShape.circle),
      ),
      const SizedBox(width: 6),
      Text('$label ', style: Teks.keterangan),
      Text(
        '$nilai',
        style: Teks.keterangan.copyWith(color: Warna.teks, fontWeight: FontWeight.w700),
      ),
    ],
  );
}

class _MiniStat extends StatelessWidget {
  final String label;
  final int nilai;
  final Color warna;
  final IconData ikon;

  const _MiniStat(this.label, this.nilai, this.warna, this.ikon);

  @override
  Widget build(BuildContext context) => KartuIos(
    padding: const EdgeInsets.all(14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(ikon, color: warna, size: 20),
        const SizedBox(height: 10),
        AngkaNaik(nilai, gaya: Teks.angka.copyWith(fontSize: 26)),
        const SizedBox(height: 2),
        Text(label, style: Teks.keterangan),
      ],
    ),
  );
}

class _AksiCepat extends StatelessWidget {
  final IconData ikon;
  final String label;
  final Color warna;
  final VoidCallback onTap;

  const _AksiCepat(this.ikon, this.label, this.warna, this.onTap);

  @override
  Widget build(BuildContext context) => KartuIos(
    onTap: onTap,
    padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
    child: Column(
      children: [
        Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [warna.withValues(alpha: 0.85), warna],
            ),
            borderRadius: BorderRadius.circular(16),
            boxShadow: [BoxShadow(color: warna.withValues(alpha: 0.35), blurRadius: 12, offset: const Offset(0, 6))],
          ),
          child: Icon(ikon, color: Colors.white, size: 26),
        ),
        const SizedBox(height: 10),
        Text(
          label,
          textAlign: TextAlign.center,
          maxLines: 2,
          style: Teks.keterangan.copyWith(color: Warna.teks, fontWeight: FontWeight.w700, height: 1.2),
        ),
      ],
    ),
  );
}

class _KartuBerita extends StatelessWidget {
  final String kategori;
  final Color warna;
  final IconData ikon;
  final String judul;
  final String ringkasan;
  final String tanggal;

  const _KartuBerita({
    required this.kategori,
    required this.warna,
    required this.ikon,
    required this.judul,
    required this.ringkasan,
    required this.tanggal,
  });

  @override
  Widget build(BuildContext context) => KartuIos(
    onTap: () {},
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        IkonKotak(ikon, warna: warna),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('${kategori.toUpperCase()} · $tanggal', style: Teks.label.copyWith(color: warna)),
              const SizedBox(height: 4),
              Text(judul, style: Teks.isi.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              Text(ringkasan, style: Teks.keterangan),
            ],
          ),
        ),
      ],
    ),
  );
}
