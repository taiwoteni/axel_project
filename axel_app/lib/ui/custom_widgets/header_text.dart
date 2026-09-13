import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class HeaderText extends StatelessWidget {
  String text;
  Color color;
  Alignment textAlign;
  double fontSize;
  EdgeInsetsGeometry padding;
  HeaderText(
      {required this.text,
      this.color = Colors.black,
      this.fontSize = 24,
      this.padding = const EdgeInsets.only(left: 20),
      this.textAlign = Alignment.centerLeft,
      super.key});

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: textAlign,
      child: Padding(
        padding: padding,
        child: Text(
          text,
          style: GoogleFonts.varelaRound(
              fontSize: fontSize, color: Theme.of(context).colorScheme.primary, fontWeight: FontWeight.w900),
        ),
      ),
    );
  }
}
