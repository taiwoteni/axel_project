import 'dart:async';
import 'dart:convert';
import 'dart:developer';
import 'dart:typed_data';
import 'package:axel_project/ui/custom_widgets/heart_animation.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:axel_project/ui/custom_widgets/text_widgets.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';

import 'package:google_fonts/google_fonts.dart';
import 'package:lottie/lottie.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:axel_project/ui/custom_widgets/header_text.dart';
import 'follow_suggestions.dart';

class CreateAccount extends StatefulWidget {
  final String name, nickname;
  const CreateAccount({
    Key? key,
    required this.name,
    required this.nickname,
  }) : super(key: key);

  @override
  State<CreateAccount> createState() => CreateAccountState();
}

class CreateAccountState extends State<CreateAccount> {
  FirebaseAuth auth = FirebaseAuth.instance;
  DatabaseReference dbase = FirebaseDatabase.instance.ref("users");

  TextEditingController emailController = TextEditingController();
  TextEditingController passwordController = TextEditingController();

  late Map<String, Object> userMap;
  var profile_pictures = [
    "images/illustrations/boy-1.png",
    "images/illustrations/boy-2.png",
    "images/illustrations/girl-1.png",
    "images/illustrations/girl-2.png",
    "images/illustrations/avatar.png"
  ];
  bool buttons_enabled = true;
  var profile_index = 0;
  String errorText = "";
  bool is_animating_profile_icon = false;

  @override
  void initState() {
    super.initState();
  }

