import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AddProductScreen extends StatefulWidget {
  final String merchantId;
  final Map<String, dynamic>? productData;

  const AddProductScreen({super.key, required this.merchantId, this.productData});

  @override
  State<AddProductScreen> createState() => _AddProductScreenState();
}

class _AddProductScreenState extends State<AddProductScreen> {
  final _formKey = GlobalKey<FormState>();
  
  // Controllers
  late TextEditingController _nameController;
  late TextEditingController _priceController;
  late TextEditingController _discountController;
  late TextEditingController _descriptionController; // Baru
  late TextEditingController _categoryController;    // Baru

  // Dropdown values
  String _selectedType = 'MARKET';
  String _selectedUnit = 'item';
  
  File? _imageFile;
  String? _existingImageUrl;
  bool _isSaving = false;
  final supabase = Supabase.instance.client;

  @override
  void initState() {
    super.initState();
    final data = widget.productData;
    
    _nameController = TextEditingController(text: data?['name'] ?? '');
    _priceController = TextEditingController(text: data?['price']?.toString() ?? '');
    _discountController = TextEditingController(text: data?['discount_rate']?.toString() ?? '0');
    _descriptionController = TextEditingController(text: data?['deskripsi'] ?? '');
    _categoryController = TextEditingController(text: data?['category_name'] ?? '');
    
    _selectedType = data?['product_type'] ?? 'MARKET';
    _selectedUnit = data?['unit_name'] ?? 'item';
    _existingImageUrl = data?['image_url'];
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final image = await picker.pickImage(source: ImageSource.camera, imageQuality: 50);
    if (image != null) setState(() => _imageFile = File(image.path));
  }

  Future<void> _saveProduct() async {
    if (!_formKey.currentState!.validate()) return;
    
    if (widget.productData == null && _imageFile == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Foto produk wajib ada")));
      return;
    }

    setState(() => _isSaving = true);

    try {
      String? finalImageUrl = _existingImageUrl;

      if (_imageFile != null) {
        final fileName = 'products/${widget.merchantId}/${DateTime.now().millisecondsSinceEpoch}.jpg';
        await supabase.storage.from('merchant_info').upload(fileName, _imageFile!);
        finalImageUrl = supabase.storage.from('merchant_info').getPublicUrl(fileName);
        
        if (widget.productData != null && _existingImageUrl != null) {
          try {
            final Uri uri = Uri.parse(_existingImageUrl!);
            final String oldPath = uri.pathSegments.sublist(uri.pathSegments.indexOf('merchant_info') + 1).join('/');
            await supabase.storage.from('merchant_info').remove([oldPath]);
          } catch (e) { debugPrint("Gagal hapus foto lama: $e"); }
        }
      }

      final payload = {
        'merchant_id': widget.merchantId,
        'name': _nameController.text,
        'price': double.parse(_priceController.text),
        'discount_rate': double.parse(_discountController.text),
        'image_url': finalImageUrl,
        'product_type': _selectedType,
        'category_name': _categoryController.text,
        'unit_name': _selectedUnit,
        'deskripsi': _descriptionController.text,
        'is_available': true,
      };

      if (widget.productData == null) {
        await supabase.from('products').insert(payload);
      } else {
        await supabase.from('products').update(payload).eq('id', widget.productData!['id']);
      }

      if (mounted) Navigator.pop(context);
    } catch (e) {
      debugPrint("Error: $e");
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e")));
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    bool isEdit = widget.productData != null;

    return Scaffold(
      appBar: AppBar(title: Text(isEdit ? "Edit Produk" : "Tambah Produk")),
      body: _isSaving 
        ? const Center(child: CircularProgressIndicator())
        : Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                _buildImagePicker(),
                const SizedBox(height: 20),
                
                // --- TIPE PRODUK ---
                DropdownButtonFormField<String>(
                  initialValue: _selectedType,
                  decoration: const InputDecoration(labelText: "Tipe Produk", border: OutlineInputBorder()),
                  items: ['MARKET', 'RENT', 'SERVICE']
                      .map((t) => DropdownMenuItem(value: t, child: Text(t))).toList(),
                  onChanged: (val) => setState(() => _selectedType = val!),
                ),
                const SizedBox(height: 15),

                TextFormField(controller: _nameController, decoration: const InputDecoration(labelText: "Nama Produk/Layanan", border: OutlineInputBorder())),
                const SizedBox(height: 15),

                TextFormField(controller: _categoryController, decoration: const InputDecoration(labelText: "Kategori (Contoh: Makanan, Alat Proyek)", border: OutlineInputBorder())),
                const SizedBox(height: 15),

                Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: TextFormField(controller: _priceController, decoration: const InputDecoration(labelText: "Harga (Rp)", border: OutlineInputBorder()), keyboardType: TextInputType.number),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 1,
                      child: DropdownButtonFormField<String>(
                        initialValue: _selectedUnit,
                        decoration: const InputDecoration(labelText: "Satuan", border: OutlineInputBorder()),
                        items: ['item', 'kg', 'jam', 'hari', 'm²']
                            .map((u) => DropdownMenuItem(value: u, child: Text(u))).toList(),
                        onChanged: (val) => setState(() => _selectedUnit = val!),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 15),

                TextFormField(controller: _discountController, decoration: const InputDecoration(labelText: "Diskon (%)", border: OutlineInputBorder()), keyboardType: TextInputType.number),
                const SizedBox(height: 15),

                TextFormField(
                  controller: _descriptionController, 
                  maxLines: 3, 
                  decoration: const InputDecoration(labelText: "Deskripsi Singkat", border: OutlineInputBorder(), alignLabelWithHint: true)
                ),
                
                const SizedBox(height: 30),
                ElevatedButton(
                  onPressed: _saveProduct, 
                  style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1B5E20), foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 18)),
                  child: Text(isEdit ? "SIMPAN PERUBAHAN" : "PUBLIKASIKAN")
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
        height: 200,
        decoration: BoxDecoration(
          color: Colors.grey[200],
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: Colors.grey.shade300),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(15),
          child: _imageFile != null 
            ? Image.file(_imageFile!, fit: BoxFit.cover)
            : (_existingImageUrl != null 
                ? Image.network(_existingImageUrl!, fit: BoxFit.cover)
                : Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.camera_alt_outlined, size: 50, color: Colors.grey[600]),
                      const SizedBox(height: 8),
                      Text("Ambil Foto Produk", style: TextStyle(color: Colors.grey[600])),
                    ],
                  )),
        ),
      ),
    );
  }
}