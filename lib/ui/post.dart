import "dart:async";
import "dart:convert";
import "dart:developer";
import 'dart:io' as io;
import 'dart:ui' as ui;

import "package:ffmpeg_kit_flutter/ffmpeg_kit.dart";
import "package:ffmpeg_kit_flutter/ffmpeg_kit_config.dart";
import "package:ffmpeg_kit_flutter/return_code.dart";
import "package:lottie/lottie.dart";
import "package:path_provider/path_provider.dart";

import "camera_util.dart";
import "custom_widgets/page_indicator.dart";
import "custom_widgets/verified_icon.dart";
import "custom_widgets/video_player.dart";
import "package:camera/camera.dart" as camera;
import "package:firebase_auth/firebase_auth.dart";
import 'package:firebase_database/firebase_database.dart';
import "package:firebase_storage/firebase_storage.dart";
import "package:flutter/cupertino.dart";
import "package:flutter/material.dart";
import "package:flutter/services.dart";
import "package:google_fonts/google_fonts.dart";
import 'package:image_cropper/image_cropper.dart';
import "package:image_picker_plus/image_picker_plus.dart";
import 'package:path/path.dart' as path;
import "package:shared_preferences/shared_preferences.dart";
import "package:video_player/video_player.dart";
import "package:video_thumbnail/video_thumbnail.dart";
import "package:visibility_detector/visibility_detector.dart";

import 'custom_widgets/header_text.dart';
import 'custom_widgets/heart_animation.dart';
import 'custom_widgets/image_decorations.dart';
import 'custom_widgets/story_widget.dart';

class PostPage extends StatefulWidget {
  List<String> files;
  PostPage({super.key, required this.files});

  @override
  State<PostPage> createState() => _PostPageState();
}

class _PostPageState extends State<PostPage> {
  //Firebase
  FirebaseAuth auth = FirebaseAuth.instance;
  DatabaseReference posts_ref = FirebaseDatabase.instance.ref("handles").child("posts");
  DatabaseReference stories_ref = FirebaseDatabase.instance.ref("handles");


  // Objects
  TextEditingController caption_controller = TextEditingController();
  TextEditingController location_controller = TextEditingController();
  List<String> posts = [];
  List<String> videos = [];
  List<VideoPlayerController> controllers = [];
  List<Map<dynamic,dynamic>> files = [];
  List<Map<dynamic, dynamic>> user_items = [];
  List<Map<dynamic, dynamic>> users = [];
  List<String> attachments = [];
  var options_list = <Map<dynamic,dynamic>>[
    {
      "id": "image",
      "name": "Add photo",
      "color": Colors.indigo,
      "icon": CupertinoIcons.photo,
    },
    {
      "id": "video",
      "name": "Add video",
      "color": Colors.black,
      "icon": CupertinoIcons.play_rectangle_fill,
    },
    {
      "id": "location",
      "name": "Add location",
      "color": Colors.green,
      "icon": CupertinoIcons.location_solid,
    },
    {
      "id": "collaborate",
      "name": "Collaborate",
      "color": Colors.cyan,
      "icon": Icons.group_add,
    },
    {
      "id": "music",
      "name": "music",
      "color": Colors.purple,
      "icon": CupertinoIcons.music_note_2,
    },
    {
      "id": "post",
      "name": "tag post",
      "color": Colors.pink,
      "icon": CupertinoIcons.square_list,
    },
  ];
  var settings_list = <Map<dynamic,dynamic>>[
    {
      "default": true,
      "name": "show likes",
    },
    {
      "default": true,
      "name": "allow commenting",
    },
  ];
  Map post = {};
  Map<dynamic, dynamic> usermap = {};

  //other objects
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

  //booleans
  bool is_animating_volume = false;
  bool is_uploading = false;
  bool enable_editing = true;
  bool is_mentioning = false;
  bool isImage(String file_path) {
    bool is_image = false;
    String extension = path.extension(file_path).toLowerCase();
    if (extension.endsWith("jpeg") ||
        extension.endsWith("jpg") ||
        extension.endsWith("png") ||
        extension.endsWith("img")) {
      is_image = true;
    }
    return is_image;
  }

  //numbers:int and doubles
  double volume = 0;
  var upload_progress = 0;
  var current_page_index = 0;
  double image_height = 510;

  //Strings
  String name = "";
  String _inputText = "";

  @override
  void initState() {
    // TODO: implement initState
    initializeUserdata();
    attachments = widget.files;
    caption_controller = TextEditingController();
    location_controller = TextEditingController();
    findSmallestImageHeight(widget.files);
    initialize_attachments();
    super.initState();
  }

  @override
  void dispose() {
    for(final file in files){
      if(file.containsKey("controller")){
        file["controller"].dispose();
      }
    }
    location_controller.dispose();
    caption_controller.dispose();
    clear_all_cached_compress_videos();

    super.dispose();
  }
  SliverGridDelegateWithFixedCrossAxisCount _sliverGrid3Delegate() {
    return const SliverGridDelegateWithFixedCrossAxisCount(
      crossAxisCount: 4,
      crossAxisSpacing: 2,
      mainAxisSpacing: 2,
      childAspectRatio: 1,
    );
  }

