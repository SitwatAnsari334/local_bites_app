import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'firebase_options.dart';
import 'services/role_service.dart';
import 'screens/splash_screen.dart';
import 'screens/admin_dashboard.dart';
import 'Homepage.dart';
import 'university.dart';
import 'LandingPage.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const LocalBitesApp());
}

class LocalBitesApp extends StatelessWidget {
  const LocalBitesApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: StreamBuilder<User?>(
        stream: FirebaseAuth.instance.authStateChanges(),
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const SplashScreen();
          }
          if (!snap.hasData || snap.data == null) {
            return const LandingPage();
          }
          return FutureBuilder<String>(
            future: RoleService.getUserRole(),
            builder: (context, roleSnap) {
              if (roleSnap.connectionState == ConnectionState.waiting) {
                return const Scaffold(
                  body: Center(child: CircularProgressIndicator()),
                );
              }
              if (roleSnap.data == 'admin') {
                return const AdminDashboard();
              }
              return _UserHome();
            },
          );
        },
      ),
    );
  }
}

class _UserHome extends StatefulWidget {
  @override
  State<_UserHome> createState() => _UserHomeState();
}

class _UserHomeState extends State<_UserHome> {
  String? _universityId;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadUniversity();
  }

  Future<void> _loadUniversity() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    final doc = await FirebaseFirestore.instance.collection('users').doc(uid).get();
    if (!mounted) return;
    final uniId = doc.data()?['universityId'] as String?;
    if (uniId == null || uniId.isEmpty) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const UniversitySelectionPage()),
      );
      return;
    }
    setState(() {
      _universityId = uniId;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }
    return HomePage(universityId: _universityId);
  }
}