import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AddRentScreen extends StatefulWidget {
  final String merchantId;
  final Map<String, dynamic>? rentData;

  const AddRentScreen({super.key, required this.merchantId, this.rentData});

  @override
  State<AddRentScreen> createState() => _AddRentScreenState();
}

class _AddRentScreenState extends State<AddRentScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _priceController;
  late TextEditingController _unitController;
  late TextEditingController _categoryController;
  late TextEditingController _discountController; // Controller baru untuk diskon

  File? _imageFile;
  String? _existingImageUrl;
  bool _isSaving = false;
  final supabase = Supabase.instance.client;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(
      text: widget.rentData?['name'] ?? '',
    );
    _priceController = TextEditingController(
      text: widget.rentData?['price']?.toString() ?? '',
    );
    _unitController = TextEditingController(
      text: widget.rentData?['unit_name'] ?? 'hari',
    );
    _categoryController = TextEditingController(
      text: widget.rentData?['category_name'] ?? '',
    );
    // Inisialisasi diskon, default 0
    _discountController = TextEditingController(
      text: widget.rentData?['discount_rate']?.toString() ?? '0',
    );
    _existingImageUrl = widget.rentData?['image_url'];
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final image = await picker.pickImage(
      source: ImageSource.camera,
      imageQuality: 50,
    );
    if (image != null) setState(() => _imageFile = File(image.path));
  }

  Future<void> _saveRent() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);

    try {
      String? finalImageUrl = _existingImageUrl;

      if (_imageFile != null) {
        final fileName =
            'rents/${widget.merchantId}/${DateTime.now().millisecondsSinceEpoch}.jpg';
        await supabase.storage
            .from('merchant_info')
            .upload(fileName, _imageFile!);
        finalImageUrl = supabase.storage
            .from('merchant_info')
            .getPublicUrl(fileName);
      }

      final payload = {
        'merchant_id': widget.merchantId,
        'name': _nameController.text,
        'price': double.parse(_priceController.text),
        'unit_name': _unitController.text.toLowerCase(),
        'category_name': _categoryController.text,
        'product_type': 'RENT',
        'image_url': finalImageUrl,
        'is_available': true, // Default true karena fitur ketersediaan dihapus
        'discount_rate': double.tryParse(_discountController.text) ?? 0,
      };

      if (widget.rentData == null) {
        await supabase.from('products').insert(payload);
      } else {
        await supabase
            .from('products')
            .update(payload)
            .eq('id', widget.rentData!['id']);
      }

      if (mounted) Navigator.pop(context);
    } catch (e) {
      debugPrint("Error: $e");
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    bool isEdit = widget.rentData != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(isEdit ? "Edit Item Sewa" : "Tambah Sewa Baru"),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0.5,
      ),
      body: _isSaving
          ? const Center(child: CircularProgressIndicator())
          : Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  _buildImagePicker(),
                  const SizedBox(height: 25),
                  
                  // NAMA UNIT
                  TextFormField(
                    controller: _nameController,
                    decoration: const InputDecoration(
                      labelText: "Nama Unit (Contoh: Honda Vario 125)",
                      border: OutlineInputBorder(),
                    ),
                    validator: (v) => v!.isEmpty ? "Wajib diisi" : null,
                  ),
                  const SizedBox(height: 20),

                  // HARGA & SATUAN (SOLUSI OVERFLOW)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        flex: 3,
                        child: TextFormField(
                          controller: _priceController,
                          decoration: const InputDecoration(
                            labelText: "Harga Sewa",
                            prefixText: "Rp ",
                            border: OutlineInputBorder(),
                            contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 15),
                          ),
                          keyboardType: TextInputType.number,
                          validator: (v) => v!.isEmpty ? "Wajib diisi" : null,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        flex: 2,
                        child: DropdownButtonFormField<String>(
                          initialValue: _unitController.text,
                          isExpanded: true, // Mencegah overflow
                          decoration: const InputDecoration(
                            labelText: "Per",
                            border: OutlineInputBorder(),
                            contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 15),
                          ),
                          items: ['jam', 'hari', 'malam', 'minggu', 'bulan']
                              .map((u) => DropdownMenuItem(
                                    value: u,
                                    child: Text(u, style: const TextStyle(fontSize: 13)),
                                  ))
                              .toList(),
                          onChanged: (v) => setState(() => _unitController.text = v!),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // FITUR DISKON (PENGGANTI KETERSEDIAAN)
                  TextFormField(
                    controller: _discountController,
                    decoration: const InputDecoration(
                      labelText: "Diskon (%)",
                      hintText: "Contoh: 10",
                      prefixIcon: Icon(Icons.percent, size: 20),
                      border: OutlineInputBorder(),
                      helperText: "Masukkan angka 0-100 (0 jika tidak ada diskon)",
                    ),
                    keyboardType: TextInputType.number,
                  ),
                  const SizedBox(height: 20),

                  // KATEGORI
                  TextFormField(
                    controller: _categoryController,
                    decoration: const InputDecoration(
                      labelText: "Kategori (Contoh: Motor / Alat Berat)",
                      border: OutlineInputBorder(),
                    ),
                    validator: (v) => v!.isEmpty ? "Wajib diisi" : null,
                  ),
                  const SizedBox(height: 40),

                  // TOMBOL SIMPAN
                  SizedBox(
                    height: 55,
                    child: ElevatedButton(
                      onPressed: _saveRent,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blueAccent,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      child: Text(
                        isEdit ? "UPDATE DATA SEWA" : "POSTING SEWA SEKARANG",
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildImagePicker() {
    return GestureDetector(
      onTap: _pickImage,
      child: Container(
        height: 180,
        decoration: BoxDecoration(
          color: Colors.grey[100],
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: Colors.grey[300]!),
        ),
        child: _imageFile != null
            ? ClipRRect(
                borderRadius: BorderRadius.circular(15),
                child: Image.file(_imageFile!, fit: BoxFit.cover),
              )
            : (_existingImageUrl != null
                ? ClipRRect(
                    borderRadius: BorderRadius.circular(15),
                    child: Image.network(_existingImageUrl!, fit: BoxFit.cover),
                  )
                : const Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.add_a_photo, size: 40, color: Colors.grey),
                      SizedBox(height: 8),
                      Text("Foto Unit Sewa", style: TextStyle(color: Colors.grey)),
                    ],
                  )),
      ),
    );
  }
}