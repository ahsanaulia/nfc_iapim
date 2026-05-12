import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
// Jika file ini ada di folder yang sama, gunakan import langsung:
import 'waiting_approval_screen.dart';

class KycScreen extends StatefulWidget {
  final String userId;
  const KycScreen({super.key, required this.userId});

  @override
  State<KycScreen> createState() => _KycScreenState();
}

class _KycScreenState extends State<KycScreen> {
  final _ktpController = TextEditingController();
  File? _ktpIdCard;
  File? _selfie;
  bool _isUploading = false;
  
  Timer? _statusTimer;
  int _retryCount = 0;
  final int _maxRetries = 3; // Maksimal 3 kali cek (sekitar 15 detik jika 5 detik/cek)

  @override
  void initState() {
    super.initState();
    // Kita tidak langsung jalankan timer di initState karena user belum submit.
    // Timer akan dijalankan SETELAH sukses upload.
  }

  /// Fungsi untuk mengecek status merchant secara berkala setelah upload
  void _startWaitingCheck() {
    _statusTimer = Timer.periodic(const Duration(seconds: 5), (timer) async {
      _retryCount++;
      await _checkStatusPolling();
      
      // Jika sudah mencapai batas refresh dan belum pindah halaman
      if (_retryCount >= _maxRetries) {
        _stopAndGoToWaiting();
      }
    });
  }

  Future<void> _checkStatusPolling() async {
    try {
      final data = await Supabase.instance.client
          .from('merchants')
          .select('status')
          .eq('id', widget.userId)
          .maybeSingle();

      if (!mounted || data == null) return;

      final String status = data['status'];
      
      // Jika ternyata langsung di-approve oleh admin
      if (status == 'approved') {
        _statusTimer?.cancel();
        Navigator.pushReplacementNamed(context, '/dashboard');
      }
    } catch (e) {
      debugPrint("Polling error: $e");
    }
  }

  void _stopAndGoToWaiting() {
    _statusTimer?.cancel();
    if (mounted) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const WaitingApprovalScreen()),
      );
    }
  }

  Future<void> _pickImage(ImageSource source, bool isKtp) async {
    final picker = ImagePicker();
    final image = await picker.pickImage(source: source, imageQuality: 50);
    if (image != null) {
      setState(() {
        if (isKtp) {
          _ktpIdCard = File(image.path);
        } else {
          _selfie = File(image.path);
        }
      });
    }
  }

  Future<void> _submitKyc() async {
    if (_ktpController.text.isEmpty || _ktpIdCard == null || _selfie == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Lengkapi semua data & foto")),
        );
      }
      return;
    }

    setState(() => _isUploading = true);

    try {
      final supabase = Supabase.instance.client;
      const String bucketName = 'merchant_docs';
      final String userId = widget.userId;

      // 1. Upload KTP
      final ktpExt = _ktpIdCard!.path.split('.').last;
      final ktpPath = '$userId/ktp.$ktpExt';
      await supabase.storage.from(bucketName).upload(
            ktpPath,
            _ktpIdCard!,
            fileOptions: const FileOptions(upsert: true),
          );

      // 2. Upload Selfie
      final selfieExt = _selfie!.path.split('.').last;
      final selfiePath = '$userId/selfie.$selfieExt';
      await supabase.storage.from(bucketName).upload(
            selfiePath,
            _selfie!,
            fileOptions: const FileOptions(upsert: true),
          );

      // 3. Update Database
      await supabase.from('merchants').update({
        'ktp_number': _ktpController.text.trim(),
        'ktp_photo_url': ktpPath,
        'selfie_photo_url': selfiePath,
        'status': 'verifying',
      }).eq('id', userId);

      // 4. Mulai Polling Cek Status (Menunggu Admin Approved)
      // Kita beri waktu beberapa saat sebelum otomatis ke Waiting Screen
      _startWaitingCheck();

    } on StorageException catch (e) {
      if (mounted) {
        setState(() => _isUploading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Storage Error: ${e.message}"), backgroundColor: Colors.red),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isUploading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Terjadi kesalahan: $e"), backgroundColor: Colors.red),
        );
      }
    }
  }

  @override
  void dispose() {
    _statusTimer?.cancel();
    _ktpController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Verifikasi Identitas (KYC)"),
        backgroundColor: Colors.green[700],
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            TextField(
              controller: _ktpController,
              decoration: const InputDecoration(
                labelText: "Nomor KTP (NIK)",
                border: OutlineInputBorder(),
              ),
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 20),
            _buildImagePicker(
              "Foto KTP",
              _ktpIdCard,
              () => _pickImage(ImageSource.camera, true),
            ),
            const SizedBox(height: 20),
            _buildImagePicker(
              "Foto Wajah (Selfie)",
              _selfie,
              () => _pickImage(ImageSource.camera, false),
            ),
            const SizedBox(height: 40),
            _isUploading
                ? Column(
                    children: [
                      const CircularProgressIndicator(),
                      const SizedBox(height: 10),
                      Text(
                        _retryCount > 0 
                          ? "Menunggu verifikasi instan... ($_retryCount/$_maxRetries)" 
                          : "Sedang mengunggah...",
                        style: const TextStyle(fontStyle: FontStyle.italic),
                      ),
                    ],
                  )
                : SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      onPressed: _submitKyc,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green[700],
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      child: const Text(
                        "KIRIM DOKUMEN",
                        style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
          ],
        ),
      ),
    );
  }

  Widget _buildImagePicker(String label, File? imageFile, VoidCallback onTap) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 10),
        InkWell(
          onTap: onTap,
          child: Container(
            height: 180,
            width: double.infinity,
            decoration: BoxDecoration(
              border: Border.all(color: Colors.grey.withValues(alpha: 0.5)),
              borderRadius: BorderRadius.circular(10),
            ),
            child: imageFile == null
                ? const Icon(Icons.camera_alt, size: 50, color: Colors.grey)
                : Image.file(imageFile, fit: BoxFit.cover),
          ),
        ),
      ],
    );
  }
}