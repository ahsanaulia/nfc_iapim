import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart'; // Tambahkan ini
import '../screens/merchant_qris_screen.dart';
import '../screens/product_list_screen.dart';
import '../screens/service_list_screen.dart';
import '../screens/rent_list_screen.dart';
import '../screens/tariff_list_screen.dart'; // Pastikan import ini benar
import '../screens/merchant_affiliation_screen.dart';
import '../screens/billing_inquiry_system.dart'; // Import untuk Billing Inquiry

class MenuGrid extends StatelessWidget {
  final String category;
  final String merchantId;
  final Color primaryColor;
  final Color lightColor;

  const MenuGrid({
    super.key,
    required this.category,
    required this.merchantId,
    required this.primaryColor,
    required this.lightColor,
  });

  // Fungsi pembantu untuk mengambil type_tariff_id petugas sebelum pindah halaman
  Future<void> _navigasiKeTarif(BuildContext context) async {
    try {
      // Menampilkan loading indikator sederhana
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const Center(child: CircularProgressIndicator()),
      );

      final data = await Supabase.instance.client
          .from('merchants')
          .select('type_tariff_id')
          .eq('id', merchantId)
          .single();

      if (context.mounted) {
        Navigator.pop(context); // Tutup loading

        if (data['type_tariff_id'] != null) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) =>
                  TariffListScreen(typeTariffId: data['type_tariff_id']),
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text("Kategori tarif petugas belum diatur."),
            ),
          );
        }
      }
    } catch (e) {
      if (context.mounted) Navigator.pop(context);
      debugPrint("Error navigasi tarif: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    List<Map<String, dynamic>> getItems() {
      switch (category.toLowerCase()) {
        case 'product':
          return [
            {'icon': Icons.qr_code_2, 'title': 'QRIS'},
            {'icon': Icons.inventory_2, 'title': 'Produk'},
            {'icon': Icons.group_add, 'title': 'Afiliasi'},
            {'icon': Icons.receipt_long, 'title': 'Laporan'},
          ];
        case 'service':
          return [
            {'icon': Icons.qr_code_2, 'title': 'QRIS'},
            {'icon': Icons.assignment, 'title': 'Layanan'},
            {'icon': Icons.group_add, 'title': 'Afiliasi'},
            {'icon': Icons.receipt_long, 'title': 'Laporan'},
          ];
        case 'rent':
          return [
            {'icon': Icons.qr_code_2, 'title': 'QRIS'},
            {'icon': Icons.key, 'title': 'Sewa'},
            {'icon': Icons.group_add, 'title': 'Afiliasi'},
            {'icon': Icons.receipt_long, 'title': 'Laporan'},
          ];
        case 'public service':
          return [
            {'icon': Icons.qr_code_2, 'title': 'QRIS'},
            {'icon': Icons.account_balance_wallet, 'title': 'Daftar Tarif'},
            {'icon': Icons.receipt_long, 'title': 'Laporan'},
          ];
        case 'billing':
          return [
            {'icon': Icons.qr_code_2, 'title': 'QRIS'},
            {'icon': Icons.group_add, 'title': 'Daftar Layanan'},
            {'icon': Icons.account_balance_wallet, 'title': 'Cek Tagihan'},
            {'icon': Icons.receipt_long, 'title': 'Laporan'},
          ];
        default:
          return [
            {'icon': Icons.qr_code_2, 'title': 'QRIS'},
            {'icon': Icons.receipt_long, 'title': 'Laporan'},
            {'icon': Icons.help_outline, 'title': 'Bantuan'},
            {'icon': Icons.more_horiz, 'title': 'Lainnya'},
          ];
      }
    }

    final items = getItems();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "DASHBOARD MENU",
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: primaryColor,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 15),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 4,
              childAspectRatio: 0.8,
            ),
            itemCount: items.length,
            itemBuilder: (context, index) {
              final item = items[index];
              final String title = item['title'].toString();
              final String normalizedTitle = title.toLowerCase();

              return GestureDetector(
                onTap: () {
                  if (normalizedTitle == 'qris') {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) =>
                            MerchantQrisScreen(merchantId: merchantId),
                      ),
                    );
                  } else if (normalizedTitle == 'layanan') {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) =>
                            ServiceListScreen(merchantId: merchantId),
                      ),
                    );
                  } else if (normalizedTitle == 'produk') {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) =>
                            ProductListScreen(merchantId: merchantId),
                      ),
                    );
                  } else if (normalizedTitle == 'sewa') {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) =>
                            RentListScreen(merchantId: merchantId),
                      ),
                    );
                  } else if (normalizedTitle == 'afiliasi') {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => MerchantAffiliationScreen(
                          merchantId: merchantId,
                          primaryColor: primaryColor,
                        ),
                      ),
                    );
                  }
                  // PERBAIKAN DI SINI:
                  else if (normalizedTitle == 'daftar tarif') {
                    _navigasiKeTarif(context);
                  } else if (normalizedTitle == 'daftar layanan') {
                    // Nantinya diarahkan ke list biller yang tersedia (PLN, PDAM, dll)
                    debugPrint("Membuka Daftar Layanan Biller");
                  } else if (normalizedTitle == 'cek tagihan') {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => BillingInquiryScreen(
                          // Kita buat file ini setelah ini
                          merchantId: merchantId,
                          primaryColor: primaryColor,
                        ),
                      ),
                    );
                  } else if (normalizedTitle == 'laporan') {
                    debugPrint("Membuka Menu Laporan untuk $merchantId");
                  }
                },
                child: Column(
                  children: [
                    CircleAvatar(
                      backgroundColor: lightColor,
                      child: Icon(item['icon'], color: primaryColor),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      title,
                      style: const TextStyle(fontSize: 11),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
