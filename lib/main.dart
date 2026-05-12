import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

// Import semua screen sesuai struktur folder Anda
import 'screens/login_screen.dart';
import 'screens/waiting_approval_screen.dart';
import 'screens/dashboard_screen.dart'; 

void main() async {
  // Memastikan binding Flutter siap sebelum inisialisasi async
  WidgetsFlutterBinding.ensureInitialized();

  // 1. Inisialisasi Supabase
  await Supabase.initialize(
    url: 'https://ckngnwxzkstacwjrwxfr.supabase.co',
    anonKey: 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImNrbmdud3h6a3N0YWN3anJ3eGZyIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzMyNDY5OTUsImV4cCI6MjA4ODgyMjk5NX0.73Q_vLWiZXUxsU2HFiDcvUNLVdsrJkjnjw2uk0LnCZE',
  );

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'TAPNFC MERCHANT',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.green,
          primary: Colors.green[700],
        ),
      ),
      
      // Menggunakan AuthGate untuk menentukan halaman awal
      home: const AuthGate(), 

      // Daftar Route untuk navigasi antar halaman
      routes: {
        '/login': (context) => const LoginScreen(),
        '/waiting': (context) => const WaitingApprovalScreen(),
        '/dashboard': (context) => const DashboardScreen(),
      },
    );
  }
}

/// Widget untuk mengecek kondisi awal user (sudah login atau belum)
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    // Tidak perlu buat variabel 'session' kalau tidak dipakai
    // Langsung arahkan ke LoginScreen
    return const LoginScreen();
  }
}