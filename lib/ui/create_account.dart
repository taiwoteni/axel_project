import 'dart:async';
import 'dart:convert';
import 'dart:developer';
import 'dart:typed_data';
import 'dart:math' as Math;
import 'package:axel_project/ui/custom_widgets/heart_animation.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:axel_project/ui/custom_widgets/text_widgets.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:gap/gap.dart';

import 'package:google_fonts/google_fonts.dart';
import 'package:lottie/lottie.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:axel_project/ui/custom_widgets/header_text.dart';
import 'follow_suggestions.dart';

class CreateAccount extends StatefulWidget {
   const CreateAccount({super.key});

  @override
  State<CreateAccount> createState() => CreateAccountState();
}

class CreateAccountState extends State<CreateAccount> {
  FirebaseAuth auth = FirebaseAuth.instance;
  DatabaseReference dbase = FirebaseDatabase.instance.ref("users");

  TextEditingController emailController = TextEditingController();
  TextEditingController passwordController = TextEditingController();
  TextEditingController nameController = TextEditingController();
  TextEditingController nicknameController = TextEditingController();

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
      body:SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        child:  Container(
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
              Text("Get Started", style: GoogleFonts.varelaRound(fontSize: 25, color: Theme.of(context).colorScheme.primary, fontWeight: FontWeight.w700),),
              Gap(20),
              Text("Fill in your profile", style: GoogleFonts.varelaRound(fontSize: 14, color: Theme.of(context).colorScheme.secondary, fontWeight: FontWeight.w500),),
              Gap(30),
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 30),
                child: inputEditText(
                    text: "Enter name",
                    icon: CupertinoIcons.person_fill,
                    isPasswordType: false,
                    controller: nameController,
                    isEnabled: buttons_enabled),
              ),
              Gap(10),
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 30),
                child: inputEditText(
                    text: "Enter nickname",
                    icon: CupertinoIcons.grid,
                    isPasswordType: false,
                    controller: nicknameController,
                    isEnabled: buttons_enabled),
              ),
              Gap(10),
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 30),
                child: inputEditText(
                    text: "Enter email",
                    icon: CupertinoIcons.at,
                    isPasswordType: false,
                    controller: emailController,
                    isEnabled: buttons_enabled),
              ),
              Gap(10),
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 30),
                child: inputEditText(
                    text: "Enter password",
                    icon: CupertinoIcons.lock,
                    isPasswordType: true,
                    controller: passwordController,
                    isEnabled: buttons_enabled),
              ),
              Gap(20),
              GestureDetector(
                onTap: () => create(),
                child: Container(
                  margin: EdgeInsets.symmetric(horizontal: 30),
                  height: 45,
                  width: double.maxFinite,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                      color: Colors.blue,
                      borderRadius: BorderRadius.circular(25)),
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
              ),
              Gap(40),
              GestureDetector(
                onTap: () {
                  Navigator.of(context).pop();
                },
                child: Text(
                  "Not new? Sign in",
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
        child: Stack(
          children: [
            Container(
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
            Positioned(
                right: 4,
                bottom: -1,
                child: Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Theme.of(context).colorScheme.background
                  ),
                  padding: EdgeInsets.all(4),
                  child: Container(
                    width: double.maxFinite,
                    height: double.maxFinite,
                    decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.blue
                    ),
                    child: Icon(CupertinoIcons.arrow_2_circlepath, color: Colors.white, size: 13,),
                  ),
            ))
          ],
        ),
      ),
    );
  }

  //voids and methods
  Future<void> create() async {
    if (buttons_enabled) {
      setState(() {
        buttons_enabled = false;
      });
      final String email = emailController.text.toString().trim();
      final String password = passwordController.text.toString().trim();
      final String name = nameController.text.toString().trim();
      final String nickname = nicknameController.text.toString().trim();
      if (email.isNotEmpty && password.isNotEmpty && name.isNotEmpty && nickname.isNotEmpty ) {
        check_if_email_exists(email);
      }
      else {
        showSnackBar("Please fill in all profile details");
        setState(() {
          buttons_enabled = true;
        });
      }
    }
  }

  Future<void> check_if_email_exists(final String email)async{
    FirebaseDatabase.instance.ref("users").once(DatabaseEventType.value).then((value){
      DataSnapshot snapshot = value.snapshot;
      bool email_exists = false;
      for(final snap in snapshot.children){
        final user = snap.value as Map<dynamic,dynamic>;
        if(user["email"].toString() ==email){
          email_exists = true;
        }
      }
      if(email_exists){
        show_email_exists(email);
        setState(() {
          buttons_enabled = true;
        });
      }
      else{
        final String nickname = nicknameController.text.toString().trim();
        check_if_nickname_exists(nickname);
      }
    });
  }
  Future<void> check_if_nickname_exists(final String nickname)async{
    dbase.once(DatabaseEventType.value).then((value){
      DataSnapshot snapshot = value.snapshot;
      bool nickname_exists = false;
      for(final snap in snapshot.children){
        final user = snap.value as Map<dynamic,dynamic>;

        if(user["nickname"].toString() == nickname){
          nickname_exists = true;
        }
      }

      if(nickname_exists){
        setState(() {
          buttons_enabled = true;
        });
        show_nickname_exists(nickname);
      }
      else{
        create_account();
      }
    });
  }
  Future<void> create_account() async{
    final String email = emailController.text.toString().trim();
    final String password = passwordController.text.toString().trim();
    final String name = nameController.text.toString().trim();
    final String nickname = nicknameController.text.toString().trim();
    if (email.isNotEmpty && password.isNotEmpty && name.isNotEmpty && nickname.isNotEmpty ) {
      try{
        log(password.trim());
        await auth.createUserWithEmailAndPassword(email: email.trim(), password: password.trim()).whenComplete(() {
          send_verification_email();
        });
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
    else {
      showSnackBar("Please fill in all profile details");
      setState(() {
        buttons_enabled = true;
      });
    }
  }
  Future<void> send_verification_email()async{
    User? user = FirebaseAuth.instance.currentUser;
    await user?.sendEmailVerification().whenComplete((){
      show_sent_verification_email(user.email.toString());
    });
  }
  Future<void> check_verification()async{
    User? user = FirebaseAuth.instance.currentUser;
    await user!.reload();
    if(await user.emailVerified){
      add_user();
    }
    else{
      await FirebaseAuth.instance.currentUser!.delete();
      setState(() {
        buttons_enabled = true;
      });
      await Future.delayed(const Duration(seconds: 1));
      showSnackBar("Could not verify your email");
    }
  }
  Future<void> add_user()async{
    ByteData data = await rootBundle.load(profile_pictures[profile_index]);
    var bytes = data.buffer.asUint8List();
    FirebaseStorage storage = FirebaseStorage.instance;
    Reference ref = storage.ref("users").child("${FirebaseAuth.instance.currentUser!.uid}.jpg");
    UploadTask task = ref.putData(bytes);
    task.whenComplete(() async{
      final String name = nameController.text.toString().trim();
      final String nickname = nicknameController.text.toString().trim();

      await DefaultCacheManager().emptyCache();
      if(task.snapshot.state == TaskState.success){
        String profile = await ref.getDownloadURL();
        await DefaultCacheManager().downloadFile(profile);
        userMap = {
          "name": name,
          "profile":profile,
          "nickname": nickname,
          "uid": FirebaseAuth.instance.currentUser!.uid.toString(),
          "email": FirebaseAuth.instance.currentUser!.email.toString(),
        };
        initPref(userMap);
      }
      else{
        userMap = {
          "name": name,
          "nickname": nickname,
          "uid": FirebaseAuth.instance.currentUser!.uid.toString(),
          "email": FirebaseAuth.instance.currentUser!.email.toString(),
        };
        initPref(userMap);
      }
    });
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
  void show_nickname_exists(final String nickname){
    var random= Math.Random();
    int index = 1 + random.nextInt(2);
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
                    image: DecorationImage(image: AssetImage("images/illustrations/profile-exists-$index.png"),
                        fit: BoxFit.contain),
                  ),
                ),
                Gap(10),
                Text(
                  "Nickname is taken",
                  style: GoogleFonts.varelaRound(
                      color: Theme.of(context).colorScheme.primary,
                      fontSize: 16,
                      fontWeight: FontWeight.w700),
                ),
                Gap(10),
                Text(
                  "nickname @$nickname has been taken",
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
  void show_email_exists(final String email){
    var random= Math.Random();
    int index = 1 + random.nextInt(2);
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
                    image: DecorationImage(image: AssetImage("images/illustrations/profile-exists-$index.png"),
                        fit: BoxFit.contain),
                  ),
                ),
                Gap(10),
                Text(
                  "User exists",
                  style: GoogleFonts.varelaRound(
                      color: Theme.of(context).colorScheme.primary,
                      fontSize: 16,
                      fontWeight: FontWeight.w700),
                ),
                Gap(10),
                Text(
                  "Email $email already exists",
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
  void show_sent_verification_email(final String email){

    showModalBottomSheet(
        context: context,
        enableDrag: false,
        isDismissible: false,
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
                    image: DecorationImage(image: AssetImage("images/illustrations/sent-email-vertification.png"),
                        fit: BoxFit.contain),
                  ),
                ),
                Gap(10),
                Text(
                  "Verify email",
                  style: GoogleFonts.varelaRound(
                      color: Theme.of(context).colorScheme.primary,
                      fontSize: 16,
                      fontWeight: FontWeight.w700),
                ),
                Gap(10),
                Text(
                  "We've sent an email to verify your account.\n Pls verify first before clicking next",
                  style: GoogleFonts.varelaRound(
                      color: Theme.of(context).colorScheme.secondary,
                      fontSize: 13,
                      fontWeight: FontWeight.w500),
                ),
                Gap(20),
                GestureDetector(
                  onTap: () async{
                    await FirebaseAuth.instance.currentUser!.reload();
                    Navigator.pop(context);
                    check_verification();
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
  void show_created_account(){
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
                    image: DecorationImage(image: AssetImage("images/illustrations/created-account.png"),
                        fit: BoxFit.contain),
                  ),
                ),
                Gap(10),
                Text(
                  "Created Account",
                  style: GoogleFonts.varelaRound(
                      color: Theme.of(context).colorScheme.primary,
                      fontSize: 16,
                      fontWeight: FontWeight.w700),
                ),
                Gap(10),
                Text(
                  "Created your account successfully",
                  style: GoogleFonts.varelaRound(
                      color: Theme.of(context).colorScheme.secondary,
                      fontSize: 13,
                      fontWeight: FontWeight.w500),
                ),
                Gap(20),
                GestureDetector(
                  onTap: () {
                    Navigator.pop(context);
                    Future.delayed(const Duration(seconds: 1));
                    Navigator.of(context).pushAndRemoveUntil(
                        MaterialPageRoute(builder: (context) => FollowSuggestions()),
                            (route) => false);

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
                      "Let's Go",
                      style: GoogleFonts.varelaRound( fontSize: 13, color: Colors.white, fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
                Gap(20),
              ],
            )));
  }



  bool is_email_valid(final String email) {
    final RegExp emailRegExp =
    RegExp(r'^[\w-]+(\.[\w-]+)*@([\w-]+\.)+[a-zA-Z]{2,7}$');
    return emailRegExp.hasMatch(email);
  }
  void initPref(Map<String, Object> map) async {
    final SharedPreferences user_store = await SharedPreferences.getInstance();
    String gsonString = json.encode(map);
    List saved_users = [];
    if (user_store.containsKey("saved_users")) {
      saved_users = json.decode(user_store.getString("saved_users").toString());
    }
    saved_users.add(map);
    String gson_string = json.encode(saved_users);
    user_store.setString("saved_users", gson_string);
    user_store.setString("userdata", gsonString);
    map.remove("password");
    dbase.child(auth.currentUser!.uid.toString()).set(userMap).whenComplete(() {
      setState(() {
        errorText = "";
      });
      show_created_account();
    });
  }
}
