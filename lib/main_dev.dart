import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';

import 'firebase_options_dev.dart';
import 'auth/login_page.dart';
import 'auth/session_page.dart';
import 'services/auth_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(options: DevFirebaseOptions.currentPlatform);

  await AuthService.restoreSession();
  runApp(const MyAppDev());
}

class MyAppDev extends StatelessWidget {
  const MyAppDev({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Auth Framework (DEV)',

      home: Stack(
        children: [
          AuthService.currentUser == null
              ? const LoginPage()
              : const SessionPage(),

          // 🔴 Banner DEV
          Positioned(
            top: 0,
            right: 0,
            child: Banner(
              message: 'DEV',
              location: BannerLocation.topEnd,
              color: Colors.red,
            ),
          ),
        ],
      ),
    );
  }
}
