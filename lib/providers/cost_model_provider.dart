import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../models/cost_estimation.dart';
import '../models/ridge_training_sample.dart';
import '../services/ridge_dataset_service.dart';
import '../services/ridge_regression_service.dart';

class CostModelProvider extends ChangeNotifier {
  CostModelProvider({
    RidgeDatasetService? datasetService,
    RidgeRegressionService? regressionService,
  })  : _datasetService = datasetService ?? RidgeDatasetService(),
        _regressionService =
            regressionService ?? const RidgeRegressionService(),
        _report = RidgeTrainingReport.initial(
          minRequiredSamples:
              (regressionService ?? const RidgeRegressionService())
                  .minRequiredSamples,
        );

  final RidgeDatasetService _datasetService;
  final RidgeRegressionService _regressionService;

  RidgeTrainingReport _report;
  bool _isLoading = false;
  String? _fetchError;
  int _requestId = 0;

  RidgeTrainingReport get report => _report;
  CostModelStatus get status => _report.status;
  bool get isLoading => _isLoading;
  bool get isTrained => _report.status == CostModelStatus.trained;
  bool get isValidatedWithRealData =>
      _report.status == CostModelStatus.trained &&
      _report.isValidatedWithRealData;
  TrainedRidgeModel? get trainedModel => _report.model;
  int get totalValidSamples => _report.totalValidSamples;
  int get minRequiredSamples => _report.minRequiredSamples;
  int get trainingSamples => _report.trainingSamples;
  int get testingSamples => _report.testingSamples;
  double? get mae => _report.mae;
  double? get rmse => _report.rmse;
  double? get r2 => _report.r2;
  String? get fetchError => _fetchError;
  RidgeRegressionService get regressionService => _regressionService;

  static CostModelProvider? maybeWatch(BuildContext context) {
    try {
      return context.watch<CostModelProvider>();
    } on ProviderNotFoundException {
      return null;
    }
  }

  static CostModelProvider? maybeRead(BuildContext context) {
    try {
      return context.read<CostModelProvider>();
    } on ProviderNotFoundException {
      return null;
    }
  }

  Future<void> loadAndTrain({double? lambda}) async {
    final requestId = ++_requestId;

    _isLoading = true;
    _fetchError = null;
    notifyListeners();

    try {
      final result = await _datasetService.fetchTrainingSamples();
      if (requestId != _requestId) return;

      _fetchError = result.errorMessage;
      if (!result.isRemoteAvailable) {
        _report = RidgeTrainingReport(
          status: CostModelStatus.insufficientData,
          totalValidSamples: 0,
          minRequiredSamples: _regressionService.minRequiredSamples,
          trainingSamples: 0,
          testingSamples: 0,
          isValidatedWithRealData: false,
          errorMessage: result.errorMessage,
          statusNote:
              result.errorMessage ??
              'Dataset transaksi nyata belum dapat dimuat.',
        );
      } else {
        _report = _regressionService.trainAndEvaluate(
          result.samples,
          lambda: lambda,
        );
      }
    } catch (e) {
      if (requestId != _requestId) return;
      final message = 'Gagal memuat atau melatih model: $e';
      _fetchError = message;
      _report = RidgeTrainingReport(
        status: CostModelStatus.insufficientData,
        totalValidSamples: 0,
        minRequiredSamples: _regressionService.minRequiredSamples,
        trainingSamples: 0,
        testingSamples: 0,
        isValidatedWithRealData: false,
        errorMessage: message,
        statusNote: message,
      );
    } finally {
      if (requestId == _requestId) {
        _isLoading = false;
        notifyListeners();
      }
    }
  }

  /// Menghapus model/metrik lama saat user logout atau belum terautentikasi
  /// serta membatalkan hasil request in-flight sebelumnya.
  void resetUnauthenticated({String? reason}) {
    _requestId++;
    _isLoading = false;
    _fetchError = reason;
    _report = RidgeTrainingReport(
      status: CostModelStatus.insufficientData,
      totalValidSamples: 0,
      minRequiredSamples: _regressionService.minRequiredSamples,
      trainingSamples: 0,
      testingSamples: 0,
      isValidatedWithRealData: false,
      errorMessage: reason,
      statusNote:
          reason ??
          'Silakan login untuk memuat dataset transaksi nyata terverifikasi.',
    );
    notifyListeners();
  }

  void trainFromSamples(
    List<RidgeTrainingSample> samples, {
    double? lambda,
  }) {
    _requestId++;
    _isLoading = false;
    _fetchError = null;
    _report = _regressionService.trainAndEvaluate(samples, lambda: lambda);
    notifyListeners();
  }
}
