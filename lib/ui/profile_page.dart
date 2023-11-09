import 'dart:async';
import 'dart:convert';
import 'dart:developer';
import 'dart:io' as io;

import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker_plus/image_picker_plus.dart';
import 'package:lottie/lottie.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'custom_widgets/header_text.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  DatabaseReference user_base = FirebaseDatabase.instance.ref().child("users");

  late SharedPreferences pref;
  Map<String, dynamic> map = {};
  Map<String, Object> usermap = {};

  late TextEditingController name_controller,
      nickname_controller,
      bio_controller;
  String name = "";
  String nickname = "";
  String bio = "";
  bool enable_editing = true;
  bool is_loading = false;
  bool is_edited = false;

  void initializeUserdata() async {
    final SharedPreferences user_store = await SharedPreferences.getInstance();
    String gsonString = user_store.getString("userdata").toString();
    log("user data is : ${gsonString}");
    map = json.decode(gsonString);
    map.forEach((key, value) {
      usermap[key] = value.toString();
    });
    setState(() {
      name = usermap["name"].toString();
      nickname = usermap["nickname"].toString();
      if (usermap.containsKey("bio")) {
        bio = usermap["bio"].toString();
      }
      name_controller.text = name;
      nickname_controller.text = nickname;
      bio_controller.text = bio;
    });
  }

  @override
  void initState() {
    // TODO: implement initState
    initializeUserdata();
    SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle.light.copyWith(
        systemNavigationBarIconBrightness: Brightness.dark,
        systemNavigationBarColor: Colors.white,
        statusBarIconBrightness: Brightness.dark));
    super.initState();
    name_controller = TextEditingController(text: name);
    nickname_controller = TextEditingController(text: nickname);
    bio_controller = TextEditingController(text: bio);
  }

  @override
  void dispose() {
    // TODO: implement dispose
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
      backgroundColor: Theme.of(context).colorScheme.background,
      body: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          scrollDirection: Axis.vertical,
          child: Column(children: [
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
                        Navigator.of(context).pop();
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
            HeaderText(text: "Profile"),
            const SizedBox(
              height: 30,
            ),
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
                            color:Theme.of(context).colorScheme.tertiary,
                            image: !usermap.containsKey("profile")
                                ? DecorationImage(
                                    image: AssetImage(
                                        "images/illustrations/avatar.png"),
                                    fit: BoxFit.cover)
                                : DecorationImage(
                                    image: NetworkImage(
                                        usermap["profile"].toString()),
                                    fit: BoxFit.cover)),
                      ),
                    ),
                    Positioned(
                        bottom: 1,
                        right: 7,
                        child: Container(
                          width: 27,
                          height: 27,
                          decoration: BoxDecoration(
                            color: Colors.blue,
                            border: Border.all(color: Colors.white, width: 2),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            !usermap.containsKey("profile")
                                ? CupertinoIcons.add
                                : CupertinoIcons.camera_fill,
                            size: 15,
                            color: Colors.white,
                          ),
                        ))
                  ],
                ),
              ),
            ),
            const SizedBox(
              height: 40,
            ),
            Container(
                margin: EdgeInsets.symmetric(horizontal: 17),
                child: textInputField(name_controller, "name", false, true,
                    usermap["name"].toString())),
            SizedBox(
              height: 20,
            ),
            Container(
                margin: EdgeInsets.symmetric(horizontal: 17),
                child: textInputField(nickname_controller, "nickname", false,
                    true, usermap["nickname"].toString())),
            SizedBox(
              height: 20,
            ),
            Container(
                margin: EdgeInsets.symmetric(horizontal: 17),
                child: textInputField(bio_controller, "bio", true, false,
                    usermap["bio"].toString())),
            SizedBox(
              height: 30,
            ),
            GestureDetector(
              onTap: () async {
                update_profile();
              },
              child: Container(
                margin: EdgeInsets.symmetric(horizontal: 17),
                height: 40,
                width: double.maxFinite,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                    color: is_edited || is_loading
                        ? Colors.blue
                        : Theme.of(context).colorScheme.tertiary,
                    borderRadius: BorderRadius.circular(15)),
                child: !is_loading
                    ? Text(
                        "Save",
                        style: GoogleFonts.varelaRound(
                            color: is_edited
                                ? Colors.white
                                : Theme.of(context).colorScheme.secondary,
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
                focusColor: Theme.of(context).colorScheme.primary,
                primaryColor: Theme.of(context).colorScheme.background),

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
      upload_image(cropped_file_path);
    }
  }

  Future<void> upload_image(String profile) async {
    Reference storage_ref = FirebaseStorage.instance
        .ref()
        .child("users")
        .child(usermap["uid"].toString() + ".jpg");
    UploadTask task = storage_ref.putFile(io.File(profile));
    TaskSnapshot snap = await task.whenComplete(() {});
    SnackBar snackBar = SnackBar(
      behavior: SnackBarBehavior.floating,
      elevation: 0,
      content: Text(
        "Updating Profile Photo",
        style: GoogleFonts.varelaRound(
            fontSize: 13, color: Colors.white, fontWeight: FontWeight.w600),
      ),
      margin: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      duration: Duration(seconds: 5),
      action: SnackBarAction(
          label: "Close",
          onPressed: () => ScaffoldMessenger.of(context).clearSnackBars(),
          textColor: Colors.white),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      backgroundColor: Colors.blue,
    );
    ScaffoldMessenger.of(context).showSnackBar(snackBar);
    if (snap.state == TaskState.success) {
      final String url = await storage_ref.getDownloadURL();
      DefaultCacheManager().emptyCache();
      usermap["profile"] = url;
      int completed = 0;
      usermap.forEach((key, value) async {
        if (key != "followers" && key != "friends" && key != "following") {
          await user_base
              .child(usermap["uid"].toString())
              .child(key)
              .set(value)
              .whenComplete(() async {
            completed++;
            if (completed == usermap.keys.length) {
              await saveUserData(usermap);
              await Future.delayed(const Duration(seconds: 2));
              setState(() {
                is_loading = false;
                enable_editing = true;
              });
            }
          });
        }
      });
      setState(() {});
      SnackBar timeout = SnackBar(
        behavior: SnackBarBehavior.floating,
        elevation: 0,
        content: Text(
          "Updated Profile photo👍",
          style: GoogleFonts.varelaRound(
              fontSize: 13, color: Colors.white, fontWeight: FontWeight.w500),
        ),
        margin: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        duration: Duration(seconds: 5),
        action: SnackBarAction(
            label: "Close",
            onPressed: () => ScaffoldMessenger.of(context).clearSnackBars(),
            textColor: Colors.blue),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        backgroundColor: Colors.blue,
      );
      ScaffoldMessenger.of(context).showSnackBar(timeout);
    }
    if (snap.state == TaskState.error || snap.state == TaskState.canceled || snap.state == TaskState.paused) {
      SnackBar timeout = SnackBar(
        behavior: SnackBarBehavior.floating,
        elevation: 0,
        content: Text(
          "Could not update profile photo",
          style: GoogleFonts.varelaRound(
              fontSize: 13, color: Colors.white, fontWeight: FontWeight.w600),
        ),
        margin: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        duration: Duration(seconds: 5),
        action: SnackBarAction(
            label: "Close",
            onPressed: () => ScaffoldMessenger.of(context).clearSnackBars(),
            textColor: Colors.white),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        backgroundColor: Colors.blue,
      );
      ScaffoldMessenger.of(context).showSnackBar(timeout);
    }
  }

  Future<void> update_profile() async {
    if (name_controller.text.trim() != "" && nickname_controller.text != "") {
      if (!is_loading) {
        setState(() {
          is_loading = true;
          enable_editing = false;
        });
        int completed = 0;
        usermap.forEach((key, value) async {
          if (key != "followers" && key != "friends" && key != "following") {
            await user_base
                .child(usermap["uid"].toString())
                .child(key)
                .set(value)
                .whenComplete(() async {
              completed++;
              if (completed == usermap.keys.length) {
                await saveUserData(usermap);
                Timer(Duration(seconds: 5), () {
                  setState(() {
                    is_loading = false;
                    enable_editing = true;
                  });
                  SnackBar snackBar = SnackBar(
                    behavior: SnackBarBehavior.floating,
                    margin: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    elevation: 0,
                    content: Text(
                      "Updated profile 👍",
                      style: GoogleFonts.varelaRound(
                          fontSize: 13,
                          color: Colors.white,
                          fontWeight: FontWeight.w600),
                    ),
                    duration: Duration(seconds: 2),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                    backgroundColor: Colors.black87,
                  );
                  ScaffoldMessenger.of(context).showSnackBar(snackBar);
                });
              }
            });
          } else {
            completed++;
          }
        });

      }
    }
  }

  Future<void> saveUserData(Map<String, Object> gson) async {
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

  Widget textInputField(TextEditingController controller, String hint,
      bool auto_correct, bool single_line, String source_value) {
    return TextField(
      controller: controller,
      enableSuggestions: true,
      onChanged: (new_value) {
        setState(() {
          usermap[hint] = new_value.trim().toString();
        });
        if (new_value.isEmpty) {
          setState(() {
            is_edited = false;
          });
        } else {
          setState(() {
            is_edited = true;
          });
        }
      },
      readOnly: !enable_editing,
      obscureText: false,
      autocorrect: auto_correct,
      maxLines: !single_line ? 5 : 1,
      textInputAction: TextInputAction.unspecified,
      cursorColor: Colors.blue,
      style: GoogleFonts.varelaRound(
          color: Theme.of(context).colorScheme.primary, fontWeight: FontWeight.w500),
      decoration: InputDecoration(
        contentPadding: EdgeInsets.symmetric(
            horizontal: 10, vertical: !single_line ? 10 : 4),
        prefixText: hint + ": ",
        prefixStyle: GoogleFonts.varelaRound(
            color: Theme.of(context).colorScheme.secondary, fontWeight: FontWeight.w500),
        hintStyle: GoogleFonts.varelaRound( color: Theme.of(context).colorScheme.secondary, fontWeight: FontWeight.w500),
        filled: true,
        fillColor: Theme.of(context).colorScheme.tertiary,
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(15),
            borderSide: BorderSide(width: 0, style: BorderStyle.none)),
        floatingLabelBehavior: FloatingLabelBehavior.never,
      ),
    );
  }
}
