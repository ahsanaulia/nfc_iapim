class AppConstants {
  static const String supabaseUrl = 'https://ckngnwxzkstacwjrwxfr.supabase.co';
  static const String supabaseAnonKey = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImNrbmdud3h6a3N0YWN3anJ3eGZyIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzMyNDY5OTUsImV4cCI6MjA4ODgyMjk5NX0.73Q_vLWiZXUxsU2HFiDcvUNLVdsrJkjnjw2uk0LnCZE'; 
}

class DepositMethod {
  static const String midtrans = 'MIDTRANS';
  static const String mandiriVA = 'MANDIRI_VA';
  static const String kopraXls = 'KOPRA_XLS';
  static const String manualBank = 'MANUAL_BANK';

  // Tambahkan mapping untuk label Dropdown
  static const Map<String, String> labels = {
    midtrans: 'Midtrans (QRIS/Gopay/VA)',
    mandiriVA: 'Mandiri Virtual Account',
    kopraXls: 'Kopra Mandiri Portal',
    manualBank: 'Transfer Bank Manual',
  };
}