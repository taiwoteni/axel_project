import 'dart:convert';
import 'dart:io';
import 'dart:io' as io;

import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:path/path.dart' as path;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_player/video_player.dart';

import 'custom_widgets/image_decorations.dart';
import 'custom_widgets/story_widget.dart';
import 'custom_widgets/video_player.dart';

class ReelPost extends StatefulWidget {
  String video;
  ReelPost({super.key, required this.video});

  @override
  State<ReelPost> createState() => _ReelPostState();
}

class _ReelPostState extends State<ReelPost> {
  DatabaseReference reels_ref =
      FirebaseDatabase.instance.ref("handles").child("reels");
  Map<dynamic, dynamic> usermap = {};
  Map<dynamic, dynamic> reel = {};
  late VideoPlayerController controller;
  late TextEditingController caption_controller;
  bool is_expanded = false;
  bool is_uploading = false;
  List settings_list = [
    {
      "default": true,
      "name": "show likes",
    },
    {
      "default": true,
      "name": "allow commenting",
    },
  ];
  String url = "";

  void initializeUserdata() async {
    final SharedPreferences user_store = await SharedPreferences.getInstance();
    String gsonString = user_store.getString("userdata").toString();
    usermap = json.decode(gsonString);
    setState(() {
      usermap = json.decode(gsonString);
    });
  }

  Future<String> uploadFilesAndGetUrls(String paths) async {
    setState(() {
      is_uploading = true;
    });
    SnackBar snackBar = SnackBar(
      behavior: SnackBarBehavior.floating,
      elevation: 0,
      content: Text(
        "Uploading reel....",
        style: GoogleFonts.varelaRound(
            fontSize: 13, color: Colors.white, fontWeight: FontWeight.w600),
      ),
      margin: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      duration: Duration(seconds: 2),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      backgroundColor: Colors.black87,
    );
    ScaffoldMessenger.of(context).showSnackBar(snackBar);
    String downloadUrl = "";
    String extension = ".mp4";
    Reference ref = FirebaseStorage.instance
        .ref()
        .child("handles")
        .child("reels")
        .child(usermap["uid"].toString())
        .child(path.basename(path.basenameWithoutExtension(paths)) + extension);
    UploadTask task = ref.putFile(io.File(paths));
    TaskSnapshot snap = await task.whenComplete(() {});
    if (snap.state == TaskState.success) {
      final String url = await ref.getDownloadURL();
      downloadUrl = url;
    }
    ScaffoldMessenger.of(context).clearSnackBars();
    return downloadUrl.toString();
  }

