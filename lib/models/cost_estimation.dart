enum CostModelStatus {
  insufficientData,
  trained,
  trainingFailed,
}

extension CostModelStatusX on CostModelStatus {
  String get label {
    switch (this) {
      case CostModelStatus.insufficientData:
        return 'Data belum cukup';
      case CostModelStatus.trained:
        return 'Terlatih (data nyata)';
      case CostModelStatus.trainingFailed:
        return 'Training gagal';
    }
  }
}

class FeatureContribution {
  const FeatureContribution({
    required this.label,
    required this.rawValue,
    required this.contribution,
  });

  final String label;
  final String rawValue;
  final double? contribution;
}

class TrainedRidgeModel {
  const TrainedRidgeModel({
    required this.featureNames,
    required this.featureMeans,
    required this.featureStdDevs,
    required this.intercept,
    required this.coefficients,
    required this.lambda,
    required this.totalValidSamples,
    required this.trainingSamples,
    required this.testingSamples,
    required this.mae,
    required this.rmse,
    required this.r2,
    required this.trainedAt,
  });

  final List<String> featureNames;
  final List<double> featureMeans;
  final List<double> featureStdDevs;
  final double intercept;
  final List<double> coefficients;
  final double lambda;
  final int totalValidSamples;
  final int trainingSamples;
  final int testingSamples;
  final double mae;
  final double rmse;
  final double? r2;
  final DateTime trainedAt;

  List<double> standardize(List<double> rawFeatures) {
    if (rawFeatures.length != featureMeans.length) {
      throw ArgumentError(
        'Jumlah fitur (${rawFeatures.length}) harus ${featureMeans.length}.',
      );
    }

    return List<double>.generate(rawFeatures.length, (i) {
      final std = featureStdDevs[i];
      if (!std.isFinite || std <= 1e-12) return 0.0;
      return (rawFeatures[i] - featureMeans[i]) / std;
    });
  }

  List<double> featureContributions(List<double> rawFeatures) {
    final z = standardize(rawFeatures);
    return List<double>.generate(z.length, (i) => coefficients[i] * z[i]);
  }

  double predictRaw(List<double> rawFeatures) {
    final z = standardize(rawFeatures);
    double sum = intercept;
    for (int i = 0; i < z.length; i++) {
      sum += coefficients[i] * z[i];
    }
    return sum;
  }
}

class RidgeTrainingReport {
  const RidgeTrainingReport({
    required this.status,
    required this.totalValidSamples,
    required this.minRequiredSamples,
    required this.trainingSamples,
    required this.testingSamples,
    this.mae,
    this.rmse,
    this.r2,
    this.isValidatedWithRealData = false,
    this.model,
    this.errorMessage,
    required this.statusNote,
  });

  final CostModelStatus status;
  final int totalValidSamples;
  final int minRequiredSamples;
  final int trainingSamples;
  final int testingSamples;
  final double? mae;
  final double? rmse;
  final double? r2;
  final bool isValidatedWithRealData;
  final TrainedRidgeModel? model;
  final String? errorMessage;
  final String statusNote;

  factory RidgeTrainingReport.initial({int minRequiredSamples = 15}) {
    return RidgeTrainingReport(
      status: CostModelStatus.insufficientData,
      totalValidSamples: 0,
      minRequiredSamples: minRequiredSamples,
      trainingSamples: 0,
      testingSamples: 0,
      isValidatedWithRealData: false,
      statusNote:
          'Belum ada transaksi nyata terverifikasi (0/$minRequiredSamples). Estimasi ML belum tersedia.',
    );
  }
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
    this.discountAmount = 0.0,
    this.modelStatus = CostModelStatus.insufficientData,
    this.totalValidSamples = 0,
    this.minRequiredSamples = 15,
    this.trainingSamples = 0,
    this.testingSamples = 0,
    this.mae,
    this.rmse,
    this.r2,
    this.isValidatedWithRealData = false,
    this.isModelLoading = false,
    this.errorMessage,
    this.disclaimer =
        'Estimasi ML hanya diaktifkan setelah Ridge Regression dilatih dari minimal 15 transaksi nyata terverifikasi.',
  });

  final double? estimatedTotal;
  final double standardTotal;
  final double discountAmount;
  final int durationDays;
  final int quantity;
  final double pricePerDay;
  final bool isPackage;
  final List<FeatureContribution> contributions;
  final CostModelStatus modelStatus;
  final int totalValidSamples;
  final int minRequiredSamples;
  final int trainingSamples;
  final int testingSamples;
  final double? mae;
  final double? rmse;
  final double? r2;
  final bool isValidatedWithRealData;
  final bool isModelLoading;
  final String? errorMessage;
  final String disclaimer;

  double get netStandardTotal {
    final net = standardTotal - discountAmount;
    return net < 0 ? 0.0 : net;
  }

  bool get hasMlPrediction =>
      modelStatus == CostModelStatus.trained && estimatedTotal != null;

  double? get deltaFromStandard =>
      estimatedTotal == null ? null : estimatedTotal! - netStandardTotal;
}
