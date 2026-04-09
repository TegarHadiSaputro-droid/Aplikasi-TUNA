import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/sign_service.dart';

class UserData {
  final String name;
  final String email;
  final String disabilityType;

  const UserData({
    required this.name,
    required this.email,
    this.disabilityType = 'Tunanetra',
  });
}

class AuthProvider extends ChangeNotifier {
  UserData? _user;
  bool _isLoading = false;
  String? _errorMessage;

  // Personalisasi
  String? disabilityType;
  String? severity;
  String? communicationPref;
  bool useVoiceMode    = false;
  bool useLargeText    = false;
  bool useHighContrast = false;
  bool useVibration    = false;

  // ── Getters ──────────────────────────────────────────────────────
  UserData? get user         => _user;
  bool      get isLoading    => _isLoading;
  String?   get errorMessage => _errorMessage;
  bool      get isLoggedIn   => _user != null;

  String get userName  => _user?.name  ?? 'Pengguna TUNA';
  String get userEmail => _user?.email ?? '';

  // ── Load dari SharedPreferences ──────────────────────────────────
  Future<void> loadFromPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    final name  = prefs.getString('user_name');
    if (name != null && name.isNotEmpty) {
      _user = UserData(
        name:           name,
        email:          prefs.getString('user_email') ?? '',
        disabilityType: prefs.getString('user_disability') ?? 'Tunanetra',
      );
      disabilityType    = prefs.getString('user_disability');
      severity          = prefs.getString('user_severity');
      communicationPref = prefs.getString('user_comm_pref');
      useVoiceMode      = prefs.getBool('use_voice_mode')    ?? false;
      useLargeText      = prefs.getBool('use_large_text')    ?? false;
      useHighContrast   = prefs.getBool('use_high_contrast') ?? false;
      useVibration      = prefs.getBool('use_vibration')     ?? false;
      notifyListeners();
    }
  }

  // ── Simpan ke SharedPreferences ──────────────────────────────────
  Future<void> _saveToPrefs() async {
    if (_user == null) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('user_name',       _user!.name);
    await prefs.setString('user_email',      _user!.email);
    await prefs.setString('user_disability', _user!.disabilityType);
    if (severity          != null) await prefs.setString('user_severity',  severity!);
    if (communicationPref != null) await prefs.setString('user_comm_pref', communicationPref!);
    await prefs.setBool('use_voice_mode',    useVoiceMode);
    await prefs.setBool('use_large_text',    useLargeText);
    await prefs.setBool('use_high_contrast', useHighContrast);
    await prefs.setBool('use_vibration',     useVibration);
  }

  // ── Register ─────────────────────────────────────────────────────
  Future<bool> register(String name, String email, String password) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final res = await ApiService.register(name, email, password);

      // Backend mengembalikan name & email
      final returnedName = res['name'] as String? ?? name.trim();
      _user = UserData(
        name:           returnedName,
        email:          email.trim().toLowerCase(),
        disabilityType: disabilityType ?? 'Tunanetra',
      );

      await _saveToPrefs();
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  // ── Login ────────────────────────────────────────────────────────
  Future<bool> login(String email, String password) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final res = await ApiService.login(email, password);

      final nameFromApi     = res['name']            as String? ?? '';
      final disabilityFromApi = res['disability_type'] as String?;

      if (disabilityFromApi != null && disabilityFromApi.isNotEmpty) {
        disabilityType = _capitalize(disabilityFromApi);
      }

      _user = UserData(
        name:           nameFromApi.isNotEmpty ? nameFromApi : _nameFromEmail(email),
        email:          email.trim().toLowerCase(),
        disabilityType: disabilityType ?? 'Tunanetra',
      );

      // Restore personalization dari response login jika ada
      final pers = res['personalization'] as Map<String, dynamic>?;
      if (pers != null) {
        severity          = _capitalize(pers['severity']                 as String? ?? '');
        communicationPref = pers['communication_preference']             as String?;
        useVoiceMode      = pers['use_voice_mode']                       as bool? ?? false;
        useLargeText      = pers['use_large_text']                       as bool? ?? false;
        useHighContrast   = pers['use_high_contrast']                    as bool? ?? false;
        useVibration      = pers['use_vibration']                        as bool? ?? false;
      }

      await _saveToPrefs();
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  // ── Save Personalization ─────────────────────────────────────────
  Future<void> savePersonalization(Map<String, dynamic> data) async {
    disabilityType    = _capitalize(data['disability_type']          as String? ?? 'tunanetra');
    severity          = _capitalize(data['severity']                 as String? ?? 'ringan');
    communicationPref = data['communication_preference']             as String?;
    useVoiceMode      = data['use_voice_mode']                       as bool? ?? false;
    useLargeText      = data['use_large_text']                       as bool? ?? false;
    useHighContrast   = data['use_high_contrast']                    as bool? ?? false;
    useVibration      = data['use_vibration']                        as bool? ?? false;

    if (_user != null) {
      _user = UserData(
        name:           _user!.name,
        email:          _user!.email,
        disabilityType: disabilityType ?? 'Tunanetra',
      );
    }

    // Kirim ke API — sertakan email agar backend bisa link ke akun
    try {
      final payload = Map<String, dynamic>.from(data);
      if (_user?.email.isNotEmpty == true) payload['email'] = _user!.email;
      await ApiService.savePersonalization(payload);
    } catch (_) {
      // Gagal kirim ke server tidak apa-apa — data sudah tersimpan lokal
    }

    await _saveToPrefs();
    notifyListeners();
  }

  // ── Update name ──────────────────────────────────────────────────
  Future<void> updateName(String newName) async {
    if (_user == null) return;
    _user = UserData(
      name:           newName.trim(),
      email:          _user!.email,
      disabilityType: _user!.disabilityType,
    );
    await _saveToPrefs();
    notifyListeners();
  }

  // ── Logout ───────────────────────────────────────────────────────
  Future<void> logout() async {
    _user             = null;
    disabilityType    = null;
    severity          = null;
    communicationPref = null;
    useVoiceMode      = false;
    useLargeText      = false;
    useHighContrast   = false;
    useVibration      = false;
    _errorMessage     = null;

    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    notifyListeners();
  }

  // ── Helpers ──────────────────────────────────────────────────────
  String _capitalize(String s) =>
      s.isEmpty ? s : '${s[0].toUpperCase()}${s.substring(1)}';

  String _nameFromEmail(String email) {
    return email.split('@').first
        .replaceAll('.', ' ')
        .replaceAll('_', ' ')
        .split(' ')
        .map((w) => w.isNotEmpty ? '${w[0].toUpperCase()}${w.substring(1)}' : '')
        .join(' ');
  }
}