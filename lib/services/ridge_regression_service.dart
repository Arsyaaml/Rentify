import 'dart:math' as math;

import '../constants/app_formatters.dart';
import '../models/cart_item.dart';
import '../models/cost_estimation.dart';
import '../models/ridge_training_sample.dart';

/// Pipeline training, evaluasi, dan inferensi Ridge Linear Regression
/// berbasis data transaksi nyata terverifikasi dari Supabase.
///
/// Tidak menggunakan koefisien hardcoded maupun data simulasi untuk aplikasi.
class RidgeRegressionService {
  const RidgeRegressionService({
    this.defaultLambda = 1.0,
    this.minRequiredSamples = 15,
    this.trainRatio = 0.8,
    this.splitSeed = 42,
  });

  final double defaultLambda;
  final int minRequiredSamples;
  final double trainRatio;
  final int splitSeed;

  /// Melatih model Ridge Linear Regression pada 80% data train dan mengevaluasi
  /// MAE, RMSE, dan R² secara ketat pada 20% data test (tanpa data leakage).
  RidgeTrainingReport trainAndEvaluate(
    List<RidgeTrainingSample> samples, {
    double? lambda,
    int? minSamples,
    double? trainSplitRatio,
  }) {
    final effectiveLambda = lambda ?? defaultLambda;
    final effectiveMin = minSamples ?? minRequiredSamples;
    final effectiveRatio = trainSplitRatio ?? trainRatio;

    if (effectiveMin < 2) {
      return RidgeTrainingReport(
        status: CostModelStatus.trainingFailed,
        totalValidSamples: samples.length,
        minRequiredSamples: effectiveMin,
        trainingSamples: 0,
        testingSamples: 0,
        isValidatedWithRealData: false,
        errorMessage:
            'Minimum sampel training ($effectiveMin) harus minimal 2.',
        statusNote: 'Training gagal karena konfigurasi minSamples tidak valid.',
      );
    }

    if (!effectiveRatio.isFinite ||
        effectiveRatio <= 0.0 ||
        effectiveRatio >= 1.0) {
      return RidgeTrainingReport(
        status: CostModelStatus.trainingFailed,
        totalValidSamples: samples.length,
        minRequiredSamples: effectiveMin,
        trainingSamples: 0,
        testingSamples: 0,
        isValidatedWithRealData: false,
        errorMessage:
            'Rasio train/test ($effectiveRatio) harus berada di antara 0 dan 1.',
        statusNote: 'Training gagal karena konfigurasi rasio split tidak valid.',
      );
    }

    if (!effectiveLambda.isFinite || effectiveLambda < 0) {
      return RidgeTrainingReport(
        status: CostModelStatus.trainingFailed,
        totalValidSamples: samples.length,
        minRequiredSamples: effectiveMin,
        trainingSamples: 0,
        testingSamples: 0,
        isValidatedWithRealData: false,
        errorMessage: 'Nilai lambda ($effectiveLambda) tidak valid.',
        statusNote: 'Training gagal karena parameter lambda tidak valid.',
      );
    }

    final validSamples = samples.where((s) => s.isValidForTraining).toList();
    if (validSamples.length < effectiveMin) {
      return RidgeTrainingReport(
        status: CostModelStatus.insufficientData,
        totalValidSamples: validSamples.length,
        minRequiredSamples: effectiveMin,
        trainingSamples: 0,
        testingSamples: 0,
        isValidatedWithRealData: false,
        statusNote:
            'Data transaksi nyata terverifikasi belum mencukupi (${validSamples.length}/$effectiveMin transaksi). Model ML belum dapat dilatih atau divalidasi.',
      );
    }

    try {
      // 1. Train/test split deterministik 80:20 sebelum menghitung statistik fitur.
      final n = validSamples.length;
      final indices = List<int>.generate(n, (i) => i);
      final rng = math.Random(splitSeed);
      for (int i = n - 1; i > 0; i--) {
        final j = rng.nextInt(i + 1);
        final tmp = indices[i];
        indices[i] = indices[j];
        indices[j] = tmp;
      }

      final trainCount = (n * effectiveRatio).floor().clamp(1, n - 1);
      final trainSamples = [
        for (int i = 0; i < trainCount; i++) validSamples[indices[i]],
      ];
      final testSamples = [
        for (int i = trainCount; i < n; i++) validSamples[indices[i]],
      ];

      final xTrain = trainSamples.map((s) => s.toFeatureVector()).toList();
      final yTrain = trainSamples.map((s) => s.actualTotal).toList();
      final xTest = testSamples.map((s) => s.toFeatureVector()).toList();
      final yTest = testSamples.map((s) => s.actualTotal).toList();

      if (xTrain.any((r) => r.any((v) => !v.isFinite)) ||
          yTrain.any((v) => !v.isFinite) ||
          xTest.any((r) => r.any((v) => !v.isFinite)) ||
          yTest.any((v) => !v.isFinite)) {
        throw StateError('Dataset mengandung nilai non-finite.');
      }

      // 2. Hitung mean dan standard deviation HANYA dari X_train.
      final stats = computeFeatureStats(xTrain);
      final zTrain = standardizeMatrix(xTrain, stats.means, stats.stdDevs);
      final zTest = standardizeMatrix(xTest, stats.means, stats.stdDevs);

      // 3. Bentuk normal equations (Z_b^T Z_b + lambda * I_no_bias) * theta = Z_b^T y_train.
      const featureDim = RidgeTrainingSample.featureCount;
      const totalDim = featureDim + 1; // index 0 adalah intercept (tidak diregularisasi)

      final a = List<List<double>>.generate(
        totalDim,
        (_) => List<double>.filled(totalDim, 0.0),
      );
      final g = List<double>.filled(totalDim, 0.0);

      for (int i = 0; i < zTrain.length; i++) {
        final row = <double>[1.0, ...zTrain[i]];
        final yi = yTrain[i];
        for (int r = 0; r < totalDim; r++) {
          g[r] += row[r] * yi;
          for (int c = 0; c < totalDim; c++) {
            a[r][c] += row[r] * row[c];
          }
        }
      }

      // Regularisasi L2 hanya pada koefisien fitur (indeks 1..p), BUKAN intercept (indeks 0).
      for (int k = 1; k < totalDim; k++) {
        a[k][k] += effectiveLambda;
      }

      // 4. Selesaikan sistem persamaan linear menggunakan Gaussian elimination + partial pivoting.
      final theta = solveLinearSystem(a, g);
      if (theta.any((v) => !v.isFinite)) {
        throw StateError('Koefisien hasil training mengandung nilai non-finite.');
      }

      final intercept = theta[0];
      final coefficients = theta.sublist(1);

      // 5. Evaluasi HANYA pada data testing yang tidak dipakai untuk training.
      final yPredTest = <double>[];
      for (final zRow in zTest) {
        double pred = intercept;
        for (int j = 0; j < featureDim; j++) {
          pred += coefficients[j] * zRow[j];
        }
        yPredTest.add(pred);
      }

      final metrics = evaluatePredictions(yTest, yPredTest);

      final model = TrainedRidgeModel(
        featureNames: RidgeTrainingSample.featureNames,
        featureMeans: stats.means,
        featureStdDevs: stats.stdDevs,
        intercept: intercept,
        coefficients: coefficients,
        lambda: effectiveLambda,
        totalValidSamples: validSamples.length,
        trainingSamples: trainSamples.length,
        testingSamples: testSamples.length,
        mae: metrics.mae,
        rmse: metrics.rmse,
        r2: metrics.r2,
        trainedAt: DateTime.now(),
      );

      final smallTestNotice = testSamples.length < 10
          ? ' Catatan: ukuran data uji masih kecil (${testSamples.length} sampel), sehingga metrik evaluasi masih bersifat evaluasi awal.'
          : '';

      return RidgeTrainingReport(
        status: CostModelStatus.trained,
        totalValidSamples: validSamples.length,
        minRequiredSamples: effectiveMin,
        trainingSamples: trainSamples.length,
        testingSamples: testSamples.length,
        mae: metrics.mae,
        rmse: metrics.rmse,
        r2: metrics.r2,
        isValidatedWithRealData: true,
        model: model,
        statusNote:
            'Model Ridge Regression berhasil dilatih dari ${trainSamples.length} data latih dan diuji pada ${testSamples.length} data uji.$smallTestNotice',
      );
    } catch (e) {
      return RidgeTrainingReport(
        status: CostModelStatus.trainingFailed,
        totalValidSamples: validSamples.length,
        minRequiredSamples: effectiveMin,
        trainingSamples: 0,
        testingSamples: 0,
        isValidatedWithRealData: false,
        errorMessage: e.toString(),
        statusNote: 'Training Ridge Regression gagal dijalankan secara numerik.',
      );
    }
  }

