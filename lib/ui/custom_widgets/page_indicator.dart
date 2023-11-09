import 'package:flutter/material.dart';

class PageIndicator extends StatefulWidget {
  PageIndicator({super.key, required this.active, this.expand = true});
  bool expand;
  bool active;

  @override
  State<PageIndicator> createState() => _PageIndicatorState();
}

class _PageIndicatorState extends State<PageIndicator> {
  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      margin: EdgeInsets.symmetric(
          horizontal: widget.expand & widget.active ? 4 : 2, vertical: 6),
      height: 5,
      width: widget.expand & widget.active ? 15 : 5,
      decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(6),
          color: widget.active ? Colors.white : Colors.white.withOpacity(0.4)),
      duration: Duration(milliseconds: 350),
    );
  }
}
