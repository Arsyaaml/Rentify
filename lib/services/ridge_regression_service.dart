import '../constants/app_formatters.dart';
import '../models/cost_estimation.dart';

/// Estimator biaya sewa menggunakan Ridge Linear Regression:
/// y_hat = intercept + sum(w_i * z_i)
/// dengan fitur:
/// 1. Durasi sewa (hari)
/// 2. Jumlah barang (unit)
/// 3. Harga per hari (Rp)
/// 4. Status paket (0 = satuan, 1 = paket hemat)
/// 5. Interaksi antarfitur:
///    - duration * quantity
///    - duration * pricePerDay
///    - quantity * pricePerDay
///    - duration * quantity * pricePerDay
///    - isPackage * (duration * quantity * pricePerDay)
///
/// Catatan transparansi:
/// Koefisien default di bawah ini adalah bobot baseline untuk demo Ridge Regression
/// dan belum divalidasi/dilatih ulang dengan data transaksi nyata pengguna.
class RidgeRegressionService {
  const RidgeRegressionService({
    this.isValidatedWithRealData = false,
  });

  final bool isValidatedWithRealData;

  // Baseline Ridge L2 regression coefficients (rupiah space)
  // Dapat diperbarui sesuai model terlatih dari aplikasi web Rentify.
  static const double _intercept = 2500.0;
  static const double _wDuration = 850.0;
  static const double _wQuantity = 1200.0;
  static const double _wPricePerDay = 0.04;
  static const double _wIsPackage = -4500.0;

  // Feature interactions
  static const double _wDurationXQuantity = 350.0;
  static const double _wDurationXPrice = 0.02;
  static const double _wQuantityXPrice = 0.015;
  static const double _wCoreInteraction = 0.94;
  static const double _wPackageInteraction = -0.085;

  CostEstimationResult estimate({
    required int durationDays,
    required int quantity,
    required double pricePerDay,
    required bool isPackage,
  }) {
    final safeDuration = durationDays < 1 ? 1 : durationDays;
    final safeQty = quantity < 1 ? 1 : quantity;
    final safePrice = pricePerDay < 0 ? 0.0 : pricePerDay;
    final pkgFlag = isPackage ? 1.0 : 0.0;

    final standardTotal = safeDuration * safeQty * safePrice;

    // Interaksi antarfitur
    final durationXQty = (safeDuration * safeQty).toDouble();
    final durationXPrice = safeDuration * safePrice;
    final qtyXPrice = safeQty * safePrice;
    final coreInteraction = safeDuration * safeQty * safePrice;
    final pkgInteraction = pkgFlag * coreInteraction;

    final cDuration = _wDuration * safeDuration;
    final cQuantity = _wQuantity * safeQty;
    final cPrice = _wPricePerDay * safePrice;
    final cPackage = _wIsPackage * pkgFlag;
    final cInteraction =
        (_wDurationXQuantity * durationXQty) +
        (_wDurationXPrice * durationXPrice) +
        (_wQuantityXPrice * qtyXPrice) +
        (_wCoreInteraction * coreInteraction) +
        (_wPackageInteraction * pkgInteraction);

    final rawPrediction =
        _intercept + cDuration + cQuantity + cPrice + cPackage + cInteraction;

    // Pastikan estimasi tetap realistis (>= 0 dan dibulatkan ke Rp 500 terdekat)
    final clamped = rawPrediction < 0 ? 0.0 : rawPrediction;
    final rounded = (clamped / 500).round() * 500.0;

    return CostEstimationResult(
      estimatedTotal: rounded,
      standardTotal: standardTotal,
      durationDays: safeDuration,
      quantity: safeQty,
      pricePerDay: safePrice,
      isPackage: isPackage,
      isValidatedWithRealData: isValidatedWithRealData,
      contributions: [
        FeatureContribution(
          label: 'Durasi sewa',
          rawValue: '$safeDuration hari',
          contribution: cDuration,
        ),
        FeatureContribution(
          label: 'Jumlah barang',
          rawValue: '$safeQty unit',
          contribution: cQuantity,
        ),
        FeatureContribution(
          label: 'Harga per hari',
          rawValue: AppFormatters.rupiah(safePrice),
          contribution: cPrice,
        ),
        FeatureContribution(
          label: 'Status paket',
          rawValue: isPackage ? 'Paket Hemat (1)' : 'Satuan (0)',
          contribution: cPackage,
        ),
        FeatureContribution(
          label: 'Interaksi antarfitur',
          rawValue: 'Durasi x Unit x Harga${isPackage ? ' x Paket' : ''}',
          contribution: cInteraction,
        ),
      ],
    );
  }
}
