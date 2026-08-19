import 'dart:convert';
import 'dart:developer';
import 'dart:io';
import 'dart:io' as io;

import 'package:ffmpeg_kit_flutter/ffmpeg_kit.dart';
import 'package:ffmpeg_kit_flutter/return_code.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:gap/gap.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lottie/lottie.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_player/video_player.dart';

import 'custom_widgets/image_decorations.dart';
import 'custom_widgets/story_widget.dart';
import 'custom_widgets/video_player.dart';

class ReelPost extends StatefulWidget {
  String video;
  var usermap = <dynamic,dynamic>{};
  ReelPost({super.key, required this.video, required this.usermap});

  @override
  State<ReelPost> createState() => _ReelPostState();
}

class _ReelPostState extends State<ReelPost> {
  DatabaseReference reels_ref = FirebaseDatabase.instance.ref("handles").child("reels");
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
  int upload_progress = 0;


  Future<String> uploadFilesAndGetUrls(String paths) async {
    setState(() {
      is_uploading = true;
    });
    String downloadUrl = "";
    String extension = ".mp4";
    DateTime dateTime = DateTime.now();

    Reference ref = FirebaseStorage.instance
        .ref()
        .child("handles")
        .child("reels")
        .child(usermap["uid"].toString())
        .child("VID-" + dateTime.month.toString()+ dateTime.minute.toString() + dateTime.second.toString()+ extension);
    UploadTask task = ref.putFile(io.File(paths));
    task.snapshotEvents.listen((event) {
      var _upload_progress = (event.bytesTransferred/event.totalBytes) * 100;
      setState(() {
        upload_progress = _upload_progress.toInt();
        if(_upload_progress == 100){
          is_uploading = false;
        }
      });
    });
    TaskSnapshot snap = await task.whenComplete(() {});
    if (snap.state == TaskState.success) {
      final String url = await ref.getDownloadURL();
      downloadUrl = url;
    }
    return downloadUrl.toString();
  }

  @override
  void initState() {
    usermap = widget.usermap;
    caption_controller = new TextEditingController();
    compress_video();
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
      RegExp linkRegex = RegExp(r'https?:\/\/\S+');
      // Split the caption into parts based on mentions and hashtags:
      parts = caption.split(' ');
      // Create a list of TextSpan widgets with appropriate styles:
      textSpans = parts.map<TextSpan>((part) {
        if (mentionRegex.hasMatch(' ' +part) ||
            hashRegex.hasMatch(' ' + part) ||
            linkRegex.hasMatch(' ' + part)) {
          return TextSpan(
              text: part + ' ',
              style: GoogleFonts.varelaRound(
                  color: Colors.blue));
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
                width: MediaQuery.of(context).size.width * 0.8,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ListTile(
                      contentPadding: EdgeInsets.symmetric(horizontal: 5, vertical: 0),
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
                    Gap(10),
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
                    Gap(20),
                    Container(
                        padding: EdgeInsets.symmetric(horizontal: 10, vertical: 5),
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
                    Gap(20),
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
            AnimatedContainer(duration: const Duration(milliseconds: 300), curve: is_uploading?Curves.easeIn: Curves.easeOut, height: is_uploading? 80:0,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  LottieBuilder.asset("lottie/second_loading.json", fit: BoxFit.contain, repeat: true, width: double.maxFinite, alignment: Alignment.center, height: double.maxFinite),
                  Text("${upload_progress}%", textAlign: TextAlign.center, style: GoogleFonts.varelaRound(
                    fontSize: 15,
                    color: Theme.of(context).colorScheme.primary,
                    fontWeight: FontWeight.w600,
                  ),)
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> compress_video()async{
    final String _attachment = widget.video;
    io.Directory temp = await getTemporaryDirectory();
    String output_path = "${temp.path  + "${path.basenameWithoutExtension(_attachment)}.mp4"}";
    if(!(await io.File(output_path).exists())){
      ReturnCode? result_code;
      await  FFmpegKit.executeAsync('-i $_attachment -vf "scale=1138:640" -b:v 1500K -crf 18 $output_path',(session)async{
        result_code = await session.getReturnCode();
        if(ReturnCode.isSuccess(result_code)){
          setState(() {
            widget.video = output_path;
          });
          log("updated compressed video path in list of files to be uploaded");
          log("compressed to path $output_path");
        }
      });
    }
    else{
      setState(() {
        widget.video = output_path;
      });
    }

    controller = VideoPlayerController.file(File(_attachment));
    controller.initialize().then((value) => setState(() => null));
    controller.setLooping(true);
    controller.play();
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
      Navigator.of(context).pop();
    });
  }
}
