import '../theme/app_spacing.dart';

import 'package:flutter/material.dart';

import '../../models/db_row.dart';
import '../atoms/role_badge.dart';
import '../atoms/user_avatar.dart';

class UserCard extends StatelessWidget {
  const UserCard({
    super.key,
    required this.user,
    required this.onEdit,
    this.onDelete,
  });
  final DbRow user;
  final VoidCallback onEdit;
  final VoidCallback? onDelete;
  @override
  Widget build(BuildContext context) => Card(
    child: ListTile(
      leading: UserAvatar(name: user['name'] as String? ?? ''),
      title: Text(
        user['name'],
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '@${user['username'] ?? '-'}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          Text(
            user['email'] ?? '',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          SizedBox(height: AppSpacing.of(context).xs),
          RoleBadge(
            label: user['role'] == 'admin' ? 'Administrator' : 'Pengguna',
          ),
        ],
      ),
      isThreeLine: true,
      onTap: onEdit,
      trailing: onDelete == null
          ? null
          : PopupMenuButton<String>(
              tooltip: 'Tindakan pengguna',
              onSelected: (_) => onDelete?.call(),
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'delete', child: Text('Hapus pengguna')),
              ],
            ),
    ),
  );
}
