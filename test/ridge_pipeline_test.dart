import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_application_1/models/cart_item.dart';
import 'package:flutter_application_1/models/cost_estimation.dart';
import 'package:flutter_application_1/models/ridge_training_sample.dart';
import 'package:flutter_application_1/providers/cart_provider.dart';
import 'package:flutter_application_1/providers/cost_model_provider.dart';
import 'package:flutter_application_1/services/product_service.dart';
import 'package:flutter_application_1/services/ridge_dataset_service.dart';
import 'package:flutter_application_1/services/ridge_regression_service.dart';
import 'package:flutter_application_1/widgets/ridge_estimator_card.dart';

/// Fixture sintetis khusus unit test matematika Ridge Regression.
/// Tidak pernah dipakai sebagai dataset aplikasi Rentify.
List<RidgeTrainingSample> _buildMathFixtureSamples(int count) {
  return List<RidgeTrainingSample>.generate(count, (i) {
    final days = (i % 5) + 1;
    final qty = (i % 4) + 1;
    final variety = (i % 3) + 1;
    final dailySum = 20000.0 + ((i % 6) * 15000.0);
    final pkgRatio = (i % 2 == 0) ? 0.5 : 0.0;
    final discount = (i % 3 == 0) ? 5000.0 : 0.0;

    // Hubungan linear stabil agar model dapat mempelajari pola biaya.
    final actualTotal =
        (days * 12000.0) +
        (qty * 8000.0) +
        (variety * 3000.0) +
        (dailySum * 1.4) -
        (pkgRatio * 7000.0) -
        discount +
        10000.0;

    return RidgeTrainingSample(
      rentalDays: days,
      totalQuantity: qty,
      itemVarietyCount: variety,
      baseDailySum: dailySum,
      packageRatio: pkgRatio,
      discountAmount: discount,
      actualTotal: actualTotal,
    );
  });
}

