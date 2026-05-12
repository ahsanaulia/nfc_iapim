import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'add_service_screen.dart';

class ServiceListScreen extends StatefulWidget {
  final String merchantId;
  const ServiceListScreen({super.key, required this.merchantId});

  @override
  State<ServiceListScreen> createState() => _ServiceListScreenState();
}

class _ServiceListScreenState extends State<ServiceListScreen> {
  final supabase = Supabase.instance.client;
  bool _isLoading = true;
  List<dynamic> _services = [];

  @override
  void initState() {
    super.initState();
    _fetchServices();
  }

  Future<void> _fetchServices() async {
    try {
      final data = await supabase
          .from('products')
          .select()
          .eq('merchant_id', widget.merchantId)
          .eq('product_type', 'SERVICE')
          .order('created_at', ascending: false);
      setState(() {
        _services = data;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint("Error fetching services: $e");
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Manajemen Layanan"), elevation: 0.5),
      floatingActionButton: FloatingActionButton(
        backgroundColor: Colors.blueAccent,
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => AddServiceScreen(merchantId: widget.merchantId)),
        ).then((_) => _fetchServices()),
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: _isLoading 
          ? const Center(child: CircularProgressIndicator())
          : _services.isEmpty 
              ? const Center(child: Text("Belum ada daftar layanan."))
              : ListView.builder(
                  itemCount: _services.length,
                  itemBuilder: (context, index) {
                    final s = _services[index];
                    
                    // Logika Perhitungan Diskon
                    double originalPrice = double.tryParse(s['price'].toString()) ?? 0;
                    double discountRate = double.tryParse(s['discount_rate']?.toString() ?? '0') ?? 0;
                    double discountedPrice = originalPrice - (originalPrice * (discountRate / 100));
                    bool hasDiscount = discountRate > 0;

                    return Card(
                      margin: const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      child: ListTile(
                        contentPadding: const EdgeInsets.all(10),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => AddServiceScreen(
                              merchantId: widget.merchantId,
                              serviceData: s,
                            ),
                          ),
                        ).then((_) => _fetchServices()),
                        leading: Stack(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: s['image_url'] != null 
                                  ? Image.network(s['image_url'], width: 60, height: 60, fit: BoxFit.cover)
                                  : Container(
                                      width: 60, height: 60, 
                                      color: Colors.orange.withValues(alpha: 0.1),
                                      child: const Icon(Icons.dry_cleaning, color: Colors.orange),
                                    ),
                            ),
                            if (hasDiscount)
                              Positioned(
                                top: 0, left: 0,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                                  decoration: const BoxDecoration(
                                    color: Colors.red,
                                    borderRadius: BorderRadius.only(bottomRight: Radius.circular(8)),
                                  ),
                                  child: Text(
                                    "${discountRate.toInt()}%",
                                    style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                                  ),
                                ),
                              ),
                          ],
                        ),
                        title: Text(s['name'], style: const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: 4),
                            if (hasDiscount)
                              Text(
                                "Rp ${originalPrice.toInt()}",
                                style: const TextStyle(
                                  decoration: TextDecoration.lineThrough,
                                  color: Colors.grey,
                                  fontSize: 12,
                                ),
                              ),
                            Text(
                              "Rp ${discountedPrice.toInt()} / ${s['unit_name']}",
                              style: TextStyle(
                                color: hasDiscount ? Colors.green[700] : Colors.black87,
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                        trailing: const Icon(Icons.chevron_right),
                      ),
                    );
                  },
                ),
    );
  }
}