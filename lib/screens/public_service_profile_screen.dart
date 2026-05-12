
// import 'package:flutter/material.dart';
// import 'package:supabase_flutter/supabase_flutter.dart';
// import 'package:flutter_map/flutter_map.dart';
// import 'package:geolocator/geolocator.dart';
// import 'package:latlong2/latlong.dart';
// import 'package:flutter/services.dart';
// import 'package:image_picker/image_picker.dart';

// class MerchantProfileScreen extends StatefulWidget {
//   const MerchantProfileScreen({super.key});

//   @override
//   State<MerchantProfileScreen> createState() => _MerchantProfileScreenState();
// }

// class _MerchantProfileScreenState extends State<MerchantProfileScreen> {
//   final _formKey = GlobalKey<FormState>();
//   final MapController _mapController = MapController();
//   final _supabase = Supabase.instance.client;
  
//   bool _isLoading = true;
//   bool _isUploading = false;
//   bool _obscurePin = true;

//   LatLng _currentPos = const LatLng(-5.1247, 119.4426);
//   String? _logoUrl;

//   String? _selectedProvinceId;
//   String? _selectedRegencyId;
//   String? _selectedDistrictId;
//   List<Map<String, dynamic>> _provinces = [];
//   List<Map<String, dynamic>> _regencies = [];
//   List<Map<String, dynamic>> _districts = [];

//   String? _selectedTypeTariffId;
//   List<Map<String, dynamic>> _typeTariffs = [];
//   final _workAreaController = TextEditingController();

//   final _nameController = TextEditingController();
//   final _merchantNameController = TextEditingController();
//   final _ktpController = TextEditingController();
//   final _npwpController = TextEditingController();
//   final _addressController = TextEditingController();
//   final _pinController = TextEditingController();
//   String? _selectedCategory;

//   final _bankName1Controller = TextEditingController();
//   final _accountNumber1Controller = TextEditingController();
//   final _accountHolder1Controller = TextEditingController();
//   final _bankName2Controller = TextEditingController();
//   final _accountNumber2Controller = TextEditingController();
//   final _accountHolder2Controller = TextEditingController();

//   final List<String> _categories = ['Product', 'Service', 'Rent', 'Billing', 'Public Service'];

//   @override
//   void initState() {
//     super.initState();
//     _loadInitialData();
//   }

//   Future<void> _loadInitialData() async {
//     await _loadProvinces();
//     await _loadTypeTariffs();
//     await _loadProfile();
//   }

//   @override
//   void dispose() {
//     _nameController.dispose();
//     _merchantNameController.dispose();
//     _ktpController.dispose();
//     _npwpController.dispose();
//     _addressController.dispose();
//     _pinController.dispose();
//     _bankName1Controller.dispose();
//     _accountNumber1Controller.dispose();
//     _accountHolder1Controller.dispose();
//     _bankName2Controller.dispose();
//     _accountNumber2Controller.dispose();
//     _accountHolder2Controller.dispose();
//     _workAreaController.dispose();
//     _mapController.dispose();
//     super.dispose();
//   }

//   // --- DATABASE LOADERS ---
//   Future<void> _loadProvinces() async {
//     try {
//       final data = await _supabase.from('reg_provinces').select().order('name');
//       setState(() => _provinces = List<Map<String, dynamic>>.from(data));
//     } catch (e) { debugPrint("Prov Error: $e"); }
//   }

//   Future<void> _loadRegencies(String provId) async {
//     try {
//       final data = await _supabase.from('reg_regencies').select().eq('province_id', provId).order('name');
//       setState(() {
//         _regencies = List<Map<String, dynamic>>.from(data);
//         _districts = [];
//       });
//     } catch (e) { debugPrint("Reg Error: $e"); }
//   }

//   Future<void> _loadDistricts(String regId) async {
//     try {
//       final data = await _supabase.from('reg_districts').select().eq('regency_id', regId).order('name');
//       setState(() => _districts = List<Map<String, dynamic>>.from(data));
//     } catch (e) { debugPrint("Dist Error: $e"); }
//   }

//   Future<void> _loadTypeTariffs() async {
//     try {
//       final data = await _supabase.from('type_tariffs').select().order('name');
//       setState(() => _typeTariffs = List<Map<String, dynamic>>.from(data));
//     } catch (e) { debugPrint("Type Error: $e"); }
//   }

//   Future<void> _loadProfile() async {
//     try {
//       final user = _supabase.auth.currentUser;
//       if (user == null) return;
//       final data = await _supabase.from('merchants').select().eq('id', user.id).single();

