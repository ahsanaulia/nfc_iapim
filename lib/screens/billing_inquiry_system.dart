import 'package:flutter/material.dart';
// import '../services/balance_service.dart'; // Service NFC kita

class BillingInquiryScreen extends StatefulWidget {
  final String merchantId;
  final Color primaryColor;

  const BillingInquiryScreen({super.key, required this.merchantId, required this.primaryColor});

  @override
  State<BillingInquiryScreen> createState() => _BillingInquiryScreenState();
}

class _BillingInquiryScreenState extends State<BillingInquiryScreen> {
  final _idController = TextEditingController();
  bool _isLoading = false;
  Map<String, dynamic>? _billingDetail; // Untuk menyimpan hasil inquiry

  // Simulasi Fungsi Inquiry (Nanti hubungkan ke API Biller/Supabase)
  // Future<void> _fetchInquiry() async {
  //   setState(() => _isLoading = true);
    
  //   // Simulasi delay API
  //   await Future.delayed(const Duration(seconds: 2));

  //   setState(() {
  //     _isLoading = false;
  //     _billingDetail = {
  //       'customer_name': 'BUDI SANTOSO',
  //       'bill_amount': 250000,
  //       'admin_fee': 2500,
  //       'total_pay': 252500,
  //       'ref_id': 'BILL-123456',
  //       'product_name': 'PLN PASCABAYAR'
  //     };
  //   });
  // }
  // Update Fungsi Inquiry untuk DEMO SYSTEM
  Future<void> _fetchInquiry() async {
    String inputId = _idController.text.trim();
    
    if (inputId.isEmpty) {
      _showSnackBar("Masukkan ID Pelanggan dulu, Bos!");
      return;
    }

    setState(() => _isLoading = true);
    await Future.delayed(const Duration(seconds: 2)); // Simulasi loading network

    setState(() {
      _isLoading = false;
      
      // LOGIC DEMO: Jika input diawali angka '51', anggap PLN. Jika '12', anggap PDAM.
      if (inputId.startsWith('51')) {
        _billingDetail = {
          'customer_name': 'H. MUHAMMAD RAMLI',
          'bill_amount': 455000,
          'admin_fee': 2500,
          'total_pay': 457500,
          'ref_id': 'IAPIM-PLN-${DateTime.now().millisecondsSinceEpoch}',
          'product_name': 'PLN PASCABAYAR'
        };
      } else if (inputId.startsWith('12')) {
        _billingDetail = {
          'customer_name': 'SULAWESI CAFE & RESTO',
          'bill_amount': 120000,
          'admin_fee': 5000,
          'total_pay': 125000,
          'ref_id': 'IAPIM-PDAM-${DateTime.now().millisecondsSinceEpoch}',
          'product_name': 'PDAM KOTA MAKASSAR'
        };
      } else {
        // Default Mock Data jika ID sembarang
        _billingDetail = {
          'customer_name': 'USER DEMO IAPIM',
          'bill_amount': 50000,
          'admin_fee': 2000,
          'total_pay': 52000,
          'ref_id': 'IAPIM-BILL-${DateTime.now().millisecondsSinceEpoch}',
          'product_name': 'TAGIHAN UMUM'
        };
      }
    });
  }

  void _showSnackBar(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Cek Tagihan Billing"), backgroundColor: widget.primaryColor),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            // 1. INPUT SECTION
            Card(
              child: Padding(
                padding: const EdgeInsets.all(15),
                child: Column(
                  children: [
                    TextField(
                      controller: _idController,
                      decoration: const InputDecoration(labelText: "ID PELANGGAN", border: OutlineInputBorder()),
                      keyboardType: TextInputType.number,
                    ),
                    const SizedBox(height: 15),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _isLoading ? null : _fetchInquiry,
                        child: _isLoading ? const CircularProgressIndicator() : const Text("CEK TAGIHAN"),
                      ),
                    )
                  ],
                ),
              ),
            ),

            const SizedBox(height: 20),

            // 2. RESULT SECTION (Hanya muncul jika detail sudah ada)
            if (_billingDetail != null)
              Card(
                color: Colors.green[50],
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text("DETAIL TAGIHAN", style: TextStyle(fontWeight: FontWeight.bold)),
                      const Divider(),
                      _infoRow("Nama", _billingDetail!['customer_name']),
                      _infoRow("Layanan", _billingDetail!['product_name']),
                      _infoRow("Tagihan", "Rp ${_billingDetail!['bill_amount']}"),
                      _infoRow("Admin", "Rp ${_billingDetail!['admin_fee']}"),
                      const Divider(),
                      _infoRow("TOTAL BAYAR", "Rp ${_billingDetail!['total_pay']}", isBold: true),
                      const SizedBox(height: 20),
                      SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: ElevatedButton.icon(
                          onPressed: () {
                            // DI SINI TRIGGER NFC READER
                            // _prosesBayarNfc();
                          },
                          icon: const Icon(Icons.nfc),
                          label: const Text("TAP KARTU UNTUK BAYAR"),
                          style: ElevatedButton.styleFrom(backgroundColor: Colors.orange[800]),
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
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label),
          Text(value, style: TextStyle(fontWeight: isBold ? FontWeight.bold : FontWeight.normal, fontSize: isBold ? 16 : 14)),
        ],
      ),
    );
  }
}