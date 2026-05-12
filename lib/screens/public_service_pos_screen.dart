import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../services/balance_service.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

class PublicServicePosScreen extends StatefulWidget {
  final Map<String, dynamic> customer;
  final String merchantId;

  const PublicServicePosScreen({
    super.key,
    required this.customer,
    required this.merchantId,
  });

  @override
  State<PublicServicePosScreen> createState() => _PublicServicePosScreenState();
}

class _PublicServicePosScreenState extends State<PublicServicePosScreen> {
  final Color iapimGreen = const Color(0xFF1B5E20);
  final BalanceService _balanceService = BalanceService();
  final supabase = Supabase.instance.client;

  List<Map<String, dynamic>> tariffs = [];
  bool isLoading = true;
  String merchantName = "";

  @override
  void initState() {
    super.initState();
    _loadInitialData();
  }

  Future<void> _loadInitialData() async {
    try {
      // 1. Ambil data merchant untuk nama di struk
      final mData = await supabase
          .from('merchants')
          .select('merchant_name, type_tariff_id')
          .eq('id', widget.merchantId)
          .single();

      merchantName = mData['merchant_name'] ?? "Layanan Publik";

      // 2. Ambil daftar tarif
      if (mData['type_tariff_id'] != null) {
        final tData = await supabase
            .from('tariffs')
            .select('*')
            .eq('type_tariff_id', mData['type_tariff_id']);

        if (mounted) {
          setState(() {
            tariffs = List<Map<String, dynamic>>.from(tData);
            isLoading = false;
          });
        }
      } else {
        if (mounted) setState(() => isLoading = false);
      }
    } catch (e) {
      debugPrint("Error Load Data: $e");
      if (mounted) setState(() => isLoading = false);
    }
  }

  // --- LOGIKA TRANSAKSI ---

  void _confirmPayment(Map<String, dynamic> tariff) {
    double price = (tariff['price'] ?? 0).toDouble();
    double customerBalance = (widget.customer['balance'] ?? 0).toDouble();

    if (customerBalance < price) {
      _showErrorDialog(
        "Saldo Tidak Cukup",
        "Saldo: Rp ${customerBalance.toInt()}\nTarif: Rp ${price.toInt()}",
      );
      return;
    }

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        title: const Text("Konfirmasi Transaksi"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text("Layanan: ${tariff['name']}"),
            Text(
              "Biaya: Rp ${price.toInt()}",
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
            ),
            const SizedBox(height: 10),
            const Text("Sistem akan memotong saldo customer secara otomatis."),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text("BATAL"),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: iapimGreen),
            onPressed: () {
              Navigator.pop(ctx);
              _prosesTransaksiFinal(tariff);
            },
            child: const Text(
              "YA, BAYAR",
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _prosesTransaksiFinal(Map<String, dynamic> tariff) async {
    _showLoading();

    try {
      final double amount = (tariff['price'] ?? 0).toDouble();

      // Kita buat list item berisi 1 item (tarif yang dipilih)
      // product_id kita set null karena ini bukan item inventory
      List<Map<String, dynamic>> itemsForRpc = [
        {
          'product_id': null,
          'quantity': 1,
          'price_at_transaction': amount,
          'discount_applied': 0,
        },
      ];

      final res = await _balanceService.executeTransaction(
        customerId: widget.customer['id'],
        merchantId: widget.merchantId,
        paymentMethod: 'CASHLESS',
        category: 'PUBLIC_SERVICE',
        community: widget.customer['communities']?['name'] ?? "Umum",
        totalOriginal: amount,
        totalDiscount: 0,
        totalFinal: amount,
        items: itemsForRpc,
      );

      if (mounted) Navigator.pop(context); // Tutup loading

      if (res['success']) {
        setState(() {
          widget.customer['balance'] =
              (widget.customer['balance'] ?? 0) - amount;
        });
        // Ambil data transaksi terbaru untuk cetak struk
        final fullTrxData = await supabase
            .from('transactions')
            .select()
            .eq('id', res['transaction_id'])
            .single();

        if (mounted) _showReceiptDialog(fullTrxData, tariff);
      } else {
        _showErrorDialog("Transaksi Gagal", res['message']);
      }
    } catch (e) {
      if (mounted) Navigator.pop(context);
      _showErrorDialog("System Error", e.toString());
    }
  }

  // --- UI HELPERS ---

  void _showLoading() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );
  }

