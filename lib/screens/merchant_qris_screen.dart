import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class MerchantQrisScreen extends StatefulWidget {
  final String merchantId;

  const MerchantQrisScreen({super.key, required this.merchantId});

  @override
  State<MerchantQrisScreen> createState() => _MerchantQrisScreenState();
}

class _MerchantQrisScreenState extends State<MerchantQrisScreen> {
  final supabase = Supabase.instance.client;
  bool _isLoading = true;
  String? _qrisUrl;
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _fetchQrisData();
  }

  // Ambil URL QRIS yang sudah ada di database
  Future<void> _fetchQrisData() async {
    try {
      final data = await supabase
          .from('merchants')
          .select('qris_url')
          .eq('id', widget.merchantId)
          .single();
      
      if (mounted) {
        setState(() {
          _qrisUrl = data['qris_url'];
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // Fungsi Pilih Foto & Upload ke bucket baru: merchant_info
  Future<void> _pickAndUploadImage() async {
    final XFile? image = await _picker.pickImage(
      source: ImageSource.camera, 
      imageQuality: 70
    );
    
    if (image == null) return;

    setState(() => _isLoading = true);

    try {
      final file = File(image.path);
      
      // SESUAIKAN PATH DENGAN POLICY SQL: qris/merchantId/filename
      // Kita pakai nama file tetap agar bisa di-overwrite (upsert)
      final String filePath = 'qris/${widget.merchantId}/qris_code.jpg';
      
      // 1. Upload ke Bucket 'merchant_info'
      await supabase.storage.from('merchant_info').upload(
        filePath, 
        file,
        fileOptions: const FileOptions(cacheControl: '3600', upsert: true),
      );

      // 2. Ambil Public URL
      final String publicUrl = supabase.storage.from('merchant_info').getPublicUrl(filePath);

      // 3. Update kolom qris_url di tabel merchants
      await supabase
          .from('merchants')
          .update({'qris_url': publicUrl})
          .eq('id', widget.merchantId);

      if (mounted) {
        setState(() {
          _qrisUrl = publicUrl;
          _isLoading = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("QRIS Berhasil Diperbarui!"), backgroundColor: Colors.green)
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Error: $e"), backgroundColor: Colors.red)
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Pengaturan QRIS"),
        backgroundColor: const Color(0xFF1B5E20),
      ),
      body: _isLoading 
        ? const Center(child: CircularProgressIndicator())
        : Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              children: [
                const Text(
                  "QRIS Toko Anda",
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                const Text(
                  "Foto ini akan muncul saat kasir memilih pembayaran tunai/mandiri.",
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey, fontSize: 13),
                ),
                const SizedBox(height: 30),
                
                // Container Preview Gambar
                Container(
                  width: 280,
                  height: 280,
                  decoration: BoxDecoration(
                    color: Colors.grey[100],
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.grey[300]!),
                  ),
                  child: _qrisUrl != null 
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(18),
                        child: Image.network(
                          _qrisUrl!, 
                          key: ValueKey(_qrisUrl), // Memaksa refresh gambar
                          fit: BoxFit.cover,
                        ),
                      )
                    : const Center(child: Text("Belum ada QRIS")),
                ),

                const Spacer(),
                
                ElevatedButton.icon(
                  onPressed: _pickAndUploadImage,
                  icon: const Icon(Icons.camera_alt, color: Colors.white),
                  label: Text(_qrisUrl == null ? "AMBIL FOTO QRIS" : "GANTI FOTO QRIS"),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF1B5E20),
                    minimumSize: const Size(double.infinity, 55),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))
                  ),
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
    );
  }
}