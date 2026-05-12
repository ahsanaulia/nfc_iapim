import 'dart:async'; // Tambahkan import ini untuk StreamSubscription
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class BalanceCard extends StatefulWidget {
  final Color primaryColor;
  final double balance; // Ini jadi nilai awal (initial value)
  final double revenue;
  final Function(double amount, String method) onTopUp;
  final VoidCallback onWithdraw;

  const BalanceCard({
    super.key,
    required this.primaryColor,
    required this.balance,
    required this.revenue,
    required this.onTopUp,
    required this.onWithdraw,
  });

  @override
  State<BalanceCard> createState() => _BalanceCardState();
}

class _BalanceCardState extends State<BalanceCard> {
  bool _showBalance = false;
  late double _currentBalance; // Variabel lokal untuk menampung saldo realtime
  StreamSubscription? _balanceSubscription; // Pelatuk untuk menghentikan stream

  final currencyFormat = NumberFormat.currency(
    locale: 'id_ID',
    symbol: '',
    decimalDigits: 0,
  );

  @override
  void initState() {
    super.initState();
    _currentBalance =
        widget.balance; // Set saldo awal dari data yang dilempar parent
    _initRealtimeBalance(); // Aktifkan radar realtime
  }

  // --- LOGIKA REALTIME ---
  void _initRealtimeBalance() {
    final userId = Supabase.instance.client.auth.currentUser?.id;
    if (userId == null) return;

    // 1. Pastikan Realtime di tabel merchants sudah aktif di Dashboard Supabase
    // 2. Gunakan stream tanpa .eq dulu untuk ngetes apakah datanya lewat
    _balanceSubscription = Supabase.instance.client
        .from('merchants')
        .stream(primaryKey: ['id'])
        .listen((List<Map<String, dynamic>> data) {
          if (data.isNotEmpty && mounted) {
            // Cari data yang ID-nya cocok dengan userId kita
            try {
              final myData = data.firstWhere(
                (element) => element['id'] == userId,
              );
              setState(() {
                _currentBalance = double.parse(myData['balance'].toString());
                debugPrint(
                  "REALTIME UPDATE: Saldo jadi $_currentBalance",
                ); // Debugging
              });
            } catch (e) {
              debugPrint("ID Merchant tidak ditemukan di stream data");
            }
          }
        });
  }

  @override
  void dispose() {
    // WAJIB: Hentikan stream saat widget dihapus agar tidak boros memori
    _balanceSubscription?.cancel();
    super.dispose();
  }