void main() {
  group('RidgeDatasetService RPC parsing', () {
    test('handles 0 rows cleanly as empty valid dataset', () async {
      final datasetService = RidgeDatasetService(
        rpcCaller: () async => <dynamic>[],
      );

      final result = await datasetService.fetchTrainingSamples();

      expect(result.isRemoteAvailable, isTrue);
      expect(result.rawRowCount, 0);
      expect(result.samples, isEmpty);
      expect(result.errorMessage, isNull);
    });

    test('parses valid numeric rows, handles nulls/strings, ignores estimated_cost', () async {
      final datasetService = RidgeDatasetService(
        rpcCaller: () async => [
          {
            'rental_days': 3,
            'total_quantity': '2',
            'item_variety_count': 2,
            'base_daily_sum': '55000.5',
            'package_ratio': 0.5,
            'discount_amount': null,
            'actual_total': 165000,
            'estimated_cost': 9999999, // Tidak boleh menggantikan actual_total
          },
          {
            // Invalid karena actual_total = 0 -> harus dibuang
            'rental_days': 2,
            'total_quantity': 1,
            'item_variety_count': 1,
            'base_daily_sum': 30000,
            'package_ratio': 0,
            'discount_amount': 0,
            'actual_total': 0,
          },
          {
            // Invalid karena rental_days = 0 -> harus dibuang
            'rental_days': 0,
            'total_quantity': 1,
            'item_variety_count': 1,
            'base_daily_sum': 30000,
            'package_ratio': 0,
            'discount_amount': 0,
            'actual_total': 50000,
          },
        ],
      );

      final result = await datasetService.fetchTrainingSamples();

      expect(result.isRemoteAvailable, isTrue);
      expect(result.rawRowCount, 3);
      expect(result.samples.length, 1);
      final s = result.samples.first;
      expect(s.rentalDays, 3);
      expect(s.totalQuantity, 2);
      expect(s.itemVarietyCount, 2);
      expect(s.baseDailySum, 55000.5);
      expect(s.packageRatio, 0.5);
      expect(s.discountAmount, 0.0);
      expect(s.actualTotal, 165000.0);
    });

    test('handles RPC network exception without crashing', () async {
      final datasetService = RidgeDatasetService(
        rpcCaller: () async => throw Exception('SocketException timeout'),
      );

      final result = await datasetService.fetchTrainingSamples();

      expect(result.isRemoteAvailable, isFalse);
      expect(result.samples, isEmpty);
      expect(result.errorMessage, contains('SocketException timeout'));
    });
  });

  group('RidgeRegressionService status, training, standardization & metrics', () {
    test('returns insufficientData when fewer than 15 valid samples exist', () async {
      final provider = CostModelProvider(
        datasetService: RidgeDatasetService(
          rpcCaller: () async => <dynamic>[],
        ),
      );

      await provider.loadAndTrain();

      expect(provider.status, CostModelStatus.insufficientData);
      expect(provider.isTrained, isFalse);
      expect(provider.isValidatedWithRealData, isFalse);
      expect(provider.trainedModel, isNull);
      expect(provider.totalValidSamples, 0);
      expect(provider.trainingSamples, 0);
      expect(provider.testingSamples, 0);
      expect(provider.mae, isNull);
      expect(provider.rmse, isNull);
      expect(provider.r2, isNull);

      // 14 samples tetap belum cukup
      const service = RidgeRegressionService();
      final report14 = service.trainAndEvaluate(_buildMathFixtureSamples(14));
      expect(report14.status, CostModelStatus.insufficientData);
      expect(report14.isValidatedWithRealData, isFalse);
      expect(report14.model, isNull);
    });

    test('standardizes features accurately using Z-score and guards constant features', () {
      final matrix = [
        [10.0, 5.0],
        [20.0, 5.0],
        [30.0, 5.0],
      ];

      final stats = RidgeRegressionService.computeFeatureStats(matrix);
      expect(stats.means[0], closeTo(20.0, 1e-9));
      expect(stats.stdDevs[0], closeTo(math.sqrt(200.0 / 3.0), 1e-9));
      expect(stats.means[1], closeTo(5.0, 1e-9));
      expect(stats.stdDevs[1], 0.0);

      final z = RidgeRegressionService.standardizeMatrix(
        matrix,
        stats.means,
        stats.stdDevs,
      );
      expect(z[0][0], closeTo(-math.sqrt(1.5), 1e-9));
      expect(z[1][0], closeTo(0.0, 1e-9));
      expect(z[2][0], closeTo(math.sqrt(1.5), 1e-9));
      // Kolom konstan menjadi 0.0 (bukan NaN)
      expect(z[0][1], 0.0);
      expect(z[1][1], 0.0);
      expect(z[2][1], 0.0);
    });

    test('trains Ridge model on synthetic fixture, predicts & evaluates MAE/RMSE/R2', () {
      const service = RidgeRegressionService(defaultLambda: 0.5);
      final samples = _buildMathFixtureSamples(25);

      final report = service.trainAndEvaluate(samples);

      expect(report.status, CostModelStatus.trained);
      expect(report.isValidatedWithRealData, isTrue);
      expect(report.totalValidSamples, 25);
      expect(report.trainingSamples, 20);
      expect(report.testingSamples, 5);
      expect(report.model, isNotNull);
      expect(report.model!.coefficients.length, 6);
      expect(report.mae, isNotNull);
      expect(report.rmse, isNotNull);
      expect(report.r2, isNotNull);
      expect(report.rmse!, greaterThanOrEqualTo(report.mae!));
      expect(report.r2!, greaterThan(0.95));

      // Prediksi satu item dan keranjang menggunakan preprocessing terlatih
      final est = service.estimate(
        durationDays: 3,
        quantity: 2,
        pricePerDay: 35000,
        isPackage: false,
        trainingReport: report,
      );
      expect(est.hasMlPrediction, isTrue);
      expect(est.estimatedTotal, isNotNull);
      expect(est.estimatedTotal!, greaterThan(0));
      expect(est.standardTotal, 210000);
      expect(est.contributions.every((c) => c.contribution != null), isTrue);

      final cartEst = service.estimateCart(
        items: [
          CartItem(
            product: ProductService.fallbackProducts.first,
            quantity: 2,
            startDate: DateTime(2026, 12, 10),
            endDate: DateTime(2026, 12, 13),
          ),
        ],
        trainingReport: report,
      );
      expect(cartEst.hasMlPrediction, isTrue);
      expect(cartEst.estimatedTotal, isNotNull);
    });

    test('computes exact MAE, RMSE, R2 and returns null R2 when test variance is zero', () {
      final metrics = RidgeRegressionService.evaluatePredictions(
        [100.0, 200.0, 300.0],
        [110.0, 180.0, 330.0],
      );
      // Errors: +10, -20, +30 -> abs mean = 20; sq mean = (100+400+900)/3 = 1400/3
      expect(metrics.mae, closeTo(20.0, 1e-9));
      expect(metrics.rmse, closeTo(math.sqrt(1400.0 / 3.0), 1e-9));
      // yMean=200 -> ssTot = 10000+0+10000 = 20000; ssRes = 1400 -> R2 = 1 - 1400/20000 = 0.93
      expect(metrics.r2, closeTo(0.93, 1e-9));

      // Zero variance target -> R2 must be null
      final zeroVarMetrics = RidgeRegressionService.evaluatePredictions(
        [50000.0, 50000.0, 50000.0],
        [48000.0, 51000.0, 50000.0],
      );
      expect(zeroVarMetrics.mae, closeTo(1000.0, 1e-9));
      expect(zeroVarMetrics.r2, isNull);

      // Uji juga lewat trainAndEvaluate ketika semua target bernilai konstan ->
      // intercept harus tidak diregularisasi (tetap = target konstan) dan R² = null.
      final constantTargetSamples = List<RidgeTrainingSample>.generate(15, (i) {
        return RidgeTrainingSample(
          rentalDays: (i % 4) + 1,
          totalQuantity: (i % 3) + 1,
          itemVarietyCount: 1,
          baseDailySum: 20000.0 + (i * 5000.0),
          packageRatio: i.isEven ? 1.0 : 0.0,
          discountAmount: 0.0,
          actualTotal: 100000.0,
        );
      });
      const service = RidgeRegressionService(defaultLambda: 10.0);
      final report = service.trainAndEvaluate(constantTargetSamples);
      expect(report.status, CostModelStatus.trained);
      expect(report.r2, isNull);
      expect(report.model!.intercept, closeTo(100000.0, 1e-6));
    });

    test('handles singular and ill-conditioned matrix safely', () {
      // Matriks singular (baris ke-2 kelipatan baris ke-1)
      expect(
        () => RidgeRegressionService.solveLinearSystem(
          [
            [1.0, 2.0],
            [2.0, 4.0],
          ],
          [3.0, 6.0],
        ),
        throwsStateError,
      );

      // Bila lambda = 0 dengan fitur konstan (kolom 0 di Z_b^T Z_b bernilai nol) -> trainingFailed
      final degenerateSamples = List<RidgeTrainingSample>.generate(15, (i) {
        return RidgeTrainingSample(
          rentalDays: 2,
          totalQuantity: 1,
          itemVarietyCount: 1,
          baseDailySum: 50000.0,
          packageRatio: 0.0,
          discountAmount: 0.0,
          actualTotal: 100000.0 + (i * 1000.0),
        );
      });
      const unregularizedService = RidgeRegressionService(defaultLambda: 0.0);
      final failedReport = unregularizedService.trainAndEvaluate(
        degenerateSamples,
      );
      expect(failedReport.status, CostModelStatus.trainingFailed);
      expect(failedReport.isValidatedWithRealData, isFalse);
      expect(failedReport.model, isNull);
    });

    test('guarantees zero data leakage from test set into scaling or weights', () {
      const service = RidgeRegressionService(
        defaultLambda: 1.0,
        splitSeed: 42,
      );
      final baseSamples = _buildMathFixtureSamples(20);
      final reportA = service.trainAndEvaluate(baseSamples);

      // Replikasi permutasi indeks persis seperti splitSeed=42 untuk menemukan indeks test set.
      final n = baseSamples.length;
      final indices = List<int>.generate(n, (i) => i);
      final rng = math.Random(42);
      for (int i = n - 1; i > 0; i--) {
        final j = rng.nextInt(i + 1);
        final tmp = indices[i];
        indices[i] = indices[j];
        indices[j] = tmp;
      }
      final testIndices = indices.sublist((n * 0.8).floor());

      // Ubah fitur & target sampel test menjadi nilai ekstrem.
      final mutatedSamples = List<RidgeTrainingSample>.from(baseSamples);
      for (final idx in testIndices) {
        mutatedSamples[idx] = const RidgeTrainingSample(
          rentalDays: 30,
          totalQuantity: 50,
          itemVarietyCount: 10,
          baseDailySum: 999000,
          packageRatio: 1.0,
          discountAmount: 100000,
          actualTotal: 99999999,
        );
      }
      final reportB = service.trainAndEvaluate(mutatedSamples);

      expect(reportA.status, CostModelStatus.trained);
      expect(reportB.status, CostModelStatus.trained);

      // Mean, StdDev, Intercept, dan seluruh Koefisien harus IDENTIK 100%.
      expect(reportB.model!.intercept, reportA.model!.intercept);
      for (int c = 0; c < RidgeTrainingSample.featureCount; c++) {
        expect(reportB.model!.featureMeans[c], reportA.model!.featureMeans[c]);
        expect(
          reportB.model!.featureStdDevs[c],
          reportA.model!.featureStdDevs[c],
        );
        expect(reportB.model!.coefficients[c], reportA.model!.coefficients[c]);
      }

      // Hanya metrik test yang berubah akibat test set berubah.
      expect(reportB.mae, isNot(reportA.mae));
    });
  });

  group('RidgeEstimatorCard honest UI when insufficientData', () {
    testWidgets('shows unavailable ML notice and real standardTotal instead of fake price', (
      WidgetTester tester,
    ) async {
      const service = RidgeRegressionService();
      final result = service.estimate(
        durationDays: 2,
        quantity: 1,
        pricePerDay: 50000,
        isPackage: false,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: RidgeEstimatorCard(estimation: result),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Data belum cukup'), findsOneWidget);
      expect(find.text('Estimasi ML belum tersedia'), findsOneWidget);
      expect(find.text('Rp 100.000'), findsOneWidget);
    });
  });

  group('Stage 2 follow-up consistency & validation guards', () {
    test('estimateCart handles different & disjoint item durations consistently with OrderService', () {
      const service = RidgeRegressionService();
      final itemA = CartItem(
        product: ProductService.fallbackProducts[0], // Rp 20.000/hari
        quantity: 1,
        startDate: DateTime(2026, 12, 10),
        endDate: DateTime(2026, 12, 12), // 2 hari -> subtotal 40.000
      );
      final itemB = CartItem(
        product: ProductService.fallbackProducts[1], // produk kedua
        quantity: 2,
        startDate: DateTime(2026, 12, 13),
        endDate: DateTime(2026, 12, 15), // 2 hari -> berbeda tanggal
      );

      final expectedSubtotal = itemA.subtotal + itemB.subtotal;
      final est = service.estimateCart(items: [itemA, itemB]);

      // Span order: Dec 10 -> Dec 15 = 5 hari (sama seperti OrderService.createOrder)
      expect(est.durationDays, 5);
      expect(est.quantity, 3);
      expect(est.standardTotal, expectedSubtotal);
      expect(est.estimatedTotal, isNull);
    });

    test('estimateCart applies discount once without double counting and preserves CartProvider.totalAmount', () {
      const service = RidgeRegressionService(defaultLambda: 0.1);
      final report = service.trainAndEvaluate(_buildMathFixtureSamples(25));
      expect(report.status, CostModelStatus.trained);

      final cart = CartProvider();
      cart.addToCart(
        product: ProductService.fallbackProducts.first, // Rp 20.000/hari
        quantity: 2,
        startDate: DateTime(2026, 12, 10),
        endDate: DateTime(2026, 12, 13), // 3 hari -> subtotal 120.000
      );
      expect(cart.applyPromoCode('RENTIFY10'), isTrue);
      expect(cart.subtotal, 120000);
      expect(cart.discount, 12000);
      expect(cart.totalAmount, 108000);

      final est = cart.buildCartRidgeEstimation(trainingReport: report)!;
      expect(est.standardTotal, 120000);
      expect(est.discountAmount, 12000);
      expect(est.netStandardTotal, 108000);
      expect(est.estimatedTotal, isNotNull);
      expect(est.deltaFromStandard, est.estimatedTotal! - est.netStandardTotal);
      // Total pembayaran keranjang tidak tersentuh
      expect(cart.totalAmount, 108000);
    });

    test('validates minSamples >= 2, valid trainRatio, and finite numbers', () {
      const service = RidgeRegressionService();
      final samples = _buildMathFixtureSamples(20);

      final badMin = service.trainAndEvaluate(
        samples.sublist(0, 1),
        minSamples: 1,
      );
      expect(badMin.status, CostModelStatus.trainingFailed);
      expect(badMin.isValidatedWithRealData, isFalse);

      final badRatioZero = service.trainAndEvaluate(
        samples,
        trainSplitRatio: 0.0,
      );
      expect(badRatioZero.status, CostModelStatus.trainingFailed);

      final badRatioOne = service.trainAndEvaluate(
        samples,
        trainSplitRatio: 1.0,
      );
      expect(badRatioOne.status, CostModelStatus.trainingFailed);

      const nanSample = RidgeTrainingSample(
        rentalDays: 2,
        totalQuantity: 1,
        itemVarietyCount: 1,
        baseDailySum: double.nan,
        packageRatio: 0.0,
        discountAmount: 0.0,
        actualTotal: 50000,
      );
      expect(nanSample.isValidForTraining, isFalse);
      expect(
        RidgeTrainingSample.tryFromRpcJson({
          'rental_days': 2,
          'total_quantity': 1,
          'item_variety_count': 1,
          'base_daily_sum': double.infinity,
          'package_ratio': 0.0,
          'discount_amount': 0.0,
          'actual_total': 50000,
        }),
        isNull,
      );
    });

    test('deterministic ordering yields identical model parameters and metrics', () {
      const service = RidgeRegressionService(defaultLambda: 1.0, splitSeed: 42);
      final ordered = _buildMathFixtureSamples(20);

      final r1 = service.trainAndEvaluate(ordered);
      final r2 = service.trainAndEvaluate(List<RidgeTrainingSample>.from(ordered));

      expect(r1.status, CostModelStatus.trained);
      expect(r2.status, CostModelStatus.trained);
      expect(r1.model!.intercept, r2.model!.intercept);
      expect(r1.model!.coefficients, r2.model!.coefficients);
      expect(r1.mae, r2.mae);
      expect(r1.rmse, r2.rmse);
      expect(r1.r2, r2.r2);
    });
  });

  group('CostModelProvider RPC lifecycle (loading, error, 0 rows, trained UI)', () {
    test('exposes isLoading during fetch, preserves RPC error, and handles 0 rows honestly', () async {
      final completer = Completer<dynamic>();
      final loadingProvider = CostModelProvider(
        datasetService: RidgeDatasetService(rpcCaller: () => completer.future),
      );

      final future = loadingProvider.loadAndTrain();
      expect(loadingProvider.isLoading, isTrue);

      completer.complete(<dynamic>[]);
      await future;
      expect(loadingProvider.isLoading, isFalse);
      expect(loadingProvider.status, CostModelStatus.insufficientData);
      expect(loadingProvider.fetchError, isNull);
      expect(loadingProvider.report.errorMessage, isNull);
      expect(loadingProvider.report.statusNote, contains('0/15'));

      // Kasus RPC gagal -> errorMessage tetap dipertahankan (tidak tertimpa '0/15')
      final errorProvider = CostModelProvider(
        datasetService: RidgeDatasetService(
          rpcCaller: () async => throw Exception('401 Unauthorized'),
        ),
      );
      await errorProvider.loadAndTrain();
      expect(errorProvider.isLoading, isFalse);
      expect(errorProvider.status, CostModelStatus.insufficientData);
      expect(errorProvider.isValidatedWithRealData, isFalse);
      expect(errorProvider.fetchError, contains('401 Unauthorized'));
      expect(errorProvider.report.errorMessage, contains('401 Unauthorized'));
      expect(errorProvider.report.statusNote, contains('401 Unauthorized'));
    });

    testWidgets('RidgeEstimatorCard displays metrics when trained and error when RPC fails', (
      WidgetTester tester,
    ) async {
      final errorProvider = CostModelProvider(
        datasetService: RidgeDatasetService(
          rpcCaller: () async => throw Exception('Timeout RPC'),
        ),
      );
      await errorProvider.loadAndTrain();

      final errResult = errorProvider.regressionService.estimate(
        durationDays: 2,
        quantity: 1,
        pricePerDay: 50000,
        isPackage: false,
        trainingReport: errorProvider.report,
        isModelLoading: errorProvider.isLoading,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: RidgeEstimatorCard(estimation: errResult)),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Gagal memuat dataset'), findsOneWidget);
      expect(find.textContaining('Timeout RPC'), findsOneWidget);

      // Saat data cukup -> tampilkan metrik evaluasi MAE, RMSE, R²
      final trainedProvider = CostModelProvider();
      trainedProvider.trainFromSamples(_buildMathFixtureSamples(25));
      expect(trainedProvider.isTrained, isTrue);

      final trainedResult = trainedProvider.regressionService.estimate(
        durationDays: 2,
        quantity: 1,
        pricePerDay: 50000,
        isPackage: false,
        trainingReport: trainedProvider.report,
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: RidgeEstimatorCard(estimation: trainedResult)),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Terlatih (data nyata)'), findsOneWidget);
      expect(find.textContaining('MAE:'), findsOneWidget);
      expect(find.textContaining('RMSE:'), findsOneWidget);
      expect(find.textContaining('R²:'), findsOneWidget);
    });

    test('prevents stale response race conditions across login/logout switches', () async {
      final slowFirst = Completer<dynamic>();
      final fastSecond = Completer<dynamic>();
      int callCount = 0;

      final provider = CostModelProvider(
        datasetService: RidgeDatasetService(
          rpcCaller: () {
            callCount++;
            return callCount == 1 ? slowFirst.future : fastSecond.future;
          },
        ),
      );

      final firstFuture = provider.loadAndTrain();
      expect(provider.isLoading, isTrue);

      // Panggilan ke-2 (mis. ganti akun / refresh) lebih baru daripada panggilan ke-1
      final secondFuture = provider.loadAndTrain();
      fastSecond.complete(<dynamic>[]);
      await secondFuture;
      expect(provider.isLoading, isFalse);
      expect(provider.status, CostModelStatus.insufficientData);

      // Respons lama dari akun ke-1 datang terlambat membawa 25 baris -> harus diabaikan
      final fixtureRows = _buildMathFixtureSamples(25)
          .map(
            (s) => {
              'rental_days': s.rentalDays,
              'total_quantity': s.totalQuantity,
              'item_variety_count': s.itemVarietyCount,
              'base_daily_sum': s.baseDailySum,
              'package_ratio': s.packageRatio,
              'discount_amount': s.discountAmount,
              'actual_total': s.actualTotal,
            },
          )
          .toList();
      slowFirst.complete(fixtureRows);
      await firstFuture;

      expect(provider.status, CostModelStatus.insufficientData);
      expect(provider.trainedModel, isNull);
      expect(provider.isValidatedWithRealData, isFalse);

      // Simulasi logout saat request baru masih berjalan
      final inflightCompleter = Completer<dynamic>();
      final logoutProvider = CostModelProvider(
        datasetService: RidgeDatasetService(
          rpcCaller: () => inflightCompleter.future,
        ),
      );
      logoutProvider.trainFromSamples(_buildMathFixtureSamples(25));
      expect(logoutProvider.isTrained, isTrue);

      final refreshFuture = logoutProvider.loadAndTrain();
      logoutProvider.resetUnauthenticated();
      expect(logoutProvider.isTrained, isFalse);
      expect(logoutProvider.trainedModel, isNull);
      expect(logoutProvider.isLoading, isFalse);

      inflightCompleter.complete(fixtureRows);
      await refreshFuture;
      expect(logoutProvider.isTrained, isFalse);
      expect(logoutProvider.trainedModel, isNull);
    });

    test('clears stale trained model and metrics when reload fails', () async {
      bool shouldFail = false;
      final fixtureRows = _buildMathFixtureSamples(25)
          .map(
            (s) => {
              'rental_days': s.rentalDays,
              'total_quantity': s.totalQuantity,
              'item_variety_count': s.itemVarietyCount,
              'base_daily_sum': s.baseDailySum,
              'package_ratio': s.packageRatio,
              'discount_amount': s.discountAmount,
              'actual_total': s.actualTotal,
            },
          )
          .toList();

      final provider = CostModelProvider(
        datasetService: RidgeDatasetService(
          rpcCaller: () async {
            if (shouldFail) throw Exception('Server 503');
            return fixtureRows;
          },
        ),
      );

      await provider.loadAndTrain();
      expect(provider.isTrained, isTrue);
      expect(provider.trainedModel, isNotNull);
      expect(provider.mae, isNotNull);
      expect(provider.rmse, isNotNull);
      expect(provider.r2, isNotNull);

      // Saat pemuatan ulang gagal -> model & metrik lama wajib bersih
      shouldFail = true;
      await provider.loadAndTrain();
      expect(provider.isTrained, isFalse);
      expect(provider.isValidatedWithRealData, isFalse);
      expect(provider.trainedModel, isNull);
      expect(provider.mae, isNull);
      expect(provider.rmse, isNull);
      expect(provider.r2, isNull);
      expect(provider.fetchError, contains('Server 503'));
      expect(provider.report.errorMessage, contains('Server 503'));
    });
  });
}
