import 'package:flutter/material.dart';

import '../services/auth_service.dart';
import 'profile_page.dart';
import 'user_management_page.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final canManageUsers = AuthService.isOwner();

    return Scaffold(
      appBar: AppBar(title: const Text('Pengaturan')),
      body: ListView(
        children: [
          ListTile(
            leading: const Icon(Icons.person_outline),
            title: const Text('Profil'),
            subtitle: const Text('Lihat dan ubah nama profil'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              Navigator.of(
                context,
              ).push(MaterialPageRoute(builder: (_) => const ProfilePage()));
            },
          ),
          if (canManageUsers)
            ListTile(
              leading: const Icon(Icons.manage_accounts_outlined),
              title: const Text('Manajemen user'),
              subtitle: const Text('Kelola persetujuan dan akses akun'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const UserManagementPage()),
                );
              },
            ),
        ],
      ),
    );
  }
}
