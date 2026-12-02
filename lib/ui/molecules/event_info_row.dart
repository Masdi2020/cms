import '../theme/app_spacing.dart';

import 'package:flutter/material.dart';

class EventInfoRow extends StatelessWidget {
  const EventInfoRow({super.key, required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Row(
    spacing: AppSpacing.of(context).md,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Icon(icon, size: 20, color: Theme.of(context).colorScheme.primary),
      Expanded(child: Text(text)),
    ],
  );
}
