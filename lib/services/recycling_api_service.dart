import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import '../models/detection.dart';
import '../models/prediction_response.dart';

class RecyclingApiException implements Exception {
  final String message;
  final int? statusCode;

  const RecyclingApiException(this.message, {this.statusCode});

  @override
  String toString() => message;
}

/// Service communicating with the team's Tailscale-hosted ONNX inference API.
class RecyclingApiService {
  static const String defaultBaseUrl = 'https://abdulrahmanpc.tail23a0ba.ts.net';
  static const int maxImageSizeBytes = 10 * 1024 * 1024; // 10,485,760 bytes
  static const Set<String> supportedExtensions = {
    '.jpg',
    '.jpeg',
    '.png',
    '.webp',
  };

  final Uri _baseUri;
  final http.Client _client;
  final Duration _timeout;

  Map<int, String>? _cachedClasses;

  RecyclingApiService({
    String baseUrl = defaultBaseUrl,
    http.Client? client,
    Duration timeout = const Duration(seconds: 25),
  })  : _baseUri = Uri.parse(baseUrl),
        _client = client ?? http.Client(),
        _timeout = timeout;

  Map<int, String>? get cachedClasses =>
      _cachedClasses == null ? null : Map.unmodifiable(_cachedClasses!);

  /// Validates that [photoPath] exists, is JPEG/PNG/WebP, and is <= 10 MB.
  static Future<String?> validateImageFile(String photoPath) async {
    if (photoPath.trim().isEmpty) {
      return 'No image file was selected.';
    }

    final file = File(photoPath);
    if (!await file.exists()) {
      return 'Selected image file could not be found.';
    }

    final ext = _extractExtension(photoPath);
    if (!supportedExtensions.contains(ext)) {
      return 'Unsupported image format ($ext). Please use a JPEG, PNG, or WebP image.';
    }

    final sizeBytes = await file.length();
    if (sizeBytes <= 0) {
      return 'The selected image file is empty or unreadable.';
    }
    if (sizeBytes > maxImageSizeBytes) {
      return 'Image exceeds the 10 MB maximum file size. Please choose a smaller photo.';
    }

    return null;
  }

  /// Calls `GET /health` to check API availability.
  Future<bool> checkHealth() async {
    try {
      final response = await _client
          .get(_baseUri.resolve('/health'))
          .timeout(_timeout);
      if (response.statusCode != 200) return false;
      final decoded = jsonDecode(response.body);
      return decoded is Map && decoded['status'] == 'ok';
    } catch (_) {
      return false;
    }
  }

  /// Calls `GET /classes` and caches the returned `{classId: label}` mapping.
  Future<Map<int, String>> fetchClasses({bool forceRefresh = false}) async {
    if (!forceRefresh && _cachedClasses != null) {
      return _cachedClasses!;
    }

    try {
      final response = await _client
          .get(_baseUri.resolve('/classes'))
          .timeout(_timeout);

      if (response.statusCode != 200) {
        throw RecyclingApiException(
          'Could not load supported classes (HTTP ${response.statusCode}).',
          statusCode: response.statusCode,
        );
      }

      final decoded = jsonDecode(response.body);
      if (decoded is! Map) {
        throw const RecyclingApiException(
          'Unexpected response format from /classes.',
        );
      }

      final Map<int, String> mapped = {};
      decoded.forEach((key, value) {
        final id = int.tryParse(key.toString());
        if (id != null && value != null) {
          mapped[id] = value.toString();
        }
      });

      _cachedClasses = mapped;
      return mapped;
    } on RecyclingApiException {
      rethrow;
    } on TimeoutException {
      throw const RecyclingApiException(
        'Connection timed out while contacting the GreenSnap AI server. Please check Tailscale and try again.',
      );
    } on SocketException {
      throw const RecyclingApiException(
        'Unable to reach the GreenSnap AI server. Make sure the server is running and your phone is connected to Tailscale.',
      );
    } on http.ClientException {
      throw const RecyclingApiException(
        'Could not connect to the GreenSnap AI server. Please check your internet and Tailscale connection.',
      );
    } catch (e) {
      throw RecyclingApiException('Unexpected error contacting AI server: $e');
    }
  }