//       setState(() {
//         _nameController.text = data['full_name'] ?? '';
//         _merchantNameController.text = data['merchant_name'] ?? '';
//         _pinController.text = data['pin'] ?? '123456';
//         _ktpController.text = data['ktp_number'] ?? '';
//         _npwpController.text = data['npwp_number'] ?? '';
//         _addressController.text = data['address'] ?? '';
//         _selectedCategory = data['category'];
//         _logoUrl = data['logo_url'];
//         _selectedProvinceId = data['work_province_id'];
//         _selectedRegencyId = data['work_regency_id'];
//         _selectedDistrictId = data['work_district_id'];
//         _selectedTypeTariffId = data['type_tariff_id'];
//         _workAreaController.text = data['work_area'] ?? '';
//         _bankName1Controller.text = data['bank_name_1'] ?? '';
//         _accountNumber1Controller.text = data['account_number_1'] ?? '';
//         _accountHolder1Controller.text = data['account_holder_1'] ?? '';
//         _bankName2Controller.text = data['bank_name_2'] ?? '';
//         _accountNumber2Controller.text = data['account_number_2'] ?? '';
//         _accountHolder2Controller.text = data['account_holder_2'] ?? '';

//         if (data['latitude'] != null && data['longitude'] != null) {
//           _currentPos = LatLng(data['latitude'], data['longitude']);
//           WidgetsBinding.instance.addPostFrameCallback((_) {
//            _mapController.move(_currentPos, 15.0);
//           });
//         } else {
//           _getCurrentGPSLocation();
//         }
//       });

//       if (_selectedProvinceId != null) await _loadRegencies(_selectedProvinceId!);
//       if (_selectedRegencyId != null) await _loadDistricts(_selectedRegencyId!);
      
//       setState(() => _isLoading = false);
//     } catch (e) {
//       if (mounted) setState(() => _isLoading = false);
//     }
//   }

