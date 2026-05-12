import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class PublicServiceTariffScreen extends StatefulWidget {
  final String merchantId;
  const PublicServiceTariffScreen({super.key, required this.merchantId});

  @override
  State<PublicServiceTariffScreen> createState() => _PublicServiceTariffScreenState();
}

class _PublicServiceTariffScreenState extends State<PublicServiceTariffScreen> {
  final supabase = Supabase.instance.client;
  bool _isLoading = true;
  List<dynamic> _tariffs = [];

  @override
  void initState() {
    super.initState();
    _fetchTariffs();
  }

  Future<void> _fetchTariffs() async {
    try {
      // Mengambil data dari tabel products dengan filter tipe PUBLIC
      final data = await supabase
          .from('products')
          .select()
          .eq('merchant_id', widget.merchantId)
          .order('name', ascending: true); // Urutkan abjad agar mudah dicari
      setState(() {
        _tariffs = data;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint("Error: $e");
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Daftar Tarif Resmi"),
        centerTitle: true,
        backgroundColor: Colors.indigo, // Warna formal untuk instansi
        foregroundColor: Colors.white,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _tariffs.isEmpty
              ? const Center(child: Text("Data tarif belum tersedia."))
              : Column(
                  children: [
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(15),
                      color: Colors.amber[50],
                      child: const Row(
                        children: [
                          Icon(Icons.shield, color: Colors.amber, size: 20),
                          SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              "Nilai tarif di bawah ini sudah sesuai Peraturan Daerah / Ketentuan yang berlaku.",
                              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: ListView.builder(
                        itemCount: _tariffs.length,
                        itemBuilder: (context, index) {
                          final t = _tariffs[index];
                          return Card(
                            margin: const EdgeInsets.symmetric(horizontal: 15, vertical: 6),
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              side: BorderSide(color: Colors.grey[300]!),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: ListTile(
                              leading: const CircleAvatar(
                                backgroundColor: Colors.indigo,
                                child: Icon(Icons.gavel, color: Colors.white, size: 20),
                              ),
                              title: Text(
                                t['name'],
                                style: const TextStyle(fontWeight: FontWeight.bold),
                              ),
                              subtitle: Text("Kategori: ${t['category_name'] ?? '-'}"),
                              trailing: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    "Rp ${t['price'].toInt()}",
                                    style: const TextStyle(
                                      color: Colors.indigo,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                    ),
                                  ),
                                  Text(
                                    "/ ${t['unit_name']}",
                                    style: const TextStyle(fontSize: 10, color: Colors.grey),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
    );
  }
}