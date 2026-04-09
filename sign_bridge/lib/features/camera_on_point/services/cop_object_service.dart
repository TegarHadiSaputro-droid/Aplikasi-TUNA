import 'package:google_mlkit_object_detection/google_mlkit_object_detection.dart';
import 'package:camera/camera.dart';
import 'package:flutter/services.dart';

class CopObjectService {
  late ObjectDetector _objectDetector;
  bool _isInitialized = false;

  void initialize() {
    final options = ObjectDetectorOptions(
      mode: DetectionMode.single,
      classifyObjects: true,
      multipleObjects: true,
    );
    _objectDetector = ObjectDetector(options: options);
    _isInitialized = true;
  }

  Future<List<DetectedObject>> processImage(CameraImage image, InputImageRotation rotation) async {
    if (!_isInitialized) return [];
    final inputImage = _convertCameraImage(image, rotation);
    if (inputImage == null) return [];
    final objects = await _objectDetector.processImage(inputImage);
    return objects;
  }

  InputImage? _convertCameraImage(CameraImage image, InputImageRotation rotation) {
    final bytes = _concatenatePlanes(image.planes);
    final inputImageData = InputImageMetadata(
      size: Size(image.width.toDouble(), image.height.toDouble()),
      rotation: rotation,
      format: InputImageFormat.nv21,
      bytesPerRow: image.planes[0].bytesPerRow,
    );
    return InputImage.fromBytes(bytes: bytes, metadata: inputImageData);
  }

  Uint8List _concatenatePlanes(List<Plane> planes) {
    final allBytes = WriteBuffer();
    for (final plane in planes) {
      allBytes.putUint8List(plane.bytes);
    }
    return allBytes.done().buffer.asUint8List();
  }

  String translateLabel(String label) {
    const translations = {
      'person': 'Orang',
      'car': 'Mobil',
      'bicycle': 'Sepeda',
      'motorcycle': 'Motor',
      'bus': 'Bus',
      'truck': 'Truk',
      'chair': 'Kursi',
      'bottle': 'Botol',
      'cup': 'Gelas',
      'door': 'Pintu',
      'stairs': 'Tangga',
      'tree': 'Pohon',
      'wall': 'Dinding',
      'road': 'Jalan',
      'traffic light': 'Lampu Lalu Lintas',
      'stop sign': 'Rambu Berhenti',
      'bench': 'Bangku',
      'dog': 'Anjing',
      'cat': 'Kucing',
      'fire hydrant': 'Hidran',
      'pothole': 'Lubang',
      'pole': 'Tiang',
      'fence': 'Pagar',
      'vehicle': 'Kendaraan',
      'home good': 'Perabotan',
      'fashion accessory': 'Aksesori',
      'food': 'Makanan',
      'drink': 'Minuman',
      'fruit': 'Buah',
      'vegetable': 'Sayuran',
      'plant': 'Tanaman',
      'flower': 'Bunga',
      'animal': 'Hewan',
      'toy': 'Mainan',
      'sports equipment': 'Peralatan Olahraga',
      'musical instrument': 'Alat Musik',
      'tool': 'Peralatan',
      'office supply': 'Perlengkapan Kantor',
      'clothing': 'Pakaian',
      'shoe': 'Sepatu',
      'bag': 'Tas',
      'book': 'Buku',
      'box': 'Kotak',
      'furniture': 'Furnitur',
      'window': 'Jendela',
      'table': 'Meja',
      'lamp': 'Lampu',
      'phone': 'HP',
      'ball': 'Bola',
    };

    return translations[label.toLowerCase()] ?? label;
  }

  String getObjectPosition(Rect boundingBox, double imageWidth) {
    final center = boundingBox.left + (boundingBox.width / 2);
    final third = imageWidth / 3;
  
    if (center < third) return 'kiri';
    if (center > third * 2) return 'kanan';
    return 'depan';
  }

  String estimateDistance(Rect boundingBox, double imageHeight) {
    final boxHeight = boundingBox.height;
    final ratio = boxHeight / imageHeight;

    if (ratio > 0.6) return 'sangat dekat';
    if (ratio > 0.35) return 'dekat';
    if (ratio > 0.15) return 'sedang';
    return 'jauh';
  }

  bool isDangerous(String label) {
    const dangerousObjects = [
      'Mobil', 'Motor', 'Bus', 'Truk', 'Sepeda',
      'Anjing', 'Tangga', 'Lubang', 'Kendaraan',
      'Lampu Lalu Lintas', 'Rambu Berhenti',
    ];
    return dangerousObjects.contains(label);
  }

  Map<String, String> getObjectDetail(Rect boundingBox, double imageWidth, double imageHeight) {
    return {
      'position': getObjectPosition(boundingBox, imageWidth),
      'distance': estimateDistance(boundingBox, imageHeight),
    };
  }

  Future<void> dispose() async {
    if (_isInitialized) {
      await _objectDetector.close();
    }
  }
}
