import 'package:flutter/material.dart';

class ActionHero extends StatelessWidget {
  const ActionHero({super.key, required this.tag, required this.child});

  final Object tag;
  final Widget child;

  @override
  Widget build(BuildContext context) => Hero(
    tag: tag,
    createRectTween: (begin, end) => RectTween(begin: begin, end: end),
    flightShuttleBuilder: (context, animation, direction, from, to) {
      final source = (from.widget as Hero).child;
      final destination = (to.widget as Hero).child;
      return AnimatedBuilder(
        animation: animation,
        builder: (context, _) {
          final progress = direction == HeroFlightDirection.push
              ? animation.value
              : 1 - animation.value;
          return Stack(
            fit: StackFit.expand,
            children: [
              Opacity(opacity: 1 - progress, child: source),
              Opacity(opacity: progress, child: destination),
            ],
          );
        },
      );
    },
    child: child,
  );
}
