import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'kyc_screen.dart';
import 'waiting_approval_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  bool _isLoading = false;

  // Client ID untuk Google Auth
  static const String _webClientId =
      '320202151084-us2589tpk0r0kboe281l93ifsmv4v4ld.apps.googleusercontent.com';

  final GoogleSignIn _googleSignIn = GoogleSignIn(serverClientId: _webClientId);

  Future<void> _handleGoogleSignIn() async {
    setState(() => _isLoading = true);
    try {
      // Sign out dulu supaya user bisa ganti akun jika perlu
      if (await _googleSignIn.isSignedIn()) {
        await _googleSignIn.signOut();
      }

      final googleUser = await _googleSignIn.signIn();
      if (googleUser == null) {
        setState(() => _isLoading = false);
        return;
      }

      final googleAuth = await googleUser.authentication;

      // Login ke Supabase Auth menggunakan ID Token dari Google
      await Supabase.instance.client.auth.signInWithIdToken(
        provider: OAuthProvider.google,
        idToken: googleAuth.idToken!,
        accessToken: googleAuth.accessToken,
      );

      final currentUser = Supabase.instance.client.auth.currentUser;
      if (currentUser != null) {
        await _checkMerchantStatus(currentUser.id);
      }
    } catch (e) {
      _showError("Gagal Login: $e");
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _checkMerchantStatus(String userId) async {
    try {
      final data = await Supabase.instance.client
          .from('merchants')
          .select('status')
          .eq('id', userId)
          .maybeSingle();

      if (!mounted) return;

      if (data == null) {
        // User belum terdaftar di tabel merchants
        _showRegistrationDialog(userId);
      } else {
        final String status = (data['status'] ?? 'pending_kyc').toString().toLowerCase().trim();

        if (status == 'approved') {
          Navigator.pushReplacementNamed(context, '/dashboard');
        } else if (status == 'verifying') {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const WaitingApprovalScreen()),
          );
        } else {
          // Jika status pending_kyc, arahkan ke upload dokumen
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => KycScreen(userId: userId)),
          );
        }
      }
    } catch (e) {
      _showError("Gagal sinkronisasi data: $e");
    }
  }

  void _showRegistrationDialog(String userId) {
    final nameController = TextEditingController();
    
    // KATEGORI: Menggunakan bentuk tunggal sesuai instruksi bos
    String selectedCategory = 'Product'; 
    final List<String> categories = [
      'Product',
      'Service',
      'Rent',
      'Billing',
      'Public Service'
    ];
    
    bool isSaving = false;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: const Text("Pendaftaran Merchant"),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (isSaving)
                  const LinearProgressIndicator()
                else
                  const Text("Masukkan Nama Usaha Anda:"),
                const SizedBox(height: 15),
                TextField(
                  controller: nameController,
                  enabled: !isSaving,
                  textCapitalization: TextCapitalization.characters, // Keyboard otomatis besar
                  decoration: const InputDecoration(
                    labelText: "NAMA TOKO / USAHA",
                    border: OutlineInputBorder(),
                    hintText: "CONTOH: SULAWESI COFFEE",
                  ),
                ),
                const SizedBox(height: 15),
                DropdownButtonFormField<String>(
                  initialValue: selectedCategory,
                  decoration: const InputDecoration(
                    labelText: "KATEGORI BIDANG",
                    border: OutlineInputBorder(),
                  ),
                  items: categories.map((String category) {
                    return DropdownMenuItem<String>(
                      value: category,
                      child: Text(category),
                    );
                  }).toList(),
                  onChanged: isSaving 
                    ? null 
                    : (String? newValue) {
                        setDialogState(() {
                          selectedCategory = newValue!;
                        });
                      },
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: isSaving ? null : () async {
                  await Supabase.instance.client.auth.signOut();
                  if (!context.mounted) return;
                  Navigator.pop(context);
                },
                child: const Text("BATAL"),
              ),
              ElevatedButton(
                onPressed: isSaving ? null : () async {
                  String name = nameController.text.trim().toUpperCase();

                  if (name.isEmpty) {
                    _showError("Nama toko tidak boleh kosong!");
                    return;
                  }

                  setDialogState(() => isSaving = true);

                  try {
                    // INSERT KE TABEL MERCHANTS
                    await Supabase.instance.client.from('merchants').insert({
                      'id': userId,
                      'full_name': name,
                      'merchant_name': name,
                      'category': selectedCategory,
                      'status': 'pending_kyc',
                      'balance': 0, // Numeric harus angka
                      'pin': '123456', // Wajib 6 digit sesuai constraint
                      'updated_at': DateTime.now().toIso8601String(),
                    });

                    if (!context.mounted) return;
                    Navigator.pop(context);
                    _showSuccess("Berhasil Mendaftar!");
                    
                    // Cek status lagi untuk diarahkan ke KYC Screen
                    await _checkMerchantStatus(userId);
                  } on PostgrestException catch (e) {
                    debugPrint("POSTGRES ERROR: ${e.message} | Hint: ${e.hint}");
                    _showError("Database Error: ${e.message}");
                    setDialogState(() => isSaving = false);
                  } catch (e) {
                    debugPrint("GENERAL ERROR: $e");
                    _showError("Terjadi kesalahan: $e");
                    setDialogState(() => isSaving = false);
                  }
                },
                child: const Text("DAFTAR SEKARANG"),
              ),
            ],
          );
        },
      ),
    );
  }

  void _showError(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: Colors.red, duration: const Duration(seconds: 4)),
    );
  }

  void _showSuccess(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: Colors.green),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            colors: [Colors.green[800]!, Colors.green[600]!, Colors.green[400]!],
          ),
        ),
        child: Column(
          children: [
            const SizedBox(height: 80),
            const Padding(
              padding: EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text("TAPNFC", style: TextStyle(color: Colors.white, fontSize: 40, fontWeight: FontWeight.bold)),
                  SizedBox(height: 10),
                  Text("Merchant Terminal", style: TextStyle(color: Colors.white, fontSize: 18)),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Expanded(
              child: Container(
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.only(topLeft: Radius.circular(60), topRight: Radius.circular(60)),
                ),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(30),
                  child: Column(
                    children: [
                      const SizedBox(height: 40),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(20),
                        child: Image.asset(
                          'assets/logo.jpg',
                          height: 120, width: 120, fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) => Icon(Icons.account_balance_wallet, size: 80, color: Colors.green[700]),
                        ),
                      ),
                      const SizedBox(height: 30),
                      const Text(
                        "Kelola transaksi usaha Anda dengan mudah dalam satu aplikasi.",
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.grey, fontSize: 16),
                      ),
                      const SizedBox(height: 40),
                      if (_isLoading)
                        const CircularProgressIndicator()
                      else
                        SizedBox(
                          width: double.infinity,
                          height: 55,
                          child: ElevatedButton.icon(
                            onPressed: _handleGoogleSignIn,
                            icon: const Icon(Icons.login, color: Colors.white),
                            label: const Text("LOGIN DENGAN GOOGLE", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.orange[800],
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                            ),
                          ),
                        ),
                      const SizedBox(height: 100),
                      const Text("by : PT. PLATFORM PELAYANAN TERBAIK", style: TextStyle(color: Colors.grey, fontSize: 11)),
                      const Text("INDONESIA", style: TextStyle(color: Colors.grey, fontSize: 11, fontWeight: FontWeight.bold)),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}