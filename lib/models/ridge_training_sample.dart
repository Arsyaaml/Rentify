class RidgeTrainingSample {
  const RidgeTrainingSample({
    required this.rentalDays,
    required this.totalQuantity,
    required this.itemVarietyCount,
    required this.baseDailySum,
    required this.packageRatio,
    required this.discountAmount,
    required this.actualTotal,
  });

  static const int featureCount = 6;

  static const List<String> featureNames = [
    'rental_days',
    'total_quantity',
    'item_variety_count',
    'base_daily_sum',
    'package_ratio',
    'discount_amount',
  ];

  final int rentalDays;
  final int totalQuantity;
  final int itemVarietyCount;
  final double baseDailySum;
  final double packageRatio;
  final double discountAmount;
  final double actualTotal;

  /// Estimasi nominal bila seluruh tarif harian berlaku sepanjang span `rentalDays`.
  /// Catatan: pada transaksi multi-durasi, `orders.subtotal` dihitung per item
  /// (`SUM(daily_rate * quantity * item.rental_days)`), bukan selalu `baseDailySum * rentalDays`.
  double get spanDailyEstimate => baseDailySum * rentalDays;

  List<double> toFeatureVector() {
    return [
      rentalDays.toDouble(),
      totalQuantity.toDouble(),
      itemVarietyCount.toDouble(),
      baseDailySum,
      packageRatio,
      discountAmount,
    ];
  }

  bool get isValidForTraining {
    return rentalDays >= 1 &&
        totalQuantity >= 1 &&
        itemVarietyCount >= 1 &&
        baseDailySum.isFinite &&
        baseDailySum >= 0 &&
        packageRatio.isFinite &&
        packageRatio >= 0 &&
        packageRatio <= 1 &&
        discountAmount.isFinite &&
        discountAmount >= 0 &&
        actualTotal.isFinite &&
        actualTotal > 0;
  }

  /// Parsing aman dari hasil RPC `public.get_ridge_training_dataset()`.
  /// Tidak mengambil PII dan tidak mencampur `estimated_cost` dengan `actual_total`.
  static RidgeTrainingSample? tryFromRpcJson(Map<String, dynamic> json) {
    final days = _parseInt(json['rental_days'] ?? json['rentalDays']);
    final qty = _parseInt(json['total_quantity'] ?? json['totalQuantity']);
    final variety = _parseInt(
      json['item_variety_count'] ?? json['itemVarietyCount'],
    );
    final dailySum = _parseDouble(
      json['base_daily_sum'] ?? json['baseDailySum'],
    );
    final rawPkgRatio = _parseDouble(
      json['package_ratio'] ?? json['packageRatio'],
    );
    final discount = _parseDouble(
      json['discount_amount'] ?? json['discountAmount'] ?? json['discount'],
    );
    final total = _parseDouble(
      json['actual_total'] ?? json['actualTotal'] ?? json['total_amount'],
    );

    if (days == null ||
        qty == null ||
        variety == null ||
        dailySum == null ||
        total == null) {
      return null;
    }

    final safePkgRatio = (rawPkgRatio ?? 0.0).clamp(0.0, 1.0);
    final safeDiscount = (discount ?? 0.0) < 0 ? 0.0 : (discount ?? 0.0);

    final sample = RidgeTrainingSample(
      rentalDays: days,
      totalQuantity: qty,
      itemVarietyCount: variety,
      baseDailySum: dailySum,
      packageRatio: safePkgRatio,
      discountAmount: safeDiscount,
      actualTotal: total,
    );

    return sample.isValidForTraining ? sample : null;
  }

  static int? _parseInt(dynamic value) {
    if (value == null) return null;
    if (value is int) return value;
    if (value is num) {
      if (!value.isFinite) return null;
      return value.round();
    }
    final text = value.toString().trim();
    if (text.isEmpty) return null;
    return int.tryParse(text) ?? double.tryParse(text)?.round();
  }

  static double? _parseDouble(dynamic value) {
    if (value == null) return null;
    if (value is num) {
      final d = value.toDouble();
      return d.isFinite ? d : null;
    }
    final text = value.toString().trim();
    if (text.isEmpty) return null;
    final parsed = double.tryParse(text);
    return (parsed != null && parsed.isFinite) ? parsed : null;
  }
}
