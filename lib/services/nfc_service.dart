import 'package:flutter_nfc_kit/flutter_nfc_kit.dart';
import 'package:flutter/foundation.dart';
import 'dart:async'; // Dibutuhkan untuk penanganan TimeoutException

class NfcService {
  /// Fungsi utama untuk memulai scanning kartu NFC
  static Future<String?> scanCard() async {
    try {
      // 1. Cek apakah perangkat mendukung NFC dan sensor menyala
      var availability = await FlutterNfcKit.nfcAvailability;
      if (availability != NFCAvailability.available) {
        debugPrint("NFC: Sensor tidak tersedia atau tidak aktif.");
        return null;
      }

      // 2. Mulai proses polling (pembacaan) kartu
      // Kita tambahkan .timeout() eksternal sedikit lebih lama dari durasi poll 
      // untuk memastikan sistem Dart menangkap selisih waktunya.
      NFCTag tag = await FlutterNfcKit.poll(
        timeout: const Duration(seconds: 20),
        iosAlertMessage: "Tempelkan kartu...",
      ).timeout(const Duration(seconds: 21));

      // 3. Kembalikan ID kartu dalam format Uppercase (Huruf Kapital)
      return tag.id.toUpperCase();

    } catch (e) {
      // 4. Penanganan Error khusus Timeout (Error 408)
      // Kita filter agar log tidak penuh dengan pesan error merah yang tidak perlu
      String errorMsg = e.toString();
      if (errorMsg.contains("408") || errorMsg.contains("timeout") || e is TimeoutException) {
        debugPrint("NFC: Sesi berakhir (Timeout) - Tidak ada kartu terdeteksi.");
      } else {
        // Jika errornya bukan timeout (misal: hardware bermasalah), tetap tampilkan di log
        debugPrint("NFC Service Error: $e");
      }
      return null;
    } finally {
      // 5. Penting: Selalu matikan sesi NFC setelah selesai (berhasil/gagal/batal)
      // Ini memastikan sensor tidak terus menggantung (hang)
      await FlutterNfcKit.finish();
    }
  }

  /// Fungsi untuk menghentikan scan secara manual (misal saat tombol Batal diklik)
  static Future<void> stopScan() async {
    try {
      await FlutterNfcKit.finish();
      debugPrint("NFC: Sesi dihentikan manual oleh pengguna.");
    } catch (e) {
      debugPrint("NFC Stop Error: $e");
    }
  }
}