import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AddAffiliationScreen extends StatefulWidget {
  final String merchantId;
  final Color primaryColor;

  const AddAffiliationScreen({
    super.key,
    required this.merchantId,
    required this.primaryColor,
  });

  @override
  State<AddAffiliationScreen> createState() => _AddAffiliationScreenState();
}

class _AddAffiliationScreenState extends State<AddAffiliationScreen> {
  final supabase = Supabase.instance.client;
  bool _isLoading = true;

  List<dynamic> _allAvailable = []; // Data asli dari DB
  List<dynamic> _filteredCommunities =
      []; // Data yang tampil (setelah difilter)

  final Set<String> _selectedCommunityIds = {};
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _fetchCommunities();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _fetchCommunities() async {
    try {
      final allCommunities = await supabase.from('communities').select();
      final existingAffiliations = await supabase
          .from('merchant_affiliations')
          .select('community_id')
          .eq('merchant_id', widget.merchantId);

      final List existingIds = existingAffiliations
          .map((e) => e['community_id'])
          .toList();

      setState(() {
        _allAvailable = allCommunities
            .where((c) => !existingIds.contains(c['id']))
            .toList();
        _filteredCommunities = _allAvailable; // Awalnya tampilkan semua
        _isLoading = false;
      });
    } catch (e) {
      debugPrint("Error: $e");
      setState(() => _isLoading = false);
    }
  }

  // --- FUNGSI SEARCH ---
  void _runFilter(String enteredKeyword) {
    List<dynamic> results = [];
    if (enteredKeyword.isEmpty) {
      results = _allAvailable;
    } else {
      final searchLower = enteredKeyword.toLowerCase();

      results = _allAvailable.where((c) {
        // Ambil semua field yang ingin dicakup
        final String name = (c['name'] ?? '').toString().toLowerCase();
        final String address = (c['address'] ?? '').toString().toLowerCase();
        final String contact = (c['contact_person'] ?? '')
            .toString()
            .toLowerCase();
        final String phone = (c['phone_number'] ?? '').toString().toLowerCase();

        // Cek apakah keyword ada di salah satu field tersebut
        return name.contains(searchLower) ||
            address.contains(searchLower) ||
            contact.contains(searchLower) ||
            phone.contains(searchLower);
      }).toList();
    }

    setState(() {
      _filteredCommunities = results;
    });
  }

  void _toggleSelectAll() {
    setState(() {
      // Jika yang difilter sudah terpilih semua, bersihkan. Jika belum, pilih semua yang muncul di filter.
      bool allFilteredSelected = _filteredCommunities.every(
        (c) => _selectedCommunityIds.contains(c['id']),
      );

      if (allFilteredSelected) {
        for (var c in _filteredCommunities) {
          _selectedCommunityIds.remove(c['id']);
        }
      } else {
        for (var c in _filteredCommunities) {
          _selectedCommunityIds.add(c['id']);
        }
      }
    });
  }

  Future<void> _saveAffiliations() async {
    if (_selectedCommunityIds.isEmpty) return;
    setState(() => _isLoading = true);
    try {
      final List<Map<String, dynamic>> dataToInsert = _selectedCommunityIds.map(
        (id) {
          return {
            'merchant_id': widget.merchantId,
            'community_id': id,
            'discount_rate': 0,
            'is_active': true,
          };
        },
      ).toList();

      await supabase.from('merchant_affiliations').insert(dataToInsert);
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      debugPrint("Save Error: $e");
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Pilih Komunitas"),
        backgroundColor: widget.primaryColor,
        foregroundColor: Colors.white,
        actions: [
          if (_filteredCommunities.isNotEmpty)
            TextButton(
              onPressed: _toggleSelectAll,
              child: const Text(
                "PILIH SEMUA",
                style: TextStyle(color: Colors.white, fontSize: 11),
              ),
            ),
        ],
      ),
      bottomNavigationBar: _allAvailable.isEmpty
          ? null
          : SafeArea(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  border: Border(top: BorderSide(color: Colors.grey.shade200)),
                ),
                child: ElevatedButton(
                  onPressed: (_selectedCommunityIds.isEmpty || _isLoading)
                      ? null
                      : _saveAffiliations,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: widget.primaryColor,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: _isLoading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(
                          "GABUNG DENGAN ${_selectedCommunityIds.length} KOMUNITAS",
                        ),
                ),
              ),
            ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                // SEARCH BAR
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: TextField(
                    controller: _searchController,
                    onChanged: (value) => _runFilter(value),
                    decoration: InputDecoration(
                      hintText: "Cari nama, alamat, kontak komunitas...",
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: _searchController.text.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear),
                              onPressed: () {
                                _searchController.clear();
                                _runFilter('');
                              },
                            )
                          : null,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide.none,
                      ),
                      filled: true,
                      fillColor: const Color.fromARGB(255, 235, 238, 221),
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                ),

                Expanded(
                  child: _filteredCommunities.isEmpty
                      ? const Center(child: Text("Komunitas tidak ditemukan."))
                      : ListView.builder(
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          itemCount: _filteredCommunities.length,
                          itemBuilder: (context, index) {
                            final c = _filteredCommunities[index];
                            final id = c['id'];
                            final isSelected = _selectedCommunityIds.contains(
                              id,
                            );

                            return CheckboxListTile(
                              key: ValueKey(id),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 10,
                              ),
                              secondary: CircleAvatar(
                                backgroundImage: c['logo_url'] != null
                                    ? NetworkImage(c['logo_url'])
                                    : null,
                                child: c['logo_url'] == null
                                    ? const Icon(Icons.group)
                                    : null,
                              ),
                              title: Text(
                                c['name'],
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              subtitle: Text(
                                c['address'] ?? 'Tanpa alamat',
                                maxLines: 1,
                              ),
                              value: isSelected,
                              activeColor: widget.primaryColor,
                              onChanged: (bool? value) {
                                setState(() {
                                  if (value == true) {
                                    _selectedCommunityIds.add(id);
                                  } else {
                                    _selectedCommunityIds.remove(id);
                                  }
                                });
                              },
                            );
                          },
                        ),
                ),
              ],
            ),
    );
  }
}
