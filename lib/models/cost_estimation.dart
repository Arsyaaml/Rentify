class FeatureContribution {
  const FeatureContribution({
    required this.label,
    required this.rawValue,
    required this.contribution,
  });

  final String label;
  final String rawValue;
  final double contribution;
}

class CostEstimationResult {
  const CostEstimationResult({
    required this.estimatedTotal,
    required this.standardTotal,
    required this.durationDays,
    required this.quantity,
    required this.pricePerDay,
    required this.isPackage,
    required this.contributions,
    this.isValidatedWithRealData = false,
    this.disclaimer =
        'Estimasi dihitung oleh Ridge Linear Regression (baseline) dan belum divalidasi dengan data transaksi nyata.',
  });

  final double estimatedTotal;
  final double standardTotal;
  final int durationDays;
  final int quantity;
  final double pricePerDay;
  final bool isPackage;
  final List<FeatureContribution> contributions;
  final bool isValidatedWithRealData;
  final String disclaimer;

  double get deltaFromStandard => estimatedTotal - standardTotal;
}
