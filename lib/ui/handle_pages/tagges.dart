import "package:flutter/material.dart";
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
