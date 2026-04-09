import 'package:tflite_flutter/tflite_flutter.dart';
import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';

class CopTfliteService {
  Interpreter? _interpreter;
  bool _isInitialized = false;

  static const List<String> _labels = [
    'person', 'bicycle', 'car', 'motorcycle', 'airplane', 'bus', 'train',
    'truck', 'boat', 'traffic light', 'fire hydrant', 'stop sign',
    'parking meter', 'bench', 'bird', 'cat', 'dog', 'horse', 'sheep',
    'cow', 'elephant', 'bear', 'zebra', 'giraffe', 'backpack', 'umbrella',
    'handbag', 'tie', 'suitcase', 'frisbee', 'skis', 'snowboard',
    'sports ball', 'kite', 'baseball bat', 'baseball glove', 'skateboard',
    'surfboard', 'tennis racket', 'bottle', 'wine glass', 'cup', 'fork',
    'knife', 'spoon', 'bowl', 'banana', 'apple', 'sandwich', 'orange',
    'broccoli', 'carrot', 'hot dog', 'pizza', 'donut', 'cake', 'chair',
    'couch', 'potted plant', 'bed', 'dining table', 'toilet', 'tv',
    'laptop', 'mouse', 'remote', 'keyboard', 'cell phone', 'microwave',
    'oven', 'toaster', 'sink', 'refrigerator', 'book', 'clock', 'vase',
    'scissors', 'teddy bear', 'hair drier', 'toothbrush',
  ];

  Future<void> initialize() async {
    try {
      _interpreter = await Interpreter.fromAsset(
        'assets/models/detect.tflite',
      );
      _isInitialized = true;
      debugPrint('CopTfliteService: TFLite initialized: $_isInitialized');
    } catch (e) {
      _isInitialized = false;
      debugPrint('CopTfliteService: TFLite init error: $e');
    }
  }

  bool get isInitialized => _isInitialized;

  Future<List<Map<String, dynamic>>> detectObjects(CameraImage image) async {
    if (!_isInitialized || _interpreter == null) return [];

    try {
      final input = _preprocessImage(image);

      final outputLocations = List.filled(1 * 10 * 4, 0.0).reshape([1, 10, 4]);
      final outputClasses = List.filled(1 * 10, 0.0).reshape([1, 10]);
      final outputScores = List.filled(1 * 10, 0.0).reshape([1, 10]);
      final numDetections = List.filled(1, 0.0).reshape([1]);

      final outputs = {
        0: outputLocations,
        1: outputClasses,
        2: outputScores,
        3: numDetections,
      };

      _interpreter!.runForMultipleInputs([input], outputs);

      final results = <Map<String, dynamic>>[];
      final count = numDetections[0].toInt();
      const dangerousLabels = [
        'car', 'motorcycle', 'bus', 'truck', 'bicycle'
      ];

      for (int i = 0; i < count; i++) {
        final score = outputScores[0][i];
        final labelIndex = outputClasses[0][i].toInt();
        if (labelIndex >= _labels.length) continue;
        final label = _labels[labelIndex];
        final threshold = dangerousLabels.contains(label) ? 0.35 : 0.4;
        if (score < threshold) continue;
        final location = outputLocations[0][i];
        final boundingBox = {
          'top': location[0] as double,
          'left': location[1] as double,
          'bottom': location[2] as double,
          'right': location[3] as double,
        };
        results.add({
          'label': label,
          'confidence': score,
          'boundingBox': boundingBox,
        });
      }

      for (int i = 0; i < count; i++) {
        final location = outputLocations[0][i];
        final top = location[0] as double;
        final left = location[1] as double;
        final bottom = location[2] as double;
        final right = location[3] as double;

        final width = right - left;
        final height = bottom - top;
        final area = width * height;

        if (width > 0.85 || height > 0.85 || area > 0.7) {
          results.add({
            'label': 'dinding',
            'confidence': 0.8,
            'boundingBox': {
              'top': top,
              'left': left,
              'bottom': bottom,
              'right': right,
            }
          });
          break;
        }
      }
      return results;
    } catch (e) {
      debugPrint('CopTfliteService: TFLite detect error: $e');
      return [];
    }
  }

  List _preprocessImage(CameraImage image) {
    final bytes = image.planes[0].bytes;
    final width = image.width;
    final height = image.height;
    final input = List.generate(
      1,
      (_) => List.generate(
        300,
        (y) => List.generate(
          300,
          (x) => List.generate(3, (c) {
            final srcX = (x * width ~/ 300).clamp(0, width - 1);
            final srcY = (y * height ~/ 300).clamp(0, height - 1);
            final pixel = bytes[srcY * width + srcX];
            return pixel;
          }),
        ),
      ),
    );
    return input;
  }

  Future<void> dispose() async {
    _interpreter?.close();
  }
}
