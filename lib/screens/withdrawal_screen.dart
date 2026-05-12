import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/withdraw_service.dart';

class WithdrawalScreen extends StatefulWidget {
  final double currentBalance;
  final Map<String, dynamic> merchantData;

  const WithdrawalScreen({
    super.key, 
    required this.currentBalance, 
    required this.merchantData
  });

  @override
  State<WithdrawalScreen> createState() => _WithdrawalScreenState();
}

class _WithdrawalScreenState extends State<WithdrawalScreen> {
  final _amountController = TextEditingController();
  final _pinController = TextEditingController();
  final _withdrawService = WithdrawService();
  final _formatter = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);
  
  int? selectedBankIndex; // 1 untuk Rekening 1, 2 untuk Rekening 2
  bool isLoading = false;
  final Color iapimGreen = const Color(0xFF1B5E20);
  

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text("Tarik Dana", style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Info Saldo
            _buildBalanceCard(),
            const SizedBox(height: 25),

            const Text("Pilih Rekening Tujuan", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 12),
            
            // Pilihan Rekening 1
            if (widget.merchantData['bank_name_1'] != null)
              _buildBankOption(1, widget.merchantData['bank_name_1'], widget.merchantData['account_number_1'], widget.merchantData['account_holder_1']),
            
            // Pilihan Rekening 2
            if (widget.merchantData['bank_name_2'] != null)
              _buildBankOption(2, widget.merchantData['bank_name_2'], widget.merchantData['account_number_2'], widget.merchantData['account_holder_2']),

            const SizedBox(height: 25),
            const Text("Nominal Penarikan", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 12),
            
            TextField(
              controller: _amountController,
              keyboardType: TextInputType.number,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.payments_outlined),
                hintText: "Contoh: 100000",
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: iapimGreen, width: 2)),
                // Helper untuk info saldo
                helperText: "Maksimal tarik: ${_formatter.format(widget.currentBalance)}",
              ),
              onChanged: (val) => setState(() {}),
            ),
          ],
        ),
      ),
      bottomNavigationBar: _buildBottomButton(),
    );
  }

  Widget _buildBalanceCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: iapimGreen,
        borderRadius: BorderRadius.circular(16),
        image: DecorationImage(
          image: const NetworkImage('https://www.transparenttextures.com/patterns/cubes.png'),
          opacity: 0.1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text("Saldo Aktif", style: TextStyle(color: Colors.white70, fontSize: 14)),
          const SizedBox(height: 4),
          Text(_formatter.format(widget.currentBalance), style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  Widget _buildBankOption(int index, String bank, String acc, String holder) {
    bool isSelected = selectedBankIndex == index;
    return GestureDetector(
      onTap: () => setState(() => selectedBankIndex = index),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: isSelected ? iapimGreen : Colors.grey.shade200, width: 2),
          color: isSelected ? iapimGreen.withValues(alpha:0.05) : Colors.white,
        ),
        child: Row(
          children: [
            Icon(Icons.account_balance, color: isSelected ? iapimGreen : Colors.grey),
            const SizedBox(width: 15),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(bank, style: const TextStyle(fontWeight: FontWeight.bold)),
                  Text("$acc a/n $holder", style: TextStyle(color: Colors.grey.shade600, fontSize: 13)),
                ],
              ),
            ),
            if (isSelected) Icon(Icons.check_circle, color: iapimGreen)
          ],
        ),
      ),
    );
  }

  Widget _buildBottomButton() {
    double inputAmount = double.tryParse(_amountController.text) ?? 0;
    bool isReady = selectedBankIndex != null && inputAmount > 0 && inputAmount <= widget.currentBalance;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: SizedBox(
          width: double.infinity,
          height: 55,
          child: ElevatedButton(
            onPressed: isReady ? _showPinDialog : null,
            style: ElevatedButton.styleFrom(
              backgroundColor: iapimGreen,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              disabledBackgroundColor: Colors.grey.shade300,
            ),
            child: const Text("LANJUTKAN", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
          ),
        ),
      ),
    );
  }

  void _showPinDialog() {
    _pinController.clear();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Masukkan PIN"),
        content: TextField(
          controller: _pinController,
          obscureText: true,
          maxLength: 6,
          keyboardType: TextInputType.number,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 24, letterSpacing: 10),
          decoration: const InputDecoration(hintText: "••••••", counterText: ""),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Batal")),
          ElevatedButton(onPressed: _handleWithdrawSubmit, child: const Text("Tarik Dana")),
        ],
      ),
    );
  }

  void _handleWithdrawSubmit() async {
    Navigator.pop(context); // Tutup dialog PIN
    setState(() => isLoading = true);

    String bankDetails = selectedBankIndex == 1 
      ? "${widget.merchantData['bank_name_1']} - ${widget.merchantData['account_number_1']} (a/n ${widget.merchantData['account_holder_1']})"
      : "${widget.merchantData['bank_name_2']} - ${widget.merchantData['account_number_2']} (a/n ${widget.merchantData['account_holder_2']})";

    final result = await _withdrawService.executeWithdraw(
      amount: double.parse(_amountController.text),
      bankDetails: bankDetails,
      pin: _pinController.text,
    );

    setState(() => isLoading = false);

    if (result['success']) {
      _showSuccessSheet();
    } else {
      _showErrorSnackBar(result['message']);
    }
  }

  void _showSuccessSheet() {
    showModalBottomSheet(
      context: context,
      isDismissible: false,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(25))),
      builder: (context) => Padding(
        padding: const EdgeInsets.all(30),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.check_circle, color: Colors.green, size: 80),
            const SizedBox(height: 20),
            const Text("Penarikan Berhasil Diajukan", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            const Text("Dana Anda akan diproses maksimal 1x24 jam.", textAlign: TextAlign.center),
            const SizedBox(height: 30),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  Navigator.pop(context); // Tutup sheet
                  Navigator.pop(context, true); // Kembali ke dashboard dengan nilai true (trigger refresh)
                },
                child: const Text("KEMBALI KE BERANDA"),
              ),
            )
          ],
        ),
      ),
    );
  }

  void _showErrorSnackBar(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg), backgroundColor: Colors.red));
  }
}