import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

// Import Service yang baru dibuat
import '../services/balance_service.dart'; 

class PosScreen extends StatefulWidget {
  final Map<String, dynamic> customer;
  final String paymentMethod;
  final String merchantId;
  final List<String> affiliatedCommunities;

  const PosScreen({
    super.key,
    required this.customer,
    required this.paymentMethod,
    required this.merchantId,
    required this.affiliatedCommunities,
  });

  @override
  State<PosScreen> createState() => _PosScreenState();
}

class _PosScreenState extends State<PosScreen> {
  final Color iapimGreen = const Color(0xFF1B5E20);
  final supabase = Supabase.instance.client;
  
  // Inisialisasi Balance Service
  final BalanceService _balanceService = BalanceService();

  List<Map<String, dynamic>> products = [];
  Map<String, int> cart = {};
  bool isLoading = true;
  String? merchantQrisUrl;
  String merchantName = "";

  @override
  void initState() {
    super.initState();
    _loadInitialData();
  }

  Future<void> _loadInitialData() async {
    await Future.wait([_fetchProductsFromDb(), _fetchMerchantData()]);
    if (mounted) setState(() => isLoading = false);
  }

  Future<void> _fetchProductsFromDb() async {
    try {
      final data = await supabase
          .from('products')
          .select()
          .eq('merchant_id', widget.merchantId);
      if (mounted) products = List<Map<String, dynamic>>.from(data);
    } catch (e) {
      debugPrint("Error Fetching Products: $e");
    }
  }

  Future<void> _fetchMerchantData() async {
    try {
      final data = await supabase
          .from('merchants')
          .select('qris_url, merchant_name')
          .eq('id', widget.merchantId)
          .single();
      if (mounted) {
        merchantQrisUrl = data['qris_url'];
        merchantName = data['merchant_name'] ?? "Merchant";
      }
    } catch (e) {
      debugPrint("Error Fetching Merchant Data: $e");
    }
  }

  double _calculateGrandTotal() {
    double grandTotal = 0;
    for (var p in products) {
      int qty = cart[p['id']] ?? 0;
      if (qty > 0) {
        double price = (p['price'] ?? 0).toDouble();
        double rate = (p['discount_rate'] ?? 0).toDouble();
        grandTotal += (price - (price * rate / 100)) * qty;
      }
    }
    return grandTotal;
  }