  void _showReceiptDialog(
    Map<String, dynamic> trx,
    Map<String, dynamic> tariff,
  ) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.check_circle, color: Colors.green, size: 60),
            const SizedBox(height: 10),
            const Text(
              "Pembayaran Berhasil",
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const Divider(),
            _rowInfo("Layanan", tariff['name']),
            _rowInfo("Customer", widget.customer['full_name']),
            _rowInfo("Total", "Rp ${trx['total_final'].toInt()}", isBold: true),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => _generatePdfReceipt(trx, tariff),
            child: const Text("CETAK STRUK"),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: iapimGreen),
            onPressed: () {
              Navigator.pop(ctx);
              Navigator.pop(context);
            },
            child: const Text("KEMBALI", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Widget _rowInfo(String label, String value, {bool isBold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
          Text(
            value,
            style: TextStyle(
              fontSize: 12,
              fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ],
      ),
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

  // --- PRINTING ---

  Future<void> _generatePdfReceipt(
    Map<String, dynamic> trx,
    Map<String, dynamic> tariff,
  ) async {
    final pdf = pw.Document();
    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.roll80,
        build: (pw.Context context) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Center(
              child: pw.Text(
                merchantName,
                style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
              ),
            ),
            pw.Center(child: pw.Text("Retribusi / Layanan Publik")),
            pw.Divider(),
            pw.Text("Tanggal: ${DateTime.now().toString().substring(0, 16)}"),
            pw.Text("Customer: ${widget.customer['full_name']}"),
            pw.Divider(),
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text(tariff['name']),
                pw.Text("Rp ${trx['total_final'].toInt()}"),
              ],
            ),
            pw.Divider(),
            pw.Center(
              child: pw.Text(
                "Terima Kasih",
                style: pw.TextStyle(
                  fontWeight: pw.FontWeight.bold,
                  fontStyle: pw.FontStyle.italic,
                ),
              ),
            ),
          ],
        ),
      ),
    );
    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => pdf.save(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Pembayaran Layanan Publik"),
        backgroundColor: iapimGreen,
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          _buildCustomerInfo(),
          const Divider(),
          const Padding(
            padding: EdgeInsets.all(16.0),
            child: Text(
              "PILIH KATEGORI TARIF",
              style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey),
            ),
          ),
          Expanded(
            child: isLoading
                ? const Center(child: CircularProgressIndicator())
                : _buildTariffList(),
          ),
        ],
      ),
    );
  }

  Widget _buildCustomerInfo() {
    return Container(
      padding: const EdgeInsets.all(20),
      color: iapimGreen.withValues(alpha: 0.1),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: iapimGreen,
            child: const Icon(Icons.person, color: Colors.white),
          ),
          const SizedBox(width: 15),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.customer['full_name'],
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
              Text(
                "Saldo: Rp ${widget.customer['balance'] ?? 0}",
                style: TextStyle(color: iapimGreen),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTariffList() {
    if (tariffs.isEmpty) {
      return const Center(
        child: Text("Tidak ada data tarif untuk layanan ini."),
      );
    }
    return ListView.builder(
      itemCount: tariffs.length,
      itemBuilder: (context, index) {
        final item = tariffs[index];
        return Card(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          elevation: 2,
          child: ListTile(
            leading: Icon(
              Icons.confirmation_number_outlined,
              color: iapimGreen,
            ),
            title: Text(
              item['name'],
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Text(item['legal_basis'] ?? "Peraturan Daerah"),
            trailing: Text(
              "Rp ${item['price']}",
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.green,
                fontSize: 16,
              ),
            ),
            onTap: () => _confirmPayment(item),
          ),
        );
      },
    );
  }
}
