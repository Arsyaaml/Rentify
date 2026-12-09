import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/ridge_training_sample.dart';
import 'supabase_service.dart';

typedef RidgeDatasetRpcCaller = Future<dynamic> Function();

class RidgeDatasetFetchResult {
  const RidgeDatasetFetchResult({
    required this.samples,
    required this.isRemoteAvailable,
    this.rawRowCount = 0,
    this.errorMessage,
  });

  final List<RidgeTrainingSample> samples;
  final bool isRemoteAvailable;
  final int rawRowCount;
  final String? errorMessage;
}

class RidgeDatasetService {
  RidgeDatasetService({
    this.client,
    this.rpcCaller,
  });

  static const String rpcFunctionName = 'get_ridge_training_dataset';

  final SupabaseClient? client;
  final RidgeDatasetRpcCaller? rpcCaller;

  Future<RidgeDatasetFetchResult> fetchTrainingSamples() async {
    try {
      final dynamic raw;
      final caller = rpcCaller;
      if (caller != null) {
        raw = await caller();
      } else {
        final activeClient = client ?? SupabaseService.clientOrNull;
        if (activeClient == null) {
          return const RidgeDatasetFetchResult(
            samples: [],
            isRemoteAvailable: false,
            errorMessage:
                'Supabase belum dikonfigurasi. Dataset transaksi nyata belum tersedia.',
          );
        }
        final authUser = activeClient.auth.currentUser;
        final session = activeClient.auth.currentSession;
        if (authUser == null || session == null) {
          return const RidgeDatasetFetchResult(
            samples: [],
            isRemoteAvailable: false,
            errorMessage:
                'Silakan login untuk memuat dataset transaksi nyata terverifikasi.',
          );
        }
        raw = await activeClient.rpc(rpcFunctionName);
      }

      return parseRpcResponse(raw);
    } catch (e) {
      debugPrint('[Rentify] Gagal mengambil dataset Ridge dari RPC: $e');
      return RidgeDatasetFetchResult(
        samples: const [],
        isRemoteAvailable: false,
        errorMessage: 'Gagal memuat dataset transaksi nyata: $e',
      );
    }
  }

  RidgeDatasetFetchResult parseRpcResponse(dynamic raw) {
    if (raw == null) {
      return const RidgeDatasetFetchResult(
        samples: [],
        isRemoteAvailable: true,
        rawRowCount: 0,
      );
    }

    if (raw is! List) {
      return const RidgeDatasetFetchResult(
        samples: [],
        isRemoteAvailable: false,
        errorMessage: 'Format respons RPC dataset tidak valid.',
      );
    }

    final samples = <RidgeTrainingSample>[];
    for (final row in raw) {
      if (row is Map) {
        final normalized = row.map(
          (key, value) => MapEntry(key.toString(), value),
        );
        final parsed = RidgeTrainingSample.tryFromRpcJson(normalized);
        if (parsed != null) {
          samples.add(parsed);
        }
      }
    }

    return RidgeDatasetFetchResult(
      samples: List.unmodifiable(samples),
      isRemoteAvailable: true,
      rawRowCount: raw.length,
    );
  }
}
