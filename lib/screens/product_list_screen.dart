import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'add_product_screen.dart';

class ProductListScreen extends StatefulWidget {
  final String merchantId;
  const ProductListScreen({super.key, required this.merchantId});

  @override
  State<ProductListScreen> createState() => _ProductListScreenState();
}

class _ProductListScreenState extends State<ProductListScreen> {
  final supabase = Supabase.instance.client;
  bool _isLoading = true;
  List<dynamic> _products = [];

  @override
  void initState() {
    super.initState();
    _fetchProducts();
  }

  Future<void> _fetchProducts() async {
    try {
      final data = await supabase
          .from('products')
          .select()
          .eq('merchant_id', widget.merchantId)
          .order('created_at', ascending: false);
      setState(() {
        _products = data;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint("Error fetching products: $e");
      setState(() => _isLoading = false);
    }
  }

  Future<void> _deleteProduct(String productId, String? imageUrl) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Hapus Produk"),
        content: const Text("Apakah Anda yakin ingin menghapus produk ini?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text("BATAL")),
          TextButton(
            onPressed: () => Navigator.pop(context, true), 
            child: const Text("HAPUS", style: TextStyle(color: Colors.red))
          ),
        ],
      ),
    );

    if (confirm != true) return;

    setState(() => _isLoading = true);

    try {
      if (imageUrl != null) {
        final Uri uri = Uri.parse(imageUrl);
        final String path = uri.pathSegments.sublist(uri.pathSegments.indexOf('merchant_info') + 1).join('/');
        await supabase.storage.from('merchant_info').remove([path]);
      }
      await supabase.from('products').delete().eq('id', productId);
      _fetchProducts();
    } catch (e) {
      debugPrint("Error: $e");
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Manajemen Produk")),
      floatingActionButton: FloatingActionButton(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => AddProductScreen(merchantId: widget.merchantId)),
        ).then((_) => _fetchProducts()),
        child: const Icon(Icons.add),
      ),
      body: _isLoading 
          ? const Center(child: CircularProgressIndicator())
          : _products.isEmpty 
              ? const Center(child: Text("Belum ada produk."))
              : ListView.builder(
                  itemCount: _products.length,
                  itemBuilder: (context, index) {
                    final p = _products[index];
                    return Card(
                      margin: const EdgeInsets.symmetric(horizontal: 15, vertical: 5),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => AddProductScreen(
                              merchantId: widget.merchantId,
                              productData: p,
                            ),
                          ),
                        ).then((_) => _fetchProducts()),
                        child: ListTile(
                          leading: ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: p['image_url'] != null 
                              ? Image.network(p['image_url'], width: 50, height: 50, fit: BoxFit.cover)
                              : const Icon(Icons.image, size: 50),
                          ),
                          title: Text(p['name']),
                          subtitle: Text("Rp ${p['price']}"),
                          trailing: IconButton(
                            icon: const Icon(Icons.delete_outline, color: Colors.red),
                            onPressed: () => _deleteProduct(p['id'], p['image_url']),
                          ),
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}