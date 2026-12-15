// lib/pemeliharaan/qr_code.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:image_picker/image_picker.dart';
import 'package:tunassiakanugrah/core/api.dart';
import 'package:tunassiakanugrah/core/session.dart';
import 'package:tunassiakanugrah/pemeliharaan/widgets/preview_barang_dialog.dart';
import 'package:tunassiakanugrah/pemeliharaan/widgets/qr_scanner_overlay.dart';
import 'package:tunassiakanugrah/widgets/common/info_dialog.dart';

class QrCodeHalaman extends StatefulWidget {
  const QrCodeHalaman({super.key});

  @override
  State<QrCodeHalaman> createState() => _QrCodeHalamanState();
}

class _QrCodeHalamanState extends State<QrCodeHalaman>
    with SingleTickerProviderStateMixin {
  late MobileScannerController _scannerController;
  late AnimationController _animationController;
  late Animation<double> _animation;

  bool _isFlashOn = false;
  bool _isDetecting = false;

  @override
  void initState() {
    super.initState();
    _scannerController = MobileScannerController(
      detectionSpeed: DetectionSpeed.normal,
      facing: CameraFacing.back,
      torchEnabled: _isFlashOn,
    );
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
    _animation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(_animationController);
  }

  @override
  void dispose() {
    _scannerController.dispose();
    _animationController.dispose();
    super.dispose();
  }

  // ── Helpers ───────────────────────────────────────────────────────────────

  void _toggleFlash() {
    setState(() {
      _isFlashOn = !_isFlashOn;
      _scannerController.toggleTorch();
    });
  }

  /// Mengurai teks QR dan mengambil "Nomor Identifikasi".
  String _parseNomorIdentifikasi(String raw) {
    for (var line in raw.split('\n')) {
      if (line.toLowerCase().contains('nomor identifikasi')) {
        final parts = line.split(':');
        return parts.length >= 2 ? parts.sublist(1).join(':').trim() : '';
      }
    }
    return raw.trim();
  }

  /// Baca QR dari foto di galeri; hasilnya masuk ke [_onDetect] seperti scan kamera.
  Future<void> _scanDariGaleri() async {
    final foto = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (foto == null || !mounted) return;
    final ketemu = await _scannerController.analyzeImage(foto.path);
    if (!ketemu && mounted) {
      await InfoDialog.showError(
        context,
        'Tidak ada QR code yang terbaca di gambar ini.',
      );
    }
  }

  // ── Scan handler ──────────────────────────────────────────────────────────

  Future<void> _onDetect(BarcodeCapture capture) async {
    if (_isDetecting) return;

    final rawText = capture.barcodes.first.rawValue;
    if (rawText == null || rawText.trim().isEmpty) {
      await InfoDialog.showError(context, 'QR tidak valid.');
      return;
    }

    final parsed = _parseNomorIdentifikasi(rawText);
    if (parsed.isEmpty) {
      await InfoDialog.showError(context, 'QR tidak dikenali.');
      return;
    }

    setState(() => _isDetecting = true);
    HapticFeedback.mediumImpact();
    await _scannerController.stop();

    try {
      final user = await Session.user();
      if (!mounted) return;
      if ((user?.role ?? '').toLowerCase() != 'inspektor') {
        await InfoDialog.showAccessDenied(context, 'Hanya inspektor yang dapat melakukan inspeksi.');
        return;
      }

      final data = (await Api.get('barang/${Uri.encodeComponent(parsed)}'))['data'];
      if (!mounted) return;
      if (data is! Map<String, dynamic>) {
        await InfoDialog.showError(context, 'Barang tidak ditemukan.');
        return;
      }

      final tipe = (data['tipe_barang_kategori'] ?? '').toString().toUpperCase();
      if (tipe != 'APAR' && tipe != 'HYDRANT') {
        await InfoDialog.showError(context, 'Barang bukan APAR atau Hydrant.');
        return;
      }

      await _showPreviewBarangDialog(data, parsed, Map<String, dynamic>.from(data['inspection_status'] ?? {}));
    } on ApiException catch (e) {
      if (mounted) await InfoDialog.showError(context, e.message);
    } catch (_) {
      if (mounted) await InfoDialog.showError(context, 'Tidak dapat terhubung ke server. Coba lagi.');
    } finally {
      if (mounted) {
        setState(() => _isDetecting = false);
        await _scannerController.start();
      }
    }
  }

  Future<void> _showPreviewBarangDialog(
    Map<String, dynamic> data,
    String qrCode,
    Map<String, dynamic> inspectionStatus,
  ) async {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => PreviewBarangDialog(
        data: data,
        qrCode: qrCode,
        inspectionStatus: inspectionStatus,
        // Scanner dinyalakan lagi oleh blok finally di _onDetect.
        onBatal: () => Navigator.of(context).pop(),
      ),
    );
  }

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          Positioned.fill(
            child: MobileScanner(
              controller: _scannerController,
              onDetect: _onDetect,
            ),
          ),
          Positioned.fill(
            child: QrScannerOverlay(
              animation: _animation,
              isFlashOn: _isFlashOn,
              terdeteksi: _isDetecting,
              onClose: () => Navigator.pop(context),
              onToggleFlash: _toggleFlash,
              onSwitchCamera: () => _scannerController.switchCamera(),
              onPickGallery: _scanDariGaleri,
            ),
          ),
        ],
      ),
    );
  }
}
