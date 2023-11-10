import 'package:flutter/material.dart';

class HeartAnimation extends StatefulWidget {
  final bool is_animating;
  final Widget child;
  final Duration duration;
  double scale_multiplier;
  final VoidCallback? onEnd;
  HeartAnimation(
      {super.key,
      required this.is_animating,
        this.scale_multiplier = 1.2,
      this.duration = const Duration(milliseconds: 150),
      required this.child,
      this.onEnd});

  @override
  State<HeartAnimation> createState() => _HeartAnimationState();
}

class _HeartAnimationState extends State<HeartAnimation>
    with SingleTickerProviderStateMixin {
  late AnimationController controller;
  late Animation<double> scale;

  @override
  void initState() {
    // TODO: implement initState
    super.initState();
    controller = AnimationController(
        vsync: this,
        duration: Duration(milliseconds: widget.duration.inMilliseconds ~/ 2));
    scale = Tween<double>(begin: 1, end: widget.scale_multiplier).animate(controller);
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(HeartAnimation oldWidget) {
    if (widget.is_animating != oldWidget.is_animating) {
      do_animation();
    }
  }

  Future do_animation() async {
    if (widget.is_animating) {
      await controller.forward();
      await controller.reverse();
      await Future.delayed(Duration(milliseconds: 400));

      if (widget.onEnd != null) {
        widget.onEnd!();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(scale: scale, child: widget.child);
  }
}