  @override
  void dispose() {
   emailController.dispose();
   passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {



    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.background,
      body: Container(
        width: MediaQuery.of(context).size.width,
        height: MediaQuery.of(context).size.height,
        decoration: BoxDecoration(
          image: DecorationImage(image: AssetImage("images/illustrations/background-1.jpg"), fit: BoxFit.cover)
        ),
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: MediaQuery.of(context).size.width,
                padding: const EdgeInsets.only(top: 60, left: 9, right: 20),
                height: 90,
                alignment: Alignment.bottomCenter,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    IconButton(
                        onPressed: () {
                          Navigator.of(context).maybePop();
                        },
                        icon:Icon(
                          Icons.arrow_back_rounded,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                        iconSize: 30),
                    Expanded(child: Container()),
                  ],
                ),
              ),
              const SizedBox(
                height: 20,
              ),
              HeaderText(text: "Create User"),
              const SizedBox(
                height: 30,
              ),
              imageWidget(),
              const SizedBox(
                height: 20,
              ),
              Text(
                errorText,
                style: GoogleFonts.varelaRound(
                    fontWeight: FontWeight.w600,
                    color: errorText == "Creating account..." ||
                            errorText == "Creating profile..."
                        ? Colors.blue.shade500
                        : Colors.red.shade600,
                    fontSize: 16),
              ),
              const SizedBox(
                height: 10,
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 30),
                child: inputEditText(
                    text: "Enter email",
                    icon: CupertinoIcons.person_alt_circle,
                    isPasswordType: false,
                    controller: emailController,
                    isEnabled: buttons_enabled),
              ),
              const SizedBox(
                height: 20,
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 30),
                child: inputEditText(
                    text: "Enter password",
                    icon: Icons.lock_outline_rounded,
                    isPasswordType: true,
                    controller: passwordController,
                    isEnabled: buttons_enabled),
              ),
              const SizedBox(
                height: 20,
              ),
              GestureDetector(
                onTap: () => create(),
                child: Container(
                  margin: EdgeInsets.symmetric(horizontal: 30),
                  height: 45,
                  width: double.maxFinite,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                      color: Colors.blue,
                      borderRadius: BorderRadius.circular(15)),
                  child: buttons_enabled
                      ? Text(
                          "Create Account",
                          style: GoogleFonts.varelaRound(
                              color: Colors.white, fontWeight: FontWeight.bold),
                        )
                      : Lottie.asset("lottie/loading_1.json",
                          width: double.maxFinite,
                          height: double.maxFinite,
                          fit: BoxFit.contain,
                          repeat: true),
                ),
              )
            ],
          ),
        ),
      ),
    );
  }

  //Widgets
  Widget imageWidget() {
    return GestureDetector(
      onTap: () {
        setState(()=>is_animating_profile_icon = true);
        setState(() {
          profile_index = profile_index+1<profile_pictures.length? profile_index+1: 0;
        });
      },
      child: HeartAnimation(
        is_animating: is_animating_profile_icon,
        onEnd: () => setState(()=>is_animating_profile_icon = false),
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
      ),
    );
  }

  //voids and methods
  Future<void> create() async {
    if (buttons_enabled) {
      final String email = emailController.text;
      final String password = passwordController.text;
      setState(() {
        buttons_enabled = false;
      });
      if (email.isNotEmpty && password.isNotEmpty) {
        try {
          setState(() {
            errorText = "Creating account...";
          });
          log(password.trim());
          await auth
              .createUserWithEmailAndPassword(
              email: email.trim(), password: password.trim())
              .whenComplete(
                () async{
              setState(() {
                errorText = "Creating profile...";
              });
              ByteData data = await rootBundle.load("images/illustrations/no_profile.webp");
              var bytes = data.buffer.asUint8List();
              FirebaseStorage storage = FirebaseStorage.instance;
              Reference ref = storage.ref("users").child("${auth.currentUser!.uid}.jpg");
              UploadTask task = ref.putData(bytes);
              task.whenComplete(() async{
                setState(()=>errorText="Saving Profile");
                await DefaultCacheManager().emptyCache();
              if(task.snapshot.state == TaskState.success){
                String profile = await ref.getDownloadURL();
                await DefaultCacheManager().downloadFile(profile);
                userMap = {
                  "name": widget.name,
                  "profile":profile,
                  "nickname": widget.nickname,
                  "uid": auth.currentUser!.uid.toString(),
                  "email": auth.currentUser!.email.toString(),
                };
                initPref(userMap, password);
              }
              else{
                userMap = {
                  "name": widget.name,
                  "nickname": widget.nickname,
                  "uid": auth.currentUser!.uid.toString(),
                  "email": auth.currentUser!.email.toString(),
                };
                initPref(userMap, password);
              }
              });

            },
          );
        } on FirebaseAuthException catch (error) {
          print("Error ${error.code}");
          setState(() {
            buttons_enabled = true;
            switch (error.code) {
              case 'invalid-email':
                errorText = "Please re-enter a valid email";
                break;
              case 'email-already-in-use':
                errorText = "Email account already exists";
                break;
              case 'network-request-failed':
                errorText = "No internet connection";
                break;
              case 'weak-password':
                errorText = "Passwprd is not strong enough";
                break;
            }
          });

        }
      }
      else {setState(() {
          errorText = "Please fill in your email and password";
        });}
    }
  }
  void showSnackBar(final String _errorText){
    SnackBar snackBar = SnackBar(
      behavior: SnackBarBehavior.floating,
      margin: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      elevation: 0,
      content: Text(
        _errorText,
        style: GoogleFonts.varelaRound(
            fontSize: 13, color: Colors.white, fontWeight: FontWeight.w600),
      ),
      duration: Duration(seconds: 5),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      backgroundColor: Colors.blue,
    );
    ScaffoldMessenger.of(context).showSnackBar(snackBar);
  }
  void initPref(Map<String, Object> map, String password) async {
    final SharedPreferences user_store = await SharedPreferences.getInstance();
    String gsonString = json.encode(map);
    List saved_users = [];
    if (user_store.containsKey("saved_users")) {
      saved_users = json.decode(user_store.getString("saved_users").toString());
    }
    map["password"] = password;
    saved_users.add(map);
    String gson_string = json.encode(saved_users);
    user_store.setString("saved_users", gson_string);
    user_store.setString("userdata", gsonString);
    map.remove("password");
    dbase.child(auth.currentUser!.uid.toString()).set(userMap).whenComplete(() {
      setState(() {
        errorText = "";
      });
      Future.delayed(const Duration(seconds: 7));
      Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (context) => FollowSuggestions()),
              (route) => false);

    });
  }
}
