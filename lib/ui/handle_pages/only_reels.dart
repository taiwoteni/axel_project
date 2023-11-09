import "package:flutter/material.dart";
import "package:google_fonts/google_fonts.dart";
import "package:lottie/lottie.dart";

class OnlyReels extends StatefulWidget {
  Map<dynamic, dynamic> usermap;
  OnlyReels({super.key, required this.usermap});

  @override
  State<OnlyReels> createState() => _OnlyReelsState();
}

class _OnlyReelsState extends State<OnlyReels> {
  late Map<dynamic, dynamic> usermap;
  List posts = [];
  @override
  void initState() {
    usermap = widget.usermap;
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return posts.length != 0
        ? SingleChildScrollView()
        : Container(
            height: double.maxFinite,
            width: 260,
            alignment: Alignment.center,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  alignment: Alignment.center,
                  width: MediaQuery.of(context).size.width,
                  height: 260,
                  child: Lottie.asset("lottie/nothin.json",
                      repeat: true,
                      width: MediaQuery.of(context).size.width,
                      height: 240,
                      fit: BoxFit.contain),
                ),
                Text(
                  "No Posts Available",
                  textAlign: TextAlign.center,
                  style: GoogleFonts.varelaRound(
                      fontSize: 15,
                      color: Colors.black,
                      fontWeight: FontWeight.bold),
                ),
              ],
            ),
          );
  }
}
