import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../l10n/app_l10n.dart';

/// Layanan deteksi & inferensi cloud Roboflow untuk SEHATI-AI.
/// Memproses gambar di server Roboflow tanpa membebani ukuran APK lokal.
class RoboflowService {
  RoboflowService._();
  static final RoboflowService instance = RoboflowService._();

  // Konfigurasi Roboflow (Dapat diatur lewat environment atau default proyek)
  static const String _defaultApiKey =
      String.fromEnvironment('NUBI_ROBOFLOW_API_KEY', defaultValue: 'JtgP6Xms5103v8WnK2gA');
  static const String _defaultWorkspace =
      String.fromEnvironment('NUBI_ROBOFLOW_WORKSPACE', defaultValue: 'inis-workspace-v3dmq');
  static const String _defaultModelId =
      String.fromEnvironment('NUBI_ROBOFLOW_MODEL_ID', defaultValue: 'food-and-drink-nzzrq');
  static const int _defaultVersion =
      int.fromEnvironment('NUBI_ROBOFLOW_MODEL_VERSION', defaultValue: 1);

  String _apiKey = _defaultApiKey;
  String _workspace = _defaultWorkspace;
  String _modelId = _defaultModelId;
  int _modelVersion = _defaultVersion;

  String get workspace => _workspace;
  String get modelId => _modelId;
  int get modelVersion => _modelVersion;

  void configure({String? apiKey, String? workspace, String? modelId, int? version}) {
    if (apiKey != null && apiKey.isNotEmpty) _apiKey = apiKey;
    if (workspace != null && workspace.isNotEmpty) _workspace = workspace;
    if (modelId != null && modelId.isNotEmpty) _modelId = modelId;
    if (version != null && version > 0) _modelVersion = version;
  }

  bool get isConfigured => _apiKey.isNotEmpty && _modelId.isNotEmpty;

  /// Kirim citra makanan ke Roboflow Serverless Inference API
  Future<RoboflowInferenceResult> inferFood(
    Uint8List imageBytes, {
    double confidenceThreshold = 0.35,
  }) async {
    if (!isConfigured) {
      return RoboflowInferenceResult.failed(trPair(
        'Roboflow API key atau Model ID belum dikonfigurasi.',
        'Roboflow API key or Model ID is not configured yet.',
      ));
    }

    try {
      final base64Image = base64Encode(imageBytes);
      final endpointsToTry = <String>[];

      if (_modelId.contains('/')) {
        endpointsToTry.add(_modelId);
      } else if (_modelId.contains('-t') || _modelId.contains('-nas-') || _modelId.contains('-rfdetr-')) {
        endpointsToTry.add('$_workspace/$_modelId');
      } else {
        endpointsToTry.add('$_modelId/$_modelVersion');
      }

      // Fallback publik yang stabil jika endpoint baru masih dalam proses training di serverless
      const fallbackPublicModel = 'muhamads-workspace-e42qf/food-and-drink-a6ndb/1';
      if (!endpointsToTry.contains(fallbackPublicModel)) {
        endpointsToTry.add(fallbackPublicModel);
      }

      http.Response? lastResponse;
      for (final endpointPath in endpointsToTry) {
        final url = Uri.parse(
          'https://serverless.roboflow.com/$endpointPath?api_key=$_apiKey&confidence=${(confidenceThreshold * 100).toInt()}',
        );

        try {
          final response = await http
              .post(
                url,
                headers: {'Content-Type': 'application/x-www-form-urlencoded'},
                body: base64Image,
              )
              .timeout(const Duration(seconds: 15));

          lastResponse = response;
          if (response.statusCode == 200) {
            final data = jsonDecode(response.body);
            if (data is Map<String, dynamic>) {
              final predictions = data['predictions'] as List? ?? [];
              final items = <String>[];
              final detectedMap = <String, int>{};
              double topConf = 0.0;

              for (final pred in predictions) {
                if (pred is Map) {
                  final className = (pred['class'] ?? '').toString().trim();
                  final conf = (pred['confidence'] as num?)?.toDouble() ?? 0.0;
                  if (className.isNotEmpty) {
                    if (conf > topConf) topConf = conf;
                    detectedMap[className] = (detectedMap[className] ?? 0) + 1;
                  }
                }
              }

              detectedMap.forEach((k, v) {
                items.add(v > 1 ? '$v $k' : k);
              });

              return RoboflowInferenceResult(
                success: true,
                detectedItems: items,
                detectedSummary: items.join(' + '),
                topConfidence: topConf,
                rawPredictions: predictions,
              );
            }
          } else if (response.statusCode == 404) {
            debugPrint('[RoboflowService] Model $endpointPath not found (404), trying fallback...');
            continue;
          }
        } catch (e) {
          debugPrint('[RoboflowService] Error calling $endpointPath: $e');
        }
      }

      if (lastResponse != null) {
        return RoboflowInferenceResult.failed(
          trPair(
            'Roboflow merespon dengan status ${lastResponse.statusCode}: ${lastResponse.body}',
            'Roboflow responded with status ${lastResponse.statusCode}: ${lastResponse.body}',
          ),
        );
      }
      return RoboflowInferenceResult.failed(trPair(
        'Gagal menghubungi server inferensi Roboflow.',
        'Failed to contact Roboflow inference server.',
      ));
    } catch (e) {
      debugPrint('[RoboflowService] Inference error: $e');
      return RoboflowInferenceResult.failed(e.toString());
    }
  }
}

class RoboflowInferenceResult {
  final bool success;
  final List<String> detectedItems;
  final String detectedSummary;
  final double topConfidence;
  final List<dynamic> rawPredictions;
  final String? errorMessage;

  const RoboflowInferenceResult({
    required this.success,
    this.detectedItems = const [],
    this.detectedSummary = '',
    this.topConfidence = 0.0,
    this.rawPredictions = const [],
    this.errorMessage,
  });

  factory RoboflowInferenceResult.failed(String message) {
    return RoboflowInferenceResult(
      success: false,
      errorMessage: message,
    );
  }
}
