import '../templates/app_modal.dart';

import 'package:flutter/material.dart';

Future<bool> confirmDelete(
  BuildContext context,
  String name, {
  String action = 'Hapus',
  String? title,
  String? message,
}) async =>
    await showAppModal<bool>(
      context: context,
      builder: (context, bottomSheet) => AppModal(
        bottomSheet: bottomSheet,
        icon: Icon(
          Icons.warning_amber_rounded,
          color: Theme.of(context).colorScheme.error,
          size: 32,
        ),
        title: Text(title ?? '$action data?'),
        content: Text(
          message ??
              'Hapus "$name" beserta data terkait? Tindakan ini tidak dapat dibatalkan.',
        ),
        actions: [
          FilledButton.tonal(
            onPressed: () => Navigator.pop(context, false),
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context)
                  .colorScheme
                  .surfaceContainerHighest,
              foregroundColor: Theme.of(context).colorScheme.primary,
            ),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            child: Text(action),
          ),
        ],
      ),
    ) ??
    false;
