// File ini tidak digunakan sebagai entri utama.
// Navbar utama ada di home_screen.dart (_BottomNav).
// File ini dipertahankan sebagai referensi struktur lama jika dibutuhkan.

import 'package:flutter/material.dart';
import 'sign_bridge_home.dart';

/// Screen pembungkus khusus SignBridge jika diakses langsung
/// (tidak melalui navbar utama di home_screen.dart)
class MainScreen extends StatelessWidget {
  const MainScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const HomeScreen();
  }
}