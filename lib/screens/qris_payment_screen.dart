import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../constants/app_colors.dart';
import '../constants/app_formatters.dart';
import '../models/order.dart';
import '../providers/auth_provider.dart';
import '../providers/order_provider.dart';

class QrisPaymentScreen extends StatefulWidget {
  const QrisPaymentScreen({super.key, required this.orderId});

  final String orderId;

  @override
  State<QrisPaymentScreen> createState() => _QrisPaymentScreenState();
}

class _QrisPaymentScreenState extends State<QrisPaymentScreen> {
  final ImagePicker _picker = ImagePicker();
  Uint8List? _selectedBytes;
  String? _selectedFileName;
  Future<String?>? _signedUrlFuture;
  Future<Uint8List?>? _localProofFuture;
  String? _loadedProofPath;

  void _ensureProofFuture(OrderProvider ordersProvider, RentalOrder order) {
    final path = order.paymentProofPath;
    if (path == null || path.isEmpty) return;
    if (_loadedProofPath == path) return;
    _loadedProofPath = path;
    if (path.startsWith('local-proof/')) {
      _localProofFuture = ordersProvider.getLocalPaymentProofBytes(order.id);
      _signedUrlFuture = null;
    } else {
      _signedUrlFuture = ordersProvider.getPaymentProofSignedUrl(path);
      _localProofFuture = null;
    }
  }

