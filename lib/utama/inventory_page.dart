import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:tunassiakanugrah/auth/login_page.dart';
import 'package:tunassiakanugrah/core/api.dart';
import 'package:tunassiakanugrah/core/motion.dart';
import 'package:tunassiakanugrah/core/session.dart';
import 'package:tunassiakanugrah/core/theme.dart';
import 'package:tunassiakanugrah/model/inventory_item.dart';
import 'package:tunassiakanugrah/supervisor/barang_form_page.dart';
import 'package:tunassiakanugrah/utama/inventory_detail_page.dart';

/// Daftar unit APAR/HYDRANT (satu kartu per QR). Supervisor umum bisa menambah barang.
class InventoryPage extends StatefulWidget {
  const InventoryPage({super.key});

  @override
  State<InventoryPage> createState() => _InventoryPageState();
}

class _InventoryPageState extends State<InventoryPage> {
  List<InventoryItem> _items = [];
  bool _isLoading = true;
  bool _supervisorUmum = false;
  String _cari = '';
  String _filter = 'Semua';

  @override
  void initState() {
    super.initState();
    Session.user().then((u) {
      if (mounted) {
        setState(() => _supervisorUmum = u?.isSupervisorUmum ?? false);
      }
    });
    fetchBarangs();
  }

  Future<void> fetchBarangs() async {
    try {
      final data = (await Api.get('barangs'))['data'] as List;
      if (!mounted) return;
      setState(() {
        _items = data.map((item) => InventoryItem.fromJson(item)).toList();
        _isLoading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.unauthenticated) {
        Navigator.pushReplacement(
          context,
          CupertinoPageRoute(builder: (_) => LoginPage()),
        );
        return;
      }
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal memuat data barang: ${e.message}')),
      );
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  List<InventoryItem> get _tampil {
    final q = _cari.toLowerCase();
    return _items.where((item) {
      final cocokFilter =
          _filter == 'Semua' || item.tipeKategori.toUpperCase() == _filter;
      final cocokCari =
          item.namaBarang.toLowerCase().contains(q) ||
          item.nomorIdentifikasi.toLowerCase().contains(q);
      return cocokFilter && cocokCari;
    }).toList();
  }

  /// Buka detail; muat ulang daftar bila barang diubah atau dihapus di sana.
  Future<void> _bukaDetail(InventoryItem item) async {
    final berubah = await Navigator.push<bool>(
      context,
      CupertinoPageRoute(
        builder: (_) =>
            InventoryDetailPage(nomorIdentifikasi: item.nomorIdentifikasi),
      ),
    );
    if (berubah == true) fetchBarangs();
  }

  Future<void> _tambah() async {
    final berubah = await Navigator.push<bool>(
      context,
      CupertinoPageRoute(builder: (_) => const BarangFormPage()),
    );
    if (berubah == true) fetchBarangs();
  }

  @override
  Widget build(BuildContext context) {
    final tampil = _tampil;
    return Scaffold(
      backgroundColor: Warna.latar,
      floatingActionButton: _supervisorUmum
          ? Tekan(
              onTap: _tambah,
              child: FloatingActionButton.extended(
                heroTag: 'tambah-barang',
                onPressed: _tambah,
                icon: const Icon(CupertinoIcons.add),
                label: const Text('Tambah Barang'),
              ),
            )
          : null,
      body: RefreshIndicator.adaptive(
        onRefresh: fetchBarangs,
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: JudulBesar(
                'Inventaris',
                sub: _isLoading ? 'Memuat…' : '${_items.length} unit alat',
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  Ukuran.tepi,
                  8,
                  Ukuran.tepi,
                  12,
                ),
                child: Column(
                  children: [
                    CupertinoSearchTextField(
                      placeholder: 'Cari nama atau nomor QR',
                      style: Teks.isi,
                      backgroundColor: Warna.isian,
                      borderRadius: BorderRadius.circular(12),
                      onChanged: (v) => setState(() => _cari = v),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: CupertinoSlidingSegmentedControl<String>(
                        groupValue: _filter,
                        backgroundColor: Warna.isian,
                        children: const {
                          'Semua': Padding(
                            padding: EdgeInsets.symmetric(vertical: 6),
                            child: Text('Semua'),
                          ),
                          'APAR': Padding(
                            padding: EdgeInsets.symmetric(vertical: 6),
                            child: Text('APAR'),
                          ),
                          'HYDRANT': Padding(
                            padding: EdgeInsets.symmetric(vertical: 6),
                            child: Text('Hydrant'),
                          ),
                        },
                        onValueChanged: (v) => setState(() => _filter = v!),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (_isLoading)
              const SliverFillRemaining(hasScrollBody: false, child: Memuat())
            else if (tampil.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: _Kosong(
                  pesan: _items.isEmpty
                      ? (_supervisorUmum
                            ? 'Belum ada alat.\nTambahkan APAR atau Hydrant pertama perusahaan.'
                            : 'Belum ada alat yang terdaftar.')
                      : 'Tidak ada alat yang cocok.',
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  Ukuran.tepi,
                  4,
                  Ukuran.tepi,
                  110,
                ),
                sliver: SliverList.separated(
                  itemCount: tampil.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (_, i) => Muncul(
                    key: ValueKey('${_filter}_${tampil[i].nomorIdentifikasi}'),
                    urutan: i,
                    child: _KartuAlat(
                      item: tampil[i],
                      onTap: () => _bukaDetail(tampil[i]),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _KartuAlat extends StatelessWidget {
  final InventoryItem item;
  final VoidCallback onTap;

  const _KartuAlat({required this.item, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final hydrant = item.tipeKategori.toUpperCase() == 'HYDRANT';
    final warnaKondisi = Warna.kondisi(item.kondisi);
    return KartuIos(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          IkonKotak(
            hydrant ? CupertinoIcons.drop_fill : CupertinoIcons.flame_fill,
            warna: hydrant ? Warna.aksen : Warna.merah,
            ukuran: 52,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.namaBarang,
                  style: Teks.isi.copyWith(fontWeight: FontWeight.w700),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 3),
                Row(
                  children: [
                    const Icon(
                      CupertinoIcons.qrcode,
                      size: 13,
                      color: Warna.teksSekunder,
                    ),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        item.nomorIdentifikasi,
                        style: Teks.keterangan,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    _Badge(hydrant ? 'Hydrant' : 'APAR', Warna.teksSekunder),
                    const SizedBox(width: 6),
                    _Badge(
                      item.kondisi ?? 'belum dicek',
                      warnaKondisi,
                      titik: true,
                    ),
                    if ((item.lokasi ?? '').isNotEmpty) ...[
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          '· ${item.lokasi}',
                          style: Teks.keterangan,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
          const Icon(
            CupertinoIcons.chevron_right,
            size: 18,
            color: Warna.teksTersier,
          ),
        ],
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  final String teks;
  final Color warna;
  final bool titik;

  const _Badge(this.teks, this.warna, {this.titik = false});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: Warna.lembut(warna),
      borderRadius: BorderRadius.circular(8),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (titik) ...[
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: warna, shape: BoxShape.circle),
          ),
          const SizedBox(width: 5),
        ],
        Text(
          teks,
          style: Teks.keterangan.copyWith(
            fontSize: 12,
            color: warna,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    ),
  );
}

class _Kosong extends StatelessWidget {
  final String pesan;

  const _Kosong({required this.pesan});

  @override
  Widget build(BuildContext context) => Muncul(
    child: Padding(
      padding: const EdgeInsets.all(40),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const IkonKotak(
            CupertinoIcons.cube_box,
            warna: Warna.teksSekunder,
            ukuran: 72,
          ),
          const SizedBox(height: 16),
          Text(
            pesan,
            textAlign: TextAlign.center,
            style: Teks.keterangan.copyWith(fontSize: 15),
          ),
        ],
      ),
    ),
  );
}
