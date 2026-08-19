import 'dart:async';
import 'dart:convert';
import 'dart:developer';
import 'dart:io' as io;
import 'dart:math' as Math;
import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:gap/gap.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker_plus/image_picker_plus.dart';
import 'package:lottie/lottie.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'custom_widgets/header_text.dart';
import 'custom_widgets/text_widgets.dart';

class ProfilePage extends StatefulWidget {
  var usermap = <dynamic,dynamic>{};
  ProfilePage({super.key, required this.usermap});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  DatabaseReference user_base = FirebaseDatabase.instance.ref().child("users");

  Map<String, dynamic> map = {};
  Map<dynamic, dynamic> usermap = {};

  late TextEditingController name_controller, nickname_controller,
      bio_controller;
  String name = "";
  String nickname = "";
  String bio = "";

  bool enable_editing = true;
  bool is_loading = false;
  bool is_edited = false;

  @override
  void initState() {
    super.initState();

    usermap = widget.usermap;

    name = usermap["name"].toString();
    nickname = usermap["nickname"].toString();
    if (usermap.containsKey("bio")) {
      bio = usermap["bio"].toString();
    }


    name_controller = TextEditingController(text: name);
    nickname_controller = TextEditingController(text: nickname);
    bio_controller = TextEditingController(text: bio);
  }

  @override
  void dispose() {
    name_controller.dispose();
    nickname_controller.dispose();
    bio_controller.dispose();

    super.dispose();
  }

  var android_preset = [
    CropAspectRatioPreset.square,
    CropAspectRatioPreset.ratio3x2,
    CropAspectRatioPreset.original,
    CropAspectRatioPreset.ratio4x3,
    CropAspectRatioPreset.ratio16x9,
  ];
  var other_preset = [
    CropAspectRatioPreset.square,
    CropAspectRatioPreset.ratio3x2,
    CropAspectRatioPreset.original,
    CropAspectRatioPreset.ratio4x3,
    CropAspectRatioPreset.ratio16x9,
    CropAspectRatioPreset.ratio5x4,
    CropAspectRatioPreset.ratio5x3,
    CropAspectRatioPreset.ratio7x5,
  ];
  var android_ui_settings = AndroidUiSettings(
    toolbarColor: Colors.black,
    toolbarTitle: "Crop Your Image",
    initAspectRatio: CropAspectRatioPreset.original,
    lockAspectRatio: false,
    toolbarWidgetColor: Colors.white,
    statusBarColor: Colors.black,
  );

