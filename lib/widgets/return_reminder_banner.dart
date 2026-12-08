import 'package:flutter/material.dart';
import '../constants/app_colors.dart';
import '../constants/app_formatters.dart';
import '../models/order.dart';

class ReturnReminderBanner extends StatelessWidget {
  const ReturnReminderBanner({
    super.key,
    required this.reminders,
    required this.onTapOrder,
  });

  final List<RentalOrder> reminders;
  final VoidCallback onTapOrder;

  @override
  Widget build(BuildContext context) {
    if (reminders.isEmpty) return const SizedBox.shrink();
    final first = reminders.first;
    final days = first.daysUntilReturn;
    final isOverdue = days < 0;
    final statusText = isOverdue
        ? 'Terlambat ${days.abs()} hari! Segera kembalikan alat.'
        : days == 0
        ? 'Jatuh tempo pengembalian hari ini (${AppFormatters.shortDate(first.endDate)}).'
        : 'Pengembalian dalam 1 hari (${AppFormatters.shortDate(first.endDate)}).';

    return Material(
      color: isOverdue ? AppColors.dangerSoft : AppColors.orangeSoft,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTapOrder,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: isOverdue ? AppColors.danger : AppColors.orange,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.alarm_rounded,
                  color: Colors.white,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Pengingat Pengembalian (${first.orderCode})',
                      style: TextStyle(
                        color: isOverdue
                            ? AppColors.danger
                            : AppColors.textPrimary,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      statusText,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
