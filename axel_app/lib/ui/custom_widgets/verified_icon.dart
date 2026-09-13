import "package:flutter/material.dart";

class VerifiedIcon extends StatelessWidget {
  double size;
  VerifiedIcon({super.key, this.size = 18});

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: [
        Container(
          width: size-5,
          height: size-5,
          decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle
          ),
        ),
        Icon(
          Icons.verified_rounded,
          color: Colors.blue,
          size: size,
        ),
      ],
    );
  }
}