  @override
  Widget build(BuildContext context) {
    Widget edit_tray(int index) {
      return Positioned(
          top: 0,
          bottom: 0,
          right: 10,
          child: Column(
            children: [
              Visibility(
                visible: isImage(widget.files[index]),
                child:
                GestureDetector(
                  onTap: ()=>crop_image(widget.files[index]),
                  child: Container(
                    width: 40,
                    height: 40,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.background.withOpacity(0.3),
                        shape: BoxShape.circle
                    ),
                    child: Icon(
                          CupertinoIcons.crop,
                          size: 23,
                          color: Colors.white,
                        ),
                  ),
                ),
              ),
              SizedBox(
                height: 10,
              ),
              GestureDetector(
                onTap: (){
                  final List<String> _p = widget.files;
                  final List<Map<dynamic,dynamic>> _files = files;
                  //if there is more than one video
                  if (_files.length > 1 && _p.length > 1) {
                    if(_files[index].containsKey("controller")){
                     files[index]["controller"].dispose();
                    }
                    _p.removeAt(index);
                    _files.removeAt(index);
                    setState(() {
                      attachments.removeAt(index);
                      if(index != files.length-1){
                        current_page_index = current_page_index;
                      }
                      else{
                        current_page_index = index-1;
                      }

                    });
                    }
                  else {
                    Navigator.of(context).pop();
                    }
                  },
                child: Container(
                    width: 40,
                    height: 40,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.3),
                        shape: BoxShape.circle
                    ),
                    child:
                    Icon(
                      CupertinoIcons.delete_simple,
                      size: 23,
                      color: Colors.white,
                    )),
              ),
            ],
          ));
    }
    Widget volume_widget(VideoPlayerController controller) => GestureDetector(
          onTap: () async {
            toggle_volume(controller);
            setState(() => ());
          },
          child: Container(
              padding: EdgeInsets.all(8),
              decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.7), shape: BoxShape.circle),
              child: Icon(
                volume == 0
                    ? CupertinoIcons.volume_off
                    : CupertinoIcons.volume_up,
                color: Colors.white,
                size: 17,
              )),
        );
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
        if (mentionRegex.hasMatch(part) ||
            hashRegex.hasMatch(part) ||
            linkRegex.hasMatch(part)) {
          return TextSpan(
              text: ' ' + part + ' ',
              style: GoogleFonts.varelaRound(color: Colors.blue.shade300));
        } else {
          return TextSpan(
              text: ' ' + part + ' ',
              style: GoogleFonts.varelaRound(color: Theme.of(context).colorScheme.primary));
        }
      }).toList();
    }
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.background,
      body: Container(
        width: MediaQuery.of(context).size.width,
        height: MediaQuery.of(context).size.height,
        child: SingleChildScrollView(
          padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
          physics: AlwaysScrollableScrollPhysics(),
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
                    GestureDetector(
                      onTap: () {
                        Navigator.of(context).maybePop();
                      },
                      child: Icon(
                        Icons.arrow_back_rounded,
                        color: Theme.of(context).colorScheme.primary,
                        size: 30,
                      ),
                    ),
                    SizedBox(
                      width: 5,
                    ),
                    HeaderText(
                      text: "Create Post",
                      fontSize: 20,
                    ),
                    Expanded(child: Container()),
                    IconButton(
                      onPressed: () async {
                        List<String> _posts =
                        await uploadFilesAndGetUrls(attachments);
                        setState(() {
                          posts = _posts;
                        });
                        publish();
                      },
                      icon: Icon(
                        CupertinoIcons.paperplane,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                      iconSize: 24,
                    )
                  ],
                ),
              ),
              const SizedBox(
                height: 40,
              ),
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
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
                leading: StoryWidget(
                  boxDec: usermap.containsKey("profile")
                      ? customImageDec(usermap["profile"].toString())
                      : defaultImageDec(),
                  size: 33,
                  first_spacing: 0,
                  second_spacing: 0,
                ),
                title: Row(
                  children: [
                    Text(
                      usermap["nickname"].toString(),
                      style: GoogleFonts.varelaRound(
                          fontSize: 13.5,
                          color: Theme.of(context).colorScheme.primary,
                          fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(
                      width: 5,
                    ),
                    Visibility(
                        visible: usermap!["verified"] == true,
                        child: VerifiedIcon()
                    ),
                    Expanded(child: Container()),
                  ],
                ),
                subtitle:  location_controller.text.trim().length!=0?Row(children: [
                  Icon(
                    CupertinoIcons.location_solid,
                    size: 15,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  SizedBox(width: 5,),
                  Text(location_controller.text, style: GoogleFonts.varelaRound(color: Theme.of(context).colorScheme.primary, fontSize: 10),)
                ],):null,
              ),
              Stack(
                children: [
                  VisibilityDetector(
                    key: Key("post-key1111"),
                    onVisibilityChanged: (info){
                      final bool isVisible = info.visibleFraction>0.5;
                      if(isVisible){
                        //if the first attachment is a video:
                        //we play the current controller that is being viewed
                        final Map<dynamic,dynamic> file = files[current_page_index];
                        if(!isImage(file["attachment"].toString()) && file.containsKey("controller")){
                          file["controller"].play();
                        }
                      }
                      else{
                        //we pause all controllers
                        for(var file in files){
                          if(file.containsKey("controller")){
                            file["controller"].pause();
                          }
                        }
                      }
                    },
                    child: Container(
                      height: image_height,
                      child: PageView.builder(
                          itemCount: files.length,
                          scrollDirection: Axis.horizontal,
                          onPageChanged: (value) {
                            setState(() {
                              current_page_index = value;
                            });
                            //we pause all controllers
                            for(final file in files){
                              if(file.containsKey("controller")){
                                file["controller"].pause();
                              }
                            }
                            if(files[value].containsKey("controller")){
                              files[value]["controller"].play();
                              log("played video");
                            }
                          },
                          itemBuilder: (context, index) {
                            final Map<dynamic,dynamic> file = files[index];
                            if (!file.containsKey("controller")) {
                              return FittedBox(
                                fit: BoxFit.cover,
                                child: Stack(
                                  children: [
                                    Image.file(
                                      io.File(file["attachment"].toString()),
                                      width: MediaQuery.of(context).size.width,
                                      height: image_height,
                                      fit: BoxFit.cover,
                                    ),
                                    edit_tray(index),
                                  ],
                                ),
                              );
                            }
                            else {
                              return LayoutBuilder(
                                builder: (context, constraints) {
                                 log("video file is:" + path.basename(file["attachment"].toString()));
                                  final VideoPlayerController controller = file["controller"];
                                  double screenWidth = constraints.maxWidth;
                                  double screenHeight = constraints.maxHeight;
                                  double videoWidth = controller.value.size.width;
                                  double videoHeight = controller.value.size.height;

                                  if (videoWidth <= screenWidth) {
                                    videoHeight = videoHeight * screenWidth / videoWidth;
                                    videoWidth = screenWidth;
                                  }
                                  if (videoHeight > screenHeight) {
                                    videoWidth = videoWidth * screenHeight / videoHeight;
                                    videoHeight = screenHeight;
                                  }
                                  return GestureDetector(
                                    onTap: ()=>toggle_volume(controller),
                                    child: Container(
                                      alignment: Alignment.center,
                                      child: Stack(
                                        alignment: Alignment.center,
                                        children: [
                                          SizedBox(
                                            width: MediaQuery.of(context).size.width,
                                            height: double.maxFinite,
                                            child: AspectRatio(
                                              aspectRatio: controller.value.aspectRatio,
                                              child: VideoWidget(
                                                controller: controller,
                                              ),
                                            ),
                                          ),
                                          BackdropFilter(filter: ui.ImageFilter.blur(sigmaY: 20, sigmaX: 20),
                                            child: Container(
                                              width: double.maxFinite,
                                              height: double.maxFinite,
                                              color: Colors.white.withOpacity(0.0),
                                            ),),
                                          Positioned(
                                            left: (screenWidth - videoWidth) / 2,
                                            top: (screenHeight - videoHeight) / 2,
                                            child: SizedBox(
                                              width: videoWidth,
                                              height: videoHeight,
                                              child: AspectRatio(
                                                aspectRatio: controller.value.aspectRatio,
                                                child: VideoWidget(
                                                  controller: controller,
                                                ),
                                              ),
                                            ),
                                          ),
                                          edit_tray(index),
                                          Positioned(
                                              bottom: 10,
                                              right: 10,
                                              child: volume_widget(
                                                  controller)),
                                          SizedBox(width: 50, height: 50, child: Opacity(
                                            opacity: is_animating_volume ? 1 : 0,
                                            child: HeartAnimation(
                                                duration: const Duration(milliseconds: 700),
                                                is_animating: is_animating_volume,
                                                onEnd: () {
                                                  setState(() {
                                                    is_animating_volume = false;
                                                  });
                                                },
                                                child: Container(
                                                  width: 55,
                                                  height: 55,
                                                  decoration: BoxDecoration(
                                                      shape: BoxShape.circle,
                                                      color: Colors.black.withOpacity(0.5)),
                                                  alignment: Alignment.center,
                                                  child: Icon(
                                                    controller.value.volume == 0
                                                        ? CupertinoIcons.volume_off
                                                        : CupertinoIcons.volume_up,
                                                    size: 16,
                                                    color: Colors.white.withOpacity(0.8),
                                                  ),
                                                )),
                                          )),
                                        ],
                                      ),
                                    ),
                                  );
                                },
                              );
                            }
                          }),
                    ),
                  ),
                  Visibility(
                    visible: widget.files.length>1,
                    child: Positioned(
                        top:20,
                        left:20,
                        child: Container(
                            padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            decoration: BoxDecoration(color: Colors.black.withOpacity(0.7), shape: BoxShape.circle),
                            child: Text("${current_page_index+1}/${widget.files.length}", style: GoogleFonts.varelaRound(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 10),))),
                  ),
                  Positioned(
                      right: 0,
                      left: 0,
                      bottom: 0,
                      child: Container(
                        width: double.maxFinite,
                        padding: EdgeInsets.all(10),
                        color: Colors.black12.withOpacity(0.01),
                        child: Visibility(
                          visible: widget.files.length != 1,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              ...List.generate(
                                  widget.files.length,
                                      (index) => PageIndicator(
                                      active: current_page_index == index
                                          ? true
                                          : false))
                            ],
                          ),
                        ),
                      ))
                ],
              ),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 15, vertical: is_mentioning ? 0 : 15),
                child: Column(
                  children: [
                    const SizedBox(
                      height: 2,
                    ),
                    const SizedBox(
                      height: 5,
                    ),
                    GestureDetector(
                        onTap: () =>
                            setState(() => enable_editing = !enable_editing),
                        child: SizedBox(
                          width: double.maxFinite,
                          child: enable_editing
                              ? TextFormField(
                            scrollPhysics: BouncingScrollPhysics(),
                            maxLines: null,
                            onChanged: (value) {
                              //Checking if it contains an @mention or #hashtag
                              /*RegExp mentionRegex = RegExp(r'@(\w+)');

                            String caption = caption_controller.text;
                            List<String> parts = caption.split(' ');
                            parts.map<String>((part){

                              return "";
                            }).toList();*/
                              if (value.contains("@") &&
                                  !caption_controller.text
                                      .substring(
                                      caption_controller.text
                                          .lastIndexOf("@"),
                                      caption_controller.text.length)
                                      .contains(" ")) {
                                String query = value.substring(
                                    value.lastIndexOf("@") +
                                        1); //to remove the @mention
                                List<Map<dynamic, dynamic>>
                                filtered_users = users
                                    .where((user) =>
                                user["nickname"]
                                    .toString().trim().toLowerCase()
                                    .startsWith(query) ||
                                    user["name"]
                                        .toString().trim().toLowerCase()
                                        .startsWith(query) &&
                                        user["uid"].toString() !=
                                            usermap["uid"]
                                                .toString())
                                    .toList();
                                filtered_users.sort((a, b) {
                                  if ((b.containsKey("verified")
                                      ? (b["verified"] == true
                                      ? 1
                                      : 0)
                                      : 0) ==
                                      (a.containsKey("verified")
                                          ? (a["verified"] == true
                                          ? 1
                                          : 0)
                                          : 0)) {
                                    if (a.containsKey("followers") &&
                                        b.containsKey("followers")) {
                                      Map<dynamic, dynamic> a_followers =
                                      a["followers"]
                                      as Map<dynamic, dynamic>;
                                      Map<dynamic, dynamic> b_followers =
                                      a["followers"]
                                      as Map<dynamic, dynamic>;
                                      return b_followers.length
                                          .compareTo(a_followers.length);
                                    } else {
                                      return (b.containsKey("followers")
                                          ? 1
                                          : 0)
                                          .compareTo(
                                          (a.containsKey("followers")
                                              ? 1
                                              : 0));
                                    }
                                  } else {
                                    return (b.containsKey("verified")
                                        ? (b["verified"] == true
                                        ? 1
                                        : 0)
                                        : 0)
                                        .compareTo(
                                        (a.containsKey("verified")
                                            ? (a["verified"] == true
                                            ? 1
                                            : 0)
                                            : 0));
                                  }
                                });
                                setState(() {
                                  user_items = filtered_users;
                                  is_mentioning = true;
                                });
                              } else {
                                setState(() {
                                  user_items = users;
                                  is_mentioning = false;
                                });
                              }
                            },
                            onTapOutside: (event) {
                              if (caption_controller.text.trim() != "" &&
                                  !is_mentioning) {
                                setState(() {
                                  enable_editing = false;
                                });
                              }
                            },
                            // onSubmitted: (value) {
                            //   if (caption_controller.text.trim() != "") {
                            //     setState(() {
                            //       enable_editing = false;
                            //     });
                            //   }
                            // },
                            obscureText: false,
                            autocorrect: true,
                            textInputAction: TextInputAction.unspecified,
                            cursorColor: Colors.blue,
                            controller: caption_controller,
                            textAlign: TextAlign.start,
                            style: GoogleFonts.varelaRound(
                              fontWeight: FontWeight.w500,
                              color: Theme.of(context).colorScheme.primary,
                              fontSize: 15,
                            ),
                            scrollPadding: EdgeInsets.zero,
                            decoration: InputDecoration(
                              contentPadding: EdgeInsets.zero,
                              filled: true,
                              fillColor: Colors.transparent,
                              hintText: "What's on your mind?",
                              hintStyle: GoogleFonts.varelaRound(color: Theme.of(context).colorScheme.secondary),
                              border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(0),
                                  borderSide: BorderSide(
                                      width: 0, style: BorderStyle.none)),
                            ),
                          )
                              : RichText(
                            textAlign: TextAlign.start,
                            text: TextSpan(
                                style: GoogleFonts.varelaRound(
                                    fontSize: 15,
                                    color: Theme.of(context).colorScheme.primary,
                                    fontWeight: FontWeight.w500),
                                children: [
                                  TextSpan(
                                      text:
                                      usermap["nickname"].toString() +
                                          " ",
                                      style: GoogleFonts.varelaRound(
                                          fontWeight: FontWeight.w800,
                                          fontSize: 17)),
                                  ...List.generate(textSpans.length,
                                          (index) => textSpans[index])
                                ]),
                          ),
                        )),
                  ],
                ),
              ),
              AnimatedContainer(
                height: is_mentioning ? user_items.length * 80 : 0,
                alignment: Alignment.topCenter,
                duration: const Duration(milliseconds: 300),
                curve: is_mentioning ? Curves.easeIn : Curves.easeInOut,
                child: Column(children: [
                  ...List.generate(user_items.length, (index) {
                    Map<dynamic, dynamic> user_item = user_items[index];
                    return GestureDetector(
                        onTap: () {
                          setState(() {
                            caption_controller.text = caption_controller.text
                                .substring(
                                0,
                                caption_controller.text
                                    .lastIndexOf("@")) +
                                "@" +
                                user_item["nickname"].toString();
                            is_mentioning = false;
                          });
                        },
                        child: Padding(
                          padding: EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.start,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              StoryWidget(
                                boxDec: user_item.containsKey("profile")
                                    ? customImageDec(
                                    user_item["profile"].toString())
                                    : defaultImageDec(),
                                size: 34,
                                first_spacing: 0,
                                second_spacing: 0,
                              ),
                              SizedBox(
                                width: 15,
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Text(
                                        user_item["name"].toString(),
                                        style: GoogleFonts.varelaRound(
                                            fontSize: 13,
                                            color: Theme.of(context).colorScheme.primary,
                                            fontWeight: FontWeight.w600),
                                      ),
                                      const SizedBox(
                                        width: 5,
                                      ),
                                      Visibility(
                                          visible:
                                          user_item!["verified"] == true,
                                          child: VerifiedIcon()
                                      ),
                                    ],
                                  ),
                                  SizedBox(
                                    height: 1,
                                  ),
                                  Text(
                                    user_item["nickname"].toString(),
                                    style: GoogleFonts.varelaRound(
                                        fontSize: 12,
                                        color: Theme.of(context).colorScheme.secondary,
                                        fontWeight: FontWeight.w500),
                                  )
                                ],
                              )
                            ],
                          ),
                        ));
                  } )
                ],),
              ),
              Visibility(
                visible: !is_mentioning,
                child: ListView.separated(
                    shrinkWrap: true,
                    physics: NeverScrollableScrollPhysics(),
                    itemBuilder: (context, index) {
                      return GestureDetector(
                        onTap: (){
                          final String id = options_list[index]["id"];
                          if(id=="image"){
                            show_media_bottom_sheet(options_list[index]["name"], true);
                          }
                          if(id=="video"){
                            show_media_bottom_sheet(options_list[index]["name"], false);
                          }
                          if(id=="location"){
                            show_location_bottom_sheet("Add location", false);
                          }
                        },
                        child: Container(
                          width: MediaQuery.of(context).size.width,
                          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 5),
                          child: Row(
                            mainAxisSize: MainAxisSize.max,
                            children: [
                              Icon(
                                options_list[index]["icon"],
                                size: 25,
                                color: Theme.of(context).colorScheme.primary,
                              ),
                              SizedBox(
                                width: 20,
                              ),
                              Expanded(child: Text(
                                options_list[index]["name"],
                                style: GoogleFonts.varelaRound(
                                    fontSize: 17,
                                    color: Theme.of(context).colorScheme.primary,
                                    fontWeight: FontWeight.w600),
                              ),),
                              Icon(Icons.keyboard_arrow_right, color: Theme.of(context).colorScheme.primary)
                            ],
                          ),
                        ),
                      );
                    },
                    separatorBuilder: (context, index) => Divider(color: Theme.of(context).colorScheme.tertiary,),
                    itemCount: options_list.length),
              ),
              SizedBox(
                height: 30,
              )
            ],
          ),
        ),
      ),
    );
  }

  //voids and methods
  void show_media_bottom_sheet(String header, bool type_image) {
    showModalBottomSheet(
        context: context,
        enableDrag: true,
        isDismissible: true,
        isScrollControlled: true,
        backgroundColor: Theme.of(context).colorScheme.tertiary,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(30))),
        builder: (context) => SingleChildScrollView(
            scrollDirection: Axis.vertical,
            padding:EdgeInsets.symmetric(horizontal: 15),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Align(
                  alignment: Alignment.center,
                  child: Container(
                    margin: EdgeInsets.only(top: 20, bottom: 20),
                    width: 85,
                    height: 05,
                    decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.secondary,
                        borderRadius: BorderRadius.circular(10)),
                  ),
                ),
                Text(
                  header,
                  style: GoogleFonts.varelaRound(
                      color: Theme.of(context).colorScheme.primary,
                      fontSize: 17,
                      fontWeight: FontWeight.w700),
                ),
                SizedBox(
                  height: 13,
                ),
                Divider(),
                SizedBox(
                  height: 13,
                ),
                GestureDetector(
                  onTap: ()async{
                    Navigator.pop(context);
                    //we pause all playing video controllers
                    for(final file in files){
                     if(file.containsKey("controller")){
                       file["controller"].pause();
                     }
                    }
                    List<camera.XFile> media_files = await Navigator.push(context, MaterialPageRoute(builder: (context) => CameraUtils(can_record_video: !type_image)));
                    if(media_files != null && media_files.isNotEmpty){
                      List<String> new_files = [];
                      for(final xfile in media_files){
                        new_files.add(xfile.path);
                      }
                      setState(() {
                        widget.files = [ ...widget.files,...new_files];
                        attachments = [...attachments, ...new_files];
                        initialize_attachments();
                      });
                    }
                  },
                  child: Row(
                    mainAxisSize: MainAxisSize.max,
                    children: [
                      Icon(
                        CupertinoIcons.camera_fill,
                        size: 25,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                      SizedBox(
                        width: 20,
                      ),
                      Text(
                        "Camera",
                        style: GoogleFonts.varelaRound(
                            fontSize: 17,
                            color: Theme.of(context).colorScheme.primary,
                            fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
                SizedBox(
                  height: 7,
                ),
                Divider(),
                SizedBox(
                  height: 7,
                ),
                GestureDetector(
                  onTap: ()async{
                    Navigator.pop(context);
                    //we pause all playing video controllers
                    for(final file in files){
                      if(file.containsKey("controller")){
                        file["controller"].pause();
                      }
                    }


                    ImagePickerPlus picker = ImagePickerPlus(context);
                    SelectedImagesDetails? details;
                    if(type_image){
                      details = await picker.pickImage(
                          galleryDisplaySettings: GalleryDisplaySettings(
                              maximumSelection: 7,
                              appTheme: AppTheme(
                                  focusColor: Theme.of(context).colorScheme.primary,
                                  primaryColor: Theme.of(context).colorScheme.background),
                              gridDelegate: _sliverGrid3Delegate()),
                          source: ImageSource.gallery,
                          multiImages: true);
                    }
                    else{
                      details = await picker.pickVideo(
                          galleryDisplaySettings: GalleryDisplaySettings(
                              appTheme: AppTheme(
                                  focusColor: Theme.of(context).colorScheme.primary,
                                  primaryColor: Theme.of(context).colorScheme.background),
                              gridDelegate: _sliverGrid3Delegate()),
                          source: ImageSource.gallery,
                          multiVideos: true);
                    }
                    if(details !=null){
                      List<String> new_files = [];
                      for(final detail in details.selectedFiles){
                        new_files.add(detail.selectedFile.path);
                      }
                      setState(() {
                        widget.files = [...widget.files, ...new_files];
                        attachments = [...attachments, ...new_files];
                        initialize_attachments();
                      });
                    }

                  },
                  child: Row(
                    mainAxisSize: MainAxisSize.max,
                    children: [
                      Icon(
                        CupertinoIcons.photo_on_rectangle,
                        size: 25,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                      SizedBox(
                        width: 20,
                      ),
                      Text(
                        "Gallery",
                        style: GoogleFonts.varelaRound(
                            fontSize: 17,
                            color: Theme.of(context).colorScheme.primary,
                            fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 40,)

              ],
            )));
  }
  void show_location_bottom_sheet(String header, bool type_image) {
    showModalBottomSheet(
        context: context,
        enableDrag: true,
        isDismissible: true,
        isScrollControlled: true,
        backgroundColor: Theme.of(context).colorScheme.tertiary,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(30))),
        builder: (context) => SingleChildScrollView(
            scrollDirection: Axis.vertical,
            padding:EdgeInsets.only(left: 15, right: 15, bottom: MediaQuery.of(context).viewInsets.bottom),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Align(
                  alignment: Alignment.center,
                  child: Container(
                    margin: EdgeInsets.only(top: 20, bottom: 20),
                    width: 85,
                    height: 05,
                    decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.secondary,
                        borderRadius: BorderRadius.circular(10)),
                  ),
                ),
                Text(
                  header,
                  style: GoogleFonts.varelaRound(
                      color: Theme.of(context).colorScheme.primary,
                      fontSize: 17,
                      fontWeight: FontWeight.w700),
                ),
                SizedBox(
                  height: 13,
                ),
                TextFormField(
                  controller: location_controller,
                  maxLines: 1,
                  style: GoogleFonts.varelaRound(color: Theme.of(context).colorScheme.primary, fontSize: 13),
                  decoration: InputDecoration(
                    hintText: "Type Location",
                    hintStyle: GoogleFonts.varelaRound(
                      color: Theme.of(context).colorScheme.secondary,
                      fontSize: 13
                    ),
                    fillColor: Colors.transparent,
                    filled: true,
                    border: UnderlineInputBorder(borderSide: BorderSide(color: Theme.of(context).colorScheme.secondary)),
                    floatingLabelBehavior: FloatingLabelBehavior.never,

                  ),
                ),
                SizedBox(height: 20,)

              ],
            )));
  }
  Future<void> crop_image(String file_path) async {
    CroppedFile? croppedFile = await ImageCropper().cropImage(
        sourcePath: file_path,
        aspectRatioPresets: io.Platform.isAndroid ? android_preset : other_preset,
        uiSettings: [
          android_ui_settings,
          IOSUiSettings(title: "Crop Image"),
          WebUiSettings(context: context)
        ],
        cropStyle: CropStyle.rectangle,
        maxHeight: 400);
    if (croppedFile != null) {
      String cropped_file_path = croppedFile.path;
      List<String> _p = widget.files;
      _p[_p.indexOf(file_path)] = cropped_file_path;
      setState(() {
        widget.files = _p;
        files.elementAt(_p.indexOf(file_path))["attachment"] = cropped_file_path;
      });
    }
  }
  Future<List<String>> uploadFilesAndGetUrls(List<String> paths) async {
    SnackBar snackBar = SnackBar(
      behavior: SnackBarBehavior.floating,
      elevation: 0,
      content: Text(
        "Uploading posts....",
        style: GoogleFonts.varelaRound(
            fontSize: 13, color: Colors.white, fontWeight: FontWeight.w600),
      ),
      margin: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      duration: Duration(seconds: 2),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      backgroundColor: Colors.blue,
    );
    ScaffoldMessenger.of(context).showSnackBar(snackBar);

    var _upload_progress = 0;
    final total_files = paths.length;
    setState(() {
      is_uploading = true;
    });

    List<String> downloadUrls = [];
    for (String sourcefile in paths) {
      String extension =
      isImage(widget.files[paths.indexOf(sourcefile)]) ? ".IMG" : ".mp4";
      DateTime dateTime = DateTime.now();
      Reference ref = FirebaseStorage.instance
          .ref()
          .child("handles")
          .child("posts")
          .child(usermap["uid"].toString())
          .child(extension==".IMG"? "IMG-":"VID-" + dateTime.month.toString()+ dateTime.minute.toString() + dateTime.second.toString()+ extension);
      UploadTask task = ref.putFile(io.File(sourcefile));
      task.snapshotEvents.listen((snapshot) {
        var progress_bytes = (snapshot.bytesTransferred/snapshot.totalBytes) * 100;
        _upload_progress  += progress_bytes.toInt();

        setState(() {
          upload_progress = _upload_progress~/total_files;
          if(upload_progress == 100){
            is_uploading = false;
          }
        });
      });
      TaskSnapshot snap = await task.whenComplete(() {});
      if (snap.state == TaskState.success) {
        final String url = await ref.getDownloadURL();
        downloadUrls.add(url);
      }
    }
    ScaffoldMessenger.of(context).clearSnackBars();
    return downloadUrls;
  }
  Future<void> initializeUserdata() async {
    final SharedPreferences user_store = await SharedPreferences.getInstance();
    String gsonString = user_store.getString("userdata").toString();
    usermap = json.decode(gsonString);
    setState(() {
      usermap = json.decode(gsonString);
    });
    FirebaseDatabase.instance
        .ref("users")
        .once(DatabaseEventType.value)
        .then((value) {
      List<Map<dynamic, dynamic>> _users = [];
      DataSnapshot snap = value.snapshot;
      for (final snap_child in snap.children) {
        Map<dynamic, dynamic> user = snap_child.value as Map<dynamic, dynamic>;
        if (user["uid"] != usermap["uid"]) {
          _users.add(user);
        }
      }
      setState(() {
        users = _users;
      });
    });
  }
  Future<String> compressed_video(String uri,String name) async{
    String compressed_path = uri;
    ReturnCode? result_code;
    FFmpegKit.executeAsync('-i $uri -vf "scale=640-1" -b:v 1M $name',(session)async{
      result_code = await session.getReturnCode();
      log("compress success: ${ReturnCode.isSuccess(result_code)}");
      log("compressed to path $name");
      compressed_path = name;
    });
    if(ReturnCode.isSuccess(result_code)){
      log("compressed to path $compressed_path");
      return compressed_path;
    }
    else{
      log("==============");
      log("Error occurred when compressing video");
      return compressed_path;
    }

  }

  Future<void> initialize_attachments()async{
    final SharedPreferences user_store = await SharedPreferences.getInstance();
    volume = (await user_store.getDouble("volume"))!;

    //First we dispose all video controllers
    if(files.isNotEmpty){
      for(final file in files){
        if (file.containsKey("controller")) {
          final VideoPlayerController controller = file["controller"];
          controller.dispose();
        }
      }
    }

    //Second we create duplicate arrays for all objects we're changing
    final List<String> _attachments = attachments;
    List<Map<dynamic,dynamic>> _files = [];

    //we call a loop to sort and add all files in widget.files[];
    for(final _attachment in widget.files){
      Map<dynamic,dynamic> _file = {};
      _file["attachment"] = _attachment;
      if(!isImage(_attachment)){
        //we create a temporary file.
        //If the temporary file has not been created, we compress the video
        //as the temporary file and assigning ONLY to the list to be uploaded created
        io.Directory temp = await getTemporaryDirectory();
        String output_path = "${temp.path  + "${path.basenameWithoutExtension(_attachment)}.mp4"}";
        if(!(await io.File(output_path).exists())){
          ReturnCode? result_code;
          await  FFmpegKit.executeAsync('-i $_attachment -vf "scale=640:-1" -b:v 1M $output_path',(session)async{
            result_code = await session.getReturnCode();
            if(ReturnCode.isSuccess(result_code)){
              setState(() {
                attachments[_attachments.indexOf(_attachment)] = output_path;
                log("updated compressed video path in list of files to be uploaded");
                log("compressed to path $output_path");
              });

            }

          });
        }

        //then we create a video controller from the original file,
        //and add it to the Map of files
        VideoPlayerController controller =
        VideoPlayerController.file(io.File(_attachment));
        controller.initialize().then((_) {
          double screenWidth = MediaQuery.of(context).size.width;
          double screenHeight = 600;
          double videoWidth = controller.value.size.width;
          double videoHeight = controller.value.size.height;

          if (videoWidth <= screenWidth) {
            videoHeight = videoHeight * screenWidth / videoWidth;
            videoWidth = screenWidth;
          }
          if (videoHeight > screenHeight) {
            videoWidth = videoWidth * screenHeight / videoHeight;
            videoHeight = screenHeight;
          }

          if(widget.files.length == 1){
            setState(() {
              image_height = videoHeight;
            });
          }
          setState(() {});
        });
        controller.setLooping(true);
        controller.addListener(() {});
        controller.setVolume(volume);

        _file["controller"] = controller;
      }

      _files.add(_file);
    }

    //then we assign to the original object
    setState(() {
      files = _files;
    });
  }
  Future<void> clear_all_cached_compress_videos()async{
    for(final _attachment in widget.files){
      io.Directory temp = await getTemporaryDirectory();
      String output_path = "${temp.path  + "${path.basenameWithoutExtension(_attachment)}.mp4"}";
      io.File cached_video = io.File(output_path);

      if(await cached_video.exists()){
        await cached_video.delete();
        log("deleted compressed video: $output_path");
      }
    };
  }
  Future<String?> getVideoThumbnail(String video_file) async {
    final thumbnail = await VideoThumbnail.thumbnailData(
        maxWidth: 10,
        maxHeight: 10,
        video: video_file,
        imageFormat: ImageFormat.JPEG,
        quality: 30);
    return base64UrlEncode(thumbnail!.toList());
  }
  void toggle_volume(VideoPlayerController controller) async {
    final SharedPreferences user_store = await SharedPreferences.getInstance();
    if (volume == 0) {
      volume = 100;
      controller.setVolume(volume);
      user_store.setDouble("volume", volume);
    } else {
      volume = 0;
      controller.setVolume(volume);
      user_store.setDouble("volume", volume);
    }
    setState(() {
      is_animating_volume = true;
    });
  }
  Future<void> findSmallestImageHeight(List<String> images) async {
    double smallest_height = 510;
    if (controllers.length == 0) {
      for (String image_path in images) {
        if (isImage(image_path)) {
          Image image = Image.file(io.File(image_path));
          Completer<ui.Image> completer = Completer<ui.Image>();
          image.image
              .resolve(ImageConfiguration())
              .addListener(ImageStreamListener((image_info, _) {
            completer.complete(image_info.image);
          }));
          ui.Image decodeImage = await completer.future;
          double image_width = decodeImage.width.toDouble();
          double image_height = decodeImage.height.toDouble();
          double frame_width = MediaQuery.of(context).size.width;
          double frame_height = 510.00;
          double calculated_height = 0;
          double image_aspect_ratio = image_width / image_height;
          log("image width is:$image_width");
          log("image height is:$image_height");
          calculated_height = (frame_width / image_aspect_ratio);
          if (calculated_height > frame_height) {
            calculated_height = frame_height;
          }
          log("calculated height: $calculated_height");

          if (calculated_height < smallest_height && calculated_height >= 150) {
            smallest_height = calculated_height;
          }
        }
      }
    }
    log(smallest_height.toString());
    setState(() {
      image_height = smallest_height;
    });
    log(image_height.toString());
  }
  void publish() {
    DateTime currentTime = DateTime.now();
    post = {
      "name": usermap["nickname"].toString(),
      "settings": json.encode(settings_list),
      "time": currentTime.toString(),
      "fixed_height": image_height.toDouble(),
      "uid": usermap["uid"].toString(),
      "key": posts_ref.push().key,
      "attachments": json.encode(posts),
    };
    if (usermap.containsKey("profile")) {
      post["profile"] = usermap["profile"].toString();
    }
    if (caption_controller.text != "") {
      post["caption"] = caption_controller.text;
    }
    if (location_controller.text != "") {
      post["location"] = location_controller.text;
    }
    posts_ref
        .child(usermap["uid"].toString())
        .child(post["key"].toString())
        .set(post)
        .whenComplete(() {
      SnackBar snackBar = SnackBar(
        behavior: SnackBarBehavior.floating,
        margin: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        elevation: 0,
        content: Text(
          "Shared Post",
          style: GoogleFonts.varelaRound(
              fontSize: 13, color: Colors.white, fontWeight: FontWeight.w600),
        ),
        duration: Duration(seconds: 5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        backgroundColor: Colors.black87,
      );

      ScaffoldMessenger.of(context).showSnackBar(snackBar);
      Navigator.of(context).pop();
    });
  }
}
