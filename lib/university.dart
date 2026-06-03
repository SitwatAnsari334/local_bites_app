import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'Homepage.dart';

class UniversitySelectionPage extends StatefulWidget {
  const UniversitySelectionPage({super.key});

  @override
  State<UniversitySelectionPage> createState() => _UniversitySelectionPageState();
}

class _UniversitySelectionPageState extends State<UniversitySelectionPage> {

  final Color orangeColor = const Color(0xFFFF6600);

  String? selectedUniversity;
  String? selectedUniversityId;

  Future<void> _saveAndContinue() async {
    if (selectedUniversity == null || selectedUniversityId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please select a university first")),
      );
      return;
    }

    // Save university to user's Firestore doc
    final userId = FirebaseAuth.instance.currentUser?.uid;
    if (userId != null) {
      await FirebaseFirestore.instance.collection('users').doc(userId).set({
        'universityId': selectedUniversityId,
        'universityName': selectedUniversity,
      }, SetOptions(merge: true));
    }

    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => HomePage(universityId: selectedUniversityId),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFF9F5),
      body: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 30),
            Icon(Icons.location_on, size: 60, color: orangeColor),
            const Text(
              "Local Bites",
              style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),
            const Text(
              "Select Your University",
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 40, vertical: 10),
              child: Text(
                "Choose your university to find local food near you.",
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.black54),
              ),
            ),
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance.collection('universities').snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return const Center(child: Text('Error loading universities'));
                  }
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  final universities = snapshot.data!.docs;
                  if (universities.isEmpty) {
                    return const Center(child: Text('No universities available'));
                  }
                  return ListView(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    children: universities.map((doc) {
                      final data = doc.data() as Map<String, dynamic>;
                      return _buildUniCard(
                        doc.id,
                        data['shortName'] as String? ?? '',
                        data['fullName'] as String? ?? '',
                      );
                    }).toList(),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: orangeColor,
                  minimumSize: const Size(double.infinity, 55),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(15),
                  ),
                ),
                onPressed: _saveAndContinue,
                child: const Text(
                  "Continue",
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildUniCard(String docId, String shortName, String fullName) {
    bool isSelected = selectedUniversity == shortName;

    return GestureDetector(
      onTap: () {
        setState(() {
          selectedUniversity = shortName;
          selectedUniversityId = docId;
        });
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 15),
        decoration: BoxDecoration(
          color: isSelected ? Colors.orange.shade50 : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? orangeColor : Colors.transparent,
            width: 2,
          ),
        ),
        child: ListTile(
          leading: const Icon(Icons.school),
          title: Text(fullName),
          trailing: isSelected
              ? const Icon(Icons.check_circle, color: Colors.orange)
              : const Icon(Icons.arrow_forward_ios),
        ),
      ),
    );
  }
}