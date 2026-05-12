import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AddServiceScreen extends StatefulWidget {
  final String merchantId;
  final Map<String, dynamic>? serviceData;

  const AddServiceScreen({super.key, required this.merchantId, this.serviceData});

  @override
  State<AddServiceScreen> createState() => _AddServiceScreenState();
}

class _AddServiceScreenState extends State<AddServiceScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _priceController;
  late TextEditingController _unitController;
  late TextEditingController _categoryController;
  late TextEditingController _discountController; // Controller Diskon

  File? _imageFile;
  String? _existingImageUrl;
  bool _isSaving = false;
  final supabase = Supabase.instance.client;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.serviceData?['name'] ?? '');
    _priceController = TextEditingController(text: widget.serviceData?['price']?.toString() ?? '');
    _unitController = TextEditingController(text: widget.serviceData?['unit_name'] ?? 'sesi');
    _categoryController = TextEditingController(text: widget.serviceData?['category_name'] ?? '');
    _discountController = TextEditingController(
      text: widget.serviceData?['discount_rate']?.toString() ?? '0',
    );
    _existingImageUrl = widget.serviceData?['image_url'];
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final image = await picker.pickImage(source: ImageSource.camera, imageQuality: 50);
    if (image != null) setState(() => _imageFile = File(image.path));
  }

  Future<void> _saveService() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);

    try {
      String? finalImageUrl = _existingImageUrl;

      if (_imageFile != null) {
        final fileName = 'services/${widget.merchantId}/${DateTime.now().millisecondsSinceEpoch}.jpg';
        await supabase.storage.from('merchant_info').upload(fileName, _imageFile!);
        finalImageUrl = supabase.storage.from('merchant_info').getPublicUrl(fileName);
      }

      final payload = {
        'merchant_id': widget.merchantId,
        'name': _nameController.text,
        'price': double.parse(_priceController.text),
        'unit_name': _unitController.text.toLowerCase(),
        'category_name': _categoryController.text,
        'product_type': 'SERVICE',
        'image_url': finalImageUrl,
        'is_available': true,
        'discount_rate': double.tryParse(_discountController.text) ?? 0,
      };

      if (widget.serviceData == null) {
        await supabase.from('products').insert(payload);
      } else {
        await supabase.from('products').update(payload).eq('id', widget.serviceData!['id']);
      }

      if (mounted) Navigator.pop(context);
    } catch (e) {
      debugPrint("Error saving service: $e");
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    bool isEdit = widget.serviceData != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(isEdit ? "Edit Layanan" : "Tambah Layanan Jasa"),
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

                TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(
                    labelText: "Nama Layanan",
                    hintText: "Contoh: Potong Rambut / Cuci Kering",
                    border: OutlineInputBorder(),
                  ),
                  validator: (v) => v!.isEmpty ? "Wajib diisi" : null,
                ),
                const SizedBox(height: 20),

                // HARGA & SATUAN (Anti-Overflow)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 3,
                      child: TextFormField(
                        controller: _priceController,
                        decoration: const InputDecoration(
                          labelText: "Harga (Rp)",
                          prefixText: "Rp ",
                          border: OutlineInputBorder(),
                        ),
                        keyboardType: TextInputType.number,
                        validator: (v) => v!.isEmpty ? "Wajib diisi" : null,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 2,
                      child: TextFormField(
                        controller: _unitController,
                        decoration: const InputDecoration(
                          labelText: "Satuan",
                          hintText: "kg/sesi",
                          border: OutlineInputBorder(),
                        ),
                        validator: (v) => v!.isEmpty ? "Wajib diisi" : null,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                // INPUT DISKON
                TextFormField(
                  controller: _discountController,
                  decoration: const InputDecoration(
                    labelText: "Diskon (%)",
                    prefixIcon: Icon(Icons.percent, size: 20),
                    border: OutlineInputBorder(),
                    helperText: "Masukkan angka 0 jika tidak ada diskon",
                  ),
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: 20),

                TextFormField(
                  controller: _categoryController,
                  decoration: const InputDecoration(
                    labelText: "Kategori (Contoh: Laundry / Salon)",
                    border: OutlineInputBorder(),
                  ),
                ),
                
                const SizedBox(height: 40),
                
                SizedBox(
                  width: double.infinity,
                  height: 55,
                  child: ElevatedButton(
                    onPressed: _saveService,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blueAccent,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    child: Text(
                      isEdit ? "SIMPAN PERUBAHAN" : "PUBLIKASIKAN LAYANAN",
                      style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 16),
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
          ? ClipRRect(borderRadius: BorderRadius.circular(15), child: Image.file(_imageFile!, fit: BoxFit.cover))
          : (_existingImageUrl != null 
              ? ClipRRect(borderRadius: BorderRadius.circular(15), child: Image.network(_existingImageUrl!, fit: BoxFit.cover))
              : const Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.add_a_photo_outlined, size: 40, color: Colors.grey),
                    SizedBox(height: 10),
                    Text("Ambil Foto Layanan", style: TextStyle(color: Colors.grey)),
                  ],
                )),
      ),
    );
  }
}