  // --- LOGIKA TRANSAKSI FINAL (MENGGUNAKAN RPC) ---
  Future<void> _prosesTransaksiFinal() async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );

    try {
      double totalOriginal = 0;
      double totalDiscount = 0;
      List<Map<String, dynamic>> itemsForRpc = [];

      // 1. Kalkulasi & Siapkan Data Items
      for (var p in products) {
        int qty = cart[p['id']] ?? 0;
        if (qty > 0) {
          double price = (p['price'] ?? 0).toDouble();
          double rate = (p['discount_rate'] ?? 0).toDouble();
          double discAmountPerItem = (price * rate / 100);
          
          totalOriginal += price * qty;
          totalDiscount += discAmountPerItem * qty;

          itemsForRpc.add({
            'product_id': p['id'],
            'quantity': qty,
            'price_at_transaction': price,
            'discount_applied': discAmountPerItem,
          });
        }
      }

      final double totalFinal = totalOriginal - totalDiscount;
      
      // Tentukan kategori transaksi
      final String trxCategory = (widget.paymentMethod == 'CASHLESS')
          ? 'BALANCE_DEDUCTION'
          : 'DISCOUNT_ONLY';

      // 2. Eksekusi via Service (Memanggil RPC Database)
      final res = await _balanceService.executeTransaction(
        customerId: widget.customer['id'],
        merchantId: widget.merchantId,
        paymentMethod: widget.paymentMethod,
        category: trxCategory,
        community: widget.customer['communities']?['name'] ?? "Umum",
        totalOriginal: totalOriginal,
        totalDiscount: totalDiscount,
        totalFinal: totalFinal,
        items: itemsForRpc,
      );

      if (mounted) Navigator.pop(context); // Tutup loading

      if (res['success']) {
        // Ambil data transaksi yang baru saja dibuat untuk keperluan struk
        final fullTrxData = await supabase
            .from('transactions')
            .select()
            .eq('id', res['transaction_id'])
            .single();

        if (mounted) {
          _showReceiptDialog(fullTrxData, itemsForRpc);
          setState(() {
            cart.clear();
          });
        }
      } else {
        _showErrorDialog("Transaksi Gagal", res['message']);
      }
    } catch (e) {
      if (mounted) Navigator.pop(context);
      _showErrorDialog("System Error", e.toString());
    }
  }

  // --- VIEW STRUK (MODAL SUKSES) ---
  void _showReceiptDialog(
    Map<String, dynamic> trx,
    List<Map<String, dynamic>> items,
  ) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.check_circle, color: Colors.green, size: 50),
            const Text(
              "Transaksi Berhasil",
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const Divider(),
            ...items.map((item) {
              final p = products.firstWhere(
                (element) => element['id'] == item['product_id'],
              );
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Text(
                        "${item['quantity']}x ${p['name']}",
                        style: const TextStyle(fontSize: 12),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Text(
                      "Rp ${(item['price_at_transaction'] - item['discount_applied']).toInt() * item['quantity']}",
                      style: const TextStyle(fontSize: 12),
                    ),
                  ],
                ),
              );
            }),
            const Divider(),
            _receiptRow(
              "Total Hemat",
              "Rp ${trx['total_discount'].toInt()}",
              isGreen: true,
            ),
            _receiptRow(
              "Total Bayar",
              "Rp ${trx['total_final'].toInt()}",
              isBold: true,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => _generatePdfReceipt(trx, items),
            child: const Text("CETAK STRUK"),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: iapimGreen,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            ),
            onPressed: () {
              Navigator.pop(ctx);
              Navigator.pop(context);
            },
            child: const Text(
              "TRANSAKSI BARU",
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  Widget _receiptRow(
    String label,
    String value, {
    bool isBold = false,
    bool isGreen = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
              color: isGreen ? Colors.green : Colors.black,
            ),
          ),
        ],
      ),
    );
  }

  // --- GENERATE PDF STRUK ---
  Future<void> _generatePdfReceipt(
    Map<String, dynamic> trx,
    List<Map<String, dynamic>> items,
  ) async {
    final pdf = pw.Document();

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.roll80,
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Center(
                child: pw.Text(
                  merchantName,
                  style: pw.TextStyle(
                    fontWeight: pw.FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ),
              pw.Center(
                child: pw.Text("Struk Pembayaran ${widget.paymentMethod}"),
              ),
              pw.Divider(),
              pw.Text("Customer: ${widget.customer['full_name']}"),
              pw.Text("Komunitas: ${trx['customer_community']}"),
              pw.Text("Tanggal: ${DateTime.now().toString().substring(0, 16)}"),
              pw.Divider(),
              ...items.map((item) {
                final p = products.firstWhere(
                  (element) => element['id'] == item['product_id'],
                );
                return pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text("${item['quantity']}x ${p['name']}"),
                    pw.Text(
                      "Rp ${(item['price_at_transaction'] - item['discount_applied']).toInt() * item['quantity']}",
                    ),
                  ],
                );
              }),
              pw.Divider(),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text("Diskon Community:"),
                  pw.Text("- Rp ${trx['total_discount'].toInt()}"),
                ],
              ),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text(
                    "TOTAL:",
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                  ),
                  pw.Text(
                    "Rp ${trx['total_final'].toInt()}",
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                  ),
                ],
              ),
              pw.Divider(),
              pw.Center(child: pw.Text("Terima Kasih")),
            ],
          );
        },
      ),
    );

    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => pdf.save(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        iconTheme: const IconThemeData(color: Colors.white),
        backgroundColor: iapimGreen,
        title: Text(
          "Kasir: ${widget.paymentMethod}",
          style: const TextStyle(fontSize: 16, color: Colors.white),
        ),
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                _buildStatusBanner(),
                Expanded(child: _buildProductList()),
                _buildBottomSummary(),
              ],
            ),
    );
  }

  Widget _buildStatusBanner() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      color: widget.paymentMethod == 'CASHLESS'
          ? Colors.blue.shade100
          : Colors.orange.shade100,
      child: Text(
        "Pelanggan: ${widget.customer['full_name']} (${widget.customer['communities']?['name'] ?? 'Umum'})",
        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
      ),
    );
  }

  Widget _buildProductList() {
    return ListView.builder(
      itemCount: products.length,
      itemBuilder: (context, index) {
        final p = products[index];
        int qty = cart[p['id']] ?? 0;
        double price = (p['price'] ?? 0).toDouble();
        double rate = (p['discount_rate'] ?? 0).toDouble();
        double discounted = price - (price * rate / 100);

        return Card(
          margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: ListTile(
            title: Text(
              p['name'] ?? 'No Name',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Text(
              "Rp ${discounted.toInt()} (Normal: Rp ${price.toInt()})",
            ),
            trailing: _buildQtyCounter(p['id'], qty),
          ),
        );
      },
    );
  }

  Widget _buildQtyCounter(String id, int qty) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          icon: const Icon(Icons.remove_circle, color: Colors.red),
          onPressed: () => setState(() => cart[id] = (qty > 0) ? qty - 1 : 0),
        ),
        Text("$qty", style: const TextStyle(fontWeight: FontWeight.bold)),
        IconButton(
          icon: const Icon(Icons.add_circle, color: Colors.green),
          onPressed: () => setState(() => cart[id] = qty + 1),
        ),
      ],
    );
  }

  Widget _buildBottomSummary() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: const BoxDecoration(
        color: Colors.white,
        boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 10)],
      ),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  "TOTAL BAYAR:",
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                Text(
                  "Rp ${_calculateGrandTotal().toInt()}",
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: iapimGreen,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 15),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: iapimGreen,
                minimumSize: const Size(double.infinity, 55),
              ),
              onPressed: _calculateGrandTotal() > 0 ? _handleKonfirmasi : null,
              child: Text(
                widget.paymentMethod == 'CASHLESS'
                    ? "KONFIRMASI & POTONG SALDO"
                    : "KONFIRMASI TUNAI",
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _handleKonfirmasi() {
    if (widget.paymentMethod == 'CASHLESS') {
      _prosesTransaksiFinal();
    } else {
      _showQrisAndConfirm();
    }
  }

  void _showQrisAndConfirm() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
      ),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                "Pembayaran Tunai - Diskon",
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              const Text(
                "Scan QRIS Merchant di bawah ini:",
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              Container(
                width: 200,
                height: 200,
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey.shade300),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: merchantQrisUrl != null
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: Image.network(
                          merchantQrisUrl!,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) =>
                              const Center(child: Text("Error Load QRIS")),
                        ),
                      )
                    : const Center(child: Text("No QRIS")),
              ),
              const SizedBox(height: 20),
              Text(
                "Total Tagihan: Rp ${_calculateGrandTotal().toInt()}",
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: iapimGreen,
                ),
              ),
              const SizedBox(height: 25),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: iapimGreen,
                  minimumSize: const Size(double.infinity, 50),
                ),
                onPressed: () {
                  Navigator.pop(context); // Tutup BottomSheet
                  _prosesTransaksiFinal(); // Jalankan RPC
                },
                child: const Text(
                  "SELESAIKAN TRANSAKSI",
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showErrorDialog(String title, String msg) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(msg),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text("OK"),
          ),
        ],
      ),
    );
  }
}