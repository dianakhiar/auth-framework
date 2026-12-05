import 'package:flutter/material.dart';

import '../services/auth_service.dart';
import 'login_page.dart';

class SessionPage extends StatelessWidget {
  const SessionPage({super.key});

  @override
  Widget build(BuildContext context) {
    final user = AuthService.currentUser;

    return Scaffold(
      appBar: AppBar(title: const Text('Auth Framework')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.verified_user_outlined, size: 48),
              const SizedBox(height: 16),
              const Text('Sesi aktif'),
              const SizedBox(height: 8),
              Text(user?.email ?? ''),
              const SizedBox(height: 4),
              Text('Peran: ${AuthService.role ?? 'user'}'),
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: () async {
                  await AuthService.logout();
                  if (!context.mounted) return;
                  Navigator.of(context).pushAndRemoveUntil(
                    MaterialPageRoute(builder: (_) => const LoginPage()),
                    (_) => false,
                  );
                },
                icon: const Icon(Icons.logout),
                label: const Text('Keluar'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
