import 'package:flutter/material.dart';

import '../theme/app_spacing.dart';

Future<T?> showAppModal<T>({
  required BuildContext context,
  required Widget Function(BuildContext context, bool bottomSheet) builder,
  bool dismissible = true,
}) {
  if (MediaQuery.sizeOf(context).width >= 600) {
    return showDialog<T>(
      context: context,
      barrierDismissible: dismissible,
      builder: (context) => builder(context, false),
    );
  }
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    isDismissible: dismissible,
    enableDrag: dismissible,
    showDragHandle: dismissible,
    builder: (context) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: builder(context, true),
    ),
  );
}

class AppModal extends StatelessWidget {
  const AppModal({
    super.key,
    required this.bottomSheet,
    required this.title,
    required this.content,
    required this.actions,
    this.icon,
  });
  final bool bottomSheet;
  final Widget title;
  final Widget content;
  final List<Widget> actions;
  final Widget? icon;

  @override
  Widget build(BuildContext context) {
    final spacing = AppSpacing.of(context);
    if (!bottomSheet) {
      return AlertDialog(
        scrollable: true,
        insetPadding: EdgeInsets.symmetric(
          horizontal: spacing.xl,
          vertical: spacing.section,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        icon: icon,
        title: title,
        content: content,
        actions: actions,
      );
    }
    return SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.9,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Flexible(
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  spacing.page,
                  spacing.page,
                  spacing.page,
                  spacing.sm,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: spacing.lg,
                  children: [
                    if (icon != null)
                      Align(alignment: Alignment.centerLeft, child: icon!),
                    DefaultTextStyle(
                      style: Theme.of(context).textTheme.titleLarge!,
                      child: title,
                    ),
                    content,
                  ],
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(
                spacing.page,
                spacing.xxs,
                spacing.page,
                spacing.lg,
              ),
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: spacing.md,
                  children: [
                    for (final action in actions) Expanded(child: action),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
