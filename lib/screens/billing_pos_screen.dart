import 'package:flutter/material.dart';
// import 'package:supabase_flutter/supabase_flutter.dart';

class BillingPosScreen extends StatefulWidget {
  final Map<String, dynamic> customer; // Data kartu dari NFC Tap Dashboard
  final String merchantId;
  final Map<String, dynamic> billingDetail; 

  const BillingPosScreen({
    super.key, 
    required this.customer, 
    required this.merchantId, 
    required this.billingDetail
  });

  @override
  State<BillingPosScreen> createState() => _BillingPosScreenState();
}

class _BillingPosScreenState extends State<BillingPosScreen> {
  final _idController = TextEditingController();
  bool _isLoading = false;
  Map<String, dynamic>? _activeBilling; // Data tagihan hasil ketik ID

  // --- FUNGSI CEK TAGIHAN (DUMMY DEMO) ---
  Future<void> _fetchInquiry() async {
    String inputId = _idController.text.trim();
    if (inputId.isEmpty) {
      _showSnackBar("Masukkan ID Pelanggan tagihan!");
      return;
    }

    setState(() => _isLoading = true);
    await Future.delayed(const Duration(seconds: 1)); // Simulasi network

    setState(() {
      _isLoading = false;
      // Simulasi hasil cek tagihan berdasarkan input manual (Dummy)
      if (inputId.startsWith('51')) {
        _activeBilling = {
          'customer_name': 'H. MUHAMMAD RAMLI',
          'bill_amount': 455000,
          'admin_fee': 2500,
          'total_pay': 457500,
          'product_name': 'PLN PASCABAYAR'
        };
      } else if (inputId.startsWith('12')) {
        _activeBilling = {
          'customer_name': 'SULAWESI CAFE & RESTO',
          'bill_amount': 120000,
          'admin_fee': 5000,
          'total_pay': 125000,
          'product_name': 'PDAM KOTA MAKASSAR'
        };
      } else {
        _activeBilling = {
          'customer_name': 'USER DEMO IAPIM',
          'bill_amount': 50000,
          'admin_fee': 2000,
          'total_pay': 52000,
          'product_name': 'TAGIHAN UMUM'
        };
      }
    });
    _showSnackBar("Data ditemukan untuk ID: $inputId");
  }

  void _showSnackBar(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("PEMBAYARAN BILLING"),
        backgroundColor: const Color(0xFF1B5E20),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            // IDENTITAS KARTU (Dari NFC Tap Dashboard)
            Card(
              color: Colors.orange[50],
              child: ListTile(
                leading: const Icon(Icons.account_balance_wallet, color: Colors.orange),
                title: Text("Pembayar: ${widget.customer['full_name']}"),
                subtitle: Text("NFC UID: ${widget.customer['nfc_uid']}"),
              ),
            ),
            const SizedBox(height: 20),

            // INPUT ID PELANGGAN
            Card(
              elevation: 4,
              child: Padding(
                padding: const EdgeInsets.all(15),
                child: Column(
                  children: [
                    const Text("KETIK NOMOR TAGIHAN", style: TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _idController,
                      decoration: const InputDecoration(
                        hintText: "Contoh: 51xxx atau 12xxx",
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.search),
                      ),
                      keyboardType: TextInputType.number,
                    ),
                    const SizedBox(height: 15),
                    SizedBox(
                      width: double.infinity,
                      height: 45,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(backgroundColor: Colors.blue[800]),
                        onPressed: _isLoading ? null : _fetchInquiry,
                        child: _isLoading 
                          ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)) 
                          : const Text("CEK TAGIHAN", style: TextStyle(color: Colors.white)),
                      ),
                    )
                  ],
                ),
              ),
            ),

            const SizedBox(height: 20),

            // DETAIL & TOMBOL BAYAR
            if (_activeBilling != null)
              Card(
                color: Colors.green[50],
                elevation: 2,
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text("KONFIRMASI PEMBAYARAN", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.green)),
                      const Divider(),
                      _infoRow("Layanan", _activeBilling!['product_name']),
                      _infoRow("Nama Pelanggan", _activeBilling!['customer_name']),
                      const Divider(),
                      _infoRow("TOTAL BAYAR", "Rp ${_activeBilling!['total_pay']}", isBold: true),
                      const SizedBox(height: 25),
                      
                      SizedBox(
                        width: double.infinity,
                        height: 55,
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1B5E20)),
                          onPressed: () {
                            _showSnackBar("Sukses! Saldo ${widget.customer['full_name']} terpotong.");
                            Navigator.pop(context); // Kembali ke dashboard setelah bayar
                          },
                          icon: const Icon(Icons.payment, color: Colors.white),
                          label: const Text("BAYAR SEKARANG", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                        ),
                      )
                    ],
                  ),
                ),
              )
          ],
        ),
      ),
    );
  }

  Widget _infoRow(String label, String value, {bool isBold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 14)),
          Text(value, style: TextStyle(fontWeight: isBold ? FontWeight.bold : FontWeight.normal, fontSize: isBold ? 18 : 14)),
        ],
      ),
    );
  }
}