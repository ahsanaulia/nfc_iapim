import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

class MerchantProfileScreen extends StatefulWidget {
  const MerchantProfileScreen({super.key});

  @override
  State<MerchantProfileScreen> createState() => _MerchantProfileScreenState();
}

class _MerchantProfileScreenState extends State<MerchantProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final MapController _mapController = MapController();
  bool _isLoading = true;
  bool _isUploading = false;
  bool _obscurePin = true; // State untuk kontrol mata PIN

  // State Data
  LatLng _currentPos = const LatLng(-5.1247, 119.4426);
  String? _logoUrl;

  // Controllers Profil Dasar
  final _nameController = TextEditingController();
  final _merchantNameController = TextEditingController();
  final _ktpController = TextEditingController();
  final _npwpController = TextEditingController();
  final _addressController = TextEditingController();
  final _pinController = TextEditingController();
  String? _selectedCategory;

  // Controllers Bank 1
  final _bankName1Controller = TextEditingController();
  final _accountNumber1Controller = TextEditingController();
  final _accountHolder1Controller = TextEditingController();

  // Controllers Bank 2
  final _bankName2Controller = TextEditingController();
  final _accountNumber2Controller = TextEditingController();
  final _accountHolder2Controller = TextEditingController();

  final List<String> _categories = [
    'Product',
    'Service',
    'Rent',
    'Billing',
    'Public Service',
  ];

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  @override
  void dispose() {
    // Membersihkan semua controller saat widget dihapus
    _nameController.dispose();
    _merchantNameController.dispose();
    _ktpController.dispose();
    _npwpController.dispose();
    _addressController.dispose();
    _pinController.dispose();
    _bankName1Controller.dispose();
    _accountNumber1Controller.dispose();
    _accountHolder1Controller.dispose();
    _bankName2Controller.dispose();
    _accountNumber2Controller.dispose();
    _accountHolder2Controller.dispose();
    _mapController.dispose(); 
    super.dispose();
  }

  Future<void> _loadProfile() async {
    try {
      final user = Supabase.instance.client.auth.currentUser;
      if (user == null) return;

      final data = await Supabase.instance.client
          .from('merchants')
          .select()
          .eq('id', user.id)
          .single();

      setState(() {
        _nameController.text = data['full_name'] ?? '';
        _merchantNameController.text = data['merchant_name'] ?? '';
        _pinController.text = data['pin'] ?? '123456'; 
        _ktpController.text = data['ktp_number'] ?? '';
        _npwpController.text = data['npwp_number'] ?? '';
        _addressController.text = data['address'] ?? '';
        _selectedCategory = data['category'];
        _logoUrl = data['logo_url'];

        

        _bankName1Controller.text = data['bank_name_1'] ?? '';
        _accountNumber1Controller.text = data['account_number_1'] ?? '';
        _accountHolder1Controller.text = data['account_holder_1'] ?? '';

        _bankName2Controller.text = data['bank_name_2'] ?? '';
        _accountNumber2Controller.text = data['account_number_2'] ?? '';
        _accountHolder2Controller.text = data['account_holder_2'] ?? '';

        if (data['latitude'] != null && data['longitude'] != null) {
          _currentPos = LatLng(data['latitude'], data['longitude']);
          WidgetsBinding.instance.addPostFrameCallback((_) {
            _mapController.move(_currentPos, 15.0);
          });
        } else {
          _getCurrentGPSLocation();
        }
        _isLoading = false;
      });
    } catch (e) {
      debugPrint("Load Error: $e");
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _pickAndUploadLogo() async {
    final picker = ImagePicker();
    final XFile? image = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 500,
      imageQuality: 80,
    );

    if (image == null) return;
    setState(() => _isUploading = true);

    try {
      final user = Supabase.instance.client.auth.currentUser;
      final fileBytes = await image.readAsBytes();
      final String fileName = '${user!.id}_${DateTime.now().millisecondsSinceEpoch}.jpg';
      final String path = 'logos/$fileName';

      await Supabase.instance.client.storage
          .from('merchant_info')
          .uploadBinary(
            path,
            fileBytes,
            fileOptions: const FileOptions(upsert: true),
          );

      final String publicUrl = Supabase.instance.client.storage
          .from('merchant_info')
          .getPublicUrl(path);

      setState(() {
        _logoUrl = publicUrl;
        _isUploading = false;
      });
      
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("✅ Logo siap! Klik SIMPAN untuk memperbarui.")),
      );
    } catch (e) {
      setState(() => _isUploading = false);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Gagal upload: $e")));
    }
  }

  Future<void> _getCurrentGPSLocation() async {
    try {
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) return;
      }
      Position position = await Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.high);
      final newLatLng = LatLng(position.latitude, position.longitude);
      setState(() => _currentPos = newLatLng);
      _mapController.move(newLatLng, 15.0);
    } catch (e) {
      debugPrint("GPS Error: $e");
    }
  }

  Future<void> _updateProfile() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _isLoading = true);

    try {
      final user = Supabase.instance.client.auth.currentUser;
      if (user == null) return;

      await Supabase.instance.client
          .from('merchants')
          .update({
            'full_name': _nameController.text.trim(),
            'merchant_name': _merchantNameController.text.trim(),
            'pin': _pinController.text.trim(),
            'ktp_number': _ktpController.text.trim(),
            'npwp_number': _npwpController.text.trim(),
            'address': _addressController.text.trim(),
            'category': _selectedCategory,
            'latitude': _currentPos.latitude,
            'longitude': _currentPos.longitude,
            'logo_url': _logoUrl,
            'bank_name_1': _bankName1Controller.text.trim(),
            'account_number_1': _accountNumber1Controller.text.trim(),
            'account_holder_1': _accountHolder1Controller.text.trim(),
            'bank_name_2': _bankName2Controller.text.trim(),
            'account_number_2': _accountNumber2Controller.text.trim(),
            'account_holder_2': _accountHolder2Controller.text.trim(),
          })
          .eq('id', user.id);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('✅ Profil berhasil diperbarui!')));
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('❌ Error: $e')));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Profil Merchant"),
        backgroundColor: const Color(0xFF1B5E20),
        foregroundColor: Colors.white,
        actions: [
          if (!_isLoading)
            IconButton(
              onPressed: _updateProfile,
              icon: const Icon(Icons.check_circle, size: 28),
            ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Form(
                key: _formKey,
                child: Column(
                  children: [
                    _buildLogoPicker(),
                    const SizedBox(height: 25),
                    _buildSectionTitle("Informasi Bisnis"),
                    _buildTextField(_nameController, "Nama Lengkap Pemilik", Icons.person),
                    _buildTextField(_merchantNameController, "Nama Toko / Bisnis", Icons.store_mall_directory),
                    _buildPinField(), // Widget PIN dengan fitur mata
                    _buildCategoryDropdown(),
                    _buildTextField(_addressController, "Alamat Operasional", Icons.location_on, maxLines: 2),
                    
                    const SizedBox(height: 10),
                    _buildSectionTitle("Rekening Bank"),
                    _buildBankExpansionTile(
                      title: "Rekening Utama (Bank 1)",
                      bankCtrl: _bankName1Controller,
                      accCtrl: _accountNumber1Controller,
                      holderCtrl: _accountHolder1Controller,
                      isMandatory: true,
                    ),
                    const SizedBox(height: 10),
                    _buildBankExpansionTile(
                      title: "Rekening Cadangan (Bank 2)",
                      bankCtrl: _bankName2Controller,
                      accCtrl: _accountNumber2Controller,
                      holderCtrl: _accountHolder2Controller,
                      isMandatory: false,
                    ),

                    const SizedBox(height: 20),
                    _buildSectionTitle("Lokasi Merchant"),
                    _buildLocationInfo(),
                    const SizedBox(height: 15),
                    _buildMap(),
                    const SizedBox(height: 30),
                  ],
                ),
              ),
            ),
    );
  }

  // --- UI HELPERS ---

  Widget _buildPinField() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 15),
      child: TextFormField(
        controller: _pinController,
        keyboardType: TextInputType.number,
        obscureText: _obscurePin, // Kontrol tampilkan/sembunyikan
        maxLength: 6,
        style: const TextStyle(letterSpacing: 8, fontWeight: FontWeight.bold),
        inputFormatters: [
          FilteringTextInputFormatter.digitsOnly,
          LengthLimitingTextInputFormatter(6),
        ],
        validator: (value) => (value == null || value.length != 6) ? 'PIN wajib 6 digit' : null,
        decoration: InputDecoration(
          labelText: "PIN TRANSAKSI (6 Digit)",
          prefixIcon: const Icon(Icons.lock_outline, color: Colors.orange),
          suffixIcon: IconButton(
            icon: Icon(_obscurePin ? Icons.visibility : Icons.visibility_off),
            onPressed: () => setState(() => _obscurePin = !_obscurePin),
          ),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
          filled: true,
          fillColor: Colors.white,
          counterText: "",
          helperText: "Penting untuk konfirmasi pembayaran",
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 15, top: 10),
        child: Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF1B5E20))),
      ),
    );
  }

  Widget _buildLogoPicker() {
    return Center(
      child: Stack(
        children: [
          CircleAvatar(
            radius: 55,
            backgroundColor: Colors.green.shade100,
            backgroundImage: _logoUrl != null ? NetworkImage(_logoUrl!) : null,
            child: _logoUrl == null ? const Icon(Icons.store, size: 50, color: Colors.green) : null,
          ),
          if (_isUploading) const Positioned.fill(child: CircularProgressIndicator(strokeWidth: 3)),
          Positioned(
            bottom: 0,
            right: 0,
            child: GestureDetector(
              onTap: _pickAndUploadLogo,
              child: const CircleAvatar(
                radius: 18,
                backgroundColor: Color(0xFF1B5E20),
                child: Icon(Icons.camera_alt, color: Colors.white, size: 16),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBankExpansionTile({
    required String title,
    required TextEditingController bankCtrl,
    required TextEditingController accCtrl,
    required TextEditingController holderCtrl,
    bool isMandatory = false,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: ExpansionTile(
        leading: Icon(Icons.account_balance, color: isMandatory ? Colors.green : Colors.grey),
        title: Text(title, style: TextStyle(fontWeight: isMandatory ? FontWeight.bold : FontWeight.normal)),
        children: [
          Padding(
            padding: const EdgeInsets.all(15),
            child: Column(
              children: [
                _buildTextField(bankCtrl, "Nama Bank", Icons.account_balance_wallet, isRequired: isMandatory),
                _buildTextField(accCtrl, "Nomor Rekening", Icons.numbers, isRequired: isMandatory),
                _buildTextField(holderCtrl, "Nama Pemilik Rekening", Icons.badge, isRequired: isMandatory),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTextField(TextEditingController ctrl, String label, IconData icon, {int maxLines = 1, bool isRequired = true}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 15),
      child: TextFormField(
        controller: ctrl,
        maxLines: maxLines,
        validator: (value) => (isRequired && (value == null || value.trim().isEmpty)) ? '$label wajib diisi' : null,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
          filled: true,
          fillColor: Colors.white,
        ),
      ),
    );
  }

  Widget _buildCategoryDropdown() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 15),
      child: DropdownButtonFormField<String>(
        initialValue: _categories.contains(_selectedCategory) ? _selectedCategory : null,
        hint: const Text("Pilih Kategori Bisnis"),
        validator: (value) => value == null ? "Pilih kategori bisnis" : null,
        items: _categories.map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
        onChanged: (v) => setState(() => _selectedCategory = v),
        decoration: InputDecoration(
          labelText: "Kategori Bisnis",
          prefixIcon: const Icon(Icons.category),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
          filled: true,
          fillColor: Colors.white,
        ),
      ),
    );
  }

  Widget _buildLocationInfo() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.green.shade50,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.green.shade200),
      ),
      child: Row(
        children: [
          const Icon(Icons.map, color: Colors.green),
          const SizedBox(width: 10),
          Expanded(child: Text("Lat: ${_currentPos.latitude.toStringAsFixed(6)}, Long: ${_currentPos.longitude.toStringAsFixed(6)}", style: const TextStyle(fontWeight: FontWeight.bold))),
        ],
      ),
    );
  }

  Widget _buildMap() {
    return SizedBox(
      height: 300,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(15),
        child: Stack(
          children: [
            FlutterMap(
              mapController: _mapController,
              options: MapOptions(
                initialCenter: _currentPos,
                initialZoom: 15.0,
                onLongPress: (tapPos, point) {
                  HapticFeedback.mediumImpact();
                  setState(() => _currentPos = point);
                  _mapController.move(point, _mapController.camera.zoom);
                },
              ),
              children: [
                TileLayer(urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png', userAgentPackageName: 'com.iapim.nfc.app'),
                MarkerLayer(markers: [Marker(point: _currentPos, width: 50, height: 50, child: const Icon(Icons.location_on, color: Colors.red, size: 45))]),
              ],
            ),
            Positioned(
              right: 10,
              bottom: 10,
              child: FloatingActionButton.small(
                heroTag: "btn_gps",
                backgroundColor: Colors.white,
                onPressed: _getCurrentGPSLocation,
                child: const Icon(Icons.my_location, color: Colors.green),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
