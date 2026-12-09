import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../constants/app_colors.dart';
import '../constants/app_formatters.dart';
import '../constants/supabase_config.dart';
import '../models/order.dart';
import '../providers/auth_provider.dart';
import '../providers/cart_provider.dart';
import '../providers/cost_model_provider.dart';
import '../providers/order_provider.dart';
import '../widgets/ridge_estimator_card.dart';
import 'login_screen.dart';
import 'order_detail_screen.dart';
import 'qris_payment_screen.dart';

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  String _pickupMethod = 'Ambil di Basecamp';
  String _paymentMethod = 'QRIS';

  final GlobalKey<FormState> _recipientFormKey = GlobalKey<FormState>();
  final TextEditingController _recipientNameCtrl = TextEditingController();
  final TextEditingController _recipientPhoneCtrl = TextEditingController();
  final TextEditingController _deliveryAddressCtrl = TextEditingController();
  final TextEditingController _deliveryLandmarkCtrl = TextEditingController();
  final TextEditingController _notesController = TextEditingController();

  bool _submitting = false;
  bool _prefilledRecipient = false;

  static const _pickupOptions = [
    'Ambil di Basecamp',
    'Diantar Kurir Lokal',
  ];

  static const _paymentOptions = [
    'QRIS',
    'Bayar di Tempat',
  ];

  bool get _isLocalCourier => _pickupMethod == 'Diantar Kurir Lokal';

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_prefilledRecipient) return;
    final profile = context.read<AuthProvider>().profile;
    if (profile != null) {
      if (_recipientNameCtrl.text.isEmpty &&
          profile.fullName.trim().isNotEmpty) {
        _recipientNameCtrl.text = profile.fullName.trim();
      }
      if (_recipientPhoneCtrl.text.isEmpty &&
          profile.phone.trim().isNotEmpty) {
        _recipientPhoneCtrl.text = profile.phone.trim();
      }
      if (_deliveryAddressCtrl.text.isEmpty &&
          profile.address.trim().isNotEmpty) {
        _deliveryAddressCtrl.text = profile.address.trim();
      }
    }
    _prefilledRecipient = true;
  }

  @override
  void dispose() {
    _recipientNameCtrl.dispose();
    _recipientPhoneCtrl.dispose();
    _deliveryAddressCtrl.dispose();
    _deliveryLandmarkCtrl.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _submitOrder() async {
    if (_submitting) return;

    try {
      var auth = context.read<AuthProvider>();

      // 1. Periksa autentikasi pengguna.
      if (SupabaseConfig.isConfigured && !auth.isLoggedIn) {
        final loggedIn = await Navigator.of(context).push<bool>(
          MaterialPageRoute<bool>(
            builder: (_) => const LoginScreen(),
          ),
        );

        if (!mounted) return;
        if (loggedIn != true) return;
        auth = context.read<AuthProvider>();
      }

      if (SupabaseConfig.isConfigured &&
          (!auth.isLoggedIn ||
              auth.currentUserId.isEmpty ||
              auth.currentUserId == 'local-user')) {
        throw Exception('Login belum berhasil. Silakan login kembali.');
      }

      // 2. Periksa keranjang.
      final cart = context.read<CartProvider>();
      if (cart.isEmpty) {
        throw Exception('Keranjang masih kosong.');
      }

      // 2b. Validasi data penerima jika diantar kurir lokal.
      if (_isLocalCourier) {
        final isValid = _recipientFormKey.currentState?.validate() ?? false;
        if (!isValid) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Lengkapi nama penerima, nomor HP aktif, dan alamat lengkap terlebih dahulu.',
              ),
              backgroundColor: AppColors.danger,
            ),
          );
          return;
        }
      }

      setState(() => _submitting = true);

      // 3. Ambil estimasi biaya (ML hanya tersedia jika sudah terlatih data nyata).
      final costModel = CostModelProvider.maybeRead(context);
      final estimation = cart.buildCartRidgeEstimation(
        trainingReport: costModel?.report,
        isModelLoading: costModel?.isLoading ?? false,
      );

      // 4. Simpan pesanan melalui OrderProvider (status pembayaran tetap pending).
      final order = await context.read<OrderProvider>().placeOrder(
        userId: auth.currentUserId,
        items: cart.items,
        subtotal: cart.subtotal,
        discount: cart.discount,
        totalPrice: cart.totalAmount,
        estimatedRidgeCost: estimation?.estimatedTotal ?? cart.totalAmount,
        pickupMethod: _pickupMethod,
        paymentMethod: _paymentMethod,
        notes: _notesController.text.trim().isEmpty
            ? null
            : _notesController.text.trim(),
        recipientName: _isLocalCourier ? _recipientNameCtrl.text.trim() : null,
        recipientPhone:
            _isLocalCourier ? _recipientPhoneCtrl.text.trim() : null,
        deliveryAddress:
            _isLocalCourier ? _deliveryAddressCtrl.text.trim() : null,
        deliveryLandmark: _isLocalCourier &&
                _deliveryLandmarkCtrl.text.trim().isNotEmpty
            ? _deliveryLandmarkCtrl.text.trim()
            : null,
      );

      // 5. Kosongkan keranjang HANYA setelah order berhasil tersimpan.
      cart.clear();

      if (!mounted) return;

      // 6. Tampilkan dialog keberhasilan yang jujur soal status pembayaran pending.
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          icon: const Icon(
            Icons.check_circle_rounded,
            color: AppColors.emerald,
            size: 48,
          ),
          title: const Text(
            'Pesanan Berhasil Dibuat!',
            style: TextStyle(fontWeight: FontWeight.w800),
          ),
          content: Text(
            'Kode pesanan ${order.orderCode} sudah tersimpan.\n\n'
            'Status Pesanan: ${order.status.label}\n'
            'Status Pembayaran: ${order.paymentStatus.label}\n\n'
            'Pembayaran belum otomatis dianggap lunas sebelum verifikasi pembayaran diterima.',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 13, height: 1.4),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(ctx);
                Navigator.of(context).popUntil((route) => route.isFirst);
              },
              child: const Text('Ke Home'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.pop(ctx);
                Navigator.of(context).pushReplacement(
                  MaterialPageRoute<void>(
                    builder: (_) => order.isQris
                        ? QrisPaymentScreen(orderId: order.id)
                        : OrderDetailScreen(orderId: order.id),
                  ),
                );
              },
              child: Text(
                order.isQris ? 'Bayar QRIS' : 'Detail Pesanan',
              ),
            ),
          ],
        ),
      );
    } catch (e, stackTrace) {
      debugPrint('[Rentify] Checkout gagal: $e');
      debugPrint('$stackTrace');

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Checkout gagal: ${e.toString().replaceFirst('Exception: ', '')}',
          ),
          backgroundColor: AppColors.danger,
          duration: const Duration(seconds: 6),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>();
    final costModel = CostModelProvider.maybeWatch(context);
    final estimation = cart.buildCartRidgeEstimation(
      trainingReport: costModel?.report,
      isModelLoading: costModel?.isLoading ?? false,
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Checkout Sewa'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 110),
        children: [
          const _SectionTitle('Ringkasan Perlengkapan'),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              children: [
                for (int i = 0; i < cart.items.length; i++) ...[
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${cart.items[i].quantity}x '
                              '${cart.items[i].product.name}',
                              style: const TextStyle(
                                color: AppColors.textPrimary,
                                fontWeight: FontWeight.w700,
                                fontSize: 13.5,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${AppFormatters.dateRange(cart.items[i].startDate, cart.items[i].endDate)} (${cart.items[i].durationDays} hari)',
                              style: const TextStyle(
                                color: AppColors.textMuted,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        AppFormatters.rupiah(cart.items[i].subtotal),
                        style: const TextStyle(
                          color: AppColors.primaryDark,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  if (i < cart.items.length - 1)
                    const Divider(color: AppColors.border, height: 20),
                ],
                const Divider(color: AppColors.border, height: 22),
                _SummaryLine(
                  label: 'Subtotal',
                  value: AppFormatters.rupiah(cart.subtotal),
                ),
                if (cart.discount > 0) ...[
                  const SizedBox(height: 6),
                  _SummaryLine(
                    label: 'Diskon (${cart.promoCode})',
                    value: '-${AppFormatters.rupiah(cart.discount)}',
                    highlight: true,
                  ),
                ],
                const SizedBox(height: 8),
                _SummaryLine(
                  label: 'Total Tagihan',
                  value: AppFormatters.rupiah(cart.totalAmount),
                  bold: true,
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          const _SectionTitle('Metode Pengambilan'),
          const SizedBox(height: 8),
          ..._pickupOptions.map(
            (opt) => _ChoiceCard(
              title: opt,
              selected: _pickupMethod == opt,
              onTap: _submitting
                  ? () {}
                  : () => setState(() => _pickupMethod = opt),
            ),
          ),
          const SizedBox(height: 8),
          if (!_isLocalCourier)
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              child: const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.storefront_rounded,
                    size: 18,
                    color: AppColors.teal,
                  ),
                  SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Lokasi Pengambilan Basecamp',
                          style: TextStyle(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          RentalOrder.basecampLocationInfo,
                          style: TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 12,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            )
          else
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.teal.withValues(alpha: 0.45)),
              ),
              child: Form(
                key: _recipientFormKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(
                          Icons.local_shipping_outlined,
                          size: 18,
                          color: AppColors.teal,
                        ),
                        SizedBox(width: 8),
                        Text(
                          'Data Penerima Kurir Lokal',
                          style: TextStyle(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w700,
                            fontSize: 13.5,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _recipientNameCtrl,
                      enabled: !_submitting,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        labelText: 'Nama penerima',
                        hintText: 'Masukkan nama penerima',
                        prefixIcon: Icon(Icons.person_outline_rounded),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Nama penerima wajib diisi';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: _recipientPhoneCtrl,
                      enabled: !_submitting,
                      keyboardType: TextInputType.phone,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        labelText: 'Nomor HP aktif',
                        hintText: 'Contoh: 081234567890',
                        prefixIcon: Icon(Icons.phone_outlined),
                      ),
                      validator: (value) {
                        final raw = value?.trim() ?? '';
                        if (raw.isEmpty) {
                          return 'Nomor HP aktif wajib diisi';
                        }
                        final digits = raw.replaceAll(RegExp(r'\D'), '');
                        if (digits.length < 9) {
                          return 'Masukkan nomor HP minimal 9 digit';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: _deliveryAddressCtrl,
                      enabled: !_submitting,
                      maxLines: 3,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        labelText: 'Alamat lengkap',
                        hintText: 'Jalan, nomor rumah, RT/RW, kelurahan, kecamatan',
                        prefixIcon: Icon(Icons.location_on_outlined),
                        alignLabelWithHint: true,
                      ),
                      validator: (value) {
                        final trimmed = value?.trim() ?? '';
                        if (trimmed.isEmpty) {
                          return 'Alamat lengkap wajib diisi';
                        }
                        if (trimmed.length < 6) {
                          return 'Masukkan alamat pengantaran yang lebih lengkap';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: _deliveryLandmarkCtrl,
                      enabled: !_submitting,
                      maxLines: 2,
                      decoration: const InputDecoration(
                        labelText: 'Patokan lokasi / detail tambahan (opsional)',
                        hintText: 'Contoh: Rumah pagar hitam sebelah masjid',
                        prefixIcon: Icon(Icons.signpost_outlined),
                        alignLabelWithHint: true,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 14),
          const _SectionTitle('Metode Pembayaran'),
          const SizedBox(height: 8),
          ..._paymentOptions.map(
            (opt) => _ChoiceCard(
              title: opt,
              selected: _paymentMethod == opt,
              onTap: _submitting
                  ? () {}
                  : () => setState(() => _paymentMethod = opt),
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.warningSoft,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: AppColors.warning.withValues(alpha: 0.35),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.info_outline_rounded,
                  size: 18,
                  color: AppColors.warning,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _paymentMethod == 'QRIS'
                        ? 'Setelah pesanan dibuat, scan QRIS Rentify dengan nominal yang sama lalu unggah bukti transfer. Status pembayaran tetap pending/waiting_verification hingga diverifikasi admin (tidak otomatis dianggap lunas).'
                        : 'Pembayaran dilakukan langsung saat pengambilan alat. Pesanan dibuat dengan status pembayaran "pending" hingga diterima dan diverifikasi admin.',
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          const _SectionTitle('Catatan Tambahan (Opsional)'),
          const SizedBox(height: 8),
          TextField(
            controller: _notesController,
            maxLines: 2,
            enabled: !_submitting,
            decoration: const InputDecoration(
              hintText: 'Contoh: Ambil jam 08.00 WIB sebelum berangkat',
            ),
          ),
          if (estimation != null) ...[
            const SizedBox(height: 18),
            RidgeEstimatorCard(estimation: estimation),
          ],
        ],
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
        decoration: const BoxDecoration(
          color: AppColors.surface,
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            width: double.infinity,
            height: 52,
            child: FilledButton(
              onPressed: _submitting || cart.isEmpty ? null : _submitOrder,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.orange,
              ),
              child: _submitting
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.4,
                        color: Colors.white,
                      ),
                    )
                  : Text(
                      'Buat Pesanan • '
                      '${AppFormatters.rupiah(cart.totalAmount)}',
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SummaryLine extends StatelessWidget {
  const _SummaryLine({
    required this.label,
    required this.value,
    this.bold = false,
    this.highlight = false,
  });

  final String label;
  final String value;
  final bool bold;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          label,
          style: TextStyle(
            color: bold ? AppColors.textPrimary : AppColors.textSecondary,
            fontSize: bold ? 14 : 13,
            fontWeight: bold ? FontWeight.w800 : FontWeight.w500,
          ),
        ),
        const Spacer(),
        Text(
          value,
          style: TextStyle(
            color: highlight
                ? AppColors.emerald
                : (bold ? AppColors.primaryDark : AppColors.textPrimary),
            fontSize: bold ? 16 : 13.5,
            fontWeight: bold ? FontWeight.w800 : FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        color: AppColors.textPrimary,
        fontSize: 15,
        fontWeight: FontWeight.w800,
      ),
    );
  }
}

class _ChoiceCard extends StatelessWidget {
  const _ChoiceCard({
    required this.title,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 13,
            ),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: selected ? AppColors.emerald : AppColors.border,
                width: selected ? 1.5 : 1,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  selected
                      ? Icons.radio_button_checked_rounded
                      : Icons.radio_button_off_rounded,
                  color: selected ? AppColors.emerald : AppColors.textMuted,
                  size: 20,
                ),
                const SizedBox(width: 10),
                Text(
                  title,
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    fontSize: 13.5,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
