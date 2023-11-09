import 'dart:async';
import 'dart:convert';
import 'dart:developer';

import 'create_profile.dart';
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
  String errorText = "";
  bool authError = false;
  bool is_loading = false;

  @override
  void initState() {
    emailController = TextEditingController();
    passwordController = TextEditingController();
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
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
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
                        icon: Icon(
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
              HeaderText(text: "Login"),
              const SizedBox(
                height: 30,
              ),
              Align(
                alignment: Alignment.center,
                child: Lottie.asset(
                  animation,
                  width: 100,
                  height: 100,
                  repeat: false,
                  fit: BoxFit.fitWidth,
                ),
              ),
              const SizedBox(
                height: 20,
              ),
              Text(
                errorText,
                style: GoogleFonts.varelaRound(
                    fontWeight: FontWeight.w600,
                    color: errorText == "Signing in..." ||
                            errorText == "Updating user data..."
                        ? Colors.blue
                        : Colors.red.shade600,
                    fontSize: 16),
              ),
              const SizedBox(
                height: 10,
              ),
              Container(
                margin: EdgeInsets.symmetric(horizontal: 30),
                child: inputEditText(
                    text: "username or email",
                    icon: CupertinoIcons.person_alt_circle_fill,
                    isPasswordType: false,
                    controller: emailController),
              ),
              const SizedBox(
                height: 20,
              ),
              Container(
                margin: EdgeInsets.symmetric(horizontal: 30),
                child: inputEditText(
                    text: "password",
                    icon: CupertinoIcons.padlock_solid,
                    isPasswordType: true,
                    controller: passwordController),
              ),
              const SizedBox(
                height: 20,
              ),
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
                      borderRadius: BorderRadius.circular(15)),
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
              const SizedBox(
                height: 20,
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    "Don't have an account? ",
                    style: GoogleFonts.varelaRound(
                      color: Colors.blue.withOpacity(0.7),
                      fontSize: 16,
                    ),
                  ),
                  GestureDetector(
                    onTap: () {
                      Navigator.of(context)
                          .push(MaterialPageRoute(builder: (context) {
                        return const CreateProfile();
                      }));
                    },
                    child: Text(
                      "Create",
                      style: GoogleFonts.varelaRound(
                          color: Colors.blue,
                          fontSize: 16,
                          fontWeight: FontWeight.bold),
                    ),
                  )
                ],
              )
            ],
          ),
        ),
      ),
    );
  }

  Future<void> loginAccount() async {
    if (emailController.text.toString() != "" &&
        passwordController.text.toString() != "") {
      try {
        setState(() {
          errorText = "Signing in...";
          is_loading = true;
        });
        final String password = passwordController.text.trim();
        final String email = emailController.text.trim();
        log(password);
        await FirebaseAuth.instance
            .signInWithEmailAndPassword(email: email, password: password)
            .whenComplete(() {
          setState(() {
            errorText = 'Updating user data...';
          });
          if (FirebaseAuth.instance.currentUser != null) {
            queryDatabase(password);
          }
        });
      } on FirebaseAuthException catch (error) {
        log("Error code is  ${error.code}");
        setState(() {
          is_loading = false;});
        switch (error.code) {
          case 'wrong-password':
            errorText = "Please enter the correct password";
            break;
          case 'invalid-email':
            errorText = "Please re-enter a valid email";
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
    } else {
      showSnackBar(errorText);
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
  void queryDatabase(String password) {
    dbase.child("users").once().then((value) {
      if (value.snapshot != null) {
        Map<dynamic, dynamic> map =
            value.snapshot.value as Map<dynamic, dynamic>;
        map.forEach((key, value) {
          if (key == FirebaseAuth.instance.currentUser!.uid) {
            Map<dynamic, dynamic> user = value;
            dbase
                .child('users')
                .child(user["uid"].toString())
                .update({"online": true}).whenComplete(() {
              saveUserData(user, password);
            });
          }
        });

        print("Query result: ${value.snapshot.value}");
      }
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
    setState(() {
      animation = "lottie/success_anim.json";
    });
    await Future.delayed(const Duration(seconds: 7));
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (context) {
        return Root();
      }),
          (route) => false,
    );
  }
}