  Future<void> _copyAmount(double totalPrice) async {
    final nominal = totalPrice.round().toString();
    await Clipboard.setData(ClipboardData(text: nominal));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Nominal $nominal berhasil disalin'),
        backgroundColor: AppColors.emerald,
      ),
    );
  }

  Future<void> _pickProofImage() async {
    try {
      final picked = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1600,
        imageQuality: 85,
      );
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      if (!mounted) return;
      setState(() {
        _selectedBytes = bytes;
        _selectedFileName = picked.name;
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal memilih gambar: $e'),
          backgroundColor: AppColors.danger,
        ),
      );
    }
  }

  Future<void> _submitProof(RentalOrder order) async {
    final bytes = _selectedBytes;
    final fileName = _selectedFileName;
    if (bytes == null || fileName == null) return;

    final auth = context.read<AuthProvider>();
    final ordersProvider = context.read<OrderProvider>();

    try {
      await ordersProvider.uploadPaymentProof(
        orderId: order.id,
        userId: auth.currentUserId,
        bytes: bytes,
        fileName: fileName,
      );
      if (!mounted) return;
      setState(() {
        _selectedBytes = null;
        _selectedFileName = null;
        _loadedProofPath = null;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Bukti pembayaran terkirim. Status menjadi Menunggu Verifikasi admin.',
          ),
          backgroundColor: AppColors.emerald,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Gagal mengunggah bukti: ${e.toString().replaceFirst('Exception: ', '')}',
          ),
          backgroundColor: AppColors.danger,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final ordersProvider = context.watch<OrderProvider>();
    final matching = ordersProvider.orders.where((o) => o.id == widget.orderId);

    if (matching.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Pembayaran QRIS')),
        body: const Center(child: Text('Pesanan tidak ditemukan.')),
      );
    }

    final order = matching.first;
    _ensureProofFuture(ordersProvider, order);

    final (Color statusColor, String statusNote) = switch (order.paymentStatus) {
      PaymentStatus.pending => (
        AppColors.warning,
        'Belum membayar. Silakan scan QRIS lalu unggah bukti transfer.',
      ),
      PaymentStatus.waitingVerification => (
        AppColors.teal,
        'Bukti pembayaran sudah diunggah. Menunggu verifikasi admin.',
      ),
      PaymentStatus.paid => (
        AppColors.emerald,
        'Pembayaran sudah diverifikasi admin (Lunas).',
      ),
      PaymentStatus.rejected => (
        AppColors.danger,
        'Bukti pembayaran ditolak admin. Silakan unggah ulang bukti yang valid.',
      ),
    };

    return Scaffold(
      appBar: AppBar(title: Text('Pembayaran QRIS • ${order.orderCode}')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
            children: [
              // Total Tagihan + Tombol Salin Nominal
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Text(
                          'Total Tagihan',
                          style: TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: statusColor.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            order.paymentStatus.label,
                            style: TextStyle(
                              color: statusColor,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            AppFormatters.rupiah(order.totalPrice),
                            style: const TextStyle(
                              color: AppColors.primaryDark,
                              fontSize: 24,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.4,
                            ),
                          ),
                        ),
                        OutlinedButton.icon(
                          onPressed: () => _copyAmount(order.totalPrice),
                          icon: const Icon(Icons.copy_rounded, size: 16),
                          label: const Text('Salin Nominal'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.primaryDark,
                            side: const BorderSide(
                              color: AppColors.primaryDark,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(11),
                      decoration: BoxDecoration(
                        color: AppColors.orangeSoft,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.info_outline_rounded,
                            size: 17,
                            color: AppColors.orange,
                          ),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Masukkan nominal pembayaran yang persis sama dengan total tagihan di atas agar proses verifikasi admin berjalan lancar.',
                              style: TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 12,
                                height: 1.4,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Gambar QRIS Rentify
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.border),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primaryDark.withValues(alpha: 0.04),
                      blurRadius: 14,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    const Text(
                      'Scan QRIS Rentify',
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Mendukung seluruh e-wallet & mobile banking berlogo QRIS',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 14),
                    ConstrainedBox(
                      constraints: const BoxConstraints(
                        maxWidth: 360,
                        maxHeight: 420,
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: Image.asset(
                          'assets/images/qris_rentify.jpeg',
                          fit: BoxFit.contain,
                          errorBuilder: (_, _, _) => Container(
                            height: 220,
                            alignment: Alignment.center,
                            color: AppColors.productImageBg,
                            child: const Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.qr_code_2_rounded,
                                  size: 64,
                                  color: AppColors.textMuted,
                                ),
                                SizedBox(height: 8),
                                Text('Gambar QRIS gagal dimuat'),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Status Pembayaran & Upload Bukti
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Bukti Pembayaran',
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      statusNote,
                      style: TextStyle(
                        color: statusColor,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        height: 1.4,
                      ),
                    ),
                    if (_selectedBytes != null) ...[
                      const SizedBox(height: 12),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: Container(
                          height: 220,
                          color: AppColors.productImageBg,
                          child: Image.memory(
                            _selectedBytes!,
                            fit: BoxFit.contain,
                          ),
                        ),
                      ),
                    ] else if (order.paymentProofPath != null &&
                        order.paymentProofPath!.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      _UploadedProofPreview(
                        signedUrlFuture: _signedUrlFuture,
                        localBytesFuture: _localProofFuture,
                      ),
                    ],
                    if (order.canUploadPaymentProof) ...[
                      const SizedBox(height: 14),
                      OutlinedButton.icon(
                        onPressed: ordersProvider.isUploadingProof
                            ? null
                            : _pickProofImage,
                        icon: const Icon(Icons.upload_file_rounded),
                        label: Text(
                          _selectedBytes == null
                              ? (order.paymentStatus == PaymentStatus.rejected
                                    ? 'Pilih Ulang Foto Bukti'
                                    : 'Pilih Foto Bukti Pembayaran')
                              : 'Ganti Foto Bukti',
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.primaryDark,
                          side: const BorderSide(color: AppColors.primaryDark),
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                      if (_selectedBytes != null) ...[
                        const SizedBox(height: 10),
                        FilledButton(
                          onPressed: ordersProvider.isUploadingProof
                              ? null
                              : () => _submitProof(order),
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.orange,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                          ),
                          child: ordersProvider.isUploadingProof
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Text('Kirim Bukti Pembayaran'),
                        ),
                      ],
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _UploadedProofPreview extends StatelessWidget {
  const _UploadedProofPreview({
    required this.signedUrlFuture,
    required this.localBytesFuture,
  });

  final Future<String?>? signedUrlFuture;
  final Future<Uint8List?>? localBytesFuture;

  @override
  Widget build(BuildContext context) {
    if (localBytesFuture != null) {
      return FutureBuilder<Uint8List?>(
        future: localBytesFuture,
        builder: (context, snapshot) {
          final bytes = snapshot.data;
          if (bytes == null) return const SizedBox.shrink();
          return ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: Container(
              height: 200,
              color: AppColors.productImageBg,
              child: Image.memory(bytes, fit: BoxFit.contain),
            ),
          );
        },
      );
    }

    if (signedUrlFuture == null) return const SizedBox.shrink();

    return FutureBuilder<String?>(
      future: signedUrlFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const SizedBox(
            height: 120,
            child: Center(
              child: CircularProgressIndicator(color: AppColors.primaryDark),
            ),
          );
        }
        final url = snapshot.data;
        if (url == null || url.isEmpty) {
          return Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.surfaceMuted,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Text(
              'Bukti pembayaran tersimpan di Supabase Storage private.',
              style: TextStyle(color: AppColors.textMuted, fontSize: 12),
            ),
          );
        }
        return ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: Container(
            height: 220,
            color: AppColors.productImageBg,
            child: Image.network(
              url,
              fit: BoxFit.contain,
              errorBuilder: (_, _, _) => const Center(
                child: Text('Gagal memuat pratinjau bukti pembayaran.'),
              ),
            ),
          ),
        );
      },
    );
  }
}
