import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'pos_screen.dart';
import 'withdrawal_screen.dart'; 
import '../services/nfc_service.dart';
import '../services/balance_service.dart';
import '../widgets/nfc_tap_modal.dart';
import '../widgets/balance_card.dart';
import '../widgets/menu_grid.dart';
import 'merchant_profile_screen.dart';
import 'public_service_profile_screen.dart'; 
import 'public_service_pos_screen.dart';
import 'billing_pos_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final _balanceService = BalanceService();
  final currencyFormat = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  int _selectedIndex = 0;
  final Color iapimGreen = const Color(0xFF1B5E20);
  final Color iapimLightGreen = const Color(0xFFE8F5E9);

  // State Variables
  String merchantDisplayName = "Memuat...";
  String ownerName = "...";
  String merchantCategory = "";
  String? logoUrl;
  String merchantAddress = "Alamat belum diatur";
  double currentBalance = 0;
  double todayRevenue = 0;
  List<String> affiliatedCommunities = [];
  bool isLoading = true;

  Map<String, dynamic> fullMerchantData = {};
  RealtimeChannel? _balanceSubscription;

  @override
  void initState() {
    super.initState();
    _fetchMerchantProfile();
    _setupBalanceListener();
  }

  @override
  void dispose() {
    if (_balanceSubscription != null) {
      Supabase.instance.client.removeChannel(_balanceSubscription!);
    }
    super.dispose();
  }

  // --- LOGIKA DATA (REALTIME) ---
  void _setupBalanceListener() {
    final userId = Supabase.instance.client.auth.currentUser?.id;
    if (userId == null) return;

    _balanceSubscription = Supabase.instance.client
        .channel('public:merchants:id=$userId')
        .onPostgresChanges(
          event: PostgresChangeEvent.update,
          schema: 'public',
          table: 'merchants',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'id',
            value: userId,
          ),
          callback: (payload) {
            if (payload.newRecord.containsKey('balance')) {
              if (mounted) {
                setState(() {
                  currentBalance = (payload.newRecord['balance'] ?? 0).toDouble();
                });
                _fetchTodayRevenue();
              }
            }
          },
        )
        .subscribe();
  }

  Future<void> _fetchMerchantProfile() async {
    try {
      final user = Supabase.instance.client.auth.currentUser;
      if (user == null) return;

      final merchantData = await Supabase.instance.client
          .from('merchants')
          .select(
            'merchant_name, full_name, category, logo_url, address, balance, bank_name_1, account_number_1, account_holder_1, bank_name_2, account_number_2, account_holder_2',
          )
          .eq('id', user.id)
          .single();

      final affiliationData = await Supabase.instance.client
          .from('merchant_affiliations')
          .select('community_id')
          .eq('merchant_id', user.id)
          .eq('is_active', true);

      if (mounted) {
        setState(() {
          fullMerchantData = merchantData; 
          merchantDisplayName = merchantData['merchant_name'] ?? "Outlet Tanpa Nama";
          ownerName = merchantData['full_name'] ?? "-";
          merchantCategory = merchantData['category'] ?? "General";
          logoUrl = merchantData['logo_url'];
          merchantAddress = merchantData['address'] ?? "Alamat belum diatur";
          currentBalance = (merchantData['balance'] ?? 0).toDouble();
          affiliatedCommunities = (affiliationData as List)
              .map((item) => item['community_id'].toString())
              .toList();
        });
        _fetchTodayRevenue();
      }
    } catch (e) {
      debugPrint("Error Fetch Profile: $e");
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  Future<void> _fetchTodayRevenue() async {
    try {
      final user = Supabase.instance.client.auth.currentUser;
      final today = DateTime.now().toIso8601String().split('T')[0];
      final response = await Supabase.instance.client
          .from('merchant_balance_logs')
          .select('amount')
          .eq('merchant_id', user!.id)
          .eq('transaction_type', 'SALE')
          .gte('created_at', '${today}T00:00:00Z');

      double total = 0;
      for (var item in (response as List)) {
        total += (item['amount'] ?? 0).toDouble();
      }
      if (mounted) setState(() => todayRevenue = total);
    } catch (e) {
      debugPrint("Error Revenue: $e");
    }
  }

  // --- LOGIKA TRANSAKSI ---
  void _handleTopUp(double amount, String method) async {
    final userId = Supabase.instance.client.auth.currentUser?.id;
    if (userId == null) return;

    _showLoadingDialog();
    final res = await _balanceService.createDepositRequest(
      merchantId: userId,
      amount: amount,
      method: method,
    );

    if (mounted) Navigator.pop(context);

    if (res['success']) {
      final data = res['data'];
      if (method.contains("VA")) {
        _showPaymentInstructions(method, data['reference_number'], double.parse(data['amount'].toString()));
      } else {
        _showSuccessDialog("Permintaan Terkirim", "ID Referensi: ${data['reference_number']}\n\nSilakan selesaikan pembayaran QRIS Anda.");
      }
    } else {
      _showErrorDialog("Gagal", res['message']);
    }
  }

  void _handleWithdraw() async {
    if (fullMerchantData['account_number_1'] == null || fullMerchantData['account_number_1'] == "") {
      _showErrorDialog("Rekening Belum Diatur", "Silakan atur rekening bank Anda di menu profil sebelum melakukan penarikan.");
      return;
    }

    final bool? result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => WithdrawalScreen(
          currentBalance: currentBalance,
          merchantData: fullMerchantData,
        ),
      ),
    );

    if (result == true) {
      _fetchMerchantProfile();
    }
  }

  // --- NFC & POS LOGIC ---
  void _handleNfcScan() async {
    showModalBottomSheet(
      context: context,
      isDismissible: false,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(25))),
      builder: (_) => NfcTapModal(primaryColor: iapimGreen),
    );
    String? uid = await NfcService.scanCard();
    if (!mounted) return;
    Navigator.pop(context);
    if (uid != null) _verifyCustomer(uid);
  }

  // void _verifyCustomer(String uid) async {
  //   try {
  //     final customerData = await Supabase.instance.client
  //         .from('customers')
  //         .select('*, communities(name)')
  //         .eq('nfc_uid', uid)
  //         .single();

  //     if (mounted) {
  //       // PERCABANGAN BERDASARKAN KATEGORI MERCHANT
  //       if (merchantCategory == 'Billing') {
  //         _navigateToBillingPos(customerData);
  //       } else if (merchantCategory == 'Public Service') {
  //         _navigateToPublicPos(customerData);
  //       } else {
  //         _showSelectionDialog(customerData); // Alur retail biasa
  //       }
  //     }
  //   } catch (e) {
  //     _showErrorDialog("Kartu Tidak Dikenal", "Data kartu tidak ditemukan.");
  //   }
  // }

  void _verifyCustomer(String uid) async {
  try {
    // 1. Bersihkan UID (hapus spasi & pastikan Huruf Kapital)
    final cleanUid = uid.trim().toUpperCase();
    debugPrint("Mencari UID: $cleanUid");

    // 2. Query sederhana ke tabel customers tanpa JOIN
    final customerData = await Supabase.instance.client
        .from('customers')
        .select() // Mengambil semua kolom di tabel customers saja
        .eq('nfc_uid', cleanUid)
        .maybeSingle(); // Lebih aman daripada .single()

    // 3. Cek apakah data ditemukan
    if (customerData == null) {
      _showErrorDialog("Kartu Tidak Dikenal", "UID: $cleanUid tidak terdaftar di sistem.");
      return;
    }

    // 4. Jika ketemu, langsung arahkan sesuai kategori merchant
    if (mounted) {
      if (merchantCategory == 'Billing') {
        _navigateToBillingPos(customerData);
      } else if (merchantCategory == 'Public Service') {
        _navigateToPublicPos(customerData);
      } else {
        _showSelectionDialog(customerData);
      }
    }
  } catch (e) {
    debugPrint("Error: $e");
    _showErrorDialog("Koneksi Bermasalah", "Gagal memverifikasi kartu. Pastikan internet aktif.");
  }
}

  void _navigateToBillingPos(Map<String, dynamic> customer) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => BillingPosScreen(
          customer: customer,
          merchantId: Supabase.instance.client.auth.currentUser!.id,
          billingDetail: const {}, // Default kosong untuk auto-inquiry di POS
        ),
      ),
    ).then((_) {
      if (mounted) _fetchMerchantProfile();
    });
  }

  void _navigateToPublicPos(Map<String, dynamic> customer) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => PublicServicePosScreen(
          customer: customer,
          merchantId: Supabase.instance.client.auth.currentUser!.id,
        ),
      ),
    ).then((_) {
      if (mounted) _fetchMerchantProfile();
    });
  }

  void _showSelectionDialog(Map<String, dynamic> customer) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(customer['full_name']),
        content: const Text("Pilih metode transaksi:"),
        actions: [
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              _navigateToPos(customer, 'CASH');
            },
            child: const Text("TUNAI"),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              _navigateToPos(customer, 'CASHLESS');
            },
            child: const Text("CASHLESS"),
          ),
        ],
      ),
    );
  }

  void _navigateToPos(Map<String, dynamic> customer, String method) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => PosScreen(
          customer: customer,
          paymentMethod: method,
          merchantId: Supabase.instance.client.auth.currentUser!.id,
          affiliatedCommunities: affiliatedCommunities,
        ),
      ),
    ).then((_) {
      if (mounted) _fetchMerchantProfile();
    });
  }

  // --- UI HELPERS ---
  void _showLoadingDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(
        child: Card(
          child: Padding(
            padding: EdgeInsets.all(20.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(),
                SizedBox(height: 15),
                Text("Menghubungkan ke Gateway..."),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showPaymentInstructions(String bankName, String refNum, double amount) {
    String dummyVA = "8805${refNum.replaceAll(RegExp(r'[^0-9]'), '').substring(0, 8)}";
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(30))),
        padding: EdgeInsets.only(left: 24, right: 24, top: 15, bottom: MediaQuery.of(context).padding.bottom + 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(10))),
            const SizedBox(height: 25),
            const Text("Detail Pembayaran VA", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
            const SizedBox(height: 10),
            Text(bankName, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: iapimGreen)),
            const Divider(height: 40),
            const Text("NOMOR VIRTUAL ACCOUNT", style: TextStyle(fontSize: 11, color: Colors.grey, letterSpacing: 1.2)),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(dummyVA, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold, letterSpacing: 1.5, color: Colors.black87)),
                IconButton(onPressed: () {}, icon: const Icon(Icons.copy, size: 20, color: Colors.blue)),
              ],
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text("Total Tagihan", style: TextStyle(color: Colors.grey)),
                Text(currencyFormat.format(amount), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.orange)),
              ],
            ),
            const SizedBox(height: 30),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: iapimGreen, padding: const EdgeInsets.symmetric(vertical: 16), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                onPressed: () => Navigator.pop(context),
                child: const Text("SAYA SUDAH TRANSFER", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              ),
            ),
            const SizedBox(height: 10),
          ],
        ),
      ),
    );
  }

  void _showSuccessDialog(String title, String msg) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        content: Text(msg),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("Mengerti"))],
      ),
    );
  }

  void _showErrorDialog(String title, String msg) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(msg),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("Tutup"))],
      ),
    );
  }

  Future<void> _handleLogout() async {
    await Supabase.instance.client.auth.signOut();
    if (mounted) Navigator.pushReplacementNamed(context, '/login');
  }

  // --- UI BUILDERS ---
  Widget _buildHeaderBg() => Container(
    height: 220,
    decoration: BoxDecoration(
      color: iapimGreen,
      borderRadius: const BorderRadius.only(bottomLeft: Radius.circular(20), bottomRight: Radius.circular(20)),
    ),
  );

  Widget _buildTopBar() => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text("TAPNFC", style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
            Text(
              merchantCategory == 'Public Service' ? "Petugas Layanan Publik" : "Merchant Dashboard", 
              style: const TextStyle(color: Colors.white70, fontSize: 12)
            ),
          ],
        ),
        IconButton(icon: const Icon(Icons.logout, color: Colors.white), onPressed: _handleLogout),
      ],
    ),
  );

  Widget _buildMerchantCommunicationBox() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .05), blurRadius: 15, offset: const Offset(0, 5))],
        border: Border.all(color: iapimLightGreen, width: 1),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 65,
                height: 65,
                decoration: BoxDecoration(
                  color: iapimLightGreen,
                  borderRadius: BorderRadius.circular(15),
                  image: logoUrl != null ? DecorationImage(image: NetworkImage(logoUrl!), fit: BoxFit.cover) : null,
                ),
                child: logoUrl == null ? Icon(Icons.storefront, color: iapimGreen, size: 35) : null,
              ),
              const SizedBox(width: 15),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(merchantDisplayName, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF2E7D32))),
                    Text("Owner: $ownerName", style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
                  ],
                ),
              ),
            ],
          ),
          const Divider(height: 25),
          Row(
            children: [
              Icon(Icons.location_on_outlined, size: 16, color: iapimGreen),
              const SizedBox(width: 8),
              Expanded(child: Text(merchantAddress, style: TextStyle(color: Colors.grey.shade700, fontSize: 12))),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBottomNavBar() => BottomNavigationBar(
    currentIndex: _selectedIndex,
    onTap: (i) {
      if (i == 2) {
        _handleNfcScan();
      } else if (i == 4) {
        Widget targetProfile;
        if (merchantCategory == 'Public Service') {
          targetProfile = const PublicServiceProfileScreen();
        } else {
          targetProfile = const MerchantProfileScreen();
        }
        Navigator.push(
          context, 
          MaterialPageRoute(builder: (context) => targetProfile)
        ).then((_) => _fetchMerchantProfile());
      } else {
        setState(() => _selectedIndex = i);
      }
    },
    type: BottomNavigationBarType.fixed,
    selectedItemColor: iapimGreen,
    unselectedItemColor: Colors.grey,
    items: const [
      BottomNavigationBarItem(icon: Icon(Icons.home_rounded), label: "Beranda"),
      BottomNavigationBarItem(icon: Icon(Icons.history_rounded), label: "Riwayat"),
      BottomNavigationBarItem(icon: SizedBox(height: 24), label: "SCAN NFC"),
      BottomNavigationBarItem(icon: Icon(Icons.message_rounded), label: "Pesan"),
      BottomNavigationBarItem(icon: Icon(Icons.person_rounded), label: "Akun"),
    ],
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          _buildHeaderBg(),
          SafeArea(
            child: Column(
              children: [
                _buildTopBar(),
                Expanded(
                  child: isLoading
                      ? const Center(child: CircularProgressIndicator())
                      : RefreshIndicator(
                          onRefresh: _fetchMerchantProfile,
                          child: SingleChildScrollView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            child: Column(
                              children: [
                                BalanceCard(
                                  primaryColor: iapimGreen,
                                  balance: currentBalance,
                                  revenue: todayRevenue,
                                  onTopUp: _handleTopUp,
                                  onWithdraw: _handleWithdraw,
                                ),
                                const SizedBox(height: 25),
                                MenuGrid(
                                  category: merchantCategory,
                                  merchantId: Supabase.instance.client.auth.currentUser?.id ?? "",
                                  primaryColor: iapimGreen,
                                  lightColor: iapimLightGreen,
                                ),
                                const SizedBox(height: 25),
                                _buildMerchantCommunicationBox(),
                                const SizedBox(height: 100),
                              ],
                            ),
                          ),
                        ),
                ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: _buildBottomNavBar(),
      floatingActionButton: FloatingActionButton(
        elevation: 5,
        backgroundColor: iapimGreen,
        onPressed: _handleNfcScan,
        child: const Icon(Icons.nfc, color: Colors.white, size: 30),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
    );
  }
}