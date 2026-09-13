import "package:flutter/material.dart";
import "package:gap/gap.dart";
import "package:google_fonts/google_fonts.dart";
import "package:lottie/lottie.dart";

class Tagged extends StatefulWidget {
  Map<dynamic, dynamic> usermap;
  Tagged({super.key, required this.usermap});

  @override
  State<Tagged> createState() => _TaggedState();
}

class _TaggedState extends State<Tagged> {
  late Map<dynamic, dynamic> usermap;

  @override
  void initState() {
    usermap = widget.usermap;
    super.initState();
  }

  List posts = [];
  @override
  Widget build(BuildContext context) {
    return posts.length != 0
        ? SingleChildScrollView()
        : Expanded(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: double.maxFinite,
            height: 170,
            decoration: BoxDecoration(
              image: DecorationImage(image: AssetImage("images/illustrations/no-mentioned.png"),
                  fit: BoxFit.contain),
            ),
          ),
          Gap(10),
          Text(
            "No Tagged Post",
            textAlign: TextAlign.center,
            style: GoogleFonts.varelaRound(
                fontSize: 15,
                color: Theme.of(context).colorScheme.primary,
                fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }
}