  /// Menghitung mean dan standar deviasi populasi per kolom fitur.
  static ({List<double> means, List<double> stdDevs}) computeFeatureStats(
    List<List<double>> matrix,
  ) {
    if (matrix.isEmpty) {
      throw ArgumentError('Matriks fitur kosong.');
    }
    final cols = matrix.first.length;
    final rows = matrix.length;
    final means = List<double>.filled(cols, 0.0);
    final stdDevs = List<double>.filled(cols, 0.0);

    for (final row in matrix) {
      for (int c = 0; c < cols; c++) {
        means[c] += row[c];
      }
    }
    for (int c = 0; c < cols; c++) {
      means[c] /= rows;
    }

    for (final row in matrix) {
      for (int c = 0; c < cols; c++) {
        final diff = row[c] - means[c];
        stdDevs[c] += diff * diff;
      }
    }
    for (int c = 0; c < cols; c++) {
      final variance = stdDevs[c] / rows;
      stdDevs[c] = variance <= 1e-24 ? 0.0 : math.sqrt(variance);
    }

    return (means: means, stdDevs: stdDevs);
  }

  /// Menerapkan standardisasi Z-score menggunakan mean dan stdDev dari data train.
  static List<List<double>> standardizeMatrix(
    List<List<double>> matrix,
    List<double> means,
    List<double> stdDevs,
  ) {
    return matrix.map((row) {
      return List<double>.generate(row.length, (c) {
        final std = stdDevs[c];
        if (!std.isFinite || std <= 1e-12) return 0.0;
        return (row[c] - means[c]) / std;
      });
    }).toList();
  }

