import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:prototype/models/detection.dart';
import 'package:prototype/models/prediction_response.dart';
import 'package:prototype/models/scan_result_model.dart';
import 'package:prototype/services/recycling_api_service.dart';

void main() {
  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('greensnap_api_test_');
  });

  tearDown(() async {
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  Future<String> createDummyFile(String name, {int sizeBytes = 1024}) async {
    final file = File('${tempDir.path}/$name');
    await file.writeAsBytes(List<int>.filled(sizeBytes, 42));
    return file.path;
  }

  test('Parses Cardboard detection and resolves labels from /classes', () async {
    final photoPath = await createDummyFile('cardboard1.jpg');

    final mockClient = MockClient((request) async {
      if (request.url.path == '/classes') {
        return http.Response(
          jsonEncode({
            '0': 'Glass',
            '1': 'Glassware',
            '2': 'Cardboard',
            '3': 'Paper',
            '4': 'Tissue',
            '5': 'Plastic',
            '6': 'Can',
          }),
          200,
        );
      }
      if (request.url.path == '/predict') {
        expect(request.method, 'POST');
        return http.Response(
          jsonEncode({
            'image_width': 512,
            'image_height': 384,
            'count': 1,
            'detections': [
              {
                'class_id': 2,
                'label': 'WrongHardcodedCheck',
                'confidence': 0.9158,
                'box': [0.0, 1.7, 511.1, 384.0],
              },
            ],
          }),
          200,
        );
      }
      return http.Response('Not found', 404);
    });

    final api = RecyclingApiService(client: mockClient);
    final result = await api.predict(photoPath);

    expect(result.imageWidth, 512);
    expect(result.imageHeight, 384);
    expect(result.count, 1);
    expect(result.detections.first.classId, 2);
    // Label comes from /classes mapping.
    expect(result.detections.first.label, 'Cardboard');
    expect(result.detections.first.confidence, closeTo(0.9158, 0.0001));
  });

  test('Handles Plastic, Can, and multiple detections cleanly', () async {
    final photoPath = await createDummyFile('mixed.png');

    final mockClient = MockClient((request) async {
      if (request.url.path == '/classes') {
        return http.Response(
          jsonEncode({'5': 'Plastic', '6': 'Can'}),
          200,
        );
      }
      return http.Response(
        jsonEncode({
          'image_width': 800,
          'image_height': 600,
          'count': 2,
          'detections': [
            {
              'class_id': 5,
              'label': 'Plastic',
              'confidence': 0.88,
              'box': [10.0, 20.0, 210.0, 420.0],
            },
            {
              'class_id': 6,
              'label': 'Can',
              'confidence': 0.79,
              'box': [300.0, 100.0, 450.0, 350.0],
            },
          ],
        }),
        200,
      );
    });

    final api = RecyclingApiService(client: mockClient);
    final result = await api.predict(photoPath);
    final scan = ScanResultModel.fromPrediction(
      scanId: 'scan_multi',
      imagePath: photoPath,
      prediction: result,
    );

    expect(result.count, 2);
    expect(scan.detections.map((d) => d.label).toList(), ['Plastic', 'Can']);
    expect(scan.productName, 'Plastic');
  });

  test('Handles empty detections without error and marks scan unrecognized',
      () async {
    final photoPath = await createDummyFile('empty.jpg');

    final mockClient = MockClient((request) async {
      if (request.url.path == '/classes') {
        return http.Response(jsonEncode({'2': 'Cardboard'}), 200);
      }
      return http.Response(
        jsonEncode({
          'image_width': 640,
          'image_height': 480,
          'count': 0,
          'detections': <dynamic>[],
        }),
        200,
      );
    });

    final api = RecyclingApiService(client: mockClient);
    final result = await api.predict(photoPath);
    final scan = ScanResultModel.fromPrediction(
      scanId: 'scan_empty',
      imagePath: photoPath,
      prediction: result,
    );

    expect(result.isEmpty, isTrue);
    expect(scan.hasDetections, isFalse);
  });

  test('Rejects unsupported extensions and files > 10 MB before upload',
      () async {
    final badExt = await createDummyFile('notes.txt');
    final api = RecyclingApiService(
      client: MockClient((_) async => http.Response('{}', 200)),
    );

    await expectLater(
      api.predict(badExt),
      throwsA(
        isA<RecyclingApiException>().having(
          (e) => e.message,
          'message',
          contains('Unsupported image format'),
        ),
      ),
    );

    final oversized = await createDummyFile(
      'huge.jpg',
      sizeBytes: RecyclingApiService.maxImageSizeBytes + 1,
    );
    await expectLater(
      api.predict(oversized),
      throwsA(
        isA<RecyclingApiException>().having(
          (e) => e.message,
          'message',
          contains('10 MB'),
        ),
      ),
    );
  });

  test('Maps HTTP 400, 413, 422, and unavailable server errors cleanly',
      () async {
    final photoPath = await createDummyFile('test.webp');

    for (final code in [400, 413, 422]) {
      final api = RecyclingApiService(
        client: MockClient((request) async {
          if (request.url.path == '/classes') {
            return http.Response(jsonEncode({'2': 'Cardboard'}), 200);
          }
          return http.Response(
            jsonEncode({'detail': 'Error $code'}),
            code,
          );
        }),
      );

      await expectLater(
        api.predict(photoPath),
        throwsA(
          isA<RecyclingApiException>().having(
            (e) => e.statusCode,
            'statusCode',
            code,
          ),
        ),
      );
    }

    final offlineApi = RecyclingApiService(
      client: MockClient((_) async {
        throw const SocketException('Host unreachable');
      }),
    );

    await expectLater(
      offlineApi.predict(photoPath),
      throwsA(
        isA<RecyclingApiException>().having(
          (e) => e.message,
          'message',
          contains('Tailscale'),
        ),
      ),
    );
  });

  test('Detection and PredictionResponse safely handle unexpected JSON', () {
    final d = Detection.fromJson({
      'class_id': '2',
      'label': 'Cardboard',
      'confidence': 1.5,
      'box': [1, 2],
    });
    expect(d.classId, 2);
    expect(d.confidence, 1.0);
    expect(d.box.length, 4);

    final p = PredictionResponse.fromJson({});
    expect(p.count, 0);
    expect(p.isEmpty, isTrue);
  });
}
