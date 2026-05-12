
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter/foundation.dart';

class BalanceService {
  final _supabase = Supabase.instance.client;

  // Fungsi Transaksi (Sudah ada di kode bos)
  Future<Map<String, dynamic>> executeTransaction({
    required String customerId,
    required String merchantId,
    required String paymentMethod,
    required String category,
    required String community,
    required double totalOriginal,
    required double totalDiscount,
    required double totalFinal,
    required List<Map<String, dynamic>> items,
  }) async {
    try {
      final String transactionId = await _supabase.rpc(
        'process_comprehensive_transaction', 
        params: {
          'p_customer_id': customerId,
          'p_merchant_id': merchantId,
          'p_total_original': totalOriginal,
          'p_total_discount': totalDiscount,
          'p_total_final': totalFinal,
          'p_payment_method': paymentMethod,
          'p_transaction_category': category,
          'p_customer_community': community,
          'p_items': items,
        }
      );
      return {'success': true, 'transaction_id': transactionId};
    } on PostgrestException catch (e) {
      return {'success': false, 'message': e.message};
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  // --- TAMBAHKAN FUNGSI INI UNTUK SINKRON DENGAN TABEL merchant_deposits ---
  Future<Map<String, dynamic>> createDepositRequest({
  required String merchantId,
  required double amount,
  required String method,
}) async {
  try {
    // Kita tambahkan reference_number agar lebih profesional
    final String refNum = "DEP-${DateTime.now().millisecondsSinceEpoch}";
    
    final response = await _supabase.from('merchant_deposits').insert({
      'merchant_id': merchantId,
      'amount': amount,
      'payment_method': method,
      'status': 'pending',
      'reference_number': refNum, // Tambahkan ini
    }).select().single();

    return {'success': true, 'data': response};
  } on PostgrestException catch (e) {
    // Log error ke console untuk kita debug, tapi kembalikan pesan rapi ke user
    debugPrint("Database Error: ${e.message} - ${e.details}");
    return {'success': false, 'message': "Gagal terhubung ke server (RLS/Constraint Error)"};
  } catch (e) {
    return {'success': false, 'message': "Terjadi kesalahan sistem."};
  }
}
}