//   Future<void> _updateProfile() async {
//     if (!_formKey.currentState!.validate()) return;
//     setState(() => _isLoading = true);
//     try {
//       final user = _supabase.auth.currentUser;
//       await _supabase.from('merchants').update({
//         'full_name': _nameController.text.trim(),
//         'merchant_name': _merchantNameController.text.trim(),
//         'pin': _pinController.text.trim(),
//         'ktp_number': _ktpController.text.trim(),
//         'npwp_number': _npwpController.text.trim(),
//         'address': _addressController.text.trim(),
//         'category': _selectedCategory,
//         'latitude': _currentPos.latitude,
//         'longitude': _currentPos.longitude,
//         'logo_url': _logoUrl,
//         'work_province_id': _selectedProvinceId,
//         'work_regency_id': _selectedRegencyId,
//         'work_district_id': _selectedDistrictId,
//         'type_tariff_id': _selectedCategory == 'Public Service' ? _selectedTypeTariffId : null,
//         'work_area': _selectedCategory == 'Public Service' ? _workAreaController.text.trim() : null,
//         'bank_name_1': _bankName1Controller.text.trim(),
//         'account_number_1': _accountNumber1Controller.text.trim(),
//         'account_holder_1': _accountHolder1Controller.text.trim(),
//         'bank_name_2': _bankName2Controller.text.trim(),
//         'account_number_2': _accountNumber2Controller.text.trim(),
//         'account_holder_2': _accountHolder2Controller.text.trim(),
//       }).eq('id', user!.id);
//       if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('✅ Profil diperbarui!')));
//     } catch (e) {
//       if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('❌ Error: $e')));
//     } finally {
//       if (mounted) setState(() => _isLoading = false);
//     }
//   }

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       appBar: AppBar(
//         title: const Text("Profil Merchant"),
//         backgroundColor: const Color(0xFF1B5E20),
//         foregroundColor: Colors.white,
//         actions: [if (!_isLoading) IconButton(onPressed: _updateProfile, icon: const Icon(Icons.check_circle, size: 28))],
//       ),
//       body: _isLoading
//           ? const Center(child: CircularProgressIndicator())
//           : SingleChildScrollView(
//               padding: const EdgeInsets.all(20),
//               child: Form(
//                 key: _formKey,
//                 child: Column(
//                   children: [
//                     _buildLogoPicker(),
//                     const SizedBox(height: 25),
//                     _buildSectionTitle("Informasi Pekerjaan"),
//                     _buildTextField(_nameController, "Nama Lengkap", Icons.person),
//                     _buildTextField(_merchantNameController, "Unit Kerja / Instansi", Icons.store_mall_directory),
//                     _buildPinField(),
//                     _buildCategoryDropdown(),
                    
//                     if (_selectedCategory == 'Public Service') ...[
//                        _buildDropdownField(
//                         label: "Jenis Tugas",
//                         value: _selectedTypeTariffId,
//                         items: _typeTariffs,
//                         onChanged: (val) => setState(() => _selectedTypeTariffId = val),
//                         icon: Icons.work_history,
//                       ),
//                       _buildTextField(_workAreaController, "Nama Area Kerja", Icons.map),
//                     ],

//                     const SizedBox(height: 10),
//                     _buildSectionTitle("Wilayah Operasional"),
//                     _buildProvinceDropdown(),
//                     _buildRegencyDropdown(),
//                     _buildDistrictDropdown(),
//                     _buildTextField(_addressController, "Alamat Tugas Detail", Icons.location_on, maxLines: 2),

//                     const SizedBox(height: 10),
//                     _buildSectionTitle("Rekening Bank"),
//                     _buildBankExpansionTile(title: "Bank Utama", bankCtrl: _bankName1Controller, accCtrl: _accountNumber1Controller, holderCtrl: _accountHolder1Controller, isMandatory: true),
//                     const SizedBox(height: 10),
//                     _buildBankExpansionTile(title: "Bank Cadangan", bankCtrl: _bankName2Controller, accCtrl: _accountNumber2Controller, holderCtrl: _accountHolder2Controller),

//                     const SizedBox(height: 20),
//                     _buildSectionTitle("Lokasi Map"),
//                     _buildLocationInfo(),
//                     const SizedBox(height: 15),
//                     _buildMap(),
//                     const SizedBox(height: 30),
//                   ],
//                 ),
//               ),
//             ),
//     );
//   }

//   // --- SOLUSI OVERFLOW DROPDOWN ---
//   Widget _buildDropdownField({required String label, required String? value, required List<Map<String, dynamic>> items, required Function(String?) onChanged, required IconData icon}) {
//     return Padding(
//       padding: const EdgeInsets.only(bottom: 15),
//       child: DropdownButtonFormField<String>(
//         isExpanded: true, // SOLUSI OVERFLOW 1: Memaksa dropdown mengikuti lebar box
//         value: items.any((e) => e['id'].toString() == value.toString()) ? value.toString() : null,
//         decoration: InputDecoration(
//           labelText: label, 
//           prefixIcon: Icon(icon), 
//           border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)), 
//           filled: true, 
//           fillColor: Colors.white,
//           contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
//         ),
//         // SOLUSI OVERFLOW 2: Membungkus teks dengan widget yang bisa memotong teks jika terlalu panjang
//         items: items.map((e) => DropdownMenuItem(
//           value: e['id'].toString(), 
//           child: Text(
//             e['name'].toString(),
//             overflow: TextOverflow.ellipsis, // Memotong teks panjang dengan titik-titik (...)
//             style: const TextStyle(fontSize: 14),
//           )
//         )).toList(),
//         onChanged: onChanged,
//         validator: (v) => v == null ? "$label wajib" : null,
//       ),
//     );
//   }

//   // --- SOLUSI MAP ACCESS BLOCKED ---
//   Widget _buildMap() {
//     return SizedBox(
//       height: 300,
//       child: ClipRRect(
//         borderRadius: BorderRadius.circular(15),
//         child: Stack(
//           children: [
//             FlutterMap(
//               mapController: _mapController,
//               options: MapOptions(
//                 initialCenter: _currentPos, 
//                 initialZoom: 15.0,
//                 onLongPress: (tapPos, point) {
//                   HapticFeedback.mediumImpact();
//                   setState(() => _currentPos = point);
//                   _mapController.move(point, _mapController.camera.zoom);
//                 },
//               ),
//               children: [
//                 TileLayer(
//                   urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
//                   // SOLUSI MAP BLOCKED: Menambahkan User Agent agar server OpenStreetMap mengenali request aplikasi Anda
//                   userAgentPackageName: 'com.iapim.nfc.app', 
//                 ),
//                 MarkerLayer(markers: [Marker(point: _currentPos, width: 50, height: 50, child: const Icon(Icons.location_on, color: Colors.red, size: 45))]),
//               ],
//             ),
//             Positioned(right: 10, bottom: 10, child: FloatingActionButton.small(onPressed: _getCurrentGPSLocation, child: const Icon(Icons.my_location, color: Colors.green))),
//           ],
//         ),
//       ),
//     );
//   }

//   // --- HELPERS WILAYAH ---
//   Widget _buildProvinceDropdown() => _buildDropdownField(label: "Provinsi", value: _selectedProvinceId, items: _provinces, icon: Icons.terrain, onChanged: (val) {
//     setState(() { _selectedProvinceId = val; _selectedRegencyId = null; _selectedDistrictId = null; });
//     if (val != null) _loadRegencies(val);
//   });

//   Widget _buildRegencyDropdown() => _buildDropdownField(label: "Kota / Kabupaten", value: _selectedRegencyId, items: _regencies, icon: Icons.location_city, onChanged: (val) {
//     setState(() { _selectedRegencyId = val; _selectedDistrictId = null; });
//     if (val != null) _loadDistricts(val);
//   });

//   Widget _buildDistrictDropdown() => _buildDropdownField(label: "Kecamatan", value: _selectedDistrictId, items: _districts, icon: Icons.map_outlined, onChanged: (val) => setState(() => _selectedDistrictId = val));

//   // --- UI HELPERS LAINNYA ---
//   Widget _buildLogoPicker() {
//     return Center(
//       child: Stack(
//         children: [
//           CircleAvatar(
//             radius: 55,
//             backgroundColor: Colors.green.shade100,
//             backgroundImage: _logoUrl != null ? NetworkImage(_logoUrl!) : null,
//             child: _logoUrl == null ? const Icon(Icons.store, size: 50, color: Colors.green) : null,
//           ),
//           if (_isUploading) const Positioned.fill(child: CircularProgressIndicator(strokeWidth: 3)),
//           Positioned(bottom: 0, right: 0, child: GestureDetector(onTap: _pickAndUploadLogo, child: const CircleAvatar(radius: 18, backgroundColor: Color(0xFF1B5E20), child: Icon(Icons.camera_alt, color: Colors.white, size: 16)))),
//         ],
//       ),
//     );
//   }

//   Widget _buildPinField() {
//     return Padding(
//       padding: const EdgeInsets.only(bottom: 15),
//       child: TextFormField(
//         controller: _pinController,
//         keyboardType: TextInputType.number,
//         obscureText: _obscurePin,
//         maxLength: 6,
//         style: const TextStyle(letterSpacing: 8, fontWeight: FontWeight.bold),
//         inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)],
//         validator: (value) => (value == null || value.length != 6) ? 'PIN wajib 6 digit' : null,
//         decoration: InputDecoration(
//           labelText: "PIN TRANSAKSI",
//           prefixIcon: const Icon(Icons.lock_outline, color: Colors.orange),
//           suffixIcon: IconButton(icon: Icon(_obscurePin ? Icons.visibility : Icons.visibility_off), onPressed: () => setState(() => _obscurePin = !_obscurePin)),
//           border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
//           filled: true, fillColor: Colors.white, counterText: "",
//         ),
//       ),
//     );
//   }

//   Widget _buildCategoryDropdown() {
//     return Padding(
//       padding: const EdgeInsets.only(bottom: 15),
//       child: DropdownButtonFormField<String>(
//         isExpanded: true,
//         value: _categories.contains(_selectedCategory) ? _selectedCategory : null,
//         items: _categories.map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
//         onChanged: (v) => setState(() => _selectedCategory = v),
//         decoration: InputDecoration(labelText: "Kategori Bisnis", prefixIcon: const Icon(Icons.category), border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)), filled: true, fillColor: Colors.white),
//       ),
//     );
//   }

//   Widget _buildTextField(TextEditingController ctrl, String label, IconData icon, {int maxLines = 1, bool isRequired = true}) {
//     return Padding(
//       padding: const EdgeInsets.only(bottom: 15),
//       child: TextFormField(
//         controller: ctrl, maxLines: maxLines,
//         validator: (value) => (isRequired && (value == null || value.trim().isEmpty)) ? '$label wajib diisi' : null,
//         decoration: InputDecoration(labelText: label, prefixIcon: Icon(icon), border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)), filled: true, fillColor: Colors.white),
//       ),
//     );
//   }

//   Widget _buildBankExpansionTile({required String title, required TextEditingController bankCtrl, required TextEditingController accCtrl, required TextEditingController holderCtrl, bool isMandatory = false}) {
//     return Container(
//       decoration: BoxDecoration(color: Colors.grey.shade50, borderRadius: BorderRadius.circular(10), border: Border.all(color: Colors.grey.shade300)),
//       child: ExpansionTile(
//         leading: Icon(Icons.account_balance, color: isMandatory ? Colors.green : Colors.grey),
//         title: Text(title),
//         children: [
//           Padding(
//             padding: const EdgeInsets.all(15),
//             child: Column(children: [
//               _buildTextField(bankCtrl, "Nama Bank", Icons.account_balance_wallet, isRequired: isMandatory),
//               _buildTextField(accCtrl, "Nomor Rekening", Icons.numbers, isRequired: isMandatory),
//               _buildTextField(holderCtrl, "Pemilik Rekening", Icons.badge, isRequired: isMandatory),
//             ]),
//           ),
//         ],
//       ),
//     );
//   }

//   Widget _buildSectionTitle(String title) {
//     return Align(alignment: Alignment.centerLeft, child: Padding(padding: const EdgeInsets.only(bottom: 15, top: 10), child: Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF1B5E20)))));
//   }

//   Widget _buildLocationInfo() {
//     return Container(
//       padding: const EdgeInsets.all(12),
//       decoration: BoxDecoration(color: Colors.green.shade50, borderRadius: BorderRadius.circular(10), border: Border.all(color: Colors.green.shade200)),
//       child: Row(children: [
//         const Icon(Icons.map, color: Colors.green), const SizedBox(width: 10),
//         Expanded(child: Text("Lat: ${_currentPos.latitude.toStringAsFixed(6)}, Long: ${_currentPos.longitude.toStringAsFixed(6)}", style: const TextStyle(fontWeight: FontWeight.bold))),
//       ]),
//     );
//   }

//   Future<void> _pickAndUploadLogo() async {
//     final picker = ImagePicker();
//     final XFile? image = await picker.pickImage(source: ImageSource.gallery, maxWidth: 500, imageQuality: 80);
//     if (image == null) return;
//     setState(() => _isUploading = true);
//     try {
//       final user = _supabase.auth.currentUser;
//       final fileBytes = await image.readAsBytes();
//       final path = 'logos/${user!.id}_${DateTime.now().millisecondsSinceEpoch}.jpg';
//       await _supabase.storage.from('merchant_info').uploadBinary(path, fileBytes, fileOptions: const FileOptions(upsert: true));
//       setState(() {
//         _logoUrl = _supabase.storage.from('merchant_info').getPublicUrl(path);
//         _isUploading = false;
//       });
//     } catch (e) { setState(() => _isUploading = false); }
//   }

//   Future<void> _getCurrentGPSLocation() async {
//     try {
//       Position position = await Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.high);
//       final newLatLng = LatLng(position.latitude, position.longitude);
//       setState(() => _currentPos = newLatLng);
//       _mapController.move(newLatLng, 15.0);
//     } catch (e) { debugPrint(e.toString()); }
//   }
// }
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

class PublicServiceProfileScreen extends StatefulWidget {
  const PublicServiceProfileScreen({super.key});

  @override
  State<PublicServiceProfileScreen> createState() => _PublicServiceProfileScreenState();
}

class _PublicServiceProfileScreenState extends State<PublicServiceProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final MapController _mapController = MapController();
  final _supabase = Supabase.instance.client;
  
  bool _isLoading = true;
  bool _isUploading = false;
  bool _obscurePin = true;

  LatLng _currentPos = const LatLng(-5.1247, 119.4426);
  String? _logoUrl;

  // Wilayah
  String? _selectedProvinceId;
  String? _selectedRegencyId;
  String? _selectedDistrictId;
  List<Map<String, dynamic>> _provinces = [];
  List<Map<String, dynamic>> _regencies = [];
  List<Map<String, dynamic>> _districts = [];

  // Spesifik Public Service
  String? _selectedTypeTariffId;
  List<Map<String, dynamic>> _typeTariffs = [];
  final _workAreaController = TextEditingController();

  // Informasi Dasar
  final _nameController = TextEditingController();
  final _merchantNameController = TextEditingController();
  final _addressController = TextEditingController();
  final _pinController = TextEditingController();

  // Rekening
  final _bankName1Controller = TextEditingController();
  final _accountNumber1Controller = TextEditingController();
  final _accountHolder1Controller = TextEditingController();
  final _bankName2Controller = TextEditingController();
  final _accountNumber2Controller = TextEditingController();
  final _accountHolder2Controller = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadInitialData();
  }

  Future<void> _loadInitialData() async {
    await Future.wait([
      _loadProvinces(),
      _loadTypeTariffs(),
    ]);
    await _loadProfile();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _merchantNameController.dispose();
    _addressController.dispose();
    _pinController.dispose();
    _bankName1Controller.dispose();
    _accountNumber1Controller.dispose();
    _accountHolder1Controller.dispose();
    _bankName2Controller.dispose();
    _accountNumber2Controller.dispose();
    _accountHolder2Controller.dispose();
    _workAreaController.dispose();
    _mapController.dispose();
    super.dispose();
  }

  // --- DATABASE LOADERS ---
  Future<void> _loadProvinces() async {
    try {
      final data = await _supabase.from('reg_provinces').select().order('name');
      setState(() => _provinces = List<Map<String, dynamic>>.from(data));
    } catch (e) { debugPrint("Prov Error: $e"); }
  }

  Future<void> _loadRegencies(String provId) async {
    try {
      final data = await _supabase.from('reg_regencies').select().eq('province_id', provId).order('name');
      setState(() {
        _regencies = List<Map<String, dynamic>>.from(data);
        _districts = [];
      });
    } catch (e) { debugPrint("Reg Error: $e"); }
  }

  Future<void> _loadDistricts(String regId) async {
    try {
      final data = await _supabase.from('reg_districts').select().eq('regency_id', regId).order('name');
      setState(() => _districts = List<Map<String, dynamic>>.from(data));
    } catch (e) { debugPrint("Dist Error: $e"); }
  }

  Future<void> _loadTypeTariffs() async {
    try {
      final data = await _supabase.from('type_tariffs').select().order('name');
      setState(() => _typeTariffs = List<Map<String, dynamic>>.from(data));
    } catch (e) { debugPrint("Type Error: $e"); }
  }

  Future<void> _loadProfile() async {
    try {
      final user = _supabase.auth.currentUser;
      if (user == null) return;
      final data = await _supabase.from('merchants').select().eq('id', user.id).single();

      setState(() {
        _nameController.text = data['full_name'] ?? '';
        _merchantNameController.text = data['merchant_name'] ?? '';
        _pinController.text = data['pin'] ?? '';
        _addressController.text = data['address'] ?? '';
        _logoUrl = data['logo_url'];
        _selectedProvinceId = data['work_province_id'];
        _selectedRegencyId = data['work_regency_id'];
        _selectedDistrictId = data['work_district_id'];
        _selectedTypeTariffId = data['type_tariff_id'];
        _workAreaController.text = data['work_area'] ?? '';
        _bankName1Controller.text = data['bank_name_1'] ?? '';
        _accountNumber1Controller.text = data['account_number_1'] ?? '';
        _accountHolder1Controller.text = data['account_holder_1'] ?? '';
        _bankName2Controller.text = data['bank_name_2'] ?? '';
        _accountNumber2Controller.text = data['account_number_2'] ?? '';
        _accountHolder2Controller.text = data['account_holder_2'] ?? '';

        if (data['latitude'] != null && data['longitude'] != null) {
          _currentPos = LatLng(data['latitude'], data['longitude']);
          WidgetsBinding.instance.addPostFrameCallback((_) {
           if (mounted) _mapController.move(_currentPos, 15.0);
          });
        }
      });

      if (_selectedProvinceId != null) await _loadRegencies(_selectedProvinceId!);
      if (_selectedRegencyId != null) await _loadDistricts(_selectedRegencyId!);
      
      setState(() => _isLoading = false);
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _updateProfile() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);
    try {
      final user = _supabase.auth.currentUser;
      await _supabase.from('merchants').update({
        'full_name': _nameController.text.trim(),
        'merchant_name': _merchantNameController.text.trim(),
        'pin': _pinController.text.trim(),
        'address': _addressController.text.trim(),
        'category': 'Public Service', // Default kategori
        'latitude': _currentPos.latitude,
        'longitude': _currentPos.longitude,
        'logo_url': _logoUrl,
        'work_province_id': _selectedProvinceId,
        'work_regency_id': _selectedRegencyId,
        'work_district_id': _selectedDistrictId,
        'type_tariff_id': _selectedTypeTariffId,
        'work_area': _workAreaController.text.trim(),
        'bank_name_1': _bankName1Controller.text.trim(),
        'account_number_1': _accountNumber1Controller.text.trim(),
        'account_holder_1': _accountHolder1Controller.text.trim(),
        'bank_name_2': _bankName2Controller.text.trim(),
        'account_number_2': _accountNumber2Controller.text.trim(),
        'account_holder_2': _accountHolder2Controller.text.trim(),
      }).eq('id', user!.id);

      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('✅ Profil Public Service diperbarui!')));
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
        title: const Text("Profil Petugas Lapangan"),
        backgroundColor: const Color(0xFF1B5E20),
        foregroundColor: Colors.white,
        actions: [if (!_isLoading) IconButton(onPressed: _updateProfile, icon: const Icon(Icons.check_circle, size: 28))],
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
                    _buildSectionTitle("Informasi Penugasan"),
                    _buildTextField(_nameController, "Nama Lengkap", Icons.person),
                    _buildTextField(_merchantNameController, "Unit Kerja / Instansi", Icons.account_balance),
                    _buildPinField(),
                    
                    const Divider(height: 30),
                    
                    _buildDropdownField(
                        label: "Jenis Tugas",
                        value: _selectedTypeTariffId,
                        items: _typeTariffs,
                        onChanged: (val) => setState(() => _selectedTypeTariffId = val),
                        icon: Icons.work_history,
                    ),
                    _buildTextField(_workAreaController, "Nama Lokasi / Area Kerja", Icons.map),

                    const SizedBox(height: 10),
                    _buildSectionTitle("Wilayah Operasional"),
                    _buildProvinceDropdown(),
                    _buildRegencyDropdown(),
                    _buildDistrictDropdown(),
                    _buildTextField(_addressController, "Alamat Kantor/Tugas Detail", Icons.location_on, maxLines: 2),

                    const SizedBox(height: 10),
                    _buildSectionTitle("Rekening Bank"),
                    _buildBankExpansionTile(title: "Bank Utama", bankCtrl: _bankName1Controller, accCtrl: _accountNumber1Controller, holderCtrl: _accountHolder1Controller, isMandatory: true),
                    const SizedBox(height: 10),
                    _buildBankExpansionTile(title: "Bank Cadangan (Opsional)", bankCtrl: _bankName2Controller, accCtrl: _accountNumber2Controller, holderCtrl: _accountHolder2Controller),

                    const SizedBox(height: 20),
                    _buildSectionTitle("Titik Lokasi (Presensi)"),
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

  // --- WIDGET HELPERS ---

  Widget _buildDropdownField({required String label, required String? value, required List<Map<String, dynamic>> items, required Function(String?) onChanged, required IconData icon}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 15),
      child: DropdownButtonFormField<String>(
        isExpanded: true,
        initialValue: items.any((e) => e['id'].toString() == value.toString()) ? value.toString() : null,
        decoration: InputDecoration(
          labelText: label, 
          prefixIcon: Icon(icon), 
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)), 
          filled: true, 
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        ),
        items: items.map((e) => DropdownMenuItem(
          value: e['id'].toString(), 
          child: Text(
            e['name'].toString(),
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 14),
          )
        )).toList(),
        onChanged: onChanged,
        validator: (v) => v == null ? "$label wajib" : null,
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
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.iapim.nfc.app', 
                ),
                MarkerLayer(markers: [Marker(point: _currentPos, width: 50, height: 50, child: const Icon(Icons.location_on, color: Colors.red, size: 45))]),
              ],
            ),
            Positioned(right: 10, bottom: 10, child: FloatingActionButton.small(onPressed: _getCurrentGPSLocation, backgroundColor: Colors.white, child: const Icon(Icons.my_location, color: Colors.green))),
          ],
        ),
      ),
    );
  }

  Widget _buildProvinceDropdown() => _buildDropdownField(label: "Provinsi", value: _selectedProvinceId, items: _provinces, icon: Icons.terrain, onChanged: (val) {
    setState(() { _selectedProvinceId = val; _selectedRegencyId = null; _selectedDistrictId = null; });
    if (val != null) _loadRegencies(val);
  });

  Widget _buildRegencyDropdown() => _buildDropdownField(label: "Kota / Kabupaten", value: _selectedRegencyId, items: _regencies, icon: Icons.location_city, onChanged: (val) {
    setState(() { _selectedRegencyId = val; _selectedDistrictId = null; });
    if (val != null) _loadDistricts(val);
  });

  Widget _buildDistrictDropdown() => _buildDropdownField(label: "Kecamatan", value: _selectedDistrictId, items: _districts, icon: Icons.map_outlined, onChanged: (val) => setState(() => _selectedDistrictId = val));

  Widget _buildLogoPicker() {
    return Center(
      child: Stack(
        children: [
          CircleAvatar(
            radius: 55,
            backgroundColor: Colors.green.shade100,
            backgroundImage: _logoUrl != null ? NetworkImage(_logoUrl!) : null,
            child: _logoUrl == null ? const Icon(Icons.person, size: 50, color: Colors.green) : null,
          ),
          if (_isUploading) const Positioned.fill(child: CircularProgressIndicator(strokeWidth: 3)),
          Positioned(bottom: 0, right: 0, child: GestureDetector(onTap: _pickAndUploadLogo, child: const CircleAvatar(radius: 18, backgroundColor: Color(0xFF1B5E20), child: Icon(Icons.camera_alt, color: Colors.white, size: 16)))),
        ],
      ),
    );
  }

  Widget _buildPinField() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 15),
      child: TextFormField(
        controller: _pinController,
        keyboardType: TextInputType.number,
        obscureText: _obscurePin,
        maxLength: 6,
        style: const TextStyle(letterSpacing: 8, fontWeight: FontWeight.bold),
        inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)],
        validator: (value) => (value == null || value.length != 6) ? 'PIN wajib 6 digit' : null,
        decoration: InputDecoration(
          labelText: "PIN TRANSAKSI",
          prefixIcon: const Icon(Icons.lock_outline, color: Colors.orange),
          suffixIcon: IconButton(icon: Icon(_obscurePin ? Icons.visibility : Icons.visibility_off), onPressed: () => setState(() => _obscurePin = !_obscurePin)),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
          filled: true, fillColor: Colors.white, counterText: "",
        ),
      ),
    );
  }

  Widget _buildTextField(TextEditingController ctrl, String label, IconData icon, {int maxLines = 1, bool isRequired = true}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 15),
      child: TextFormField(
        controller: ctrl, maxLines: maxLines,
        validator: (value) => (isRequired && (value == null || value.trim().isEmpty)) ? '$label wajib diisi' : null,
        decoration: InputDecoration(labelText: label, prefixIcon: Icon(icon), border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)), filled: true, fillColor: Colors.white),
      ),
    );
  }

  Widget _buildBankExpansionTile({required String title, required TextEditingController bankCtrl, required TextEditingController accCtrl, required TextEditingController holderCtrl, bool isMandatory = false}) {
    return Container(
      decoration: BoxDecoration(color: Colors.grey.shade50, borderRadius: BorderRadius.circular(10), border: Border.all(color: Colors.grey.shade300)),
      child: ExpansionTile(
        leading: Icon(Icons.account_balance_wallet, color: isMandatory ? Colors.green : Colors.grey),
        title: Text(title, style: TextStyle(fontWeight: isMandatory ? FontWeight.bold : FontWeight.normal)),
        children: [
          Padding(
            padding: const EdgeInsets.all(15),
            child: Column(children: [
              _buildTextField(bankCtrl, "Nama Bank", Icons.account_balance, isRequired: isMandatory),
              _buildTextField(accCtrl, "Nomor Rekening", Icons.numbers, isRequired: isMandatory),
              _buildTextField(holderCtrl, "Pemilik Rekening", Icons.badge, isRequired: isMandatory),
            ]),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Align(alignment: Alignment.centerLeft, child: Padding(padding: const EdgeInsets.only(bottom: 15, top: 10), child: Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF1B5E20)))));
  }

  Widget _buildLocationInfo() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: Colors.green.shade50, borderRadius: BorderRadius.circular(10), border: Border.all(color: Colors.green.shade200)),
      child: Row(children: [
        const Icon(Icons.gps_fixed, color: Colors.green, size: 20), const SizedBox(width: 10),
        Expanded(child: Text("Koordinat: ${_currentPos.latitude.toStringAsFixed(6)}, ${_currentPos.longitude.toStringAsFixed(6)}", style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600))),
      ]),
    );
  }

  Future<void> _pickAndUploadLogo() async {
    final picker = ImagePicker();
    final XFile? image = await picker.pickImage(source: ImageSource.gallery, maxWidth: 500, imageQuality: 80);
    if (image == null) return;
    setState(() => _isUploading = true);
    try {
      final user = _supabase.auth.currentUser;
      final fileBytes = await image.readAsBytes();
      final path = 'logos/${user!.id}_${DateTime.now().millisecondsSinceEpoch}.jpg';
      await _supabase.storage.from('merchant_info').uploadBinary(path, fileBytes, fileOptions: const FileOptions(upsert: true));
      setState(() {
        _logoUrl = _supabase.storage.from('merchant_info').getPublicUrl(path);
        _isUploading = false;
      });
    } catch (e) { setState(() => _isUploading = false); }
  }

  Future<void> _getCurrentGPSLocation() async {
    try {
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      
      if (permission == LocationPermission.whileInUse || permission == LocationPermission.always) {
        Position position = await Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.high);
        final newLatLng = LatLng(position.latitude, position.longitude);
        setState(() => _currentPos = newLatLng);
        _mapController.move(newLatLng, 15.0);
      }
    } catch (e) { debugPrint(e.toString()); }
  }
}