  /// Menyelesaikan Ax = b dengan Gaussian Elimination dan Partial Pivoting.
  /// Melempar [StateError] jika matriks singular atau ill-conditioned.
  static List<double> solveLinearSystem(
    List<List<double>> matrix,
    List<double> rhs, {
    double singularityThreshold = 1e-10,
  }) {
    final n = rhs.length;
    if (matrix.length != n || matrix.any((r) => r.length != n)) {
      throw ArgumentError('Dimensi matriks dan vektor RHS harus N x N dan N.');
    }

    // Salin ke augmented matrix [A | b] agar tidak memutasi input.
    final aug = List<List<double>>.generate(
      n,
      (i) => [...matrix[i], rhs[i]],
    );

    for (int col = 0; col < n; col++) {
      // Cari pivot terbesar pada kolom [col] dari baris >= col.
      int pivotRow = col;
      double maxAbs = aug[col][col].abs();
      for (int row = col + 1; row < n; row++) {
        final candidate = aug[row][col].abs();
        if (candidate > maxAbs) {
          maxAbs = candidate;
          pivotRow = row;
        }
      }

      if (!maxAbs.isFinite || maxAbs <= singularityThreshold) {
        throw StateError(
          'Matriks sistem linear bersifat singular atau ill-conditioned pada kolom $col (pivot=$maxAbs).',
        );
      }

      if (pivotRow != col) {
        final tmp = aug[col];
        aug[col] = aug[pivotRow];
        aug[pivotRow] = tmp;
      }

      final pivot = aug[col][col];
      for (int row = col + 1; row < n; row++) {
        final factor = aug[row][col] / pivot;
        if (factor == 0.0) continue;
        aug[row][col] = 0.0;
        for (int c = col + 1; c <= n; c++) {
          aug[row][c] -= factor * aug[col][c];
        }
      }
    }

    // Back-substitution
    final x = List<double>.filled(n, 0.0);
    for (int row = n - 1; row >= 0; row--) {
      double sum = aug[row][n];
      for (int c = row + 1; c < n; c++) {
        sum -= aug[row][c] * x[c];
      }
      final diag = aug[row][row];
      if (!diag.isFinite || diag.abs() <= singularityThreshold) {
        throw StateError('Elemen diagonal nol saat back-substitution.');
      }
      x[row] = sum / diag;
    }

    return x;
  }

