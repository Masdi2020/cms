import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_spacing.dart';

class ResponsiveGrid extends StatelessWidget {
  const ResponsiveGrid({
    super.key,
    required this.children,
    this.minItemWidth = 240,
  });
  final List<Widget> children;
  final double minItemWidth;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final gap = AppSpacing.of(context).md;
      final fontSize = Theme.of(context).textTheme.labelMedium!.fontSize!;
      final minimumWidth =
          minItemWidth *
          MediaQuery.textScalerOf(context).scale(fontSize) /
          fontSize;
      final columns = ((constraints.maxWidth + gap) / (minimumWidth + gap))
          .floor()
          .clamp(1, math.max(1, children.length))
          .toInt();
      final width = (constraints.maxWidth - gap * (columns - 1)) / columns;
      return Column(
        spacing: gap,
        children: [
          for (var start = 0; start < children.length; start += columns)
            IntrinsicHeight(
              child: Row(
                spacing: gap,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (
                    var i = start;
                    i < math.min(start + columns, children.length);
                    i++
                  )
                    SizedBox(width: width, child: children[i]),
                ],
              ),
            ),
        ],
      );
    },
  );
}