  SliverGridDelegateWithFixedCrossAxisCount _sliverGrid3Delegate() {
    return const SliverGridDelegateWithFixedCrossAxisCount(
      crossAxisCount: 3,
      crossAxisSpacing: 2,
      mainAxisSpacing: 2,
      childAspectRatio: 0.6,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme
          .of(context)
          .colorScheme
          .background,
      body: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          scrollDirection: Axis.vertical,
          child: Column(children: [
            Container(
              width: MediaQuery
                  .of(context)
                  .size
                  .width,
              padding: const EdgeInsets.only(top: 60, left: 9, right: 20),
              height: 90,
              alignment: Alignment.bottomCenter,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  IconButton(
                      onPressed: () {
                        Navigator.of(context).pop();
                      },
                      icon: Icon(
                        Icons.arrow_back_rounded,
                        color: Theme
                            .of(context)
                            .colorScheme
                            .primary,
                      ),
                      iconSize: 30),
                  Expanded(child: Container()),
                ],
              ),
            ),
            Gap(20),
            HeaderText(text: "Profile"),
            Gap(30),
            Align(
              alignment: Alignment.center,
              child: Container(
                height: 90,
                width: 90,
                child: Stack(
                  children: [
                    GestureDetector(
                      onTap: () => pick_image(),
                      child: Container(
                        width: double.maxFinite,
                        height: double.maxFinite,
                        decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Theme
                                .of(context)
                                .colorScheme
                                .tertiary,
                            image:DecorationImage(
                                image: NetworkImage(
                                    usermap["profile"].toString()),
                                fit: BoxFit.cover)),
                      ),
                    ),
                    Positioned(
                        bottom: 1,
                        right: 2,
                        child: Container(
                            width: 28,
                            height: 28,
                            padding: EdgeInsets.all(3),
                            decoration: BoxDecoration(
                              color: Theme
                                  .of(context)
                                  .colorScheme
                                  .background,
                              shape: BoxShape.circle,
                            ),
                            child: Container(
                                width: double.maxFinite,
                                height: double.maxFinite,
                                decoration: BoxDecoration(
                                  color: Colors.blue,
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  CupertinoIcons.arrow_2_circlepath,
                                  size: 15,
                                  color: Colors.white,
                                )
                            )))
                  ],
                ),
              ),
            ),
            Gap(40),
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 30),
              child: inputEditText(
                  text: "Enter name",
                  icon: CupertinoIcons.person_fill,
                  isPasswordType: false,
                  controller: name_controller,
                  isEnabled: true),
            ),
            Gap(10),
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 30),
              child: inputEditText(
                  text: "Enter nickname",
                  icon: CupertinoIcons.grid,
                  isPasswordType: false,
                  controller: nickname_controller,
                  isEnabled: true),
            ),
            Gap(10),
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 30),
              child: inputEditText(
                  text: "Enter bio",
                  icon: CupertinoIcons.doc_person,
                  isPasswordType: false,
                  single_line: false,
                  controller: bio_controller,
                  isEnabled: true),
            ),
            Gap(30),
            GestureDetector(
              onTap: () async {
                update_profile();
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
                  "Save",
                  style: GoogleFonts.varelaRound(
                      color: Colors.white,
                      fontWeight: FontWeight.bold),
                )
                    : Lottie.asset("lottie/loading_1.json",
                    width: double.maxFinite,
                    height: double.maxFinite,
                    fit: BoxFit.contain,
                    repeat: true),
              ),
            )
          ])),
    );
  }


  Future<void> pick_image() async {
    ImagePickerPlus picker = ImagePickerPlus(context);

    SelectedImagesDetails? details = await picker.pickImage(
        galleryDisplaySettings: GalleryDisplaySettings(
            appTheme: AppTheme(
                focusColor: Theme
                    .of(context)
                    .colorScheme
                    .primary,
                primaryColor: Theme
                    .of(context)
                    .colorScheme
                    .background),

            gridDelegate: _sliverGrid3Delegate()),
        source: ImageSource.gallery,
        multiImages: false);
    if (details != null) {
      crop_image(details.selectedFiles[0].selectedFile.path);
    }
  }
  Future<void> crop_image(String file_path) async {
    CroppedFile? croppedFile = await ImageCropper().cropImage(
        sourcePath: file_path,
        aspectRatioPresets:
        io.Platform.isAndroid ? android_preset : other_preset,
        uiSettings: [
          android_ui_settings,
          IOSUiSettings(title: "Crop Image"),
          WebUiSettings(context: context)
        ],
        cropStyle: CropStyle.rectangle,
        maxHeight: 400);
    String image = "";
    if (croppedFile != null) {
      String cropped_file_path = croppedFile.path;
      show_profile_will_now_be_updated(cropped_file_path);
    }
  }
  void show_profile_will_now_be_updated(final String profile){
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
                    image: DecorationImage(image: AssetImage("images/illustrations/account-details-changed.png"),
                        fit: BoxFit.contain),
                  ),
                ),
                Gap(10),
                Text(
                  "Change profile photo",
                  style: GoogleFonts.varelaRound(
                      color: Theme.of(context).colorScheme.primary,
                      fontSize: 16,
                      fontWeight: FontWeight.w700),
                ),
                Gap(10),
                Text(
                  "Do you want to change profile photo?",
                  style: GoogleFonts.varelaRound(
                      color: Theme.of(context).colorScheme.secondary,
                      fontSize: 13,
                      fontWeight: FontWeight.w500),
                ),
                Gap(20),
                GestureDetector(
                  onTap: () {
                    Navigator.pop(context);
                    upload_image(profile);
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
                      "Yes",
                      style: GoogleFonts.varelaRound( fontSize: 13, color: Colors.white, fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
                Gap(15),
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
                      "No",
                      style: GoogleFonts.varelaRound( fontSize: 13, color: Colors.white, fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
                Gap(20),
              ],
            )));
  }
  Future<void> upload_image(String profile) async {
    Reference storage_ref = FirebaseStorage.instance
        .ref()
        .child("users")
        .child(usermap["uid"].toString() + ".jpg");
    UploadTask task = storage_ref.putFile(io.File(profile));
    TaskSnapshot snap = await task.whenComplete(() {});
    if (snap.state == TaskState.success) {
      await DefaultCacheManager().emptyCache();
      show_changed_profile_picture();
      setState(() {});
    }
    if (snap.state == TaskState.error || snap.state == TaskState.canceled) {
      show_could_not_change_profile_picture();
    }
  }
  void show_changed_profile_picture(){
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
                  "Changed Profile Picture",
                  style: GoogleFonts.varelaRound(
                      color: Theme.of(context).colorScheme.primary,
                      fontSize: 16,
                      fontWeight: FontWeight.w700),
                ),
                Gap(10),
                Text(
                  "Your profile picture has been changed",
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
  void show_could_not_change_profile_picture(){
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
                  "Could not update profile",
                  style: GoogleFonts.varelaRound(
                      color: Theme.of(context).colorScheme.primary,
                      fontSize: 16,
                      fontWeight: FontWeight.w700),
                ),
                Gap(10),
                Text(
                  "Couldn't update profile. Check your internet connection",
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

  Future<void> update_profile() async {
    if (!is_loading) {
      if (name_controller.text.trim() != "" && nickname_controller.text != "") {
        final String name = name_controller.text.toString();
        final String nickname = nickname_controller.text.toString();
        final String bio = bio_controller.text.toString();
        setState(() {
          is_loading = true;
          enable_editing = false;
        });
        //check if nickname detail changed:
        bool nickname_changed = nickname != usermap["nickname"].toString();
        if(nickname_changed){
          bool available =  await check_if_nickname_is_available(nickname);
          if(available){
            update_details(name, bio, nickname);
          }
          else{
            show_nickname_exists(nickname);
            setState(() {
              is_loading = false;
            });
            nickname_controller.text = usermap["nickname"].toString();
          }

        }
        else{
          update_details(name, bio, nickname);
        }

      }
    }
  }
  Future<void> update_details(final String name,bio, nickname) async{
    final _usermap = usermap;
    _usermap["name"] = name;
    _usermap["nickname"] = nickname.toString();
    if(bio.toString() != ""){
      _usermap["bio"] = bio.toString();
    }
    int completed = 0;
    _usermap.forEach((key, value) async {
      if (key != "followers" && key != "friends" && key != "following") {
        await user_base
            .child(_usermap["uid"].toString())
            .child(key)
            .set(value)
            .whenComplete(() async {
          completed++;
          if (completed == usermap.keys.length) {
            await saveUserData(usermap);
            Future.delayed(const Duration(seconds: 2));
            setState(() {
              is_loading = false;
              enable_editing = true;
            });
            show_updated_account();
          }
        });
      } else {
        completed++;
      }
    });
  }
  Future<bool> check_if_nickname_is_available(String _nickname) async {
    bool nickname_available = true;
    await FirebaseDatabase.instance.ref("users").once(DatabaseEventType.value).then((value){
      DataSnapshot snapshot = value.snapshot;
      for(final snap in snapshot.children){
        final user = snap.value as Map<dynamic,dynamic>;

        if(user["nickname"].toString() == _nickname && user["uid"].toString() != usermap["uid"].toString()){
          nickname_available = false;
        }
      }
    });
    return nickname_available;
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
  void show_updated_account(){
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
                  "Updated Your Profile",
                  style: GoogleFonts.varelaRound(
                      color: Theme.of(context).colorScheme.primary,
                      fontSize: 16,
                      fontWeight: FontWeight.w700),
                ),
                Gap(10),
                Text(
                  "Updated your profile successfully",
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
                    Navigator.of(context).pop();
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
                      "Done",
                      style: GoogleFonts.varelaRound( fontSize: 13, color: Colors.white, fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
                Gap(20),
              ],
            )));
  }


  Future<void> saveUserData(Map<dynamic,dynamic> gson) async {
    final SharedPreferences user_store = await SharedPreferences.getInstance();
    List saved_users = [];
    if (user_store.containsKey("saved_users")) {
      saved_users = json.decode(user_store.getString("saved_users").toString());
      var index = 0;
      bool found_user = false;
      for (final suser in saved_users) {
        if (suser["uid"].toString() == gson["uid"].toString()) {
          found_user = true;
          gson.forEach((key, value) {
            saved_users[index][key] = value;
          });
        }
        index++;
      }
      user_store.setString("saved_users", json.encode(saved_users));
    }
    user_store.setString("userdata", json.encode(gson));
  }
}
