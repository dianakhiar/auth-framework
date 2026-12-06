import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../services/auth_service.dart';

class UserManagementPage extends StatelessWidget {
  const UserManagementPage({super.key});

  static const _roles = <String, String>{
    'user': 'User',
    'staff': 'Staff',
    'customservices': 'Custom Services',
    'suplayer': 'Supplier',
    'admin': 'Admin',
    'owner': 'Owner',
  };

  Future<void> _updateUser(
    BuildContext context,
    DocumentReference<Map<String, dynamic>> reference,
    Map<String, Object?> changes,
  ) async {
    try {
      await reference.update({
        ...changes,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Data user diperbarui')));
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Gagal memperbarui user: $error')));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!AuthService.isOwner()) {
      return Scaffold(
        appBar: AppBar(title: const Text('Manajemen user')),
        body: const Center(child: Text('Anda tidak memiliki akses.')),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Manajemen user')),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance.collection('users').snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Text('Gagal memuat daftar user: ${snapshot.error}'),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final users = snapshot.data!.docs;
          if (users.isEmpty) {
            return const Center(child: Text('Belum ada user.'));
          }

          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: users.length,
            itemBuilder: (context, index) {
              final document = users[index];
              final profile = document.data();
              final name = profile['name'] as String? ?? '';
              final email =
                  profile['email'] as String? ?? 'Email tidak tersedia';
              final role = profile['role'] as String? ?? 'user';
              final status = profile['status'] as String? ?? 'approved';
              final active = profile['active'] as bool? ?? true;
              final isCurrentUser = document.id == AuthService.currentUser?.uid;

              return Card(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Column(
                    children: [
                      ListTile(
                        leading: const CircleAvatar(
                          child: Icon(Icons.person_outline),
                        ),
                        title: Text(name.isEmpty ? email : name),
                        subtitle: Text(
                          '$email\nPeran: $role · Status: $status'
                          '${status == 'approved' ? ' · ${active ? 'Aktif' : 'Nonaktif'}' : ''}',
                        ),
                        isThreeLine: true,
                      ),
                      if (!isCurrentUser)
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: DropdownButtonFormField<String>(
                            initialValue:
                                _roles.containsKey(role) ? role : null,
                            decoration: const InputDecoration(
                              labelText: 'Peran pengguna',
                              prefixIcon: Icon(Icons.badge_outlined),
                            ),
                            items:
                                _roles.entries
                                    .map(
                                      (entry) => DropdownMenuItem(
                                        value: entry.key,
                                        child: Text(entry.value),
                                      ),
                                    )
                                    .toList(),
                            onChanged: (newRole) {
                              if (newRole == null || newRole == role) return;
                              _updateUser(context, document.reference, {
                                'role': newRole,
                              });
                            },
                          ),
                        ),
                      if (!isCurrentUser)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                          child: Wrap(
                            spacing: 8,
                            runSpacing: 4,
                            alignment: WrapAlignment.end,
                            children: [
                              if (status == 'pending' || status == 'rejected')
                                FilledButton.tonalIcon(
                                  onPressed:
                                      () => _updateUser(
                                        context,
                                        document.reference,
                                        {'status': 'approved', 'active': true},
                                      ),
                                  icon: const Icon(Icons.check),
                                  label: const Text('Setujui'),
                                ),
                              if (status == 'pending')
                                TextButton.icon(
                                  onPressed:
                                      () => _updateUser(
                                        context,
                                        document.reference,
                                        {'status': 'rejected', 'active': false},
                                      ),
                                  icon: const Icon(Icons.close),
                                  label: const Text('Tolak'),
                                ),
                              if (status == 'approved')
                                OutlinedButton.icon(
                                  onPressed:
                                      () => _updateUser(
                                        context,
                                        document.reference,
                                        {'active': !active},
                                      ),
                                  icon: Icon(
                                    active
                                        ? Icons.pause_circle_outline
                                        : Icons.play_circle_outline,
                                  ),
                                  label: Text(
                                    active ? 'Nonaktifkan' : 'Aktifkan',
                                  ),
                                ),
                            ],
                          ),
                        )
                      else
                        const Padding(
                          padding: EdgeInsets.only(bottom: 12),
                          child: Text('Akun Anda'),
                        ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
