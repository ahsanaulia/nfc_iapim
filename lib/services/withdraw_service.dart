import 'package:supabase_flutter/supabase_flutter.dart';

class WithdrawService {
  final _supabase = Supabase.instance.client;

  Future<Map<String, dynamic>> executeWithdraw({
    required double amount,
    required String bankDetails,
    required String pin,
  }) async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      
      // Memanggil RPC process_merchant_withdrawal_v2
      final response = await _supabase.rpc('process_merchant_withdrawal_v2', params: {
        'p_merchant_id': userId,
        'p_amount': amount,
        'p_bank_info': bankDetails,
        'p_input_pin': pin,
      });

      // Response RPC berbentuk JSON {success: bool, message: string, new_balance: num}
      return {
        'success': response['success'] ?? false,
        'message': response['message'] ?? 'Terjadi kesalahan sistem',
        'new_balance': response['new_balance']
      };
    } catch (e) {
      return {
        'success': false, 
        'message': 'Koneksi gagal: ${e.toString()}'
      };
    }
  }
}