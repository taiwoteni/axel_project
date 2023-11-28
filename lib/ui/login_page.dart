import 'dart:async';
import 'dart:convert';
import 'dart:developer';

import 'package:axel_project/ui/create_account.dart';
import 'package:gap/gap.dart';


import 'custom_widgets/heart_animation.dart';
import 'custom_widgets/text_widgets.dart';
import 'home.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lottie/lottie.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'custom_widgets/header_text.dart';

class SecondPage extends StatefulWidget {
  @override
  SecondPageState createState() => SecondPageState();
}

class SecondPageState extends State<SecondPage> {
  String animation = "lottie/create.json";
  DatabaseReference dbase = FirebaseDatabase.instance.ref();
  late TextEditingController emailController;
  late TextEditingController passwordController;
  late Timer t;

  Map<dynamic,dynamic> usermap = {};

  String errorText = "";
  bool authError = false;
  bool is_loading = false;
  bool save_password = false;
  var profile_pictures = [
    "images/illustrations/boy-1.png",
    "images/illustrations/girl-1.png",
    "images/illustrations/boy-2.png",
    "images/illustrations/girl-2.png",
  ];
  var profile_index = 0;
  bool is_animating_profile = false;

  @override
  void initState() {
    emailController = TextEditingController();
    passwordController = TextEditingController();
    start_profile_animation();
    super.initState();
  }
  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    t.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.background,
      body:SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        child: Container(
          width: MediaQuery.of(context).size.width,
          height: MediaQuery.of(context).size.height,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Align(
                  alignment: Alignment.center,
                  child: imageWidget()
              ),
              Gap(20),
              Text("Hello", style: GoogleFonts.varelaRound(fontSize: 25, color: Theme.of(context).colorScheme.primary, fontWeight: FontWeight.w700),),
              Gap(20),
              Text("Sign into your Axel account", style: GoogleFonts.varelaRound(fontSize: 14, color: Theme.of(context).colorScheme.secondary, fontWeight: FontWeight.w500),),
              Gap(30),
              Container(
                margin: EdgeInsets.symmetric(horizontal: 30),
                child: inputEditText(
                    text: "username or email",
                    icon: CupertinoIcons.person_alt_circle_fill,
                    isPasswordType: false,
                    controller: emailController),
              ),
              Gap(10),
              Container(
                margin: EdgeInsets.symmetric(horizontal: 30),
                child: inputEditText(
                    text: "password",
                    icon: CupertinoIcons.padlock_solid,
                    isPasswordType: true,
                    controller: passwordController),
              ),
              Gap(20),
              GestureDetector(
                onTap: () {
                  if (emailController.text == "" ||
                      passwordController.text == "") {
                  } else {
                    loginAccount();
                  }
                },
                child: Container(
                  margin: EdgeInsets.symmetric(horizontal: 30),
                  height: 45,
                  width: double.maxFinite,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                      color: Colors.blue,
                      borderRadius: BorderRadius.circular(25)),
                  child: !is_loading
                      ? Text(
                    "Login",
                    style: GoogleFonts.varelaRound(
                        color: Colors.white, fontWeight: FontWeight.bold),
                  )
                      : Lottie.asset("lottie/loading_1.json",
                      width: double.maxFinite,
                      height: double.maxFinite,
                      fit: BoxFit.contain,
                      repeat: true),
                ),
              ),
              Gap(40),
              GestureDetector(
                onTap: () {
                  Navigator.of(context)
                      .push(MaterialPageRoute(builder: (context) {
                    return const CreateAccount();
                  }));
                },
                child: Text(
                  "Just new? Get Started",
                  style: GoogleFonts.varelaRound(
                      color: Colors.blue,
                      decoration: TextDecoration.underline,
                      fontSize: 16,
                      fontWeight: FontWeight.normal),
                ),
              )
            ],
          ),
        ),
      ),
    );
  }

  // widgets
  Widget imageWidget() {
    return HeartAnimation(
      is_animating: is_animating_profile,
      duration: const Duration(milliseconds: 350),
      onEnd: () => setState(()=>is_animating_profile= false),
      child: Container(
        width: 100,
        height: 100,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          image: DecorationImage(
            image: AssetImage(profile_pictures[profile_index]),
            fit: BoxFit.cover,
          ),
        ),
      ),
    );
  }
  //methods and voids

  void start_profile_animation() {
    t = Timer.periodic(const Duration(seconds: 5), (timer) {
      setState(() {
        profile_index = profile_index+1<profile_pictures.length? profile_index+1:0;
        is_animating_profile = true;
      });
    });
  }
  Future<void> loginAccount() async {
    if (emailController.text.toString() != "" && passwordController.text.toString() != "") {
      setState(() {
        is_loading = true;
      });
      final String password = passwordController.text.trim();
      final String email = emailController.text.trim();
      check_if_user_is_online(email, password);
    }
    else {
      showSnackBar("Enter both email and password");
    }
  }
  Future<void> check_if_user_is_online(String email, String password)async{
    FirebaseDatabase.instance.ref("users").once(DatabaseEventType.value).then((value){
      DataSnapshot snapshot = value.snapshot;
      bool can_sign_in = false;
      for(final snap in snapshot.children){
        final user = snap.value as Map<dynamic,dynamic>;
        if(user["email"].toString() ==email){
          can_sign_in = true;
          setState(() {
            usermap = user;
          });
          if(user["online"] == true){
            can_sign_in = false;
          }
        }
      }
      if(can_sign_in == false){
        show_prevented_sign_in(email);
        setState(() {
          is_loading = false;
        });
      }
      else{
        continue_sign_in(email, password);
      }
    });
  }
  Future<void> continue_sign_in(String email, String password) async{
    try {
      setState(() {is_loading = true;});
      await FirebaseAuth.instance.signInWithEmailAndPassword(email: email, password: password).whenComplete(() {if (FirebaseAuth.instance.currentUser != null) {
        update_user_as_online(password);
      }});
    }
    on FirebaseAuthException catch (error) {
      log("Error code is  ${error.code}");
      setState(() {
        is_loading = false;});
      switch (error.code) {
        case 'wrong-password':
          errorText = "Please enter the correct password";
          break;
        case 'invalid-email':
          errorText = "Please enter a valid email";
          break;
        case 'user-not-found':
          errorText = "User does not exist";
          break;
        case 'network-request-failed':
          errorText = "No internet connection";
          break;
        case 'too-many-requests':
          errorText = "wrong tries,  wait 5 seconds";
          break;
        default:
          errorText = "Unknown Problem occurred";
          break;
      }
      showSnackBar(errorText);
    }
  }
  Future<void> update_user_as_online(String password) async{
    final _usermap = usermap;
    dbase
        .child('users')
        .child(_usermap["uid"].toString())
        .update({"online": true}).whenComplete(() {
      saveUserData(_usermap, password);
    });

  }
  void saveUserData(Map<dynamic, dynamic> gson, String password) async {
    final SharedPreferences user_store = await SharedPreferences.getInstance();
    if(gson.containsKey("followers")){
      gson.remove("followers");
    }
    if(gson.containsKey("following")){
      gson.remove("following");
    }
    if(gson.containsKey("story")){
      gson.remove("story");
    }
    if(gson.containsKey("friends")){
      gson.remove("friends");
    }
    user_store.setString("userdata", json.encode(gson));
    List saved_users = [];
    if (user_store.containsKey("saved_users")) {
      saved_users = json.decode(user_store.getString("saved_users").toString());
      if (saved_users.length > 0) {
        bool found_user = false;
        var index = 0;
        for (final suser in saved_users) {
          if (suser["uid"].toString() == gson["uid"].toString()) {
            found_user = true;
            gson.forEach((key, value) {
              saved_users[index][key] = value;
            });
            saved_users[index]["password"] = password;
          }
          index++;
        }
        if (!found_user) {
          Map<dynamic, dynamic> saved_user = gson;
          saved_user["password"] = password;
          saved_users.add(saved_user);
          user_store.setString("saved_users", json.encode(saved_users));
        }
      } else {
        gson["password"] = password;
        saved_users.add(gson);
      }
      user_store.setString("saved_users", json.encode(saved_users));
    } else {
      Map<dynamic, dynamic> saved_user = gson;
      saved_user["password"] = password;
      saved_users.add(saved_user);
      user_store.setString("saved_users", json.encode(saved_users));
    }
    show_save_password(password, gson["nickname"].toString());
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
  void show_save_password(String password, String username){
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

  void showSnackBar(final String _errorText){
    SnackBar snackBar = SnackBar(
      behavior: SnackBarBehavior.floating,
      margin: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      elevation: 0,
      content: Text(
        _errorText,
        style: GoogleFonts.varelaRound(
            fontSize: 13, color: Colors.white, fontWeight: FontWeight.normal),
      ),
      duration: Duration(seconds: 2),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      backgroundColor: Colors.blue,
    );
    ScaffoldMessenger.of(context).showSnackBar(snackBar);
  }

}
