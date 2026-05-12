import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'add_affiliation_screen.dart';

class MerchantAffiliationScreen extends StatefulWidget {
  final String merchantId;
  final Color primaryColor;

  const MerchantAffiliationScreen({
    super.key,
    required this.merchantId,
    required this.primaryColor,
  });

  @override
  State<MerchantAffiliationScreen> createState() => _MerchantAffiliationScreenState();
}

class _MerchantAffiliationScreenState extends State<MerchantAffiliationScreen> {
  final supabase = Supabase.instance.client;
  bool _isLoading = true;
  bool _isSaving = false;
  List<dynamic> _affiliations = [];

  final Map<String, double> _pendingDiscounts = {};
  final Map<String, bool> _pendingStates = {};

  @override
  void initState() {
    super.initState();
    _fetchAffiliations();
  }

  Future<void> _fetchAffiliations() async {
    try {
      final data = await supabase
          .from('merchant_affiliations')
          .select('*, communities(name, logo_url)')
          .eq('merchant_id', widget.merchantId)
          .order('created_at', ascending: false);

      setState(() {
        _affiliations = data;
        // Bersihkan map lama agar tidak ada sampah data
        _pendingDiscounts.clear();
        _pendingStates.clear();
        
        for (var aff in data) {
          _pendingDiscounts[aff['id']] = (aff['discount_rate'] as num).toDouble();
          _pendingStates[aff['id']] = aff['is_active'] ?? true;
        }
        _isLoading = false;
      });
    } catch (e) {
      debugPrint("Error: $e");
      setState(() => _isLoading = false);
    }
  }

  Future<void> _saveAllChanges() async {
    if (_isSaving) return;
    setState(() => _isSaving = true);
    
    try {
      // Menggunakan Future.wait agar update berjalan paralel (lebih cepat)
      List<Future> updateTasks = [];
      
      for (var entry in _pendingDiscounts.entries) {
        final id = entry.key;
        final rate = entry.value;
        final isActive = _pendingStates[id] ?? true;

        updateTasks.add(
          supabase.from('merchant_affiliations').update({
            'discount_rate': rate,
            'is_active': isActive,
          }).eq('id', id)
        );
      }

      await Future.wait(updateTasks);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Semua perubahan berhasil disimpan!")),
        );
      }
      _fetchAffiliations();
    } catch (e) {
      debugPrint("Save Error: $e");
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _confirmDelete(String id, String communityName) async {
    final bool? confirm = await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Hapus Afiliasi"),
        content: Text("Hapus hubungan dengan '$communityName'?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text("Batal")),
          TextButton(
            onPressed: () => Navigator.pop(context, true), 
            child: const Text("Hapus", style: TextStyle(color: Colors.red))
          ),
        ],
      ),
    );

    if (confirm == true) {
      setState(() => _isLoading = true);
      try {
        await supabase.from('merchant_affiliations').delete().eq('id', id);
        // Hapus juga dari map pending agar tidak nyangkut saat re-fetch
        _pendingDiscounts.remove(id);
        _pendingStates.remove(id);
        
        _fetchAffiliations();
      } catch (e) {
        debugPrint("Delete Error: $e");
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Manajemen Afiliasi"),
        backgroundColor: widget.primaryColor,
        foregroundColor: Colors.white,
        actions: [
          if (!_isLoading && _affiliations.isNotEmpty)
            _isSaving 
              ? const Center(child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16),
                  child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)),
                ))
              : IconButton(
                  onPressed: _saveAllChanges,
                  icon: const Icon(Icons.check_circle_outline, size: 28),
                  tooltip: "Simpan Semua",
                )
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          final refresh = await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => AddAffiliationScreen(
                merchantId: widget.merchantId,
                primaryColor: widget.primaryColor,
              ),
            ),
          );
          if (refresh == true) _fetchAffiliations();
        },
        backgroundColor: widget.primaryColor,
        child: const Icon(Icons.add),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _affiliations.length,
                    itemBuilder: (context, index) {
                      final aff = _affiliations[index];
                      final id = aff['id'];
                      final community = aff['communities'];
                      final String name = community?['name'] ?? "Unknown";

                      return Card(
                        // PENTING: ValueKey mencegah "flash" data salah saat hapus item
                        key: ValueKey(id), 
                        margin: const EdgeInsets.only(bottom: 12),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundImage: community?['logo_url'] != null ? NetworkImage(community['logo_url']) : null,
                            child: community?['logo_url'] == null ? const Icon(Icons.group) : null,
                          ),
                          title: Text(name, style: const TextStyle(fontWeight: FontWeight.bold)),
                          subtitle: Row(
                            children: [
                              const Text("Diskon: "),
                              SizedBox(
                                width: 60,
                                child: TextFormField(
                                  // Menggunakan key unik untuk form field juga
                                  key: ValueKey("text_$id"),
                                  initialValue: _pendingDiscounts[id]?.toString() ?? "0",
                                  keyboardType: TextInputType.number,
                                  style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.blue),
                                  decoration: const InputDecoration(isDense: true, suffixText: "%"),
                                  onChanged: (val) {
                                    _pendingDiscounts[id] = double.tryParse(val) ?? 0;
                                  },
                                ),
                              ),
                            ],
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Switch(
                                value: _pendingStates[id] ?? true,
                                activeThumbColor: widget.primaryColor,
                                onChanged: (val) => setState(() => _pendingStates[id] = val),
                              ),
                              IconButton(
                                icon: const Icon(Icons.delete, color: Colors.redAccent),
                                onPressed: () => _confirmDelete(id, name),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
                Container(
                  width: double.infinity,
                  color: Colors.orange[50],
                  padding: const EdgeInsets.all(10),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.info_outline, size: 16, color: Colors.orange[900]),
                      const SizedBox(width: 8),
                      const Text(
                        "Tekan ikon centang di atas untuk simpan perubahan",
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
                      ),
                    ],
                  ),
                )
              ],
            ),
    );
  }
}