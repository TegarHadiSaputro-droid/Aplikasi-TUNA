import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:camera/camera.dart';
import 'package:flutter/services.dart';

class CopTextService {
  late TextRecognizer _textRecognizer;
  bool _isInitialized = false;

  static const List<String> _importantKeywords = [
    'stop', 'berhenti', 'dilarang', 'bahaya', 'awas', 'hati-hati',
    'masuk', 'keluar', 'exit', 'entrance',
    'rumah sakit', 'hospital', 'apotek', 'pharmacy', 'klinik',
    'polisi', 'police', 'pemadam', 'ambulance',
    'jalan', 'jl', 'gang', 'gg', 'boulevard', 'blvd',
    'utara', 'selatan', 'timur', 'barat',
    'kanan', 'kiri', 'lurus', 'putar',
    'halte', 'terminal', 'stasiun', 'bandara',
    'bus', 'trans', 'grab', 'ojek',
    'attention', 'warning', 'caution', 'danger',
    'listrik', 'tegangan', 'panas', 'licin',
  ];

  void initialize() {
    _textRecognizer = TextRecognizer(script: TextRecognitionScript.latin);
    _isInitialized = true;
  }

  Future<List<String>> recognizeText(
    CameraImage image,
    InputImageRotation rotation,
  ) async {
    if (!_isInitialized) return [];

    try {
      final inputImage = _convertCameraImage(image, rotation);
      if (inputImage == null) return [];

      final recognizedText = await _textRecognizer.processImage(inputImage);
      return _filterImportantText(recognizedText.text);
    } catch (e) {
      return [];
    }
  }

  List<String> _filterImportantText(String rawText) {
    if (rawText.isEmpty) return [];

    final results = <String>[];
    final lines = rawText.split('\n');

    for (final line in lines) {
      final cleaned = line.trim().toLowerCase();
      if (cleaned.isEmpty) continue;

      final isImportant = _importantKeywords.any(
        (keyword) => cleaned.contains(keyword),
      );

      final isStreetName = cleaned.startsWith('jl') ||
          cleaned.startsWith('jalan') ||
          cleaned.startsWith('gg') ||
          cleaned.startsWith('gang');

      if (isImportant || isStreetName) {
        results.add(line.trim());
      }
    }

    return results;
  }

  InputImage? _convertCameraImage(
    CameraImage image,
    InputImageRotation rotation,
  ) {
    final bytes = _concatenatePlanes(image.planes);

    final metadata = InputImageMetadata(
      size: Size(image.width.toDouble(), image.height.toDouble()),
      rotation: rotation,
      format: InputImageFormat.nv21,
      bytesPerRow: image.planes[0].bytesPerRow,
    );

    return InputImage.fromBytes(bytes: bytes, metadata: metadata);
  }

  Uint8List _concatenatePlanes(List<Plane> planes) {
    final allBytes = WriteBuffer();
    for (final plane in planes) {
      allBytes.putUint8List(plane.bytes);
    }
    return allBytes.done().buffer.asUint8List();
  }

  Future<void> dispose() async {
    if (_isInitialized) {
      await _textRecognizer.close();
    }
  }
}
