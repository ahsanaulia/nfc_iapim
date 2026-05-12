import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';

class TariffListScreen extends StatefulWidget {
  final String typeTariffId; // Id kategori tarif petugas (misal: Parkir Tepi Jalan)
  
  const TariffListScreen({super.key, required this.typeTariffId});

  @override
  State<TariffListScreen> createState() => _TariffListScreenState();
}

class _TariffListScreenState extends State<TariffListScreen> {
  final supabase = Supabase.instance.client;
  bool _isLoading = true;
  List<dynamic> _tariffs = [];
  String _tariffCategoryName = "Tarif Layanan";

  final currencyFormat = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  @override
  void initState() {
    super.initState();
    _fetchTariffs();
  }

  Future<void> _fetchTariffs() async {
    try {
      // 1. Ambil data tarif berdasarkan type_tariff_id petugas
      final data = await supabase
          .from('tariffs')
          .select('*, type_tariffs(name)')
          .eq('type_tariff_id', widget.typeTariffId)
          .order('name', ascending: true);

      setState(() {
        _tariffs = data;
        if (data.isNotEmpty && data[0]['type_tariffs'] != null) {
          _tariffCategoryName = data[0]['type_tariffs']['name'];
        }
        _isLoading = false;
      });
    } catch (e) {
      debugPrint("Error fetching tariffs: $e");
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      appBar: AppBar(
        title: Text(_tariffCategoryName),
        elevation: 0,
        backgroundColor: const Color(0xFF1B5E20), // IAPIM Green
        foregroundColor: Colors.white,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _tariffs.isEmpty
              ? _buildEmptyState()
              : Column(
                  children: [
                    _buildInfoBanner(),
                    Expanded(
                      child: ListView.builder(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        itemCount: _tariffs.length,
                        itemBuilder: (context, index) {
                          final t = _tariffs[index];
                          return _buildTariffCard(t);
                        },
                      ),
                    ),
                  ],
                ),
    );
  }

  Widget _buildInfoBanner() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      color: Colors.orange.shade50,
      child: Row(
        children: [
          Icon(Icons.info_outline, color: Colors.orange.shade800, size: 20),
          const SizedBox(width: 10),
          const Expanded(
            child: Text(
              "Daftar tarif di bawah ini sesuai dengan ketetapan Pemerintah Daerah yang berlaku.",
              style: TextStyle(fontSize: 12, color: Colors.black87),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.description_outlined, size: 80, color: Colors.grey[300]),
          const SizedBox(height: 16),
          const Text(
            "Data tarif belum tersedia untuk kategori ini.",
            style: TextStyle(color: Colors.grey),
          ),
        ],
      ),
    );
  }

  Widget _buildTariffCard(Map<String, dynamic> tariff) {
    double price = double.tryParse(tariff['price'].toString()) ?? 0;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 15, vertical: 6),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFE8F5E9),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.payments_outlined, color: Color(0xFF1B5E20)),
            ),
            const SizedBox(width: 15),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tariff['name'] ?? "Tanpa Nama",
                    style: const TextStyle(
                      fontWeight: FontWeight.bold, 
                      fontSize: 16,
                      color: Colors.black87
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    "Dasar Hukum: ${tariff['legal_basis'] ?? '-'}",
                    style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  currencyFormat.format(price),
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                    color: Color(0xFF1B5E20),
                  ),
                ),
                Text(
                  "/ ${tariff['unit_name'] ?? 'Unit'}",
                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}