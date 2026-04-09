import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:flutter/services.dart';
import 'package:google_mlkit_object_detection/google_mlkit_object_detection.dart';
import '../services/cop_object_service.dart';
import '../services/cop_tts_service.dart';
import '../services/cop_tflite_service.dart';
import '../services/cop_text_service.dart';
import '../services/cop_speech_service.dart';

class CameraOnPointNavigationScreen extends StatefulWidget {
  final List<CameraDescription> cameras;
  const CameraOnPointNavigationScreen({super.key, required this.cameras});

  @override
  State<CameraOnPointNavigationScreen> createState() => _CameraOnPointNavigationScreenState();
}

class _CameraOnPointNavigationScreenState extends State<CameraOnPointNavigationScreen>
  with WidgetsBindingObserver {
  late CameraController _cameraController;
  late CameraDescription _backCamera;
  bool _isCameraInitialized = false;

  final CopObjectService _detectorService = CopObjectService();
  final CopTtsService _ttsService = CopTtsService();
  final CopTfliteService _tfliteService = CopTfliteService();
  final CopTextService _textService = CopTextService();
  final CopSpeechService _speechService = CopSpeechService();

  int _frameCount = 0;
  bool _isDetecting = false;
  List<DetectedObject> _detectedObjects = [];
  String _currentDirection = 'Mendeteksi lingkungan sekitar...';

  bool _isDetectionActive = true;
  bool _isSettingsOpen = false;
  bool _isFlashOn = false;
  double _ttsSpeed = 0.6;
  int _speakIntervalSeconds = 3;
  String _lastDirection = '';
  DateTime _lastSpokenTime = DateTime.now();
  DateTime _lastTextTime = DateTime.now();
  static const _textInterval = Duration(seconds: 5);
  DateTime _lastHoleWarningTime = DateTime.now();

  Duration get _speakInterval {
    final hasDanger = _detectedObjects.any((obj) {
      final label = obj.labels.isNotEmpty
          ? _detectorService.translateLabel(obj.labels.first.text)
          : '';
      return _detectorService.isDangerous(label);
    });
    return hasDanger
        ? const Duration(seconds: 1)
        : Duration(seconds: _speakIntervalSeconds);
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);  
    _initializeAll();
  }

  Future<void> _initializeAll() async {
    await _initCamera();
    _detectorService.initialize();
    await _ttsService.initialize();
    await _tfliteService.initialize();
    _textService.initialize();
    final speechReady = await _speechService.initialize();
    if (speechReady) {
      _speechService.onCommandReceived = _handleVoiceCommand;
      _ttsService.onTtsStart = () => _speechService.pauseListening();
      _ttsService.onTtsComplete = () async {
        await _speechService.resumeListening();
        if (!_speechService.isListening) {
          await _speechService.startListening();
        }
      };
    }

    await _ttsService.speak(
      'Point Of View aktif, mendeteksi lingkungan sekitar.'
      'Ucapkan perintah untuk mengontrol aplikasi'
      'Tersedia pengaturan untuk mengubah konfigurasi sesuai preferensi kamu.'
      'Ucapkan buka pengaturan untuk membuka fitur pengaturan.'
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _initializeAll();
    } else if (state == AppLifecycleState.paused) {
      _ttsService.stop();
      _speechService.stopListening();
      if (_cameraController.value.isInitialized) {
        _cameraController.stopImageStream();
      }
    }
  }

  Future<void> _initCamera() async {
    _backCamera = widget.cameras.firstWhere(
      (cam) => cam.lensDirection == CameraLensDirection.back,
      orElse: () => widget.cameras[0],
    );
    _cameraController = CameraController(
      _backCamera,
      ResolutionPreset.low,
      enableAudio: false,
    );
    await _cameraController.initialize();
    await _cameraController.startImageStream(_processFrame);
    if (mounted) {
      setState(() {
        _isCameraInitialized = true;
      });
    }
  }

  Future<void> _processFrame(CameraImage image) async {
    _frameCount++;
    if (_frameCount % 3 != 0) return;
    if (_isDetecting) return;
    _isDetecting = true;
    try {
      final rotation = _getRotation();
      final results = await Future.wait([
        _detectorService.processImage(image, rotation),
        _tfliteService.detectObjects(image),             
        (_frameCount % 30 == 0)
          ? _textService.recognizeText(image, rotation)
          : Future.value(<String>[]),
      ]);

      final mlKitObjects = results[0] as List<DetectedObject>;
      final tfliteObjects = results[1] as List<Map<String, dynamic>>;
      final detectedTexts = results[2] as List<String>;

      if (mounted) {
        setState(() {
          _detectedObjects = mlKitObjects;
        });
        _updateDirections(mlKitObjects, tfliteObjects);
        _updateTextDirections(detectedTexts);

        final hasHole = _detectHole(image, mlKitObjects);
        if (hasHole) {
          final now = DateTime.now();
          if (now.difference(_lastHoleWarningTime).inSeconds >= 3) {
            _lastHoleWarningTime = now;
            _ttsService.speakUrgent('Hati-hati, ada permukaan berbahaya di depan');
            HapticFeedback.heavyImpact();
          }
        }
      }
    } catch (e) {
      debugPrint('Error processing frame: $e');
    } finally {
      _isDetecting = false;
    }
  }

  void _updateDirections(List<DetectedObject> objects, List<Map<String, dynamic>> tfliteObjects) async {
    final objectsForTts = objects.map((obj) {
      final label = obj.labels.isNotEmpty
          ? _detectorService.translateLabel(obj.labels.first.text)
          : 'Objek';
      final detail = _detectorService.getObjectDetail(
        obj.boundingBox,
        _cameraController.value.previewSize!.width,
        _cameraController.value.previewSize!.height,
      );
      final dangerous = _detectorService.isDangerous(label);
      return {
        'label': label,
        'position': detail['position']!,
        'distance': detail['distance']!,
        'dangerous': dangerous.toString(),
      };
    }).toList();

    final prioritized = _prioritizeObjects(objectsForTts);
    final direction = _ttsService.generateDirections(prioritized);

    if (mounted) {
      setState(() {
        _currentDirection = direction;
      });
    }

    final now = DateTime.now();
    if (now.difference(_lastSpokenTime) >= _speakInterval) {
      _lastSpokenTime = now;
      final hasDanger = prioritized.any(
        (obj) => obj['dangerous'] == 'true',
      );
      if (hasDanger) {
        HapticFeedback.heavyImpact();
      } else if (prioritized.isNotEmpty) {
        HapticFeedback.lightImpact();
      }
      _lastDirection = direction;
      if (_isDetectionActive && !_isSettingsOpen) {
        if (_speechService.isListening) {
          await _speechService.pauseListening();
        }
        _ttsService.adjustSpeed(isDangerous: hasDanger, customSpeed: hasDanger ? null : _ttsSpeed);
        _ttsService.speakWithPriority(direction, hasDanger);
      }
    }
  }

  List<Map<String, String>> _prioritizeObjects(List<Map<String, String>> objects) {
    final filtered = objects.where((obj) => obj['distance'] != 'jauh').toList();
    filtered.sort((a, b) {
      if (a['dangerous'] == 'true' && b['dangerous'] != 'true') return -1;
      if (b['dangerous'] == 'true' && a['dangerous'] != 'true') return 1;
      const distanceOrder = {
        'sangat dekat': 0,
        'dekat': 1,
        'sedang': 2,
      };
      final aOrder = distanceOrder[a['distance']] ?? 3;
      final bOrder = distanceOrder[b['distance']] ?? 3;
      return aOrder.compareTo(bOrder);
    });
    return filtered.take(3).toList();
  }

  void _updateTextDirections(List<String> texts) {
    if (texts.isEmpty) return;
    final now = DateTime.now();
    if (now.difference(_lastTextTime) < _textInterval) return;
    _lastTextTime = now;
    _ttsService.speakText(texts);
  }  

  bool _detectHole(CameraImage image, List<DetectedObject> knownObjects) {
    final bytes = image.planes[0].bytes;
    final width = image.width;
    final height = image.height;
    final startY = (height * 0.6).toInt();
    int contrastCount = 0;
    int totalChecked = 0;

    for (int y = startY; y < height - 1; y++) {
      for (int x = 1; x < width - 1; x++) {
        bool isInsideKnownObject = false;
        for (final obj in knownObjects) {
          final box = obj.boundingBox;
          final scaleX = width / _cameraController.value.previewSize!.height;
          final scaleY = height / _cameraController.value.previewSize!.width;
          
          final objLeft = (box.left * scaleX).toInt();
          final objRight = (box.right * scaleX).toInt();
          final objTop = (box.top * scaleY).toInt();
          final objBottom = (box.bottom * scaleY).toInt();
          
          if (x >= objLeft && x <= objRight && y >= objTop && y <= objBottom) {
            isInsideKnownObject = true;
            break;
          }
        }
        if (isInsideKnownObject) continue;

        final current = bytes[y * width + x];
        final right = bytes[y * width + x + 1];
        final below = bytes[(y + 1) * width + x];

        totalChecked++;

        if ((current - right).abs() > 80 || (current - below).abs() > 80) {
          contrastCount++;
        }
      }
    }

    if (totalChecked == 0) return false;
    return (contrastCount / totalChecked) > 0.05;
  }

  void _handleVoiceCommand(String command) {
    debugPrint('Command received di navigation_screen: $command');
    switch (command) {
      case 'mulai':
        setState(() => _isDetectionActive = true);
        _ttsService.speakUrgent('Deteksi diaktifkan');
        break;

      case 'stop':
        setState(() => _isDetectionActive = false);
        _ttsService.speakUrgent('Deteksi dihentikan');
        break;

      case 'ulangi':
        if (_lastDirection.isNotEmpty) {
          _ttsService.speakUrgent(_lastDirection);
        } else {
          _ttsService.speakUrgent('Belum ada arahan sebelumnya');
        }
        break;

      case 'posisi':
        if (_detectedObjects.isEmpty) {
          _ttsService.speakUrgent('Tidak ada objek terdeteksi di sekitar');
        } else {
          final objectList = _detectedObjects.map((obj) {
            final label = obj.labels.isNotEmpty
                ? _detectorService.translateLabel(obj.labels.first.text)
                : 'Objek';
            final detail = _detectorService.getObjectDetail(
              obj.boundingBox,
              _cameraController.value.previewSize!.width,
              _cameraController.value.previewSize!.height,
            );
            return '$label ${detail['distance']} di ${detail['position']}';
          }).join(', ');
          _ttsService.speakUrgent('Di sekitar kamu ada: $objectList');
        }
        break;

      case 'kembali':
        _ttsService.speakUrgent('Kembali ke beranda').then((_) {
          if (mounted) Navigator.pop(context);
        });
        break;

      case 'buka_pengaturan':
        _isSettingsOpen = true;
        setState(() => _isDetectionActive = false);
        _showSettings();
        _ttsService.speakUrgent(
          'Pengaturan dibuka. '
          'Perintah yang tersedia: '
          'senter nyala atau senter mati, '
          'kecepatan bicara lambat, normal, atau cepat, '
          'interval arahan sering, normal, atau jarang, '
          'ucapkan tutup pengaturan untuk menutup.',
        ).then((_) => _showSettings());
        break;

      case 'tutup_pengaturan':
        if (_isSettingsOpen) {
          Navigator.pop(context);
          _isSettingsOpen = false;
          _ttsService.speakUrgent('Pengaturan ditutup');
        }
        break;

      case 'senter_nyala':
        if (!_isFlashOn) {
          _cameraController.setFlashMode(FlashMode.torch);
          setState(() => _isFlashOn = true);
          _ttsService.speakUrgent('Senter dinyalakan');
        } else {
          _ttsService.speakUrgent('Senter sudah menyala');
        }
        break;

      case 'senter_mati':
        if (_isFlashOn) {
          _cameraController.setFlashMode(FlashMode.off);
          setState(() => _isFlashOn = false);
          _ttsService.speakUrgent('Senter dimatikan');
        } else {
          _ttsService.speakUrgent('Senter sudah mati');
        }
        break;

      case 'kecepatan_lambat':
        _ttsService.adjustSpeed(customSpeed: 0.4);
        setState(() => _ttsSpeed = 0.4);
        _ttsService.speakUrgent('Kecepatan bicara diubah ke lambat');
        break;

      case 'kecepatan_normal':
        _ttsService.adjustSpeed(customSpeed: 0.6);
        setState(() => _ttsSpeed = 0.6);
        _ttsService.speakUrgent('Kecepatan bicara diubah ke normal');
        break;

      case 'kecepatan_cepat':
        _ttsService.adjustSpeed(customSpeed: 0.8);
        setState(() => _ttsSpeed = 0.8);
        _ttsService.speakUrgent('Kecepatan bicara diubah ke cepat');
        break;

      case 'interval_sering':
        setState(() => _speakIntervalSeconds = 1);
        _ttsService.speakUrgent('Interval arahan diubah ke sering');
        break;

      case 'interval_normal':
        setState(() => _speakIntervalSeconds = 3);
        _ttsService.speakUrgent('Interval arahan diubah ke normal');
        break;

      case 'interval_jarang':
        setState(() => _speakIntervalSeconds = 5);
        _ttsService.speakUrgent('Interval arahan diubah ke jarang');
        break;
    }
  }

  void _showSettings() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => Container(
          padding: const EdgeInsets.all(20),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Pengaturan',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1A1A2E),
                ),
              ),
              const SizedBox(height: 16),
              ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: _isFlashOn
                      ? const Color(0xFFE3F2FD)
                      : const Color(0xFFF0F4F8),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    _isFlashOn ? Icons.flashlight_on : Icons.flashlight_off,
                    color: _isFlashOn
                      ? const Color(0xFF1E88E5)
                      : Colors.grey,
                  ),
                ),
                title: const Text('Senter'),
                subtitle: Text(_isFlashOn ? 'Aktif' : 'Nonaktif'),
                trailing: Switch(
                  value: _isFlashOn,
                  activeColor: const Color(0xFF1E88E5),
                  onChanged: (value) async {
                    await _cameraController.setFlashMode(
                      value ? FlashMode.torch : FlashMode.off,
                    );
                    setState(() => _isFlashOn = value);
                    setModalState(() {});
                  },
                ),
              ),
              const Divider(),
              ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE3F2FD),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.speed, color: Color(0xFF1E88E5)),
                ),
                title: const Text('Kecepatan Bicara'),
                subtitle: Text(
                  _ttsSpeed == 0.4 ? 'Lambat'
                  : _ttsSpeed == 0.6 ? 'Normal'
                  : 'Cepat'
                ),
                trailing: DropdownButton<double>(
                  value: _ttsSpeed,
                  underline: const SizedBox(),
                  items: const [
                    DropdownMenuItem(value: 0.4, child: Text('Lambat')),
                    DropdownMenuItem(value: 0.6, child: Text('Normal')),
                    DropdownMenuItem(value: 0.8, child: Text('Cepat')),
                  ],
                  onChanged: (value) async {
                    if (value != null) {
                      await _ttsService.adjustSpeed(customSpeed: value);
                      setState(() => _ttsSpeed = value);
                      setModalState(() {});
                    }
                  },
                ),
              ),
              const Divider(),
              ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE3F2FD),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.timer, color: Color(0xFF1E88E5)),
                ),
                title: const Text('Interval Arahan'),
                subtitle: Text(
                  _speakIntervalSeconds == 1 ? 'Sering (1 detik)'
                  : _speakIntervalSeconds == 3 ? 'Normal (3 detik)'
                  : 'Jarang (5 detik)'
                ),
                trailing: DropdownButton<int>(
                  value: _speakIntervalSeconds,
                  underline: const SizedBox(),
                  items: const [
                    DropdownMenuItem(value: 1, child: Text('Sering')),
                    DropdownMenuItem(value: 3, child: Text('Normal')),
                    DropdownMenuItem(value: 5, child: Text('Jarang')),
                  ],
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => _speakIntervalSeconds = value);
                      setModalState(() {});
                    }
                  },
                ),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  InputImageRotation _getRotation() {
    final sensorOrientation = _backCamera.sensorOrientation;
    switch (sensorOrientation) {
      case 90:
        return InputImageRotation.rotation90deg;
      case 180:
        return InputImageRotation.rotation180deg;
      case 270:
        return InputImageRotation.rotation270deg;
      default:
        return InputImageRotation.rotation0deg;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ttsService.stop();
    if (_cameraController.value.isInitialized) {
      _cameraController.stopImageStream();
      _cameraController.dispose();
    }
    _detectorService.dispose();
    _ttsService.dispose();
    _tfliteService.dispose();
    _textService.dispose();
    _speechService.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () async {
        setState(() => _isDetectionActive = false);
        await _ttsService.stop();
        await _speechService.stopListening();
        await Future.delayed(const Duration(milliseconds: 500));
        await _speechService.startListening();
        await _ttsService.speak('Silakan bicara');
        _ttsService.onTtsComplete = () async {
          await _speechService.resumeListening();
          if (!_speechService.isListening) {
            await _speechService.startListening();
          }
          setState(() => _isDetectionActive = true);
        };
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Stack(
          children: [
            if (_isCameraInitialized)
              SizedBox.expand(
                child: CameraPreview(_cameraController),
              )
            else
              const Center(
                child: CircularProgressIndicator(color: Colors.blue),
              ),

            if (_isCameraInitialized && _detectedObjects.isNotEmpty)
              CustomPaint(
                painter: CopObjectOverlayPainter(
                  objects: _detectedObjects,
                  imageSize: Size(
                    _cameraController.value.previewSize!.height,
                    _cameraController.value.previewSize!.width,
                  ),
                  detectorService: _detectorService,
                ),
                child: const SizedBox.expand(),
              ),

            SafeArea(
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 12,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        GestureDetector(
                          onDoubleTap: () async {
                            await _ttsService.stop();
                            if (mounted) Navigator.pop(context);
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.black.withAlpha(128),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: Colors.white.withAlpha(51),
                              ),
                            ),
                            child: const Row(
                              children: [
                                Icon(Icons.arrow_back_ios_new,
                                  color: Colors.white, size: 14),
                                SizedBox(width: 6),
                                Text(
                                  'Kembali',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),

                        GestureDetector(
                          onTap: () => _showSettings(),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                            decoration: BoxDecoration(
                              color: Colors.black.withAlpha(128),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: Colors.white.withAlpha(51)),
                            ),
                            child: const Row(
                              children: [
                                Icon(Icons.settings, color: Colors.white, size: 16),
                                SizedBox(width: 6),
                                Text(
                                    'Settings',
                                  style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),

                  if (_detectedObjects.isNotEmpty)
                    Container(
                      margin: const EdgeInsets.symmetric(horizontal: 16),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withAlpha(153),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '${_detectedObjects.length} objek terdeteksi',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  const Spacer(),

                  Container(
                    margin: const EdgeInsets.all(16),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20, vertical: 16,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withAlpha(242),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withAlpha(51),
                          blurRadius: 20,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE3F2FD),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.volume_up,
                            color: Color(0xFF1E88E5),
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Text(
                            _currentDirection,
                            style: const TextStyle(
                              color: Color(0xFF1A1A2E),
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              height: 1.4,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class CopObjectOverlayPainter extends CustomPainter {
  final List<DetectedObject> objects;
  final Size imageSize;
  final CopObjectService detectorService;
  CopObjectOverlayPainter({
    required this.objects,
    required this.imageSize,
    required this.detectorService,
  });

  @override
  void paint(Canvas canvas, Size size) {
    for (final object in objects) {
      final label = object.labels.isNotEmpty
          ? detectorService.translateLabel(object.labels.first.text)
          : 'Objek';

      Color color;
      if (label == 'Orang') {
        color = Colors.orange;
      } else if (detectorService.isDangerous(label)) {
        color = Colors.red;
      } else {
        color = Colors.green;
      }

      final paint = Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5;

      final scaleX = size.width / imageSize.width;
      final scaleY = size.height / imageSize.height;

      final rect = Rect.fromLTRB(
        object.boundingBox.left * scaleX,
        object.boundingBox.top * scaleY,
        object.boundingBox.right * scaleX,
        object.boundingBox.bottom * scaleY,
      );

      canvas.drawRect(rect, paint);

      final textSpan = TextSpan(
        text: label,
        style: TextStyle(
          color: color,
          fontSize: 14,
          fontWeight: FontWeight.bold,
          backgroundColor: Colors.black.withAlpha(128),
        ),
      );
      final textPainter = TextPainter(
        text: textSpan,
        textDirection: TextDirection.ltr,
      );
      textPainter.layout();
      textPainter.paint(
        canvas,
        Offset(rect.left, rect.top - 20),
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
