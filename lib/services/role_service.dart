import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class RoleService {
  static final FirebaseAuth _auth = FirebaseAuth.instance;
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  static Future<String> getUserRole() async {
    final user = _auth.currentUser;
    if (user == null) return 'none';
    try {
      final doc = await _firestore.collection('users').doc(user.uid).get();
      if (!doc.exists) return 'user';
      return doc.data()?['role'] as String? ?? 'user';
    } catch (_) {
      return 'user';
    }
  }

  static Future<bool> isAdmin() async {
    return await getUserRole() == 'admin';
  }

  static Stream<String> get roleStream => _auth.authStateChanges().asyncMap((user) async {
    if (user == null) return 'none';
    try {
      final doc = await _firestore.collection('users').doc(user.uid).get();
      return doc.data()?['role'] as String? ?? 'user';
    } catch (_) {
      return 'user';
    }
  });

  static Future<void> setRole(String uid, String role) async {
    await _firestore.collection('users').doc(uid).set({'role': role}, SetOptions(merge: true));
  }
}
