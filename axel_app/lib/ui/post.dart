import "dart:async";
import "dart:convert";
import "dart:developer";
import 'dart:io' as io;
import 'dart:ui' as ui;

import "package:ffmpeg_kit_flutter/ffmpeg_kit.dart";
import "package:ffmpeg_kit_flutter/ffmpeg_kit_config.dart";
import "package:ffmpeg_kit_flutter/return_code.dart";
import "package:flutter_svg/svg.dart";
import "package:gap/gap.dart";
import "package:lottie/lottie.dart";
import "package:path_provider/path_provider.dart";

import "camera_util.dart";
import "custom_widgets/page_indicator.dart";
import "custom_widgets/post_index_indicator.dart";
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
  var files = <String>[];
  var usermap = <dynamic,dynamic>{};
  PostPage({super.key, required this.files, required this.usermap});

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
  bool share_as_reel = false;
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
  double post_height = 600;

  var overlapping_tile_color = Colors.white;

  //Strings
  String name = "";
  String _inputText = "";

  @override
  void initState() {
    // TODO: implement initState
    usermap = widget.usermap;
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
      crossAxisCount: 3,
      crossAxisSpacing: 2,
      mainAxisSpacing: 2,
      childAspectRatio: 1,
    );
  }

  @override
  Widget build(BuildContext context){
    bool has_image = false;
    for(final attachment in files){
      if(!attachment.containsKey("controller")){
        has_image = true;
      }
    }
    bool is_large_video = post_height>600;
    Widget pause_widget(VideoPlayerController controller) => Opacity(
      opacity: controller.value.isPlaying? 0:1,
      child: HeartAnimation(
        scale_multiplier: 1.3,
        duration: const Duration(milliseconds: 500),
        is_animating: is_animating_volume,
        onEnd:()=> setState(() {is_animating_volume = false;}),
        child: GestureDetector(
          onTap: () {
           toggle_play(controller);
          },
          child: Container(
              padding: EdgeInsets.all(24),
              decoration: BoxDecoration(color: Colors.black.withOpacity(0.7), shape: BoxShape.circle),
              child: SvgPicture.asset(
                "images/svg/play_filled.svg",
                alignment: Alignment.center,
                color: Colors.white,
                width: 27,
                height: 27,
                fit: BoxFit.cover,

              )),
        ),
      ),
    );
    Widget header_widget(){
      return Container(
        width: MediaQuery.of(context).size.width,
        padding: EdgeInsets.symmetric(vertical: 12, horizontal: 30),
        alignment: Alignment.center,
        child: Row(
          mainAxisSize: MainAxisSize.max,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            StoryWidget(
              margin: EdgeInsets.zero,
              boxDec: usermap.containsKey("profile") ? customImageDec(usermap["profile"].toString()) : defaultImageDec(),
              size: 33,
              first_spacing: 0,
              second_spacing: 0,
            ),
            Gap(15),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                Row(
                  children: [
                    Text(
                      usermap["nickname"].toString(),
                      style: GoogleFonts.varelaRound(
                          fontSize: 14,
                          color: is_large_video?overlapping_tile_color:Theme.of(context).colorScheme.primary,
                          fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(
                      width: 5,
                    ),
                    Visibility(
                        visible: usermap!["verified"] == true,
                        child: VerifiedIcon(size: 16,)
                    ),
                  ],
                ),
                Gap(location_controller.text.trim().length!=0?4:0),
                location_controller.text.trim().length!=0?Row(children: [
                  Icon(
                    CupertinoIcons.location_solid,
                    size: 13,
                    color: is_large_video?overlapping_tile_color:Theme.of(context).colorScheme.primary,
                  ),
                  SizedBox(width: 5,),
                  Text(location_controller.text, style: GoogleFonts.varelaRound(color: is_large_video?overlapping_tile_color:Theme.of(context).colorScheme.primary, fontWeight: FontWeight.w400, fontSize: 10),)
                ],):Gap(0)
              ],),
            ),
            IconButton(
              onPressed: ()=>show_tools_bottom_sheet(file_index: current_page_index),
              icon: Icon(
                CupertinoIcons.ellipsis_vertical,
                color: Theme.of(context).colorScheme.primary,
              ),
              iconSize: 20,

            )
          ],
        ),
      );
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
                        List<String> _posts = await uploadFilesAndGetUrls(files);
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
              Gap(40),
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
              Visibility(
                visible: !is_large_video,
                  child: header_widget()),
              VisibilityDetector(
                key: Key("post-key1111"),
                onVisibilityChanged: (info){
                  final bool isVisible = info.visibleFraction>0.5;
                  if(isVisible){
                    //if the first attachment is a video:
                    //we play the current controller that is being viewed
                    final Map<dynamic,dynamic> file = files[current_page_index];
                    if(!isImage(file["attachment"].toString()) && file.containsKey("controller")){
                      if (file["controller"].value.isPlaying) {
                        file["controller"].play();
                      }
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
                  height: post_height,
                  width: double.maxFinite,
                  margin: EdgeInsets.symmetric(horizontal: 15),
                  decoration: BoxDecoration(borderRadius: BorderRadius.circular(20)),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(20),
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
                              return (!file.containsKey("controller")?
                              FittedBox(
                                fit: BoxFit.cover,
                                child: Stack(
                                  children: [
                                    Image.file(
                                      io.File(file["attachment"].toString()),
                                      width: MediaQuery.of(context).size.width-30,
                                      height: post_height,
                                      fit: BoxFit.cover,
                                    ),
                                  ],
                                ),
                              ):
                              LayoutBuilder(
                                builder: (context, constraints) {
                                  log("video file is:" + path.basename(file["attachment"].toString()));
                                  final VideoPlayerController controller = file["controller"];
                                  double screenWidth = constraints.maxWidth;
                                  double screenHeight = constraints.maxHeight;
                                  double videoWidth = controller.value.size.width;
                                  double videoHeight = controller.value.size.height;
                                  //The calculated width of video in respect to the screen width
                                  double calculated_width = (videoWidth / videoHeight) * screenHeight;
                                  //To check if video width respect to the height is greater than screen width
                                  if (calculated_width >= screenWidth) {
                                    calculated_width = screenWidth;
                                    //calculating the video height based on the video above
                                    videoHeight = (calculated_width / videoWidth) * videoHeight;
                                  }
                                  double vertical_margin = (screenHeight - videoHeight) / 2;
                                  // if (videoHeight > screenHeight) {
                                  //   videoWidth = videoWidth * screenHeight / videoHeight;
                                  //   videoHeight = screenHeight;
                                  // }
                                  return GestureDetector(
                                    onTap: ()=>toggle_play(controller),
                                    child: Container(
                                      padding: EdgeInsets.symmetric(
                                        horizontal: ((screenWidth - calculated_width) / 2)/2,
                                        vertical: (vertical_margin > screenHeight * 0.2
                                            ? vertical_margin
                                            : 0)/2,),
                                      color: Colors.black,
                                      width: constraints.maxWidth,
                                      height: constraints.maxHeight,
                                      child: SizedBox(
                                        width: calculated_width,
                                        height: videoHeight,
                                        child: VideoWidget(
                                          controller: controller,
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ));
                            }),
                      ),
                      Visibility(
                          visible: is_large_video || files.length>1 || files[current_page_index].containsKey("controller"),
                          child: Positioned(
                              top: 0,
                              child: Container(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                      colors: [
                                        Colors.black.withOpacity(0.7),
                                        Colors.black.withOpacity(0.3),
                                        Colors.transparent
                                      ],
                                      begin: Alignment.topCenter,
                                      end:  Alignment.bottomCenter,
                                    tileMode: TileMode.mirror,
                                  )
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Visibility(
                                        visible: files.length>1 || files[current_page_index].containsKey("controller"),
                                        child: Container(
                                          width: MediaQuery.of(context).size.width,
                                          padding: EdgeInsets.only(left: 30, right: 30, top: 10),
                                          child: Row(
                                            mainAxisAlignment: MainAxisAlignment.center,
                                            children: [
                                              ...List.generate(
                                                  files.length,
                                                      (index) => PostIndexIndicator(progress: index==current_page_index? files[current_page_index]["progress"] ?? 1:current_page_index>index? 1:0,))

                                            ],
                                          ),
                                        )),
                                    Visibility(
                                      visible: is_large_video,
                                      child: Column(
                                        children: [
                                          header_widget(),
                                          Gap(10),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ))),
                      files.length<=current_page_index?Gap(0):(files[current_page_index].containsKey("controller")? pause_widget(files[current_page_index]["controller"]):Gap(0))

                    ],
                  ),
                ),
              ),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 15, vertical: is_mentioning ? 0 : 15),
                child: Column(
                  children: [
                    Gap(
                      7,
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
                visible: files.length ==1 && !isImage(files[0]["attachment"].toString()),
                child: GestureDetector(
                  onTap: () => setState(()=>share_as_reel = !share_as_reel),
                  child: Column(
                    children: [
                      Container(
                        width: MediaQuery.of(context).size.width,
                        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 5),
                        child: Row(
                          mainAxisSize: MainAxisSize.max,
                          crossAxisAlignment: CrossAxisAlignment.center,
                          mainAxisAlignment: MainAxisAlignment.start,
                          children: [
                            Icon(
                              CupertinoIcons.play_arrow,
                              size: 25,
                              color: Theme.of(context).colorScheme.primary,
                            ),
                            Gap(20),
                            Expanded(
                              child: Text(
                                "Share as Reel",
                                style: GoogleFonts.varelaRound(
                                    fontSize: 17,
                                    color: Theme.of(context).colorScheme.primary,
                                    fontWeight: FontWeight.w600),
                              ),
                            ),
                            SizedBox(
                              width: 50,
                              height: 20,
                              child: Switch(
                                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                value: share_as_reel,
                                onChanged: (value) => setState(()=>share_as_reel = value),
                                activeColor: Colors.blue,
                                inactiveThumbColor: Theme.of(context).colorScheme.primary,
                                inactiveTrackColor: Theme.of(context).colorScheme.secondary,
                              ),
                            )
                          ],
                        ),
                      ),
                      Divider(color: Theme.of(context).colorScheme.tertiary,)
                    ],
                  ),
                ),
              ),
              Visibility(
                visible: !is_mentioning,
                child: ListView.separated(
                    shrinkWrap: true,
                    padding: const EdgeInsets.all(0),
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
                              Gap(20),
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
  void delete_file({required int page_index}){
    if(files[page_index].containsKey("controller")){
      files[page_index]["controller"].dispose();
    }
    setState(() {
      if(page_index == files.length-1){
        current_page_index = page_index-1;
      }
    });
    files.removeAt(page_index);
    setState(() {});
    if(files.length<1){
      Navigator.of(context).pop();
    }
  }
  void show_media_bottom_sheet(String header, bool type_image) {
    showModalBottomSheet(
        context: context,
        enableDrag: true,
        isDismissible: true,
        isScrollControlled: true,
        backgroundColor: Theme.of(context).colorScheme.brightness ==Brightness.light?Theme.of(context).colorScheme.tertiary:Colors.white,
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
                      for(final xfile in media_files){
                        var camera_file = xfile.path;
                        var file = <dynamic,dynamic>{};
                        file["attachment"] = camera_file;
                        if(!isImage(camera_file)){
                          //we create a temporary file.
                          //If the temporary file has not been created, we compress the video
                          //as the temporary file and assigning ONLY to the list to be uploaded created
                          io.Directory temp = await getTemporaryDirectory();
                          String output_path = "${temp.path  + "${path.basenameWithoutExtension(camera_file)}.mp4"}";
                          if(!(await io.File(output_path).exists())){
                            ReturnCode? result_code;
                            await  FFmpegKit.executeAsync('-i $camera_file -vf "scale=1138:640" -b:v 1500K -crf 18 $output_path',(session)async{
                              result_code = await session.getReturnCode();
                              if(ReturnCode.isSuccess(result_code)){
                                file["attachment"] = output_path;
                                log("updated compressed video path in list of files to be uploaded");
                                log("compressed to path $output_path");
                              }
                            });
                          }
                          else{
                            file["attachment"]=output_path;
                          }

                          //then we create a video controller from the compressed video,
                          //and add it to the Map of files
                          VideoPlayerController controller =
                          VideoPlayerController.file(io.File(camera_file), videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true));
                          controller.initialize().then((_) {
                            setState(() {});
                          });
                          controller.setLooping(true);
                          controller.addListener(() {
                            if (controller.value.isInitialized) {
                              setState(() {
                                file["progress"] = ((controller.value.position.inSeconds.toDouble()/controller.value.duration.inSeconds.toDouble())).toDouble();
                              });
                            }
                          });

                          controller.setVolume(volume);
                          file["controller"] = controller;
                        }
                        setState(() {
                          files.add(file);
                        });
                      }
                      // setState(() {
                      //   widget.files = [ ...widget.files,...new_files];
                      //   attachments = [...attachments, ...new_files];
                      //   initialize_attachments();
                      // });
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
                        var gallery_file = detail.selectedFile.path;
                        var file = <dynamic,dynamic>{};
                        file["attachment"] = gallery_file;
                        if(!isImage(gallery_file)){
                          //we create a temporary file.
                          //If the temporary file has not been created, we compress the video
                          //as the temporary file and assigning ONLY to the list to be uploaded created
                          io.Directory temp = await getTemporaryDirectory();
                          String output_path = "${temp.path  + "${path.basenameWithoutExtension(gallery_file)}.mp4"}";
                          if(!(await io.File(output_path).exists())){
                            ReturnCode? result_code;
                            await  FFmpegKit.executeAsync('-i $gallery_file -vf "scale=1138:640" -b:v 1500K -crf 18 $output_path',(session)async{
                              result_code = await session.getReturnCode();
                              if(ReturnCode.isSuccess(result_code)){
                                file["attachment"] = output_path;
                                log("updated compressed video path in list of files to be uploaded");
                                log("compressed to path $output_path");
                              }
                            });
                          }
                          else{
                            file["attachment"]=output_path;
                          }

                          //then we create a video controller from the compressed video,
                          //and add it to the Map of files
                          VideoPlayerController controller =
                          VideoPlayerController.file(io.File(gallery_file), videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true));
                          controller.initialize().then((_) {
                            setState(() {});
                          });
                          controller.setLooping(true);
                          controller.addListener(() {
                            if (controller.value.isInitialized) {
                              setState(() {
                                file["progress"] = ((controller.value.position.inSeconds.toDouble()/controller.value.duration.inSeconds.toDouble())).toDouble();
                              });
                            }
                          });

                          controller.setVolume(volume);
                          file["controller"] = controller;
                        }
                        setState(() {
                          files.add(file);
                        });
                      }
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
  void show_tools_bottom_sheet({required int file_index}) {
    showModalBottomSheet(
        context: context,
        enableDrag: true,
        isDismissible: true,
        isScrollControlled: true,
        backgroundColor: Theme.of(context).colorScheme.brightness==Brightness.light?Theme.of(context).colorScheme.tertiary:Colors.white,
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
                  "Actions",
                  style: GoogleFonts.varelaRound(
                      color: Theme.of(context).colorScheme.primary,
                      fontSize: 17,
                      fontWeight: FontWeight.w700),
                ),
                Gap(13),
                Divider(),
                Gap(7),
                Visibility(
                  visible: isImage(files[file_index]["attachment"].toString()),
                  child: Column(
                    children: [
                      GestureDetector(
                        onTap: ()async{
                         crop_image(files[file_index]["attachment"].toString());
                         Navigator.pop(context);
                        },
                        child: Row(
                          mainAxisSize: MainAxisSize.max,
                          children: [
                            Icon(
                              CupertinoIcons.crop,
                              size: 25,
                              color: Theme.of(context).colorScheme.primary,
                            ),
                            SizedBox(
                              width: 20,
                            ),
                            Text(
                              "Crop Image",
                              style: GoogleFonts.varelaRound(
                                  fontSize: 17,
                                  color: Theme.of(context).colorScheme.primary,
                                  fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                      ),
                      Gap(7),
                      Divider(),
                      Gap(7),
                    ],
                  ),
                ),
                GestureDetector(
                  onTap: ()async{
                    Navigator.pop(context);
                    delete_file(page_index: file_index);
                  },
                  child: Row(
                    mainAxisSize: MainAxisSize.max,
                    children: [
                      Icon(
                        CupertinoIcons.delete,
                        size: 25,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                      SizedBox(
                        width: 20,
                      ),
                      Text(
                        "Delete",
                        style: GoogleFonts.varelaRound(
                            fontSize: 17,
                            color: Theme.of(context).colorScheme.primary,
                            fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
                Gap(40)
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
      for(final file in files){
        if(file["attachment"]==file_path){
          setState(() {
            file["attachment"] = cropped_file_path;
          });
        }
      }
    }
  }
  Future<List<String>> uploadFilesAndGetUrls(List<Map<dynamic,dynamic>> files) async {
    var paths = <String>[];
    for(final file in files){
      paths.add(file["attachment"].toString());
    }

    var _upload_progress = 0;
    final total_files = paths.length;
    setState(() {
      is_uploading = true;
    });

    List<String> downloadUrls = [];
    for (String sourcefile in paths) {
      String extension =
      isImage(paths[paths.indexOf(sourcefile)]) ? ".IMG" : ".mp4";
      DateTime dateTime = DateTime.now();
      Reference ref = FirebaseStorage.instance
          .ref()
          .child("handles")
          .child("posts")
          .child(usermap["uid"].toString())
          .child("${extension==".IMG"? "IMG-":"VID-"}" + dateTime.month.toString()+ dateTime.minute.toString() + dateTime.second.toString()+ extension);
      UploadTask task = ref.putFile(io.File(sourcefile));
      task.snapshotEvents.listen((snapshot) {
        var progress_bytes = (snapshot.bytesTransferred/snapshot.totalBytes) * 100;
        _upload_progress = progress_bytes.toInt();

        var prev_percents = paths.indexOf(sourcefile) *100;
        var next_percents = (paths.length - (paths.indexOf(sourcefile)+1)) * 100;
        var current_percents = prev_percents + _upload_progress + next_percents;
        setState(() {
          upload_progress = current_percents ~/ paths.length;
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

  Future<void> initialize_attachments()async{
    final SharedPreferences user_store = await SharedPreferences.getInstance();
    volume = 1;

    //First we dispose all video controllers
    if(files.isNotEmpty){
      for(final file in files){
        if (file.containsKey("controller")) {
          final VideoPlayerController controller = file["controller"];
          controller.dispose();
        }
      }
    }

    final List<String> _attachments = widget.files;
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
          await  FFmpegKit.executeAsync('-i $_attachment -vf "scale=1138:640" -b:v 1500K -crf 18 $output_path',(session)async{
            result_code = await session.getReturnCode();
            if(ReturnCode.isSuccess(result_code)){
              _file["attachment"] = output_path;
              log("updated compressed video path in list of files to be uploaded");
              log("compressed to path $output_path");
            }
          });
        }
        else{
          _file["attachment"]=output_path;
        }

        //then we create a video controller from the compressed video,
        //and add it to the Map of files
        VideoPlayerController controller = VideoPlayerController.file(io.File(_attachment), videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true));
        controller.initialize().then((_) {
          double screenWidth = MediaQuery.of(context).size.width;
          double screenHeight = 800;
          double videoWidth = controller.value.size.width;
          double videoHeight = controller.value.size.height;
          //The calculated width of video in respect to the screen width
          double calculated_width = (videoWidth / videoHeight) * screenHeight;
          //To check if video width respect to the screen height is greater than screen width
          if (calculated_width >= screenWidth) {
            calculated_width = screenWidth;
            //calculating the video height based on the video above
            videoHeight = (calculated_width / videoWidth) * videoHeight;
          }
          double vertical_margin = (screenHeight - videoHeight) / 2;
          // if (videoHeight > screenHeight) {
          //   videoWidth = videoWidth * screenHeight / videoHeight;
          //   videoHeight = screenHeight;
          // }
          if(widget.files[0] == _attachment){
            setState(() {
              post_height = videoHeight;
            });
          }
          setState(() {});
        });
        controller.setLooping(true);
        controller.addListener(() {
          if (controller.value.isInitialized) {
            setState(() {
              _file["progress"] = ((controller.value.position.inSeconds.toDouble()/controller.value.duration.inSeconds.toDouble())).toDouble();
            });
          }
        });
        controller.setVolume(volume);
        _file["controller"] = controller;
      }
      _files.add(_file);
    }
    setState(() {
      files = _files;
    });
  }
  Future<void> clear_all_cached_compress_videos()async{
    for(final file in files){
      io.Directory temp = await getTemporaryDirectory();
      String output_path = "${temp.path  + "${path.basenameWithoutExtension(file["attachment"])}.mp4"}";
      io.File cached_video = io.File(output_path);

      if(await cached_video.exists()){
        await cached_video.delete();
        log("deleted compressed video: $output_path");
      }
    };
  }

  void toggle_play(VideoPlayerController controller) async {
    final SharedPreferences user_store = await SharedPreferences.getInstance();
    if (controller.value.isPlaying) {
      setState(() {
        is_animating_volume = true;
        controller.pause();
      });
    } else {
     setState(() {
       controller.play();
     });
    }
    setState(() {
      is_animating_volume = true;
    });
  }
  Future<void> findSmallestImageHeight(List<String> images) async {
    double smallest_height = 700;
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
          double frame_width = MediaQuery.of(context).size.width - 32;
          double frame_height = 700.00;
          double image_aspect_ratio = image_width / image_height;
          double calculated_width = image_aspect_ratio * image_height;

          if(calculated_width >= frame_width){
            calculated_width = frame_width;
            image_height = (calculated_width/image_width) * image_height;
          }

          if(image_height<smallest_height && image_height>=200){
            smallest_height = image_height;
          }
          // calculated_height = (frame_width / image_aspect_ratio);
          // if (calculated_height > frame_height) {
          //   calculated_height = frame_height;
          // }
          // log("calculated height: $calculated_height");
          //
          // if (calculated_height < smallest_height && calculated_height >= 150) {
          //   smallest_height = calculated_height;
          // }
        }
      }
      setState(() {
        post_height = smallest_height;
      });
    }


  }
  void publish() {
    DatabaseReference reel_ref = FirebaseDatabase.instance.ref("handles/reels");
    DateTime currentTime = DateTime.now();
    post = {
      "name": usermap["nickname"].toString(),
      "settings": json.encode(settings_list),
      "time": currentTime.toString(),
      "fixed_height": post_height.toDouble(),
      "uid": usermap["uid"].toString(),
      "key": posts_ref.push().key,
      "attachments": json.encode(posts),
    };
    var reel = <dynamic,dynamic>{
      "name": usermap["nickname"].toString(),
      "settings": json.encode(settings_list),
      "time": currentTime.toString(),
      "uid": usermap["uid"].toString(),
      "key": posts_ref.push().key,
      "attachments": posts[0].toString(),
    };
    if (usermap.containsKey("profile")) {
      post["profile"] = usermap["profile"].toString();
      reel["profile"] = usermap["profile"].toString();

    }
    if (caption_controller.text != "") {
      post["caption"] = caption_controller.text;
      reel["caption"] = caption_controller.text;

    }
    if (location_controller.text != "") {
      post["location"] = location_controller.text;
      reel["location"] = location_controller.text;

    }

    if(share_as_reel){
      reel_ref
          .child(usermap["uid"].toString())
          .child(reel["key"].toString())
          .set(reel);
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
