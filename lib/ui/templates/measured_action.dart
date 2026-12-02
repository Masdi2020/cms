import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

class PopInAction extends StatelessWidget {
  const PopInAction({
    super.key,
    required this.child,
    required this.onHeightChanged,
  });

  final Widget child;
  final ValueChanged<double> onHeightChanged;

  @override
  Widget build(BuildContext context) => MeasuredAction(
    onHeightChanged: onHeightChanged,
    child: TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 200),
      curve: Curves.easeOut,
      child: child,
      builder: (context, scale, child) => Transform.scale(
        scale: scale,
        child: Transform.rotate(angle: (scale - 1) * math.pi / 4, child: child),
      ),
    ),
  );
}

class MeasuredAction extends SingleChildRenderObjectWidget {
  const MeasuredAction({
    super.key,
    required super.child,
    required this.onHeightChanged,
  });

  final ValueChanged<double> onHeightChanged;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      RenderMeasuredAction(onHeightChanged);

  @override
  void updateRenderObject(
    BuildContext context,
    RenderMeasuredAction renderObject,
  ) {
    renderObject.onHeightChanged = onHeightChanged;
  }
}

class RenderMeasuredAction extends RenderProxyBox {
  RenderMeasuredAction(this.onHeightChanged);

  ValueChanged<double> onHeightChanged;
  double? _height;

  @override
  void performLayout() {
    super.performLayout();
    if (_height == size.height) return;
    _height = size.height;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (attached) onHeightChanged(size.height);
    });
  }
}
