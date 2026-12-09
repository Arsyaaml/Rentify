import 'package:flutter/material.dart';
import '../constants/app_colors.dart';
import '../constants/app_formatters.dart';
import '../models/cost_estimation.dart';

class RidgeEstimatorCard extends StatefulWidget {
  const RidgeEstimatorCard({
    super.key,
    required this.estimation,
    this.title = 'Estimasi Biaya (Ridge Linear Regression)',
  });

  final CostEstimationResult estimation;
  final String title;

  @override
  State<RidgeEstimatorCard> createState() => _RidgeEstimatorCardState();
}

class _RidgeEstimatorCardState extends State<RidgeEstimatorCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final est = widget.estimation;
    final diff = est.deltaFromStandard;

    final Color statusColor = est.isModelLoading
        ? AppColors.teal
        : switch (est.modelStatus) {
            CostModelStatus.trained => AppColors.emerald,
            CostModelStatus.insufficientData =>
              est.errorMessage != null ? AppColors.danger : AppColors.warning,
            CostModelStatus.trainingFailed => AppColors.danger,
          };

    final String statusLabel = est.isModelLoading
        ? 'Memuat dataset...'
        : (!est.hasMlPrediction && est.errorMessage != null)
            ? 'Gagal memuat dataset'
            : est.modelStatus.label;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: statusColor.withValues(alpha: 0.35),
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryDark.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: est.hasMlPrediction
                      ? AppColors.emeraldSoft
                      : AppColors.warningSoft,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Icons.analytics_outlined,
                  color: est.hasMlPrediction
                      ? AppColors.primaryDark
                      : AppColors.warning,
                  size: 18,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.title,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      statusLabel,
                      style: TextStyle(
                        color: statusColor,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      est.hasMlPrediction
                          ? 'Estimasi Total Pembayaran'
                          : 'Status Estimasi ML',
                      style: const TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 11.5,
                      ),
                    ),
                    const SizedBox(height: 2),
                    if (est.isModelLoading)
                      const Text(
                        'Memuat & mengevaluasi data...',
                        style: TextStyle(
                          color: AppColors.teal,
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                        ),
                      )
                    else if (est.hasMlPrediction)
                      Text(
                        AppFormatters.rupiah(est.estimatedTotal!),
                        style: const TextStyle(
                          color: AppColors.primaryDark,
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.4,
                        ),
                      )
                    else
                      Text(
                        est.modelStatus == CostModelStatus.trainingFailed
                            ? 'Training model gagal'
                            : 'Estimasi ML belum tersedia',
                        style: TextStyle(
                          color: statusColor,
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  const Text(
                    'Tarif Dasar',
                    style: TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 11,
                    ),
                  ),
                  Text(
                    AppFormatters.rupiah(est.standardTotal),
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (est.discountAmount > 0)
                    Text(
                      'Net: ${AppFormatters.rupiah(est.netStandardTotal)}',
                      style: const TextStyle(
                        color: AppColors.emerald,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  if (diff != null && diff.abs() >= 500)
                    Text(
                      '${diff < 0 ? '-' : '+'}${AppFormatters.rupiah(diff.abs())}',
                      style: TextStyle(
                        color: diff < 0 ? AppColors.emerald : AppColors.orange,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                ],
              ),
            ],
          ),
          if (est.hasMlPrediction) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.emeraldSoft.withValues(alpha: 0.65),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Evaluasi Data Uji (${est.trainingSamples} train / ${est.testingSamples} test dari ${est.totalValidSamples} transaksi valid)',
                    style: const TextStyle(
                      color: AppColors.primaryDark,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'MAE: ${est.mae != null ? AppFormatters.rupiah(est.mae!) : '-'} • '
                    'RMSE: ${est.rmse != null ? AppFormatters.rupiah(est.rmse!) : '-'} • '
                    'R²: ${est.r2 != null ? est.r2!.toStringAsFixed(3) : 'N/A'}',
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (est.contributions.isNotEmpty) ...[
            const SizedBox(height: 10),
            InkWell(
              onTap: () => setState(() => _expanded = !_expanded),
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Text(
                      est.hasMlPrediction
                          ? 'Lihat fitur & kontribusi model'
                          : 'Lihat fitur input saat ini',
                      style: const TextStyle(
                        color: AppColors.emerald,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(
                      _expanded
                          ? Icons.keyboard_arrow_up_rounded
                          : Icons.keyboard_arrow_down_rounded,
                      size: 18,
                      color: AppColors.emerald,
                    ),
                  ],
                ),
              ),
            ),
            if (_expanded) ...[
              const Divider(color: AppColors.border, height: 16),
              for (final item in est.contributions)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${item.label} (${item.rawValue})',
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 11.5,
                          ),
                        ),
                      ),
                      Text(
                        item.contribution == null
                            ? 'Belum terlatih'
                            : '${item.contribution! >= 0 ? '+' : '-'}${AppFormatters.rupiah(item.contribution!.abs())}',
                        style: TextStyle(
                          color: item.contribution == null
                              ? AppColors.textMuted
                              : (item.contribution! >= 0
                                    ? AppColors.textPrimary
                                    : AppColors.emerald),
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ],
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: est.hasMlPrediction
                  ? AppColors.surfaceMuted
                  : AppColors.warningSoft.withValues(alpha: 0.7),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.info_outline_rounded,
                  size: 15,
                  color: statusColor,
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    est.disclaimer,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 11,
                      height: 1.35,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
