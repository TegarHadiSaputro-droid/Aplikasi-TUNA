import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// ═══════════════════════════════════════════════════════════════
/// Global Accessibility Provider
/// Manages app-wide accessibility state: contrast, font scale,
/// voice mode, focus mode, vibration, and disability type.
/// ═══════════════════════════════════════════════════════════════
class AccessibilityProvider extends ChangeNotifier {
  // ── State ──────────────────────────────────────────────────
  bool _highContrast = false;
  bool _voiceMode = false;
  bool _focusMode = false;
  bool _vibration = true;
  bool _largeText = false;
  double _fontScale = 1.0;
  String _disabilityMode = 'Tunanetra';

  // ── Getters ────────────────────────────────────────────────
  bool get highContrast => _highContrast;
  bool get voiceMode => _voiceMode;
  bool get focusMode => _focusMode;
  bool get vibration => _vibration;
  bool get largeText => _largeText;
  double get fontScale => _fontScale;
  String get disabilityMode => _disabilityMode;

  /// Scale a font size value by the current accessibility factor
  double sp(double size) => size * _fontScale;

  // ── Setters ────────────────────────────────────────────────
  void setHighContrast(bool v) { _highContrast = v; _save(); notifyListeners(); }
  void setVoiceMode(bool v)    { _voiceMode = v;    _save(); notifyListeners(); }
  void setFocusMode(bool v)    { _focusMode = v;    _save(); notifyListeners(); }
  void setVibration(bool v)    { _vibration = v;    _save(); notifyListeners(); }
  void setLargeText(bool v)    { _largeText = v; _fontScale = v ? 1.3 : 1.0; _save(); notifyListeners(); }
  void setFontScale(double v)  { _fontScale = v; _largeText = v > 1.1; _save(); notifyListeners(); }

  void setDisabilityMode(String mode) {
    _disabilityMode = mode;
    // Auto-configure based on disability type
    switch (mode) {
      case 'Tunanetra':
        _voiceMode = true;
        _highContrast = true;
        _vibration = true;
        break;
      case 'Tunarungu':
        _voiceMode = false;
        _highContrast = false;
        _vibration = true;
        break;
      case 'Daksa':
        _voiceMode = true;
        _vibration = true;
        break;
      case 'Tunawicara':
        _voiceMode = false;
        _vibration = true;
        break;
      case 'Neurodiversitas':
        _focusMode = true;
        _fontScale = 1.2;
        _largeText = true;
        break;
    }
    _save();
    notifyListeners();
  }

  // ── Persistence ────────────────────────────────────────────
  Future<void> loadFromPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    _highContrast   = prefs.getBool('a11y_high_contrast') ?? false;
    _voiceMode      = prefs.getBool('a11y_voice_mode')    ?? false;
    _focusMode      = prefs.getBool('a11y_focus_mode')    ?? false;
    _vibration      = prefs.getBool('a11y_vibration')     ?? true;
    _largeText      = prefs.getBool('a11y_large_text')    ?? false;
    _fontScale      = prefs.getDouble('a11y_font_scale')  ?? 1.0;
    _disabilityMode = prefs.getString('a11y_disability')  ?? 'Tunanetra';
    notifyListeners();
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('a11y_high_contrast', _highContrast);
    await prefs.setBool('a11y_voice_mode',    _voiceMode);
    await prefs.setBool('a11y_focus_mode',    _focusMode);
    await prefs.setBool('a11y_vibration',     _vibration);
    await prefs.setBool('a11y_large_text',    _largeText);
    await prefs.setDouble('a11y_font_scale',  _fontScale);
    await prefs.setString('a11y_disability',  _disabilityMode);
  }
}
