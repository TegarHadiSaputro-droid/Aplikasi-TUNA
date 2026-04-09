import 'dart:async';
import 'package:flutter_tts/flutter_tts.dart';

class CopTtsService {
  final FlutterTts _flutterTts = FlutterTts();
  bool _isSpeaking = false;
  Function()? onTtsStart;
  Function()? onTtsComplete;

  Future<void> initialize() async {
    await _flutterTts.setLanguage('id-ID');
    await _flutterTts.setSpeechRate(0.6);
    await _flutterTts.setVolume(1.0);
    await _flutterTts.setPitch(1.0);

    _flutterTts.setStartHandler(() {
      _isSpeaking = true;
      onTtsStart?.call();
    });

    _flutterTts.setCompletionHandler(() {
      _isSpeaking = false;
      onTtsComplete?.call();
    });
  }

  Future<void> speak(String text) async {
    if (_isSpeaking) return;
    _isSpeaking = true;

    final completer = Completer<void>();

    _flutterTts.setCompletionHandler(() {
      _isSpeaking = false;
      onTtsComplete?.call();
      if (!completer.isCompleted) completer.complete();
    });

    _flutterTts.setCancelHandler(() {
      _isSpeaking = false;
      if (!completer.isCompleted) completer.complete();
    });

    await _flutterTts.speak(text);
    await completer.future;
  }

  Future<void> speakUrgent(String text) async {
    await stop();
    _isSpeaking = true;
    final completer = Completer<void>();

    _flutterTts.setCompletionHandler(() {
      _isSpeaking = false;
      onTtsComplete?.call();
      if (!completer.isCompleted) completer.complete();
    });

    _flutterTts.setCancelHandler(() {
      _isSpeaking = false;
      if (!completer.isCompleted) completer.complete();
    });

    await _flutterTts.speak(text);
    await completer.future;
  }

  Future<void> speakWithPriority(String text, bool isDangerous) async {
    if (isDangerous) {
      await speakUrgent(text);
    } else {
      await speak(text);
    }
  }

  Future<void> speakText(List<String> texts) async {
    if (texts.isEmpty || _isSpeaking) return;
    final combined = texts.join(', ');
    final sentence = 'Terlihat tulisan: $combined';
    await speak(sentence);
  }

  Future<void> adjustSpeed({bool isDangerous = false, double? customSpeed}) async {
    if (customSpeed != null) {
      await _flutterTts.setSpeechRate(customSpeed);
    } else if (isDangerous) {
      await _flutterTts.setSpeechRate(0.65);
    } else {
      await _flutterTts.setSpeechRate(0.6);
    }
  }

  String generateDirections(List<Map<String, String>> detectedObjects) {
    if (detectedObjects.isEmpty) {
      return 'Jalur aman, lanjutkan berjalan';
    }

    final dangerousObjects = detectedObjects
        .where((obj) => obj['dangerous'] == 'true')
        .toList();

    final safeObjects = detectedObjects
        .where((obj) => obj['dangerous'] != 'true')
        .toList();

    final dangerInFront = dangerousObjects.firstWhere(
      (obj) => obj['position'] == 'depan',
      orElse: () => {},
    );

    if (dangerInFront.isNotEmpty) {
      final label = dangerInFront['label'];
      final distance = dangerInFront['distance'];
      if (distance == 'sangat dekat') {
        return 'Bahaya! Ada $label $distance di depan, segera berhenti';
      }
      return 'Hati-hati, ada $label $distance di depan kamu';
    }

    final dangerLeft = dangerousObjects.firstWhere(
      (obj) => obj['position'] == 'kiri',
      orElse: () => {},
    );

    final dangerRight = dangerousObjects.firstWhere(
      (obj) => obj['position'] == 'kanan',
      orElse: () => {},
    );

    if (dangerLeft.isNotEmpty && dangerRight.isNotEmpty) {
      return 'Waspada! Ada ${dangerLeft['label']} di kiri dan ${dangerRight['label']} di kanan';
    }

    if (dangerLeft.isNotEmpty) {
      return 'Waspada! Ada ${dangerLeft['label']} ${dangerLeft['distance']} di kiri';
    }

    if (dangerRight.isNotEmpty) {
      return 'Waspada! Ada ${dangerRight['label']} ${dangerRight['distance']} di kanan';
    }

    final obstacleInFront = safeObjects.firstWhere(
      (obj) => obj['position'] == 'depan',
      orElse: () => {},
    );

    if (obstacleInFront.isNotEmpty) {
      final distance = obstacleInFront['distance'];

      int skorKiri = 0;
      int skorKanan = 0;

      for (final obj in detectedObjects) {
        final pos = obj['position'];
        final dist = obj['distance'];
        final dangerous = obj['dangerous'] == 'true';

        int bobotJarak = 0;
        if (dist == 'sangat dekat') bobotJarak = 4;
        else if (dist == 'dekat') bobotJarak = 3;
        else if (dist == 'sedang') bobotJarak = 1;

        int bobotBahaya = dangerous ? 3 : 1;
        final skor = bobotJarak * bobotBahaya;

        if (pos == 'kiri') skorKiri += skor;
        else if (pos == 'kanan') skorKanan += skor;
      }

      String jalur;
      if (skorKiri == 0 && skorKanan == 0) {
        jalur = 'jalan terus';
      } else if (skorKiri < skorKanan) {
        jalur = 'ambil jalur kiri';
      } else if (skorKanan < skorKiri) {
        jalur = 'ambil jalur kanan';
      } else {
        jalur = 'perlambat langkah';
      }

      if (distance == 'sangat dekat') {
        return 'Ada ${obstacleInFront['label']} sangat dekat di depan, $jalur';
      } else if (distance == 'dekat') {
        return 'Ada ${obstacleInFront['label']} dekat di depan, $jalur';
      }
      return 'Ada ${obstacleInFront['label']} di depan, $jalur';
    }

    final leftObjects = safeObjects
        .where((obj) => obj['position'] == 'kiri')
        .toList();
    final rightObjects = safeObjects
        .where((obj) => obj['position'] == 'kanan')
        .toList();

    if (leftObjects.isNotEmpty && rightObjects.isNotEmpty) {
      return 'Ada ${leftObjects[0]['label']} di kiri dan ${rightObjects[0]['label']} di kanan, jalan lurus';
    }

    if (leftObjects.isNotEmpty) {
      return 'Ada ${leftObjects[0]['label']} ${leftObjects[0]['distance']} di sebelah kiri';
    }

    if (rightObjects.isNotEmpty) {
      return 'Ada ${rightObjects[0]['label']} ${rightObjects[0]['distance']} di sebelah kanan';
    }

    return 'Jalur aman, lanjutkan berjalan';
  }

  Future<void> stop() async {
    _isSpeaking = false;
    await _flutterTts.stop();
  }

  Future<void> dispose() async {
    await _flutterTts.stop();
  }
}
