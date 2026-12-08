import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../constants/app_colors.dart';
import '../constants/app_formatters.dart';
import '../models/order.dart';
import '../providers/auth_provider.dart';
import '../providers/order_provider.dart';
import 'qris_payment_screen.dart';

class OrderDetailScreen extends StatelessWidget {
  const OrderDetailScreen({super.key, required this.orderId});

  final String orderId;

  @override
  Widget build(BuildContext context) {
    final ordersProvider = context.watch<OrderProvider>();
    final auth = context.watch<AuthProvider>();
    final matching = ordersProvider.orders.where((o) => o.id == orderId);
    if (matching.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Detail Pesanan')),
        body: const Center(child: Text('Pesanan tidak ditemukan.')),
      );
    }
    final order = matching.first;

    final String paymentNotice = switch (order.paymentStatus) {
      PaymentStatus.pending =>
        order.isQris
            ? 'Pesanan belum dibayar. Scan QRIS Rentify dan unggah bukti pembayaran agar admin dapat memverifikasi.'
            : 'Pesanan menggunakan Bayar di Tempat. Pembayaran belum lunas hingga diverifikasi admin.',
      PaymentStatus.waitingVerification =>
        'Bukti pembayaran sudah diunggah. Menunggu verifikasi admin sebelum status berubah menjadi Lunas.',
      PaymentStatus.rejected =>
        'Bukti pembayaran ditolak oleh admin. Silakan unggah ulang bukti pembayaran yang jelas dan sesuai total tagihan.',
      PaymentStatus.paid => '',
    };

    return Scaffold(
      appBar: AppBar(title: Text('Detail ${order.orderCode}')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        children: [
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
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Status Pesanan',
                            style: TextStyle(
                              color: AppColors.textMuted,
                              fontSize: 11.5,
                            ),
                          ),
                          const SizedBox(height: 4),
                          _StatusChip(
                            label: order.status.label,
                            color: _orderStatusColor(order.status),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Status Pembayaran',
                            style: TextStyle(
                              color: AppColors.textMuted,
                              fontSize: 11.5,
                            ),
                          ),
                          const SizedBox(height: 4),
                          _StatusChip(
                            label: order.paymentStatus.label,
                            color: _paymentStatusColor(order.paymentStatus),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const Divider(color: AppColors.border, height: 24),
                _MetaRow(
                  label: 'Tanggal Sewa',
                  value:
                      '${AppFormatters.dateRange(order.startDate, order.endDate)} (${order.durationDays} hari)',
                ),
                const SizedBox(height: 6),
                _MetaRow(label: 'Pengambilan', value: order.pickupMethod),
                const SizedBox(height: 6),
                _MetaRow(label: 'Metode Bayar', value: order.paymentMethod),
                if (order.notes != null && order.notes!.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  _MetaRow(label: 'Catatan', value: order.notes!),
                ],
              ],
            ),
          ),
          if (order.paymentStatus != PaymentStatus.paid &&
              order.status != RentalStatus.cancelled) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: order.paymentStatus == PaymentStatus.rejected
                    ? AppColors.dangerSoft
                    : AppColors.warningSoft,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: _paymentStatusColor(order.paymentStatus)
                      .withValues(alpha: 0.35),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.payments_outlined,
                    color: _paymentStatusColor(order.paymentStatus),
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      paymentNotice,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12.5,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (order.isQris && order.status != RentalStatus.cancelled) ...[
            const SizedBox(height: 12),
            SizedBox(
              height: 48,
              child: FilledButton.icon(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => QrisPaymentScreen(orderId: order.id),
                    ),
                  );
                },
                style: FilledButton.styleFrom(
                  backgroundColor: order.canUploadPaymentProof
                      ? AppColors.orange
                      : AppColors.primaryDark,
                ),
                icon: const Icon(Icons.qr_code_2_rounded),
                label: Text(
                  order.canUploadPaymentProof
                      ? (order.paymentStatus == PaymentStatus.rejected
                            ? 'Upload Ulang Bukti QRIS'
                            : 'Bayar QRIS & Upload Bukti')
                      : 'Lihat QRIS & Bukti Pembayaran',
                ),
              ),
            ),
          ],
          const SizedBox(height: 18),
          const Text(
            'Item Perlengkapan',
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 15,
              fontWeight: FontWeight.w800,
            ),
          ),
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
                for (int i = 0; i < order.items.length; i++) ...[
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${order.items[i].quantity}x ${order.items[i].productName}',
                              style: const TextStyle(
                                color: AppColors.textPrimary,
                                fontWeight: FontWeight.w700,
                                fontSize: 13.5,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${AppFormatters.rupiah(order.items[i].pricePerDay)}/hari • ${order.items[i].rentalDays} hari',
                              style: const TextStyle(
                                color: AppColors.textMuted,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        AppFormatters.rupiah(order.items[i].subtotal),
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  if (i < order.items.length - 1)
                    const Divider(color: AppColors.border, height: 18),
                ],
                const Divider(color: AppColors.border, height: 24),
                _MetaRow(
                  label: 'Subtotal',
                  value: AppFormatters.rupiah(order.effectiveSubtotal),
                ),
                if (order.discount > 0) ...[
                  const SizedBox(height: 6),
                  _MetaRow(
                    label: 'Diskon',
                    value: '-${AppFormatters.rupiah(order.discount)}',
                  ),
                ],
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Text(
                      'Total Tagihan',
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      AppFormatters.rupiah(order.totalPrice),
                      style: const TextStyle(
                        color: AppColors.primaryDark,
                        fontWeight: FontWeight.w800,
                        fontSize: 17,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          if (order.status.canMarkReturned)
            SizedBox(
              height: 48,
              child: FilledButton.icon(
                onPressed: () async {
                  await ordersProvider.markOrderReturned(
                    order.id,
                    userId: auth.currentUserId,
                  );
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Pengembalian diajukan. Menunggu verifikasi admin.',
                        ),
                      ),
                    );
                  }
                },
                icon: const Icon(Icons.assignment_return_outlined),
                label: const Text('Ajukan Pengembalian Alat'),
              ),
            ),
          if (order.status.canCancel &&
              order.paymentStatus == PaymentStatus.pending) ...[
            const SizedBox(height: 10),
            SizedBox(
              height: 48,
              child: OutlinedButton(
                onPressed: () async {
                  await ordersProvider.cancelOrder(
                    order.id,
                    userId: auth.currentUserId,
                  );
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Pesanan dibatalkan.')),
                    );
                  }
                },
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.danger,
                  side: const BorderSide(color: AppColors.danger),
                ),
                child: const Text('Batalkan Pesanan'),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Color _orderStatusColor(RentalStatus status) {
    return switch (status) {
      RentalStatus.pending => AppColors.warning,
      RentalStatus.confirmed => AppColors.primaryDark,
      RentalStatus.rented => AppColors.orange,
      RentalStatus.returned => AppColors.teal,
      RentalStatus.completed => AppColors.emerald,
      RentalStatus.cancelled => AppColors.danger,
    };
  }

  Color _paymentStatusColor(PaymentStatus status) {
    return switch (status) {
      PaymentStatus.pending => AppColors.warning,
      PaymentStatus.waitingVerification => AppColors.teal,
      PaymentStatus.paid => AppColors.emerald,
      PaymentStatus.rejected => AppColors.danger,
    };
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _MetaRow extends StatelessWidget {
  const _MetaRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 110,
          child: Text(
            label,
            style: const TextStyle(color: AppColors.textMuted, fontSize: 12.5),
          ),
        ),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}
