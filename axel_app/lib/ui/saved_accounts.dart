import 'dart:async';
import 'dart:convert';

import 'package:axel_project/ui/custom_widgets/verified_icon.dart';
import 'package:flutter/cupertino.dart';
import 'package:gap/gap.dart';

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
import 'custom_widgets/text_widgets.dart';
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
    initialze_saved_accounts();
    super.initState();
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.background,
      body: Container(
        width: MediaQuery.of(context).size.width,
        height: MediaQuery.of(context).size.height,
        child:  SingleChildScrollView(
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
              Gap(20),
              Text(
                "Accounts on this device",
                textAlign: TextAlign.center,
                style: GoogleFonts.varelaRound(
                  fontSize: 20,
                  color: Theme.of(context).colorScheme.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Gap(30),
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
              Gap(40),
              GestureDetector(
                onTap: () {
                  Navigator.of(context).push(MaterialPageRoute(
                    builder: (context) => SecondPage(),
                  ));
                },
                child: Text(
                  "Add account",
                  style: GoogleFonts.varelaRound(
                      fontWeight: FontWeight.normal,
                      decoration: TextDecoration.underline,
                      color: Colors.blue,
                      fontSize: 16),
                ),
              )
            ],
          ),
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
  late TextEditingController controller;

  @override
  void initState() {
    account = widget.account;
    controller = new TextEditingController();
    super.initState();
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
        margin: EdgeInsets.symmetric(horizontal: 5, vertical: 10),
        width: 175,
        height: 175,
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.background,
          shape: BoxShape.rectangle,
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: Theme.of(context).colorScheme.secondary, width: 0.2)
        ),
        alignment: Alignment.center,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Align(
              child: StoryWidget(
                size: 85,
                first_spacing: 0,
                margin: EdgeInsets.zero,
                second_spacing: 0,
                boxDec: account.containsKey("profile")
                    ? customImageDec(account["profile"].toString())
                    : defaultImageDec(),
              ),
            ),
            Gap(5),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  account["nickname"].toString().length >= 15
                      ? "${account["nickname"].toString().substring(0, 14)}..."
                      : account["nickname"].toString(),
                  style: GoogleFonts.varelaRound(
                      color: Theme.of(context).colorScheme.primary, fontSize: 13),
                  overflow: TextOverflow.ellipsis,
                  softWrap: true,
                  maxLines: 1,
                ),
                Gap(5),
                Visibility(
                  visible: account!["verified"] == true,
                  child: VerifiedIcon(size: 16,)
                ),
              ],
            ),
            Gap(7),
            Container(
              height: 27,
              width: double.maxFinite,
              margin: EdgeInsets.symmetric(horizontal: 10),
              decoration: BoxDecoration(borderRadius: BorderRadius.circular(25)),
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
                            borderRadius: BorderRadius.circular(25),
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

  Future<void> login() async {
    show_enter_password();

  }

  Future<void> check_if_user_is_online(String email, String password)async{
    FirebaseDatabase.instance.ref("users").once(DatabaseEventType.value).then((value){
      DataSnapshot snapshot = value.snapshot;
      bool can_sign_in = false;
      for(final snap in snapshot.children){
        final user = snap.value as Map<dynamic,dynamic>;
        if(user["email"].toString() ==email){
          can_sign_in = true;
          if(user["online"] == true){
            can_sign_in = false;
          }
        }
      }
      if(can_sign_in == false){
        setState(() {
          is_loading =false;
        });
        show_prevented_sign_in(email);
      }
      else{
        login_with_password(password);
      }
    });
  }
  Future<void> login_with_password(final String password)async{
  try {
  await auth.signInWithEmailAndPassword(email: account["email"].toString(), password: password).whenComplete(() {queryDatabase();});
  }
  on FirebaseAuthException catch (error) {
      setState(() {
      is_loading = false;
      });
      String errorText = "";
      switch (error.code) {
      case 'wrong-password':
      errorText = "Password is incorrect";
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
      show_could_not_sign_in(errorText);
  }
  }


  void show_enter_password(){
    showModalBottomSheet(
        context: context,
        enableDrag: true,
        isDismissible: true,
        isScrollControlled: true,
        backgroundColor: Theme.of(context).colorScheme.brightness == Brightness.light? Theme.of(context).colorScheme.tertiary: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(30))),
        builder: (context) => SingleChildScrollView(
            scrollDirection: Axis.vertical,
            padding:EdgeInsets.only(left: 15, right: 15, bottom: MediaQuery.of(context).viewInsets.bottom),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Gap(10),
                Container(
                  width: double.maxFinite,
                  height: 150,
                  decoration: BoxDecoration(
                    image: DecorationImage(image: AssetImage("images/illustrations/security.png"),
                        fit: BoxFit.contain),
                  ),
                ),
                Gap(10),
                Text(
                  "Enter password ",
                  style: GoogleFonts.varelaRound(
                      color: Theme.of(context).colorScheme.primary,
                      fontSize: 16,
                      fontWeight: FontWeight.w700),
                ),
                Gap(20),
                Container(
                  margin: EdgeInsets.symmetric(horizontal: 30),
                  child: inputEditText(
                      text: "Enter your password",
                      icon: CupertinoIcons.padlock_solid,
                      isPasswordType: true,
                      controller: controller),
                ),
                Gap(20),
                GestureDetector(
                  onTap: () {
                    setState(() {
                      is_loading = true;
                    });
                    final String password = controller.text.toString().trim();
                    Navigator.pop(context);
                    check_if_user_is_online(account["email"].toString(), password);
                  },
                  child: Container(
                    margin: EdgeInsets.symmetric(horizontal: 30),
                    height: 35,
                    width: double.maxFinite,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                        color: Colors.blue,
                        borderRadius: BorderRadius.circular(25)),
                    child:Text(
                      "login",
                      style: GoogleFonts.varelaRound( fontSize: 13, color: Colors.white, fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
                Gap(20),
              ],
            )));
  }
  void show_prevented_sign_in(String email){
    showModalBottomSheet(
        context: context,
        enableDrag: true,
        isDismissible: true,
        isScrollControlled: true,
        backgroundColor: Theme.of(context).colorScheme.brightness == Brightness.light? Theme.of(context).colorScheme.tertiary: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(30))),
        builder: (context) => SingleChildScrollView(
            scrollDirection: Axis.vertical,
            padding:EdgeInsets.only(left: 15, right: 15),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Gap(10),
                Container(
                  width: double.maxFinite,
                  height: 150,
                  decoration: BoxDecoration(
                    image: DecorationImage(image: AssetImage("images/illustrations/security.png"),
                        fit: BoxFit.contain),
                  ),
                ),
                Gap(10),
                Text(
                  "Can't sign in ",
                  style: GoogleFonts.varelaRound(
                      color: Theme.of(context).colorScheme.primary,
                      fontSize: 16,
                      fontWeight: FontWeight.w700),
                ),
                Gap(10),
                Text(
                  "This account is already logged in and active",
                  style: GoogleFonts.varelaRound(
                      color: Theme.of(context).colorScheme.secondary,
                      fontSize: 13,
                      fontWeight: FontWeight.w500),
                ),
                Gap(20),
                GestureDetector(
                  onTap: () {
                    Navigator.pop(context);
                  },
                  child: Container(
                    margin: EdgeInsets.symmetric(horizontal: 30),
                    height: 35,
                    width: double.maxFinite,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                        color: Colors.blue,
                        borderRadius: BorderRadius.circular(25)),
                    child:Text(
                      "Close",
                      style: GoogleFonts.varelaRound( fontSize: 13, color: Colors.white, fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
                Gap(20),
              ],
            )));
  }
  void show_could_not_sign_in(String error){
    showModalBottomSheet(
        context: context,
        enableDrag: true,
        isDismissible: true,
        isScrollControlled: true,
        backgroundColor: Theme.of(context).colorScheme.brightness == Brightness.light? Theme.of(context).colorScheme.tertiary: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(30))),
        builder: (context) => SingleChildScrollView(
            scrollDirection: Axis.vertical,
            padding:EdgeInsets.only(left: 15, right: 15),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Gap(20),
                Container(
                  width: double.maxFinite,
                  height: 150,
                  decoration: BoxDecoration(
                    image: DecorationImage(image: AssetImage("images/illustrations/jinx.png"),
                        fit: BoxFit.contain),
                  ),
                ),
                Gap(10),
                Text(
                  "Could not sign in",
                  style: GoogleFonts.varelaRound(
                      color: Theme.of(context).colorScheme.primary,
                      fontSize: 16,
                      fontWeight: FontWeight.w700),
                ),
                Gap(10),
                Text(
                  "Couldn't sign in. $error",
                  style: GoogleFonts.varelaRound(
                      color: Theme.of(context).colorScheme.secondary,
                      fontSize: 13,
                      fontWeight: FontWeight.w500),
                ),
                Gap(20),
                GestureDetector(
                  onTap: () {
                    Navigator.pop(context);

                  },
                  child: Container(
                    margin: EdgeInsets.symmetric(horizontal: 30),
                    height: 35,
                    width: double.maxFinite,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                        color: Colors.blue,
                        borderRadius: BorderRadius.circular(25)),
                    child:Text(
                      "Close",
                      style: GoogleFonts.varelaRound( fontSize: 13, color: Colors.white, fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
                Gap(20),
              ],
            )));
  }
  void show_signed_in(String username, Map<dynamic,dynamic> usermap){
    showModalBottomSheet(
        context: context,
        enableDrag: true,
        isDismissible: true,
        isScrollControlled: true,
        backgroundColor: Theme.of(context).colorScheme.brightness == Brightness.light? Theme.of(context).colorScheme.tertiary: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(30))),
        builder: (context) => SingleChildScrollView(
            scrollDirection: Axis.vertical,
            padding:EdgeInsets.only(left: 15, right: 15),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Gap(10),
                Container(
                  width: double.maxFinite,
                  height: 150,
                  decoration: BoxDecoration(
                    image: DecorationImage(image: AssetImage("images/illustrations/save_password.png"),
                        fit: BoxFit.contain),
                  ),
                ),
                Gap(10),
                Text(
                  "Successfully signed in",
                  style: GoogleFonts.varelaRound(
                      color: Theme.of(context).colorScheme.primary,
                      fontSize: 16,
                      fontWeight: FontWeight.w700),
                ),
                Gap(15),
                Text(
                  "Successfully signed in as $username",
                  style: GoogleFonts.varelaRound(
                      color: Theme.of(context).colorScheme.secondary,
                      fontSize: 13,
                      fontWeight: FontWeight.w500),
                ),
                Gap(20),
                GestureDetector(
                  onTap: ()async {
                    Navigator.pop(context);
                    FocusScope.of(context).unfocus();
                    Future.delayed(const Duration(seconds: 1));
                    Navigator.of(context).pushAndRemoveUntil(
                      MaterialPageRoute(builder: (context) {
                        return Root(usermap: usermap,);
                      }),
                          (route) => false,
                    );
                  },
                  child: Container(
                    margin: EdgeInsets.symmetric(horizontal: 30),
                    height: 35,
                    width: double.maxFinite,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                        color: Colors.blue,
                        borderRadius: BorderRadius.circular(25)),
                    child:Text(
                      "Next",
                      style: GoogleFonts.varelaRound( fontSize: 13, color: Colors.white, fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
                Gap(20),
              ],
            )));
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
              show_signed_in(user["nickname"].toString(), user);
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
  }

}
