import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AdminFoodItems extends StatefulWidget {
  final String? universityId;
  const AdminFoodItems({super.key, this.universityId});

  @override
  State<AdminFoodItems> createState() => _AdminFoodItemsState();
}

class _AdminFoodItemsState extends State<AdminFoodItems> {
  String _searchQuery = '';

  Future<void> _addItem() async {
    final nameCtl = TextEditingController();
    final shopCtl = TextEditingController();
    final priceCtl = TextEditingController();
    final latCtl = TextEditingController(text: '24.8607');
    final lngCtl = TextEditingController(text: '67.0011');
    String selectedIcon = 'fastfood';
    String selectedUniId = widget.universityId ?? '';

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: const Text('Add Food Item'),
          content: SizedBox(
            width: double.maxFinite,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(controller: nameCtl, decoration: const InputDecoration(labelText: 'Food Name', border: OutlineInputBorder())),
                  const SizedBox(height: 10),
                  TextField(controller: shopCtl, decoration: const InputDecoration(labelText: 'Shop Name', border: OutlineInputBorder())),
                  const SizedBox(height: 10),
                  TextField(controller: priceCtl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Price (number)', border: OutlineInputBorder())),
                  const SizedBox(height: 14),
                  const Text('University', style: TextStyle(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 6),
                  SizedBox(
                    height: 40,
                    child: StreamBuilder<QuerySnapshot>(
                      stream: FirebaseFirestore.instance.collection('universities').snapshots(),
                      builder: (context, snap) {
                        if (!snap.hasData) return const SizedBox();
                        return DropdownButtonFormField<String>(
                          initialValue: selectedUniId.isEmpty ? null : selectedUniId,
                          decoration: InputDecoration(
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          ),
                          hint: const Text('Select university'),
                          items: snap.data!.docs.map((d) {
                            final data = d.data() as Map<String, dynamic>;
                            return DropdownMenuItem(
                              value: d.id,
                              child: Text(data['shortName'] as String? ?? '', style: const TextStyle(fontSize: 13)),
                            );
                          }).toList(),
                          onChanged: (v) => setS(() => selectedUniId = v ?? ''),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text('Location (GPS Coordinates)', style: TextStyle(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: latCtl,
                          decoration: const InputDecoration(labelText: 'Latitude', border: OutlineInputBorder(), contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8)),
                          keyboardType: TextInputType.number,
                          style: const TextStyle(fontSize: 13),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: lngCtl,
                          decoration: const InputDecoration(labelText: 'Longitude', border: OutlineInputBorder(), contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8)),
                          keyboardType: TextInputType.number,
                          style: const TextStyle(fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  const Text('Icon'),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    children: [
                      _iconBtn(Icons.fastfood, 'fastfood', selectedIcon, (v) => setS(() => selectedIcon = v)),
                      _iconBtn(Icons.lunch_dining, 'lunch_dining', selectedIcon, (v) => setS(() => selectedIcon = v)),
                      _iconBtn(Icons.ramen_dining, 'ramen_dining', selectedIcon, (v) => setS(() => selectedIcon = v)),
                      _iconBtn(Icons.local_drink, 'local_drink', selectedIcon, (v) => setS(() => selectedIcon = v)),
                      _iconBtn(Icons.local_cafe, 'local_cafe', selectedIcon, (v) => setS(() => selectedIcon = v)),
                    ],
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () async {
                if (nameCtl.text.isEmpty || shopCtl.text.isEmpty || priceCtl.text.isEmpty) return;
                await FirebaseFirestore.instance.collection('food_items').add({
                  'shopName': shopCtl.text.trim(),
                  'subtitle': nameCtl.text.trim(),
                  'price': 'Rs. ${priceCtl.text.trim()}',
                  'category': nameCtl.text.trim(),
                  'rating': '0.0',
                  'distance': '0 km',
                  'imageColor': 'orange',
                  'imageIcon': selectedIcon,
                  'universityId': selectedUniId,
                  'latitude': double.tryParse(latCtl.text.trim()) ?? 24.8607,
                  'longitude': double.tryParse(lngCtl.text.trim()) ?? 67.0011,
                });
                if (!ctx.mounted) return;
                Navigator.pop(ctx);
              },
              style: ElevatedButton.styleFrom(backgroundColor: Colors.deepOrange, foregroundColor: Colors.white),
              child: const Text('Add'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _iconBtn(IconData icon, String val, String cur, ValueChanged<String> onTap) {
    return GestureDetector(
      onTap: () => onTap(val),
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: cur == val ? Colors.deepOrange : Colors.grey.shade200,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, color: cur == val ? Colors.white : Colors.black87, size: 24),
      ),
    );
  }

  Future<void> _deleteItem(String docId) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete'),
        content: const Text('Delete this item?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await FirebaseFirestore.instance.collection('food_items').doc(docId).delete();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Food Items', style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white, elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black87),
          onPressed: () => Navigator.pop(context, true),
        ),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collection('food_items').snapshots(),
        builder: (context, snap) {
          if (snap.hasError) return Center(child: Text('Error: ${snap.error}'));
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          var docs = snap.data!.docs;
          if (_searchQuery.isNotEmpty) {
            docs = docs.where((d) {
              final data = d.data() as Map<String, dynamic>;
              final q = _searchQuery.toLowerCase();
              return (data['shopName'] as String? ?? '').toLowerCase().contains(q) ||
                  (data['subtitle'] as String? ?? '').toLowerCase().contains(q);
            }).toList();
          }
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: TextField(
                  onChanged: (v) => setState(() => _searchQuery = v),
                  decoration: InputDecoration(
                    hintText: 'Search items...',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(icon: const Icon(Icons.clear), onPressed: () => setState(() => _searchQuery = ''))
                        : null,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                    filled: true, fillColor: Colors.grey[100],
                  ),
                ),
              ),
              Expanded(
                child: docs.isEmpty
                    ? const Center(child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [Icon(Icons.inbox_outlined, size: 48, color: Colors.grey), SizedBox(height: 12), Text('No items', style: TextStyle(color: Colors.grey))],
                      ))
                    : GridView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2, childAspectRatio: 0.85, crossAxisSpacing: 12, mainAxisSpacing: 12,
                        ),
                        itemCount: docs.length,
                        itemBuilder: (_, i) => _buildCard(docs[i].id, docs[i].data() as Map<String, dynamic>),
                      ),
              ),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _addItem,
        backgroundColor: Colors.deepOrange,
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }

  Widget _buildCard(String docId, Map<String, dynamic> data) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: Colors.deepOrange.shade50, shape: BoxShape.circle),
            child: Icon(_parseIcon(data['imageIcon'] as String?), size: 40, color: Colors.deepOrange),
          ),
          const SizedBox(height: 8),
          Text(data['shopName'] as String? ?? '', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
          Text(data['subtitle'] as String? ?? '', style: TextStyle(fontSize: 11, color: Colors.grey[600])),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
            decoration: BoxDecoration(color: Colors.deepOrange, borderRadius: BorderRadius.circular(12)),
            child: Text(data['price'] as String? ?? '', style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
          ),
          IconButton(
            icon: const Icon(Icons.delete, size: 18, color: Colors.red),
            onPressed: () => _deleteItem(docId),
          ),
        ],
      ),
    );
  }

  IconData _parseIcon(String? str) {
    switch (str) {
      case 'lunch_dining': return Icons.lunch_dining;
      case 'ramen_dining': return Icons.ramen_dining;
      case 'fastfood': return Icons.fastfood;
      case 'local_drink': return Icons.local_drink;
      case 'local_cafe': return Icons.local_cafe;
      default: return Icons.fastfood;
    }
  }
}
