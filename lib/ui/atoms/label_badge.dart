import 'package:flutter/material.dart';

import '../theme/app_spacing.dart';

enum BadgeTone { neutral, blue, amber, green, red }

class LabelBadge extends StatelessWidget {
  const LabelBadge({super.key, required this.label, required this.tone});
  final String label;
  final BadgeTone tone;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final (background, foreground) = switch (tone) {
      BadgeTone.blue =>
        dark
            ? (const Color(0xFF1E3A8A), const Color(0xFFDBEAFE))
            : (const Color(0xFFDBEAFE), const Color(0xFF1E40AF)),
      BadgeTone.amber =>
        dark
            ? (const Color(0xFF78350F), const Color(0xFFFEF3C7))
            : (const Color(0xFFFEF3C7), const Color(0xFF92400E)),
      BadgeTone.green =>
        dark
            ? (const Color(0xFF14532D), const Color(0xFFDCFCE7))
            : (const Color(0xFFDCFCE7), const Color(0xFF166534)),
      BadgeTone.red =>
        dark
            ? (const Color(0xFF7F1D1D), const Color(0xFFFEE2E2))
            : (const Color(0xFFFEE2E2), const Color(0xFF991B1B)),
      BadgeTone.neutral =>
        dark
            ? (const Color(0xFF374151), const Color(0xFFF3F4F6))
            : (const Color(0xFFF3F4F6), const Color(0xFF374151)),
    };
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: AppSpacing.of(context).sm,
        vertical: AppSpacing.of(context).xs,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelMedium
            ?.copyWith(color: foreground, fontWeight: FontWeight.w600),
      ),
    );
  }
}
