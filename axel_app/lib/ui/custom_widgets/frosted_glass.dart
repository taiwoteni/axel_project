import 'dart:ui';

import 'package:flutter/material.dart';

class FrostedGlass extends StatelessWidget {
  final double width, height, radius;
  final List<Color> colors;
  final Widget child;
  Alignment start, end;
  BoxDecoration background;
  FrostedGlass({super.key, required this.width, required this.height, required this.colors, required this.child, this.radius = 25,
  this.start = Alignment.topLeft, this.end= Alignment.bottomRight, this.background = const BoxDecoration(color: Colors.transparent)});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: Container(
        width: width,
        height: height,
        decoration: background,
        child: Stack( alignment: Alignment.center, children: [
          BackdropFilter(filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10), child: Container(),),
          Container(width: double.maxFinite, height: double.maxFinite, decoration: BoxDecoration(gradient:  LinearGradient(colors: colors, begin:start, end: end)),),
          child
        ],),
      ),
    );
  }
}
