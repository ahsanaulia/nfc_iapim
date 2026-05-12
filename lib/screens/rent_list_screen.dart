import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'add_rent_screen.dart';

class RentListScreen extends StatefulWidget {
  final String merchantId;
  const RentListScreen({super.key, required this.merchantId});

  @override
  State<RentListScreen> createState() => _RentListScreenState();
}

class _RentListScreenState extends State<RentListScreen> {
  final supabase = Supabase.instance.client;
  bool _isLoading = true;
  List<dynamic> _rents = [];

  @override
  void initState() {
    super.initState();
    _fetchRents();
  }

  Future<void> _fetchRents() async {
    try {
      final data = await supabase
          .from('products')
          .select()
          .eq('merchant_id', widget.merchantId)
          .eq('product_type', 'RENT')
          .order('created_at', ascending: false);
      setState(() {
        _rents = data;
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
        title: const Text("Manajemen Sewa / Rental"),
        elevation: 0.5,
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: Colors.blueAccent,
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => AddRentScreen(merchantId: widget.merchantId)),
        ).then((_) => _fetchRents()),
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _rents.isEmpty
              ? const Center(child: Text("Belum ada item yang disewakan."))
              : ListView.builder(
                  itemCount: _rents.length,
                  itemBuilder: (context, index) {
                    final r = _rents[index];
                    
                    // Logika perhitungan harga diskon
                    double originalPrice = double.tryParse(r['price'].toString()) ?? 0;
                    double discountRate = double.tryParse(r['discount_rate']?.toString() ?? '0') ?? 0;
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
                            builder: (context) => AddRentScreen(
                              merchantId: widget.merchantId,
                              rentData: r,
                            ),
                          ),
                        ).then((_) => _fetchRents()),
                        leading: Stack(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: r['image_url'] != null
                                  ? Image.network(r['image_url'], width: 60, height: 60, fit: BoxFit.cover)
                                  : Container(
                                      width: 60,
                                      height: 60,
                                      color: Colors.blue.withValues(alpha: 0.1),
                                      child: const Icon(Icons.key, color: Colors.blue),
                                    ),
                            ),
                            if (hasDiscount)
                              Positioned(
                                top: 0,
                                left: 0,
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
                        title: Text(
                          r['name'],
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: 4),
                            if (hasDiscount)
                              Text(
                                "Rp ${originalPrice.toInt().toString()}",
                                style: const TextStyle(
                                  decoration: TextDecoration.lineThrough,
                                  color: Colors.grey,
                                  fontSize: 12,
                                ),
                              ),
                            Text(
                              "Rp ${discountedPrice.toInt().toString()} / ${r['unit_name']}",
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