  /// Menghitung MAE, RMSE, dan R² pada data testing.
  /// Jika variansi target test bernilai nol, mengembalikan `r2: null`.
  static ({double mae, double rmse, double? r2}) evaluatePredictions(
    List<double> yTrue,
    List<double> yPred,
  ) {
    if (yTrue.isEmpty || yTrue.length != yPred.length) {
      throw ArgumentError('yTrue dan yPred harus tidak kosong dan sama panjang.');
    }

    final n = yTrue.length;
    double sumAbs = 0.0;
    double sumSqErr = 0.0;
    double sumTrue = 0.0;

    for (int i = 0; i < n; i++) {
      final err = yTrue[i] - yPred[i];
      sumAbs += err.abs();
      sumSqErr += err * err;
      sumTrue += yTrue[i];
    }

    final mae = sumAbs / n;
    final rmse = math.sqrt(sumSqErr / n);
    final yMean = sumTrue / n;

    double ssTot = 0.0;
    for (int i = 0; i < n; i++) {
      final diff = yTrue[i] - yMean;
      ssTot += diff * diff;
    }

    final double? r2 = ssTot <= 1e-12 ? null : 1.0 - (sumSqErr / ssTot);

    return (mae: mae, rmse: rmse, r2: r2);
  }

  /// Menghasilkan hasil estimasi untuk satu item (mis. di ProductDetailScreen).
  /// Jika model belum berstatus `trained`, `estimatedTotal` bernilai `null`
  /// dan tidak menghasilkan angka dari koefisien hardcoded.
  CostEstimationResult estimate({
    required int durationDays,
    required int quantity,
    required double pricePerDay,
    required bool isPackage,
    double discountAmount = 0.0,
    RidgeTrainingReport? trainingReport,
    bool isModelLoading = false,
  }) {
    final safeDuration = durationDays < 1 ? 1 : durationDays;
    final safeQty = quantity < 1 ? 1 : quantity;
    final safePrice = pricePerDay < 0 ? 0.0 : pricePerDay;
    final safeDiscount = discountAmount < 0 ? 0.0 : discountAmount;
    final standardTotal = safeDuration * safeQty * safePrice;

    final sample = RidgeTrainingSample(
      rentalDays: safeDuration,
      totalQuantity: safeQty,
      itemVarietyCount: 1,
      baseDailySum: safePrice * safeQty,
      packageRatio: isPackage ? 1.0 : 0.0,
      discountAmount: safeDiscount,
      actualTotal: standardTotal > 0 ? standardTotal : 1.0,
    );

    return _buildEstimationResult(
      sample: sample,
      standardTotal: standardTotal,
      pricePerDay: safePrice,
      isPackage: isPackage,
      trainingReport: trainingReport,
      isModelLoading: isModelLoading,
    );
  }

