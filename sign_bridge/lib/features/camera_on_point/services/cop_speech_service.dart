import 'package:speech_to_text/speech_to_text.dart';
import 'package:flutter/material.dart';

class CopSpeechService {
  final SpeechToText _speechToText = SpeechToText();
  bool _isInitialized = false;
  bool _isListening = false;
  bool _isPaused = false;

  Function(String command)? onCommandReceived;

  Future<bool> initialize() async {
    try {
      _isInitialized = await _speechToText.initialize(
        onError: (error) {
          debugPrint('Speech error: $error');
          if (!_isPaused) {
            Future.delayed(const Duration(milliseconds: 500), startListening);
          }
        },
        onStatus: (status) {
          debugPrint('Speech status: $status');
          if (status == 'done' && !_isPaused && _isListening) {
            _isListening = false;
            Future.delayed(const Duration(milliseconds: 500), startListeningLong);
          }
        },
      );
      debugPrint('Speech initialized: $_isInitialized');
      if (_isInitialized) {
        final locales = await _speechToText.locales();
        debugPrint('Available locales: ${locales.map((l) => l.localeId).toList()}');
      }
      return _isInitialized;
    } catch (e) {
      debugPrint('Speech init error: $e');
      _isInitialized = false;
      return false;
    }
  }

  Future<void> startListening() async {
    if (!_isInitialized || _isListening || _isPaused) return;
    if (_speechToText.isListening) return;

    try {
      _isListening = true;
      await _speechToText.listen(
        onResult: (result) {
          if (result.finalResult) {
            final text = result.recognizedWords.toLowerCase().trim();
            debugPrint('Speech recognized: $text');
            _processCommand(text);
          }
        },
        listenFor: const Duration(seconds: 5),
        pauseFor: const Duration(seconds: 2),
        localeId: 'id_ID',
        cancelOnError: false,
        partialResults: false,
      );
    } catch (e) {
      _isListening = false;
      debugPrint('Error starting listening: $e');
    }
  }

  Future<void> startListeningLong() async {
    if (!_isInitialized || _isListening || _isPaused) return;
    if (_speechToText.isListening) return;

    try {
      _isListening = true;
      await _speechToText.listen(
        onResult: (result) {
          if (result.finalResult) {
            final text = result.recognizedWords.toLowerCase().trim();
            debugPrint('Speech recognized: $text');
            _processCommand(text);  
          }
        },
        listenFor: const Duration(seconds: 10),
        pauseFor: const Duration(seconds: 10),
        localeId: 'id_ID',
        cancelOnError: false,
        partialResults: false,
      );
    } catch (e) {
      _isListening = false;
      debugPrint('Error starting listening long: $e');
    }
  }

  Future<void> pauseListening() async {
    if (!_isListening) return;
    _isPaused = true;
    _isListening = false;
    await _speechToText.stop();
  }

  Future<void> resumeListening({bool isLong = false}) async {
    if (!_isInitialized || !_isPaused) return;
    _isPaused = false;
    await Future.delayed(const Duration(milliseconds: 300));
    if (isLong) {
      await startListeningLong();
    } else {
      await startListening();
    }
  }

  Future<void> stopListening() async {
    _isListening = false;
    _isPaused = false;
    await _speechToText.stop();
  }

  void _processCommand(String text) {
    if (text.isEmpty) return;

    String? command;

    if (_isSimilar(text, ['mulai', 'start', 'aktif', 'nyalakan', 'aktifkan', 'moonlight', 'mole', 'more like'])) {
      command = 'mulai';
    } else if (_isSimilar(text, ['stop', 'berhenti', 'brahanti', 'henti', 'brant', 'matikan', 'pause'])) {
      command = 'stop';
    } else if (_isSimilar(text, ['ulangi', 'ulang', 'ulagi', 'ulan', 'langi', 'lagi'])) {
      command = 'ulangi';
    } else if (_isSimilar(text, ['posisi saya', 'dimana', 'di mana', 'sekitar', 'ada apa'])) {
      command = 'posisi';
    } else if (_isSimilar(text, ['kembali', 'keluar', 'kamali', 'kemali', 'balik', 'tutup'])) {
      command = 'kembali';
    } else if (_isSimilar(text, ['buka pengaturan', 'pengaturan', 'setting', 'seting'])) {
      command = 'buka_pengaturan';
    } else if (_isSimilar(text, ['senter nyala', 'nyalakan senter', 'flash nyala', 'lampu nyala'])) {
      command = 'senter_nyala';
    } else if (_isSimilar(text, ['senter mati', 'matikan senter', 'flash mati', 'lampu mati'])) {
      command = 'senter_mati';
    } else if (_isSimilar(text, ['kecepatan lambat', 'lambat', 'pelan'])) {
      command = 'kecepatan_lambat';
    } else if (_isSimilar(text, ['kecepatan normal', 'normal', 'sedang'])) {
      command = 'kecepatan_normal';
    } else if (_isSimilar(text, ['kecepatan cepat', 'cepat', 'lebih cepat'])) {
      command = 'kecepatan_cepat';
    } else if (_isSimilar(text, ['interval sering', 'sering', 'lebih sering'])) {
      command = 'interval_sering';
    } else if (_isSimilar(text, ['interval normal', 'interval sedang'])) {
      command = 'interval_normal';
    } else if (_isSimilar(text, ['interval jarang', 'jarang', 'lebih jarang'])) {
      command = 'interval_jarang';
    } else if (_isSimilar(text, ['tutup pengaturan', 'tutup setting', 'keluar pengaturan'])) {
      command = 'tutup_pengaturan';
    }

    if (command != null) {
      debugPrint('Command detected: $command');
      onCommandReceived?.call(command);
    }
  }

  bool _isSimilar(String text, List<String> keywords) {
    for (final keyword in keywords) {
      if (text.contains(keyword)) return true;
    }
    for (final keyword in keywords) {
      if (_similarity(text, keyword) >= 0.6) return true;
    }
    return false;
  }

  double _similarity(String a, String b) {
    if (a == b) return 1.0;
    if (a.isEmpty || b.isEmpty) return 0.0;
    
    final shorter = a.length < b.length ? a : b;
    final longer = a.length < b.length ? b : a;
    
    int matches = 0;
    for (int i = 0; i < shorter.length; i++) {
      if (longer.contains(shorter[i])) matches++;
    }
    
    return matches / longer.length;
  }

  bool get isListening => _isListening;
  bool get isInitialized => _isInitialized;

  Future<void> dispose() async {
    await stopListening();
    _speechToText.cancel();
  }
}
