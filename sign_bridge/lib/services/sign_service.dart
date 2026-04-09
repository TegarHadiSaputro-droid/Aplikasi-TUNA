import 'package:camera/camera.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:image/image.dart' as img;

class ApiService {
  static const String baseUrl = 'http://192.168.1.3:8000';

  // --- FUNGSI DETEKSI (YANG SUDAH LO BUAT) ---
  static Future<Map<String, dynamic>> detectFull(CameraImage image) async {
    // ... isi kode detectFull lo yang tadi ...
    // (Gue singkat biar nggak kepanjangan)
    return _empty(); 
  }

  // --- FUNGSI LOGIN (BIAR AUTH_PROVIDER SEMBUH) ---
  static Future<Map<String, dynamic>> login(String email, String password) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/login'), // Sesuaikan endpoint backend lo
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'email': email, 'password': password}),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
      throw Exception('Login gagal');
    } catch (e) {
      rethrow;
    }
  }

  // --- FUNGSI REGISTER (BIAR REGISTER_SCREEN & AUTH_PROVIDER SEMBUH) ---
  static Future<Map<String, dynamic>> register(String name, String email, String password) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/register'), // Sesuaikan endpoint backend lo
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'name': name,
          'email': email,
          'password': password,
        }),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        return jsonDecode(response.body);
      }
      throw Exception('Registrasi gagal');
    } catch (e) {
      rethrow;
    }
  }

  // --- FUNGSI PERSONALIZATION (BIAR IMAGE_BC151D.PNG SEMBUH) ---
  static Future<void> savePersonalization(Map<String, dynamic> data) async {
    try {
      await http.post(
        Uri.parse('$baseUrl/save-personalization'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(data),
      );
    } catch (e) {
      print("Gagal simpan ke server, tapi data lokal aman.");
    }
  }

  static Map<String, dynamic> _empty() => {
        'sign': '',
        'confidence': 0,
        'hand_detected': false,
        'landmarks': [],
        'bbox': null,
      };
}
