import 'package:flutter/material.dart';
import '../services/nfc_service.dart';

class NfcTapModal extends StatelessWidget {
  final Color primaryColor;

  const NfcTapModal({super.key, required this.primaryColor});

  @override
  Widget build(BuildContext context) {
    // Mengambil padding bawah sistem (area navigasi HP)
    final bottomPadding = MediaQuery.of(context).padding.bottom;

    return Container(
      padding: EdgeInsets.fromLTRB(30, 20, 30, bottomPadding > 0 ? bottomPadding : 20),
      // Kita hilangkan height kaku 350 agar lebih fleksibel terhadap isi
      width: double.infinity,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min, // Membuat modal pas dengan isinya
        children: [
          // Handle Bar (Garis kecil di atas modal)
          Container(
            width: 50,
            height: 5,
            decoration: BoxDecoration(
              color: Colors.grey[300],
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          const SizedBox(height: 25),
          
          // Judul
          Text(
            "Ready to Scan",
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: primaryColor,
            ),
          ),
          const SizedBox(height: 30),
          
          // Icon Animasi/Static
          // Menambahkan sedikit efek visual pada icon
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: primaryColor.withValues(alpha: .05),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.contactless_rounded,
              size: 70,
              color: primaryColor,
            ),
          ),
          const SizedBox(height: 25),
          
          // Instruksi
          const Text(
            "Twmpelkan NFC dekat sensor belakang HP untuk membaca kartu.",
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey, fontSize: 14, height: 1.4),
          ),
          
          const SizedBox(height: 35), 
          
          // Tombol Batal dengan Padding yang Aman
          SizedBox(
            width: double.infinity,
            height: 50, // Memberi tinggi tombol yang lebih mantap diklik
            child: TextButton(
              onPressed: () {
                NfcService.stopScan();
                Navigator.pop(context);
              },
              style: TextButton.styleFrom(
                foregroundColor: Colors.redAccent,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text(
                "Cancel Scan",
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ),
          ),
          // Tambahan ruang napas jika navigasi HP sangat tipis
          if (bottomPadding == 0) const SizedBox(height: 10),
        ],
      ),
    );
  }
}