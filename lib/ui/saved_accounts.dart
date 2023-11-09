import 'dart:async';
import 'dart:convert';

import 'custom_widgets/frosted_glass.dart';
import 'custom_widgets/header_text.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lottie/lottie.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'custom_widgets/image_decorations.dart';
import 'custom_widgets/story_widget.dart';
import 'home.dart';
import 'login_page.dart';

class SavedAccounts extends StatefulWidget {
  const SavedAccounts({super.key});

  @override
  State<SavedAccounts> createState() => _SavedAccountsState();
}

class _SavedAccountsState extends State<SavedAccounts> {
  List saved_accounts = [];

  Future<void> initialze_saved_accounts() async {
    final SharedPreferences user_store = await SharedPreferences.getInstance();
    if (user_store.containsKey("saved_users")) {
      saved_accounts =
          json.decode(user_store.getString("saved_users").toString());
    }
    setState(() {});
  }

  @override
  void initState() {
    SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle.light.copyWith(
        systemNavigationBarIconBrightness: Brightness.light,
        systemNavigationBarColor: Colors.purpleAccent.shade700.withOpacity(0.9),
        statusBarIconBrightness: Brightness.light));
    initialze_saved_accounts();
    super.initState();
  }

  @override
  void didUpdateWidget(Widget oldWidget) {
    SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle.light.copyWith(
        systemNavigationBarIconBrightness: Brightness.light,
        systemNavigationBarColor: Colors.purpleAccent.shade700.withOpacity(0.9),
        statusBarIconBrightness: Brightness.light));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: FrostedGlass(
        width: double.maxFinite,
        height: double.maxFinite,
        colors: [Colors.blue.withOpacity(0.9), Colors.blue.withOpacity(0.9), Colors.blue.withOpacity(1), Colors.purpleAccent.shade700.withOpacity(0.9)],
        radius: 0,
        start: Alignment.topCenter,
        end: Alignment.bottomCenter,
        child: Column(
          children: [
            Container(
              width: MediaQuery.of(context).size.width,
              padding: const EdgeInsets.only(top: 60, left: 9, right: 20),
              height: 90,
              alignment: Alignment.bottomCenter,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(child: Container()),
                ],
              ),
            ),
            const SizedBox(
              height: 20,
            ),
            HeaderText(
              text: "Saved Accounts",
              fontSize: 20,
              color: Colors.white,
            ),
            const SizedBox(
              height: 30,
            ),
            Expanded(
                child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    ...List.generate(
                        saved_accounts.length,
                            (index) =>
                            saved_account(account: saved_accounts[index]))
                  ],
                ),
                SizedBox(
                  height: 40,
                ),
                GestureDetector(
                  onTap: () {
                    Navigator.of(context).push(MaterialPageRoute(
                      builder: (context) => SecondPage(),
                    ));
                  },
                  child: Text(
                    "Add account + ",
                    style: GoogleFonts.varelaRound(
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                        fontSize: 16),
                  ),
                )
              ],
            ))
          ],
        ),
      ),
    );
  }
}

class saved_account extends StatefulWidget {
  Map<dynamic, dynamic> account;
  saved_account({super.key, required this.account});

  @override
  State<saved_account> createState() => _saved_accountState();
}

class _saved_accountState extends State<saved_account> {
  Map<dynamic, dynamic> account = {};
  DatabaseReference dbase = FirebaseDatabase.instance.ref("users");
  FirebaseAuth auth = FirebaseAuth.instance;
  bool is_loading = false;

  @override
  void initState() {
    account = widget.account;
    super.initState();
  }

  Future<void> login() async {
    try {
      setState(() {
        is_loading = true;
      });
      auth
          .signInWithEmailAndPassword(
              email: account["email"].toString(),
              password: account["password"].toString())
          .whenComplete(() {
        queryDatabase();
      });
    } on FirebaseAuthException catch (error) {
      setState(() {
        is_loading = false;
      });
      String errorText = "";
      switch (error.code) {
        case 'wrong-password':
          errorText = "Password isn't correct";
          break;
        case 'invalid-email':
          errorText = "Please use a valid email";
          break;
        case 'user-not-found':
          errorText = "User does not exist";
          break;
        case 'network-request-failed':
          errorText = "No internet connection";
          break;
        default:
          errorText = "Unknown Problem occurred";
          break;
      }
      SnackBar snackBar = SnackBar(
        behavior: SnackBarBehavior.floating,
        elevation: 0,
        content: Text(
          errorText,
          style: GoogleFonts.varelaRound(
              fontSize: 13, color: Colors.white, fontWeight: FontWeight.w600),
        ),
        margin: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        duration: Duration(seconds: 2),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        backgroundColor: Colors.black87,
      );
      ScaffoldMessenger.of(context).showSnackBar(snackBar);
    }
  }

  void queryDatabase() {
    dbase.once().then((value) {
      if (value.snapshot != null) {
        Map<dynamic, dynamic> map =
            value.snapshot.value as Map<dynamic, dynamic>;
        map.forEach((key, value) {
          if (key == FirebaseAuth.instance.currentUser!.uid) {
            Map<dynamic, dynamic> user = value;
            dbase
                .child(user["uid"].toString())
                .update({"online": true}).whenComplete(() {
              saveUserData(user);
            });
          }
        });

        print("Query result: ${value.snapshot.value}");
      }
    });
  }

  void saveUserData(Map<dynamic, dynamic> gson) async {
    final SharedPreferences user_store = await SharedPreferences.getInstance();
    user_store.setString("userdata", json.encode(gson));
    Timer(const Duration(seconds: 7), () {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (context) {
          return const Root();
        }),
        (route) => false,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
        width: 170,
        height: 170,
        padding: EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.2),
          shape: BoxShape.rectangle,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            StoryWidget(
              size: 70,
              first_spacing: 0,
              second_spacing: 0,
              boxDec: account.containsKey("profile")
                  ? customImageDec(account["profile"].toString())
                  : defaultImageDec(),
            ),
            SizedBox(
              height: 5,
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  account["nickname"].toString().length >= 15
                      ? "${account["nickname"].toString().substring(0, 14)}..."
                      : account["nickname"].toString(),
                  style: GoogleFonts.varelaRound(
                      color: Colors.white, fontSize: 13),
                  overflow: TextOverflow.ellipsis,
                  softWrap: true,
                  maxLines: 1,
                ),
                SizedBox(
                  width: 5,
                ),
                Visibility(
                  visible: account!["verified"] == true,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Container(width: 10, height: 10, decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white),),
                      Icon(
                        Icons.verified_rounded,
                        color: Colors.blue,
                        size: 16,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            SizedBox(height: 7),
            Container(
              height: 27,
              width: double.maxFinite,
              decoration:
                  BoxDecoration(borderRadius: BorderRadius.circular(10)),
              child: ElevatedButton(
                onPressed: () => login(),
                style: ButtonStyle(
                    elevation: MaterialStateProperty.all(0),
                    backgroundColor:
                        MaterialStateProperty.resolveWith((states) {
                      return Colors.blue.withOpacity(1);
                    }),
                    shape: MaterialStateProperty.all<RoundedRectangleBorder>(
                        RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                            side: const BorderSide(
                                width: 0, style: BorderStyle.none)))),
                child: !is_loading
                    ? Text(
                        "Login",
                        style: GoogleFonts.varelaRound(
                            color: Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.w500),
                      )
                    : Lottie.asset("lottie/loading_1.json",
                        width: double.maxFinite,
                        height: double.maxFinite,
                        fit: BoxFit.contain,
                        repeat: true),
              ),
            )
          ],
        ));
  }
}
