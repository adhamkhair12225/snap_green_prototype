import '../models/scan_result_model.dart';
import 'recycling_api_service.dart';

/// Contract for product identification using the GreenSnap AI service.
abstract class ProductRecognitionService {
  Future<ScanResultModel> recognizeProduct(String imagePath);
}

/// Real product identification backed by the team's ONNX AI API.
class ApiProductRecognitionService implements ProductRecognitionService {
  final RecyclingApiService _apiService;

  ApiProductRecognitionService({RecyclingApiService? apiService})
      : _apiService = apiService ?? RecyclingApiService();

  @override
  Future<ScanResultModel> recognizeProduct(String imagePath) async {
    final prediction = await _apiService.predict(imagePath);
    final scanId = 'scan_${DateTime.now().microsecondsSinceEpoch}';

    return ScanResultModel.fromPrediction(
      scanId: scanId,
      imagePath: imagePath,
      prediction: prediction,
    );
  }
}
