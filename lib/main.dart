import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'firebase_options.dart';
import 'auth/login_page.dart';
import 'auth/session_page.dart';
import 'services/auth_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  // Simpan cache Firestore secara lokal agar data yang pernah dibuka tetap
  // dapat dibaca dan penulisan dapat antre saat koneksi terputus.
  FirebaseFirestore.instance.settings = const Settings(
    persistenceEnabled: true,
  );
  await AuthService.restoreSession();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Auth Framework',
      home:
          AuthService.currentUser == null
              ? const LoginPage()
              : const SessionPage(),
    );
  }
}