  /// Menghasilkan hasil estimasi pada level keranjang (1 transaksi = 1 vektor fitur).
  CostEstimationResult estimateCart({
    required List<CartItem> items,
    double discountAmount = 0.0,
    RidgeTrainingReport? trainingReport,
    bool isModelLoading = false,
  }) {
    if (items.isEmpty) {
      return _buildEstimationResult(
        sample: const RidgeTrainingSample(
          rentalDays: 1,
          totalQuantity: 1,
          itemVarietyCount: 1,
          baseDailySum: 0,
          packageRatio: 0,
          discountAmount: 0,
          actualTotal: 1,
        ),
        standardTotal: 0,
        pricePerDay: 0,
        isPackage: false,
        trainingReport: trainingReport,
        isModelLoading: isModelLoading,
      );
    }

    final start = items
        .map((i) => DateTime(i.startDate.year, i.startDate.month, i.startDate.day))
        .reduce((a, b) => a.isBefore(b) ? a : b);
    final end = items
        .map((i) => DateTime(i.endDate.year, i.endDate.month, i.endDate.day))
        .reduce((a, b) => a.isAfter(b) ? a : b);
    final spanDays = end.difference(start).inDays;
    final orderRentalDays = spanDays < 1 ? 1 : spanDays;

    int totalQty = 0;
    int packageQty = 0;
    double baseDailySum = 0.0;
    double standardTotal = 0.0;

    for (final item in items) {
      totalQty += item.quantity;
      if (item.product.isPackage) packageQty += item.quantity;
      baseDailySum += item.product.pricePerDay * item.quantity;
      standardTotal += item.subtotal;
    }

    final pkgRatio = totalQty > 0 ? packageQty / totalQty : 0.0;
    final avgPrice = totalQty > 0 ? baseDailySum / totalQty : 0.0;
    final safeDiscount = discountAmount < 0
        ? 0.0
        : (discountAmount > standardTotal ? standardTotal : discountAmount);
    final netTotal = (standardTotal - safeDiscount) < 0
        ? 0.0
        : (standardTotal - safeDiscount);

    final sample = RidgeTrainingSample(
      rentalDays: orderRentalDays,
      totalQuantity: totalQty,
      itemVarietyCount: items.length,
      baseDailySum: baseDailySum,
      packageRatio: pkgRatio,
      discountAmount: safeDiscount,
      actualTotal: netTotal > 0 ? netTotal : 1.0,
    );

    return _buildEstimationResult(
      sample: sample,
      standardTotal: standardTotal,
      pricePerDay: avgPrice,
      isPackage: packageQty > 0,
      trainingReport: trainingReport,
      isModelLoading: isModelLoading,
    );
  }

  CostEstimationResult _buildEstimationResult({
    required RidgeTrainingSample sample,
    required double standardTotal,
    required double pricePerDay,
    required bool isPackage,
    RidgeTrainingReport? trainingReport,
    bool isModelLoading = false,
  }) {
    final report =
        trainingReport ??
        RidgeTrainingReport.initial(minRequiredSamples: minRequiredSamples);
    final trainedModel = report.model;

    double? estimatedTotal;
    List<double?> contribValues = List<double?>.filled(
      RidgeTrainingSample.featureCount,
      null,
    );

    if (report.status == CostModelStatus.trained && trainedModel != null) {
      final rawPred = trainedModel.predictRaw(sample.toFeatureVector());
      final clamped = rawPred < 0 ? 0.0 : rawPred;
      estimatedTotal = (clamped / 500).round() * 500.0;
      contribValues = trainedModel.featureContributions(
        sample.toFeatureVector(),
      );
    }

    final contributions = <FeatureContribution>[
      FeatureContribution(
        label: 'Durasi sewa',
        rawValue: '${sample.rentalDays} hari',
        contribution: contribValues[0],
      ),
      FeatureContribution(
        label: 'Total kuantitas',
        rawValue: '${sample.totalQuantity} unit',
        contribution: contribValues[1],
      ),
      FeatureContribution(
        label: 'Variasi item',
        rawValue: '${sample.itemVarietyCount} jenis',
        contribution: contribValues[2],
      ),
      FeatureContribution(
        label: 'Tarif harian dasar',
        rawValue: AppFormatters.rupiah(sample.baseDailySum),
        contribution: contribValues[3],
      ),
      FeatureContribution(
        label: 'Proporsi paket',
        rawValue: '${(sample.packageRatio * 100).round()}%',
        contribution: contribValues[4],
      ),
      FeatureContribution(
        label: 'Diskon promo',
        rawValue: AppFormatters.rupiah(sample.discountAmount),
        contribution: contribValues[5],
      ),
    ];

    return CostEstimationResult(
      estimatedTotal: estimatedTotal,
      standardTotal: standardTotal,
      discountAmount: sample.discountAmount,
      durationDays: sample.rentalDays,
      quantity: sample.totalQuantity,
      pricePerDay: pricePerDay,
      isPackage: isPackage,
      contributions: contributions,
      modelStatus: report.status,
      totalValidSamples: report.totalValidSamples,
      minRequiredSamples: report.minRequiredSamples,
      trainingSamples: report.trainingSamples,
      testingSamples: report.testingSamples,
      mae: report.mae,
      rmse: report.rmse,
      r2: report.r2,
      isValidatedWithRealData:
          report.status == CostModelStatus.trained &&
          report.isValidatedWithRealData,
      isModelLoading: isModelLoading,
      errorMessage: report.errorMessage,
      disclaimer: report.statusNote,
    );
  }
}
