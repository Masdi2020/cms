import 'package:flutter/material.dart';

class AppSpacing {
  const AppSpacing.forWidth(this.width);
  final double width;

  static AppSpacing of(BuildContext context) =>
      AppSpacing.forWidth(MediaQuery.sizeOf(context).width);

  double get _scale => width < 360
      ? 0.85
      : width < 600
      ? 1
      : 1.25;
  double get xxs => 2;
  double get xs => 4;
  double get sm => 8;
  double get md => 12 * _scale;
  double get lg => 16 * _scale;
  double get xl => 20 * _scale;
  double get section => 24 * _scale;
  double get xxl => 32 * _scale;
  double get page => width < 360
      ? 12
      : width < 600
      ? 20
      : 32;
  double get card => width < 360
      ? 12
      : width < 600
      ? 18
      : 24;

  EdgeInsets get pagePadding => EdgeInsets.all(page);
  // Leave room below scrollable content for the floating action button.
  EdgeInsets pageWithAction(double actionHeight) => EdgeInsets.fromLTRB(
    page,
    lg,
    page,
    actionHeight > 0 ? actionHeight + kFloatingActionButtonMargin + lg : lg,
  );
}
