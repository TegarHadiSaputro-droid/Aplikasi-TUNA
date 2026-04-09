import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:permission_handler/permission_handler.dart';
import 'camera_on_point_navigation.dart';
import '../services/cop_tts_service.dart';
import '../services/cop_speech_service.dart';

class CameraOnPointHomeScreen extends StatefulWidget {
  const CameraOnPointHomeScreen({super.key});

  @override
  State<CameraOnPointHomeScreen> createState() => _CameraOnPointHomeScreenState();
}

class _CameraOnPointHomeScreenState extends State<CameraOnPointHomeScreen> 
  with WidgetsBindingObserver {
  final CopTtsService _ttsService = CopTtsService();
  final CopSpeechService _speechService = CopSpeechService();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initAccessibility();
  }

  Future<void> _initAccessibility() async {
    await _ttsService.initialize();
    _ttsService.onTtsStart = () => _speechService.pauseListening();
    _ttsService.onTtsComplete = () async {
      await _speechService.resumeListening(isLong: true);
      if (!_speechService.isListening) {
        await _speechService.startListeningLong();
      }
    };

    final speechReady = await _speechService.initialize();
    _speechService.onCommandReceived = _handleVoiceCommand;
    await Future.delayed(const Duration(milliseconds: 500));
    await _ttsService.speak(
      'Halaman Point Of View. '
      'Navigasi berbasis AI yang membantu kamu mengenali lingkungan sekitar dengan arahan suara real-time. '
      'Cara kerja: '
      'Satu, Buka fitur Point Of View, kamera akan aktif otomatis. '
      'Dua, Arahkan kamera ke depan ke jalan atau lingkungan sekitar. '
      'Tiga, Biarkan kamera mendeteksi objek seperti orang dan rintangan. '
      'Empat, Ikuti arahan suara untuk berjalan lebih aman. '
      'Ucapkan mulai untuk memulai point of view, atau kembali untuk keluar.',
    );
    if (speechReady && !_speechService.isListening) {
      await _speechService.startListeningLong();
    }
  }

  Future<void> _reactivate() async {
    await _ttsService.speak(
      'Ucapkan mulai untuk memulai point of view, atau kembali untuk keluar.',
    );
    if (!_speechService.isListening) {
      await _speechService.startListeningLong();
    }
  }

  bool _isFirstLoad = true;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      if (_isFirstLoad) {
        _isFirstLoad = false;
        _initAccessibility();
      } else {
        _reactivate();
      }
    } else if (state == AppLifecycleState.paused) {
      _ttsService.stop();
      _speechService.stopListening();
    }
  }

  void _handleVoiceCommand(String command) async {
    debugPrint('Command received di camera_on_point_home: $command');
    switch (command) {
      case 'mulai':
        _ttsService.stop();
        _requestCameraPermission();
        break;
      case 'kembali':
        _ttsService.speakUrgent('Kembali ke beranda');
        if (mounted) Navigator.pop(context);
        break;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ttsService.dispose();
    _speechService.dispose();
    super.dispose();
  }

  Future<void> _requestCameraPermission() async {
    final statuses = await [
      Permission.camera,
      Permission.microphone,
    ].request();
    final cameraGranted = statuses[Permission.camera]!.isGranted;
    final micGranted = statuses[Permission.microphone]!.isGranted;
    if (cameraGranted && micGranted) {
      final cameras = await availableCameras();
      if (mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => CameraOnPointNavigationScreen(cameras: cameras),
          ),
        ).then((_) {
          _reactivate(); 
        });
      }
    } else if (statuses[Permission.camera]!.isPermanentlyDenied ||
        statuses[Permission.microphone]!.isPermanentlyDenied) {
      if (mounted) _showPermissionDeniedDialog();
    } else if (!cameraGranted) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Izin kamera diperlukan untuk menggunakan fitur ini'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } else if (!micGranted) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Izin mikrofon ditolak. Perintah suara tidak akan berfungsi',
            ),
            backgroundColor: Colors.orange,
          ),
        );
        final cameras = await availableCameras();
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => CameraOnPointNavigationScreen(cameras: cameras),
          ),
        ).then((_) {
          _reactivate();  
        });
      }
    }
  }

  void _showPermissionDeniedDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Izin Diperlukan'),
        content: const Text(
          'Fitur Point Of View membutuhkan akses kamera dan mikrofon. '
          'Silakan aktifkan kedua izin tersebut di pengaturan HP kamu.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              openAppSettings();
            },
            child: const Text('Buka Pengaturan'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F4F8),
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildMainCard(),
                    const SizedBox(height: 24),
                    const Text(
                      'Cara Kerja',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1A1A2E),
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Empat langkah sederhana untuk mulai navigasi',
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.grey,
                      ),
                    ),
                    const SizedBox(height: 16),
                    _buildStepCard(
                      step: '1',
                      title: 'Buka Fitur Point Of View',
                      subtitle: 'Kamera perangkat akan aktif secara otomatis.',
                      icon: Icons.camera_alt,
                    ),
                    _buildStepCard(
                      step: '2',
                      title: 'Arahkan Kamera ke Depan',
                      subtitle: 'Arahkan kamera ke jalan atau lingkungan di depan kamu.',
                      icon: Icons.navigation,
                    ),
                    _buildStepCard(
                      step: '3',
                      title: 'Biarkan Kamera Mendeteksi',
                      subtitle: 'Aplikasi memindai objek seperti orang, rintangan, atau benda di depan.',
                      icon: Icons.document_scanner,
                    ),
                    _buildStepCard(
                      step: '4',
                      title: 'Ikuti Arahan Suara',
                      subtitle: 'Arahan suara langsung membantu kamu berjalan lebih aman.',
                      icon: Icons.volume_up,
                      isLast: true,
                    ),
                  ],
                ),
              ),
            ),
            _buildBottomButton(),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0xFFF0F4F8),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.arrow_back_ios_new,
                size: 18,
                color: Color(0xFF1A1A2E),
              ),
            ),
          ),
          const SizedBox(width: 12),
          const Text(
            'Point Of View',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Color(0xFF1A1A2E),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMainCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF1565C0),
            Color(0xFF1E88E5),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Navigasi Berbasis AI',
            style: TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Deteksi objek secara real-time dan panduan suara untuk membantu kamu berjalan lebih aman.',
            style: TextStyle(
              color: Colors.white.withAlpha(217),
              fontSize: 13,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _buildFeatureBadge(Icons.search, 'Deteksi Objek'),
              _buildFeatureBadge(Icons.volume_up, 'Suara AI'),
              _buildFeatureBadge(Icons.location_on, 'Navigasi'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFeatureBadge(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withAlpha(38),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withAlpha(77)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: Colors.white, size: 12),
          const SizedBox(width: 5),
          Text(
            label,
            style: const TextStyle(color: Colors.white, fontSize: 11),
          ),
        ],
      ),
    );
  }

  Widget _buildStepCard({
    required String step,
    required String title,
    required String subtitle,
    required IconData icon,
    bool isLast = false,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: const BoxDecoration(
                color: Color(0xFF1E88E5),
                shape: BoxShape.circle,
              ),
              child: Center(
                child: Text(
                  step,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
              ),
            ),
            if (!isLast)
              Container(
                width: 2,
                height: 36,
                color: const Color(0xFFBBDEFB),
              ),
          ],
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withAlpha(13),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                          color: Color(0xFF1A1A2E),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        subtitle,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.grey,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE3F2FD),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    icon,
                    color: const Color(0xFF1E88E5),
                    size: 20,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBottomButton() {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(15),
            blurRadius: 10,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SizedBox(
        width: double.infinity,
        child: ElevatedButton.icon(
          onPressed: _requestCameraPermission,
          icon: const Icon(Icons.camera_alt, size: 18),
          label: const Text(
            'Mulai Point Of View',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
            ),
          ),
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.white,
            foregroundColor: const Color(0xFF1E88E5),
            padding: const EdgeInsets.symmetric(vertical: 16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(30),
              side: const BorderSide(color: Color(0xFF1E88E5)),
            ),
            elevation: 0,
          ),
        ),
      ),
    );
  }
}
