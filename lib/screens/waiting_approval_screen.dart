import 'dart:async';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class WaitingApprovalScreen extends StatefulWidget {
  const WaitingApprovalScreen({super.key});

  @override
  State<WaitingApprovalScreen> createState() => _WaitingApprovalScreenState();
}

class _WaitingApprovalScreenState extends State<WaitingApprovalScreen> {
  Timer? _refreshTimer;
  bool _isChecking = false;

  @override
  void initState() {
    super.initState();
    // 1. Cek status pertama kali saat masuk halaman
    _checkApprovalStatus();
    
    // 2. Pasang timer untuk refresh otomatis setiap 5 detik
    _refreshTimer = Timer.periodic(const Duration(seconds: 5), (timer) {
      _checkApprovalStatus();
    });
  }

  Future<void> _checkApprovalStatus() async {
    // Hindari double-request dan cek apakah widget masih ada di layar
    if (_isChecking || !mounted) return;

    setState(() => _isChecking = true);

    try {
      final currentUser = Supabase.instance.client.auth.currentUser;

      if (currentUser == null) {
        _refreshTimer?.cancel();
        return;
      }

      // Ambil data terbaru dari Supabase
      final data = await Supabase.instance.client
          .from('merchants')
          .select('status')
          .eq('id', currentUser.id)
          .maybeSingle();

      // Cek mounted kembali setelah proses async selesai
      if (!mounted) return;

      if (data != null && data['status'] != null) {
        // PERBAIKAN: Buat status jadi huruf kecil semua dan hapus spasi tambahan
        // Ini agar tidak error jika di DB tertulis "Approved", "APPROVED", atau "approved "
        String statusFromDb = data['status'].toString().toLowerCase().trim();

        if (statusFromDb == 'approved') {
          _refreshTimer?.cancel();
          
          // Gunakan variabel navigator agar aman dari async gaps
          final navigator = Navigator.of(context);
          navigator.pushNamedAndRemoveUntil('/dashboard', (route) => false);
        }
      }
    } catch (e) {
      debugPrint("Gagal sinkronisasi data: $e");
    } finally {
      if (mounted) {
        setState(() => _isChecking = false);
      }
    }
  }

  @override
  void dispose() {
    // Sangat penting: Hentikan timer untuk mencegah kebocoran memori
    _refreshTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Padding(
        padding: const EdgeInsets.all(30),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Bagian Ikon dengan indikator loading animasi
              Stack(
                alignment: Alignment.center,
                children: [
                  const Icon(
                    Icons.access_time_filled,
                    size: 100,
                    color: Colors.orange,
                  ),
                  if (_isChecking)
                    const SizedBox(
                      width: 110,
                      height: 110,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.orange,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 30),
              
              const Text(
                "Pendaftaran Sedang Ditinjau",
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 15),
              
              const Text(
                "Tim kami sedang memverifikasi dokumen Anda. Anda akan otomatis masuk ke Dashboard setelah disetujui.",
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey, fontSize: 16),
              ),
              const SizedBox(height: 40),

              // Tombol Hubungi Admin
              ElevatedButton.icon(
                onPressed: () {
                  // Tambahkan logika chat/WA admin di sini jika perlu
                },
                icon: const Icon(Icons.chat, color: Colors.white),
                label: const Text(
                  "Hubungi Admin",
                  style: TextStyle(color: Colors.white),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  minimumSize: const Size(200, 45),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              const SizedBox(height: 10),

              // Tombol Logout
              TextButton(
                onPressed: () async {
                  _refreshTimer?.cancel();
                  final navigator = Navigator.of(context);

                  try {
                    await Supabase.instance.client.auth.signOut();
                  } catch (e) {
                    debugPrint("Error saat sign out: $e");
                  }

                  // Pindah ke login setelah logout
                  navigator.pushReplacementNamed('/login');
                },
                child: const Text("Keluar Akun"),
              ),
            ],
          ),
        ),
      ),
    );
  }
}