  /// Uploads the original image unchanged to `POST /predict` with field `file`.
  Future<PredictionResponse> predict(
    String photoPath, {
    double conf = 0.25,
    double iou = 0.7,
  }) async {
    final validationError = await validateImageFile(photoPath);
    if (validationError != null) {
      throw RecyclingApiException(validationError, statusCode: 400);
    }

    // Fetch /classes mapping if not cached yet so we never assume class IDs.
    Map<int, String> classMap = _cachedClasses ?? {};
    if (classMap.isEmpty) {
      try {
        classMap = await fetchClasses();
      } on RecyclingApiException {
        // Re-throw network/connection errors immediately rather than guessing.
        rethrow;
      }
    }

    final uri = _baseUri.resolve('/predict').replace(
      queryParameters: {
        'conf': conf.toString(),
        'iou': iou.toString(),
      },
    );

    final request = http.MultipartRequest('POST', uri);
    request.files.add(
      await http.MultipartFile.fromPath('file', photoPath),
    );

    try {
      final streamedResponse = await _client.send(request).timeout(_timeout);
      final response =
          await http.Response.fromStream(streamedResponse).timeout(_timeout);

      if (response.statusCode != 200) {
        throw _mapHttpError(response.statusCode, response.body);
      }

      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        throw const RecyclingApiException(
          'Unexpected response format from prediction API.',
        );
      }

      final parsed = PredictionResponse.fromJson(decoded);
      final resolvedDetections = parsed.detections.map((detection) {
        final mappedLabel = classMap[detection.classId];
        if (mappedLabel != null && mappedLabel.isNotEmpty) {
          return detection.copyWith(label: mappedLabel);
        }
        return detection.label.isNotEmpty
            ? detection
            : detection.copyWith(label: 'Class ${detection.classId}');
      }).toList();

      return parsed.copyWith(
        detections: List<Detection>.unmodifiable(resolvedDetections),
      );
    } on RecyclingApiException {
      rethrow;
    } on TimeoutException {
      throw const RecyclingApiException(
        'The AI server took too long to respond. Make sure the server is active on Tailscale and try again.',
      );
    } on SocketException {
      throw const RecyclingApiException(
        'Unable to reach the GreenSnap AI server. Make sure the server is running and your device is connected to the Tailscale network.',
      );
    } on http.ClientException {
      throw const RecyclingApiException(
        'Network connection failed while uploading the image to the AI server.',
      );
    } on FormatException {
      throw const RecyclingApiException(
        'Received an invalid response from the AI server.',
      );
    } catch (e) {
      throw RecyclingApiException('Scan failed: $e');
    }
  }

  static String _extractExtension(String filePath) {
    final normalized = filePath.replaceAll('\\', '/');
    final fileName = normalized.split('/').last;
    final dotIndex = fileName.lastIndexOf('.');
    if (dotIndex < 0 || dotIndex == fileName.length - 1) {
      return '';
    }
    return fileName.substring(dotIndex).toLowerCase();
  }

  RecyclingApiException _mapHttpError(int statusCode, String body) {
    String? serverDetail;
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map && decoded['detail'] is String) {
        serverDetail = decoded['detail'] as String;
      }
    } catch (_) {}

    switch (statusCode) {
      case 400:
        return RecyclingApiException(
          serverDetail != null && serverDetail.isNotEmpty
              ? 'Unreadable image: $serverDetail'
              : 'The image could not be read. Please take or choose a clear JPEG, PNG, or WebP photo.',
          statusCode: 400,
        );
      case 413:
        return const RecyclingApiException(
          'Image is too large. Maximum allowed file size is 10 MB.',
          statusCode: 413,
        );
      case 422:
        return const RecyclingApiException(
          'Invalid scan request or unsupported image file. Please try another photo.',
          statusCode: 422,
        );
      default:
        return RecyclingApiException(
          'AI server error (HTTP $statusCode). Please try again.',
          statusCode: statusCode,
        );
    }
  }
}