  // --- 1. PILIH METODE PEMBAYARAN ---
  void _showPaymentMethodPicker() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
      ),
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.only(bottom: 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Padding(
                padding: EdgeInsets.all(20.0),
                child: Text(
                  "Metode Top Up",
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                ),
              ),
              ListTile(
                leading: const Icon(Icons.flash_on, color: Colors.orange),
                title: const Text("Otomatis (QRIS / E-Wallet)"),
                subtitle: const Text("Instan via Midtrans"),
                onTap: () {
                  Navigator.pop(context);
                  _showAmountInputDialog("MIDTRANS_QRIS");
                },
              ),
              ListTile(
                leading: const Icon(
                  Icons.account_balance_rounded,
                  color: Colors.blue,
                ),
                title: const Text("Virtual Account (VA)"),
                subtitle: const Text("Pilih Bank (Mandiri, BRI, dll)"),
                onTap: () {
                  Navigator.pop(context);
                  _showBankPicker("VA");
                },
              ),
              const SizedBox(height: 10),
            ],
          ),
        ),
      ),
    );
  }

  // --- 2. PILIH BANK ---
  void _showBankPicker(String methodPrefix) async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(child: CircularProgressIndicator()),
    );

    try {
      final List<dynamic> banks = await Supabase.instance.client
          .from('banks')
          .select()
          .eq('is_active', true)
          .order('bank_name');

      if (!mounted) return;
      Navigator.pop(context);

      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
        ),
        builder: (context) => Container(
          padding: EdgeInsets.only(
            top: 20,
            bottom: MediaQuery.of(context).padding.bottom + 10,
          ),
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.7,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                "Pilih Bank Transfer",
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              const Divider(height: 30),
              Expanded(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: banks.length,
                  itemBuilder: (context, index) {
                    final bank = banks[index];
                    return ListTile(
                      leading: const Icon(
                        Icons.account_balance,
                        color: Colors.blueGrey,
                      ),
                      title: Text(bank['bank_name']),
                      trailing: const Icon(Icons.chevron_right, size: 16),
                      onTap: () {
                        Navigator.pop(context);
                        _showAmountInputDialog(
                          "$methodPrefix - ${bank['bank_name']}",
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      );
    } catch (e) {
      if (mounted) Navigator.pop(context);
      _showAmountInputDialog(methodPrefix);
    }
  }

  // --- 3. INPUT NOMINAL ---
  void _showAmountInputDialog(String fullMethodName) {
    final TextEditingController controller = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          "Top Up $fullMethodName",
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              "Masukkan nominal top up (Min. Rp 10.000)",
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
            const SizedBox(height: 15),
            TextField(
              controller: controller,
              autofocus: true,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                prefixText: "Rp ",
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text("Batal"),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: widget.primaryColor,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            onPressed: () {
              double? amount = double.tryParse(
                controller.text.replaceAll('.', ''),
              );
              if (amount != null && amount >= 10000) {
                Navigator.pop(ctx);
                widget.onTopUp(amount, fullMethodName);
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text("Minimal Rp 10.000")),
                );
              }
            },
            child: const Text("Lanjut", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _showWalletActions(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          "Dompet Merchant",
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildActionItem(
              icon: Icons.add_card_rounded,
              title: "Tambah Saldo",
              subtitle: "Top up otomatis / VA",
              onTap: () {
                Navigator.pop(context);
                _showPaymentMethodPicker();
              },
            ),
            const Divider(),
            _buildActionItem(
              icon: Icons.account_balance_rounded,
              title: "Tarik Saldo",
              subtitle: "Withdraw ke rekening bank",
              onTap: () {
                Navigator.pop(context);
                widget.onWithdraw();
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionItem({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: widget.primaryColor.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: widget.primaryColor),
      ),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
      subtitle: Text(subtitle, style: const TextStyle(fontSize: 12)),
      onTap: onTap,
      contentPadding: EdgeInsets.zero,
    );
  }

  @override
  Widget build(BuildContext context) {
    // Menggunakan _currentBalance hasil stream, bukan lagi widget.balance statis
    String formattedBalance = currencyFormat.format(_currentBalance).trim();
    String formattedRevenue = currencyFormat.format(widget.revenue).trim();

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              InkWell(
                onTap: () => _showWalletActions(context),
                child: Row(
                  children: [
                    Icon(
                      Icons.account_balance_wallet_rounded,
                      color: widget.primaryColor,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      "SALDO TERSEDIA",
                      style: TextStyle(
                        color: Colors.grey.shade600,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.1,
                      ),
                    ),
                    const Icon(
                      Icons.arrow_drop_down,
                      size: 16,
                      color: Colors.grey,
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: () => setState(() => _showBalance = !_showBalance),
                icon: Icon(
                  _showBalance
                      ? Icons.visibility_rounded
                      : Icons.visibility_off_rounded,
                  color: Colors.grey.shade400,
                  size: 20,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              const Text(
                "Rp",
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Colors.black54,
                ),
              ),
              const SizedBox(width: 4),
              Text(
                _showBalance ? formattedBalance : "••••••••",
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
            ],
          ),
          const Divider(height: 24),
          Row(
            children: [
              const Icon(Icons.insights_rounded, color: Colors.green, size: 14),
              const SizedBox(width: 4),
              Text(
                "Pendapatan Hari Ini: Rp $formattedRevenue",
                style: TextStyle(color: Colors.grey.shade500, fontSize: 11),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
