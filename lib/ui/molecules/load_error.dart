import '../theme/app_spacing.dart';

import 'package:flutter/material.dart';

import '../../utils/error_message.dart';

class LoadError extends StatelessWidget {
  const LoadError(this.error, this.retry, {super.key});
  final Object error;
  final VoidCallback retry;
  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: EdgeInsets.all(AppSpacing.of(context).section),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.cloud_off_outlined,
            size: 48,
            color: Theme.of(context).colorScheme.error,
          ),
          SizedBox(height: AppSpacing.of(context).md),
          Text(
            errorMessage(error),
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyLarge,
          ),
          SizedBox(height: AppSpacing.of(context).lg),
          FilledButton(onPressed: retry, child: const Text('Coba lagi')),
        ],
      ),
    ),
  );
}
