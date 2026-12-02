import '../theme/app_spacing.dart';

import 'package:flutter/material.dart';

import '../../models/db_row.dart';
import '../molecules/profile_detail.dart';

class ProfileCard extends StatelessWidget {
  const ProfileCard({
    super.key,
    required this.profile,
    required this.admin,
    required this.onEdit,
  });
  final DbRow profile;
  final bool admin;
  final VoidCallback onEdit;
  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: EdgeInsets.all(AppSpacing.of(context).xl),
      child: Column(
        children: [
          CircleAvatar(
            radius: 36,
            backgroundColor: Theme.of(context).colorScheme.primaryContainer,
            child: Icon(
              Icons.person_outline,
              size: 38,
              color: Theme.of(context).colorScheme.primary,
            ),
          ),
          SizedBox(height: AppSpacing.of(context).md),
          Text(
            profile['name'],
            style: Theme.of(context).textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.bold),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: AppSpacing.of(context).md),
          const Divider(),
          ProfileDetail(
            icon: Icons.alternate_email,
            label: 'Username',
            value: '@${profile['username'] ?? '-'}',
          ),
          ProfileDetail(
            icon: Icons.mail_outline,
            label: 'Email',
            value: profile['email'] ?? '-',
          ),
          ProfileDetail(
            icon: Icons.phone_outlined,
            label: 'Nomor HP',
            value: profile['phone'] ?? 'Belum ditambahkan',
          ),
          ProfileDetail(
            icon: Icons.badge_outlined,
            label: 'Peran',
            value: admin ? 'Administrator' : 'Anggota • peran mengikuti event',
          ),
          SizedBox(height: AppSpacing.of(context).sm),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              icon: const Icon(Icons.edit_outlined),
              label: const Text('Edit profil'),
              onPressed: onEdit,
            ),
          ),
        ],
      ),
    ),
  );
}
