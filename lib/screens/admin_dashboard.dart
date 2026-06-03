import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../LandingPage.dart';
import 'admin_food_items.dart';
import 'admin_universities.dart';


class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  String? _selectedUniversity;
  String? _selectedUniversityId;
  int _selectedNav = 0;

  void _logout() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Logout'),
        content: const Text('Are you sure?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          TextButton(
            onPressed: () {
              FirebaseAuth.instance.signOut();
              Navigator.pushAndRemoveUntil(
                context, MaterialPageRoute(builder: (_) => const LandingPage()), (r) => false);
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Logout'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: _selectedNav == 0
          ? AppBar(
              title: const Text('Admin Dashboard',
                  style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold)),
              backgroundColor: Colors.white,
              elevation: 0,
              actions: [
                IconButton(
                  icon: const Icon(Icons.school, color: Colors.deepOrange),
                  tooltip: 'Select University',
                  onPressed: () => _pickUniversity(),
                ),
                IconButton(
                  icon: const Icon(Icons.logout, color: Colors.deepOrange),
                  onPressed: _logout,
                ),
              ],
            )
          : null,
      body: _selectedNav == 0
          ? _buildDashboard()
          : _selectedNav == 1
              ? AdminFoodItems(universityId: _selectedUniversityId)
              : AdminUniversities(),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedNav,
        onTap: (i) => setState(() => _selectedNav = i),
        selectedItemColor: Colors.deepOrange,
        unselectedItemColor: Colors.grey,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.dashboard), label: 'Dashboard'),
          BottomNavigationBarItem(icon: Icon(Icons.fastfood), label: 'Food Items'),
          BottomNavigationBarItem(icon: Icon(Icons.school), label: 'Universities'),
        ],
      ),
    );
  }

  Future<void> _pickUniversity() async {
    final result = await showModalBottomSheet<Map<String, String>>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(width: 40, height: 4,
                decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(2))),
              const SizedBox(height: 16),
              const Text('Select University', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              SizedBox(
                height: 200,
                child: StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance.collection('universities').snapshots(),
                  builder: (context, snap) {
                    if (!snap.hasData) return const Center(child: CircularProgressIndicator());
                    final docs = snap.data!.docs;
                    return ListView.separated(
                      itemCount: docs.length,
                      separatorBuilder: (_, _) => const Divider(height: 1),
                      itemBuilder: (_, i) {
                        final d = docs[i];
                        final data = d.data() as Map<String, dynamic>;
                        return ListTile(
                          leading: const Icon(Icons.school, color: Colors.deepOrange),
                          title: Text(data['fullName'] as String? ?? ''),
                          subtitle: Text(data['shortName'] as String? ?? ''),
                          onTap: () => Navigator.pop(ctx, {
                            'id': d.id,
                            'name': data['fullName'] as String? ?? '',
                          }),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
    if (result != null) {
      setState(() {
        _selectedUniversity = result['name'];
        _selectedUniversityId = result['id'];
      });
    }
  }

  Widget _buildDashboard() {
    return RefreshIndicator(
      onRefresh: () async => setState(() {}),
      color: Colors.deepOrange,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance.collection('food_items').snapshots(),
            builder: (context, snap) {
              final totalItems = snap.data?.docs.length ?? 0;
              final isLoading = snap.connectionState == ConnectionState.waiting;
              return SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [Colors.deepOrange.shade400, Colors.deepOrange.shade700],
                        ),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        children: [
                          const CircleAvatar(
                            radius: 25,
                            backgroundColor: Colors.white,
                            child: Icon(Icons.admin_panel_settings, size: 30, color: Colors.deepOrange),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('Admin Panel', style: TextStyle(color: Colors.white70, fontSize: 12)),
                                const Text('Dashboard',
                                    style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
                                if (_selectedUniversity != null)
                                  Text(_selectedUniversity!,
                                      style: const TextStyle(color: Colors.white70, fontSize: 11)),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      height: 100,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        children: [
                          _statCard('Food Items', isLoading ? '...' : totalItems.toString(), Icons.fastfood),
                          const SizedBox(width: 12),
                          _statCard('Universities', '3', Icons.school),
                          const SizedBox(width: 12),
                          _statCard('Reviews', isLoading ? '...' : '$totalItems', Icons.rate_review),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    const Text('Quick Actions',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87)),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _actionCard(Icons.add_circle, 'Add Food', Colors.deepOrange, () {
                            Navigator.push(context, MaterialPageRoute(builder: (_) =>
                                AdminFoodItems(universityId: _selectedUniversityId)));
                          }),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _actionCard(Icons.school, 'Manage Universities', Colors.blue, () {
                            Navigator.push(context, MaterialPageRoute(builder: (_) =>
                                const AdminUniversities()));
                          }),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    const Text('Recent Items',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87)),
                    const SizedBox(height: 12),
                    if (isLoading)
                      const Center(child: CircularProgressIndicator())
                    else if (totalItems == 0)
                      const Padding(
                        padding: EdgeInsets.only(top: 20),
                        child: Center(child: Text('No food items yet', style: TextStyle(color: Colors.grey))),
                      )
                    else
                      ...List.generate(snap.data!.docs.length > 3 ? 3 : snap.data!.docs.length, (i) {
                        final doc = snap.data!.docs[i];
                        final data = doc.data() as Map<String, dynamic>;
                        return _foodItemRow(
                          data['shopName'] as String? ?? '',
                          data['price'] as String? ?? '',
                        );
                      }),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _statCard(String title, String value, IconData icon) {
    return Container(
      width: 130,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 22, color: Colors.deepOrange),
          const Spacer(),
          Text(value, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          Text(title, style: TextStyle(fontSize: 11, color: Colors.grey.shade600)),
        ],
      ),
    );
  }

  Widget _actionCard(IconData icon, String label, Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withValues(alpha: 0.2)),
        ),
        child: Column(
          children: [
            Icon(icon, size: 36, color: color),
            const SizedBox(height: 8),
            Text(label, style: TextStyle(fontWeight: FontWeight.w600, color: color, fontSize: 13)),
          ],
        ),
      ),
    );
  }

  Widget _foodItemRow(String name, String price) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(name, style: const TextStyle(fontWeight: FontWeight.w600)),
          Text(price, style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.deepOrange)),
        ],
      ),
    );
  }
}