  @override
  void initState() {
    SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle.light.copyWith(
      statusBarColor: Colors.black,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarIconBrightness: Brightness.light,
      systemNavigationBarColor: Colors.black,
    ));
    caption_controller = new TextEditingController();
    initializeUserdata();
    controller = VideoPlayerController.file(File(widget.video));
    controller.initialize().then((value) => setState(() => null));
    controller.setLooping(true);
    super.initState();
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    void show_edit_caption() {
      showModalBottomSheet(
          context: context,
          enableDrag: true,
          isDismissible: false,
          isScrollControlled: true,
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.vertical(top: Radius.circular(30))),
          builder: (context) => SingleChildScrollView(
                padding: EdgeInsets.only(
                    bottom: MediaQuery.of(context).viewInsets.bottom,
                    right: 8,
                    left: 8),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 5),
                      child: Align(
                        alignment: Alignment.center,
                        child: Container(
                          margin: EdgeInsets.only(top: 15, bottom: 20),
                          width: 85,
                          height: 08,
                          decoration: BoxDecoration(
                              color: Colors.grey.shade400.withOpacity(0.6),
                              borderRadius: BorderRadius.circular(10)),
                        ),
                      ),
                    ),
                    Text(
                      "Caption",
                      textAlign: TextAlign.center,
                      style: GoogleFonts.varelaRound(
                          color: Colors.black,
                          fontSize: 17,
                          fontWeight: FontWeight.w700),
                    ),
                    SizedBox(
                      height: 13,
                    ),
                    Container(
                      width: double.maxFinite,
                      height: 0.4,
                      decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(10),
                          color: Colors.black54.withOpacity(0.4)),
                    ),
                    SizedBox(
                      height: 10,
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 5),
                      child: TextField(
                        scrollPhysics: BouncingScrollPhysics(),
                        obscureText: false,
                        autocorrect: true,
                        maxLength: 42 * 8,
                        maxLines: 9,
                        textInputAction: TextInputAction.unspecified,
                        cursorColor: Colors.black,
                        controller: caption_controller,
                        textAlign: TextAlign.start,
                        style: GoogleFonts.heebo(
                          color: Colors.black,
                          fontWeight: FontWeight.w500,
                          fontSize: 15,
                        ),
                        decoration: InputDecoration(
                          contentPadding:
                              EdgeInsets.symmetric(vertical: 5, horizontal: 8),
                          filled: true,
                          fillColor: Colors.transparent,
                          hintText: "Write a Caption",
                          hintStyle: GoogleFonts.heebo(
                              color: Colors.grey.shade700, fontSize: 16),
                          border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(0),
                              borderSide: BorderSide(
                                  width: 0, style: BorderStyle.none)),
                        ),
                      ),
                    ),
                    Container(
                      margin: EdgeInsets.symmetric(horizontal: 12),
                      height: 35,
                      width: MediaQuery.of(context).size.width,
                      decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(10)),
                      child: ElevatedButton(
                        onPressed: () => Navigator.pop(context),
                        style: ButtonStyle(
                            elevation: MaterialStateProperty.all(0),
                            backgroundColor:
                                MaterialStateProperty.resolveWith((states) {
                              return Colors.blue.withOpacity(1);
                            }),
                            shape: MaterialStateProperty.all<
                                    RoundedRectangleBorder>(
                                RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                    side: const BorderSide(
                                        width: 0, style: BorderStyle.none)))),
                        child: Text(
                          "Done",
                          style: GoogleFonts.varelaRound(
                              color: Colors.white,
                              fontSize: 14,
                              fontWeight: FontWeight.w500),
                        ),
                      ),
                    ),
                    SizedBox(
                      height: 10,
                    )
                  ],
                ),
              ));
    }

    String caption = "";
    List<String> parts = [];
    List<TextSpan> textSpans = [];
    if (caption_controller.text != "") {
      caption = caption_controller.text.toString();
      RegExp mentionRegex = RegExp(r'@(\w+)');
      RegExp hashRegex = RegExp(r'#(\w+)');
      RegExp linkRegex = RegExp(r'https?:\/\/\S+ ');
      // Split the caption into parts based on mentions and hashtags:
      parts = caption.split(' ');
      // Create a list of TextSpan widgets with appropriate styles:
      textSpans = parts.map<TextSpan>((part) {
        if (mentionRegex.hasMatch(part) ||
            hashRegex.hasMatch(part) ||
            linkRegex.hasMatch(part)) {
          return TextSpan(
              text: part + ' ',
              style: GoogleFonts.varelaRound(
                  color: Colors.white.withOpacity(0.7)));
        } else {
          return TextSpan(
              text: part + ' ',
              style: GoogleFonts.varelaRound(color: Colors.white));
        }
      }).toList();
    }
    return Scaffold(
      backgroundColor: Colors.black,
      resizeToAvoidBottomInset: true,
      body: Container(
        height: double.maxFinite,
        width: double.maxFinite,
        color: Colors.black,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Container(
              width: MediaQuery.of(context).size.width,
              height: MediaQuery.of(context).size.height,
              child: LayoutBuilder(builder: (context, constraints) {
                double screenWidth = MediaQuery.of(context).size.width;
                double screenHeight = MediaQuery.of(context).size.height;
                double videoWidth = controller.value.size.width;
                double videoHeight = controller.value.size.height;
                //The calculated width of video in respect to the screen width
                double calculated_width = (videoWidth / videoHeight) * screenHeight;
                //To check if video width is greater than screen width
                if (calculated_width >= screenWidth) {
                  calculated_width = screenWidth;
                  //calculating the video height based on the video above
                  videoHeight = (calculated_width / videoWidth) * videoHeight;
                }
                double vertical_margin = (screenHeight - videoHeight) / 2;
                return Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: (screenWidth - calculated_width) / 2,
                    vertical: vertical_margin > screenHeight * 0.2
                        ? vertical_margin
                        : 0,
                  ),
                  child: SizedBox(
                    height: videoHeight,
                    width: calculated_width,
                    child: AspectRatio(
                        aspectRatio: controller.value.isInitialized
                            ? controller.value.aspectRatio
                            : 1,
                        child: VideoWidget(controller: controller)),
                  ),
                );
              }),
            ),
            Container(
              width: MediaQuery.of(context).size.width,
              height: MediaQuery.of(context).size.height,
              color: Colors.black.withOpacity(0.09),
            ),
            Positioned(
              left: 0,
              bottom: 0,
              child: Container(
                constraints: BoxConstraints(
                    maxWidth: MediaQuery.of(context).size.width * 0.8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ListTile(
                      contentPadding:
                          EdgeInsets.symmetric(horizontal: 5, vertical: 0),
                      tileColor: Colors.transparent,
                      leading: StoryWidget(
                        boxDec: usermap.containsKey("profile")
                            ? customImageDec(usermap["profile"].toString())
                            : defaultImageDec(),
                        size: 30,
                        first_spacing: 0,
                        second_spacing: 0,
                      ),
                      title: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            usermap["nickname"].toString(),
                            style: GoogleFonts.varelaRound(
                                fontSize: 13,
                                color: Colors.white,
                                fontWeight: FontWeight.w500),
                          ),
                          const SizedBox(
                            width: 5,
                          ),
                          Visibility(
                            visible: usermap!["verified"] == true,
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                Container(
                                  width: 10,
                                  height: 10,
                                  color: Colors.white,
                                ),
                                Icon(
                                  Icons.verified_rounded,
                                  color: Colors.blue,
                                  size: 20,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(
                      height: 10,
                    ),
                    GestureDetector(
                        onTap: () => caption_controller.text != ""
                            ? setState(() => is_expanded = !is_expanded)
                            : show_edit_caption(),
                        onLongPress: () => show_edit_caption(),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 15),
                          child: caption_controller.text == ""
                              ? Text(
                                  "Add Caption + ",
                                  style: GoogleFonts.varelaRound(
                                      fontSize: 13,
                                      color: Colors.white,
                                      fontWeight: FontWeight.w500),
                                )
                              : RichText(
                                  overflow: TextOverflow.ellipsis,
                                  maxLines: !is_expanded ? 5 : 10,
                                  textAlign: TextAlign.start,
                                  text: TextSpan(
                                      style: GoogleFonts.varelaRound(
                                        fontSize: 13,
                                        color: Colors.white,
                                      ),
                                      children: textSpans),
                                ),
                        )),
                    SizedBox(
                      height: 20,
                    ),
                    Container(
                        constraints: BoxConstraints(maxWidth: 200),
                        padding:
                            EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        margin: EdgeInsets.symmetric(horizontal: 10),
                        decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.2),
                            border: Border.all(color: Colors.white, width: 1),
                            borderRadius: BorderRadius.circular(20)),
                        child: Text(
                          "${usermap["nickname"].toString().length >= 10 ? usermap["nickname"].toString().substring(0, 9) + "..." : usermap["nickname"].toString()}'s Original Sound",
                          style: GoogleFonts.varelaRound(
                            color: Colors.white,
                            fontSize: 10,
                          ),
                        )),
                    SizedBox(
                      height: 20,
                    ),
                  ],
                ),
              ),
            ),
            Positioned(
                top: 40,
                right: 20,
                child: GestureDetector(
                  onTap: () async {
                    if (!is_uploading) {
                      String _url = await uploadFilesAndGetUrls(widget.video);
                      setState(() {
                        url = _url;
                      });
                      publish();
                    }
                  },
                  child: Container(
                    padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                        color: Colors.blue,
                        borderRadius: BorderRadius.circular(20)),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          !is_uploading ? "Send" : "Sending..",
                          style: GoogleFonts.varelaRound(
                            fontSize: 15,
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        SizedBox(
                          width: 5,
                        ),
                        Visibility(
                          visible: !is_uploading,
                          child: Icon(
                            CupertinoIcons.paperplane,
                            color: Colors.white,
                            size: 18,
                          ),
                        )
                      ],
                    ),
                  ),
                )),
          ],
        ),
      ),
    );
  }

  void publish() {
    DateTime currentTime = DateTime.now();
    reel = {
      "name": usermap["nickname"].toString(),
      "settings": json.encode(settings_list),
      "time": currentTime.toString(),
      "uid": usermap["uid"].toString(),
      "key": reels_ref.push().key,
      "attachments": url,
    };
    if (usermap.containsKey("profile")) {
      reel["profile"] = usermap["profile"].toString();
    }
    if (caption_controller.text != "") {
      reel["caption"] = caption_controller.text;
    }
    reels_ref
        .child(usermap["uid"].toString())
        .child(reel["key"].toString())
        .set(reel)
        .whenComplete(() {
      SnackBar snackBar = SnackBar(
        behavior: SnackBarBehavior.floating,
        margin: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        elevation: 0,
        content: Text(
          "Shared Reel",
          style: GoogleFonts.varelaRound(
              fontSize: 13, color: Colors.white, fontWeight: FontWeight.w600),
        ),
        duration: Duration(seconds: 2),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        backgroundColor: Colors.black87,
      );

      ScaffoldMessenger.of(context).showSnackBar(snackBar);
      Navigator.of(context).pop();
    });
  }
}
