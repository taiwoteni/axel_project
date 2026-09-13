import "dart:async";
import "dart:convert";
import "dart:developer";
import "dart:ui" as ui;
import "dart:io" as io;
import "package:axel_project/ui/custom_widgets/post_index_indicator.dart";
import "package:axel_project/ui/custom_widgets/reaction_widget.dart";
import 'package:ffmpeg_kit_flutter/ffmpeg_kit.dart';
import "package:axel_project/ui/custom_widgets/verified_icon.dart";
import "package:ffmpeg_kit_flutter/ffmpeg_kit_config.dart";
import "package:ffmpeg_kit_flutter/ffmpeg_session.dart";
import "package:ffmpeg_kit_flutter/return_code.dart";
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import "package:flutter_svg/svg.dart";
import "package:gap/gap.dart";
import "package:lottie/lottie.dart";
import "package:path_provider/path_provider.dart";
import "frosted_glass.dart";
import "page_indicator.dart";
import "story_widget.dart";
import "video_player.dart";
import 'package:firebase_database/firebase_database.dart';
import "package:flutter/cupertino.dart";
import "package:flutter/material.dart";
import "package:google_fonts/google_fonts.dart";
import "package:shared_preferences/shared_preferences.dart";
import "package:video_player/video_player.dart";
import "package:video_thumbnail/video_thumbnail.dart";
import 'package:visibility_detector/visibility_detector.dart';

import "package:axel_project/classes/player.dart";
import 'comment_page.dart';
import 'heart_animation.dart';
import 'image_decorations.dart';

class PostWidget extends StatefulWidget {
  final Map post;
  bool show_if_its_me;
  bool can_play;
  Map<dynamic,dynamic> usermap;
  PostWidget({super.key, required this.post, this.show_if_its_me = false,this.can_play = true, required this.usermap});

  @override
  State<PostWidget> createState() => _PostWidgetState();
}


class _PostWidgetState extends State<PostWidget> {
  List<Map<dynamic, dynamic>> comment_list = [];
  List<Map<dynamic, dynamic>> likes_list = [];
  List<Map<dynamic, dynamic>> repost_list = [];
  List<Map<dynamic, dynamic>> people_i_know = [];
  List<Map<dynamic,dynamic>> files = [];

  List<String> following_or_friend = [];
  List<TextSpan> liked_by = [];
  List settings = [];

  double volume = 0;
  double image_height = 450;
  bool isImage(String file_path) {
    bool is_image = false;
    if (!file_path.contains(".mp4?")) {
      is_image = true;
    }
    return is_image;
  }
  bool liked = false;
  bool is_animating = false;
  bool is_expanded = false;
  bool has_loaded_data = false;
  bool is_animating_volume = false;
  bool can_play_current_video = false;
  var current_page_index = 0;

  Map<dynamic, dynamic> usermap = {};
  Map<dynamic, dynamic> user = {};

  late TextEditingController comment_controller;

  DefaultCacheManager cacheManager = DefaultCacheManager();

  late StreamSubscription<DatabaseEvent> post_event, user_event;



  @override
  void initState() {

    //first we initialize all text controllers;
    comment_controller = new TextEditingController();
    //then we get our fixed_height
    if(widget.post.containsKey("fixed_height")){
      int _h = widget.post["fixed_height"].toInt();
      image_height = _h.toDouble();
    }
    //get the details of the user's account
    usermap = widget.usermap;
    fetch_all_friends_and_followers();
    initialize_attachments();
    check_for_updated_user();
    fetch_stats();


    super.initState();
  }
  @override
  void dispose() {
    comment_controller.dispose();
    user_event.cancel();
    post_event.cancel();
    for(final file in files){
      if(file.containsKey("controller")){
        file["controller"].dispose();
      }
    }
    log("post widget is disposed");
    super.dispose();
  }

  // Pre-set custom widgets
  Widget image_widget(final String img, final BoxConstraints constraints){
    return FutureBuilder(
      future: load_cache_image(img),
      builder: (context, snapshot) {
        if(snapshot.hasData && snapshot.data!=null) {
          return Image.file(
            snapshot.requireData,
            width: constraints.maxWidth,
            fit: BoxFit.cover,
            height: image_height,
            errorBuilder: (context, error, stackTrace) =>
                Container(
                  color: Colors.grey.shade300.withOpacity(0.2),
                  alignment: Alignment.center,
                  child: Text(
                    "error while loading Image",
                    style: GoogleFonts.rozhaOne(
                        fontWeight: FontWeight.w700, color: Colors.black),
                  ),
                ),
          );
        }
        else{
          return Container(
            width: constraints.maxWidth,
            height: image_height,
            color: Theme.of(context).colorScheme.tertiary,
          );
        }
      }
    );
  }
  Widget pause_widget(VideoPlayerController controller){
    return Opacity(
      opacity: controller.value.isPlaying || is_animating? 0:1,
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
  }
  Widget header_widget() {
    bool is_large_video = image_height>600;
    return Container(
      width: MediaQuery.of(context).size.width,
      padding: EdgeInsets.symmetric(vertical: 12, horizontal: 30),
      alignment: Alignment.center,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          StoryWidget(
            margin: EdgeInsets.zero,
            boxDec: !has_loaded_data
                ? (widget.post.containsKey("profile")
                ? customImageDec(widget.post["profile"].toString())
                : defaultImageDec())
                : (user.containsKey("profile")
                ? customImageDec(user["profile"].toString())
                : defaultImageDec()),

            size: user.containsKey("story")?37: 34,
            first_spacing: user.containsKey("story")?1.7:0,
            second_spacing: user.containsKey("story")?1.5:0,
          ),
          Gap(15),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    widget.show_if_its_me &&
                        widget.post["uid"].toString() ==
                            usermap["uid"].toString()
                        ? "You"
                        : (!has_loaded_data
                        ? widget.post["name"].toString()
                        : user["nickname"].toString()),
                    style: GoogleFonts.varelaRound(
                        fontSize: 14,
                        color: is_large_video? Colors.white:Theme.of(context).colorScheme.primary,
                        fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(
                    width: 5,
                  ),
                  Visibility(
                    visible: !has_loaded_data
                        ? (widget.post!["verified"] == true)
                        : user!["verified"] == true,
                    child: VerifiedIcon(size: 16),
                  ),
                ],
              ),
              Gap(widget.post.containsKey("location")?4:0),
              widget.post.containsKey("location")?Row(children: [
                Icon(
                  CupertinoIcons.location_solid,
                  size: 13,
                  color: is_large_video?(widget.post.containsKey("text-color")? Colors.black:Colors.white):Theme.of(context).colorScheme.primary,
                ),
                SizedBox(width: 5,),
                Text(widget.post["location"].toString(), style: GoogleFonts.varelaRound(color: is_large_video?(widget.post.containsKey("text-color")? Colors.black:Colors.white):Theme.of(context).colorScheme.primary, fontWeight: FontWeight.w400, fontSize: 10),)
              ],):Gap(0)
            ],)
        ],
      ),
    );
  }
  Widget count_row(){
    return Visibility(
      visible: files.length>1 || (files.isNotEmpty? files[current_page_index].containsKey("controller"):false),
      child: Container(
        width: MediaQuery.of(context).size.width,
        padding: EdgeInsets.only(left: 30, right: 30, top: 10),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ...List.generate(
                files.length,
                growable: false,
                    (index) => PostIndexIndicator(progress: index==current_page_index? files[current_page_index]["progress"] ?? 1:current_page_index>index? 1:0,))
          ],
        ),
      ),
    );
  }
  Widget page_view(){
    bool has_image = false;
    for(final attachment in files){
      if(!attachment.containsKey("controller")){
        has_image = true;
      }
    }
    bool is_large_video = image_height>600;
    return GestureDetector(
      onDoubleTap: ()=>liked?unlike():like(),
      child: Container(
        width: double.maxFinite,
        height: image_height,
        margin: EdgeInsets.symmetric(horizontal: 15),
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(20)),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: Stack(
            alignment: Alignment.center,
            children: [
              LayoutBuilder(
                builder: (context, constraints) {
                  return PageView.builder(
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
                        final bool is_image = !file.containsKey("controller");
                        if (is_image) {
                          return FittedBox(
                            fit: BoxFit.cover,
                            child: image_widget(file["attachment"].toString(), constraints),
                          );
                        }
                        else {
                          final VideoPlayerController video_controller = file["controller"];
                          log("controller [${index+1}] is initialized: ${video_controller.value.isInitialized}");
                          //to dynamically fit he video and adjust where possible,
                          //we get the boundaryWidth, boundaryHeight, videoHeight and videoWidth
                          double boundaryWidth = constraints.maxWidth;
                          double boundaryHeight = constraints.maxHeight;
                          double videoWidth = video_controller.value.size.width;
                          double videoHeight = video_controller.value.size.height;
                          //The calculated width of video in respect to the screen width
                          double calculated_width = (videoWidth / videoHeight) * boundaryHeight;
                          //To check if video width respect to the height is greater than screen width
                          if (calculated_width >= boundaryWidth) {
                            calculated_width = boundaryWidth;
                            //calculating the video height based on the video above
                            videoHeight = (calculated_width / videoWidth) * videoHeight;
                          }
                          double vertical_margin = (boundaryHeight - videoHeight) / 2;


                          return video_controller.value.isInitialized? GestureDetector(
                            onTap: ()=>toggle_play(video_controller),
                            child: Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: ((boundaryWidth - calculated_width) / 2)/2,
                                vertical: (vertical_margin > boundaryHeight * 0.2
                                    ? vertical_margin
                                    : 0)/2,),
                              color: Colors.black,
                              width: constraints.maxWidth,
                              height: constraints.maxHeight,
                              child: SizedBox(
                                width: calculated_width,
                                height: videoHeight,
                                child: VideoWidget(
                                  controller: video_controller,
                                ),
                              ),
                            ),
                          ):LottieBuilder.asset("lottie/second_loading.json", fit: BoxFit.contain, repeat: true, width: double.maxFinite, alignment: Alignment.center, height: 50);
                        }
                      });
                }
              ),
              Visibility(
                  visible: is_large_video || files.length>1 || files[current_page_index].containsKey("controller"),
                  child: Positioned(
                    top:0,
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
                          ),

                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          count_row(),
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
                    ),)),
              Visibility(
                visible: is_large_video,
                  child: Positioned(
                    bottom: 0,
                    child: Container(
                      width: MediaQuery.of(context).size.width,
                      decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              Colors.black.withOpacity(0.7),
                              Colors.black.withOpacity(0.3),
                              Colors.transparent
                            ],
                            begin: Alignment.bottomCenter,
                            end:  Alignment.topCenter,
                            tileMode: TileMode.mirror,
                          )
                      ),
                      padding: EdgeInsets.symmetric(horizontal: 30, vertical: 10),
                      child: reactions_row(),
                    ),
                  )),
              files.length<=current_page_index?Gap(0):(files[current_page_index].containsKey("controller")? pause_widget(files[current_page_index]["controller"]):Gap(0)),
              Opacity(
                  opacity: is_animating ? 1 : 0,
                  child: HeartAnimation(
                    duration: const Duration(milliseconds: 700),
                    is_animating: is_animating,
                    onEnd: () {
                      setState(() {
                        is_animating = false;
                      });
                    },
                    child: Icon(
                      CupertinoIcons.heart_fill,
                      size: 85,
                      color: liked?Colors.red:Colors.white,
                    ),)
              ),
            ],
          ),
        ),
      ),
    );
  }
  Widget reactions_row(){
    bool is_large_video = image_height>600;
    return Visibility(
      visible: (likes_list.length + comment_list.length + repost_list.length) >0,
      child: AnimatedContainer(
        width: double.maxFinite,
        height: comment_list.length!=0 || likes_list.length!=0 || repost_list.length!=0?30: 0 ,
        duration: const Duration(milliseconds: 300),
        curve: comment_list.length!=0 || likes_list.length!=0 || repost_list.length!=0? Curves.easeIn: Curves.easeOut,
        child: Row(
          children: [
            ReactionWidget(badge_color: Colors.red, icon: CupertinoIcons.heart_fill),
            ReactionWidget(badge_color: Colors.blue, icon: CupertinoIcons.chat_bubble_fill),
            ReactionWidget(badge_color: Colors.purple, icon: CupertinoIcons.repeat_1),
            SizedBox(width: 10,),
            Text(
              "${likes_list.length + comment_list.length + repost_list.length}",
              style: GoogleFonts.varelaRound(
                fontSize: 12,
                color: is_large_video? Colors.white:Theme.of(context).colorScheme.primary,
                fontWeight: FontWeight.w500,
              ),
            ),
            Expanded(child: Row(mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Visibility(
                    visible: likes_list.length>0,
                    child: Row(
                      children: [
                        SizedBox(width: 5,),
                        Text(
                          "${likes_list.length}" +
                              " " +
                              ((likes_list.length) == 1 ? "like" : "likes"),
                          style: GoogleFonts.varelaRound(
                            fontSize: 12,
                            color: is_large_video? Colors.white: Theme.of(context).colorScheme.primary,
                            fontWeight: FontWeight.w400,
                          ),
                        )
                      ],
                    )),
                Visibility(
                    visible: comment_list.length>0,
                    child: Row(
                      children: [
                        SizedBox(width: 5,),
                        Text(
                          "${comment_list.length}" +
                              " " +
                              ((comment_list.length) == 1 ? "comment" : "comments"),
                          style: GoogleFonts.varelaRound(
                            fontSize: 12,
                            color: Theme.of(context).colorScheme.primary,
                            fontWeight: FontWeight.w400,
                          ),
                        )
                      ],
                    )),
                Visibility(
                    visible: repost_list.length>0,
                    child: Row(
                      children: [
                        SizedBox(width: 5,),
                        Text(
                          "${repost_list.length}" +
                              " " +
                              ((repost_list.length) == 1 ? "repost" : "reposts"),
                          style: GoogleFonts.varelaRound(
                            fontSize: 12,
                            color: Theme.of(context).colorScheme.primary,
                            fontWeight: FontWeight.w400,
                          ),
                        )
                      ],
                    )),
              ],))
          ],
        ),
      ),
    );
  }
  Widget caption_text(List<TextSpan> text_parts){
    return Visibility(
      visible: widget.post.containsKey("caption"),
      child: GestureDetector(
        onTap: () => setState(() => is_expanded = !is_expanded),
        child: RichText(
          overflow: TextOverflow.ellipsis,
          maxLines: !is_expanded ? 5 : 20,
          textAlign: TextAlign.start,
          text: TextSpan(
              style: GoogleFonts.varelaRound(
                fontSize: 14,
                color: Theme.of(context).colorScheme.primary,

              ),
              children: [
                TextSpan(
                    text: !has_loaded_data
                        ? widget.post["name"].toString()
                        : user["nickname"].toString() + "  ",
                    style:
                    GoogleFonts.varelaRound(fontWeight: FontWeight.w600, fontSize: 15, color: Theme.of(context).colorScheme.primary)),
                ...text_parts
              ]),
        ),
      ),
    );
  }
  Widget like_row(List<TextSpan> liked_by){
    return  Visibility(
      visible: liked_by.length !=0,
      child: Row(
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (int i = 0; i<2 && i<likes_list.length; i++)
                Align(widthFactor: 0.7,
                    child: StoryWidget(boxDec: likes_list[i].containsKey("profile")? customImageDec(likes_list[i]["profile"].toString()): defaultImageDec(),
                      size: 21.5,
                      first_spacing: 0,
                      second_spacing: 1.7,
                      spacing_color: Theme.of(context).colorScheme.background,
                    colors: [Theme.of(context).colorScheme.background, Theme.of(context).colorScheme.background],
                    margin: EdgeInsets.zero,)
            ),
          ],),
          SizedBox(width: 10,),
          RichText(
            text: TextSpan(
              style: GoogleFonts.varelaRound(
                fontSize: 13,
                color: Theme.of(context).colorScheme.primary,
              ),
              children:[
                liked_by.length>0? liked_by[0]: TextSpan(text: null),
                TextSpan(text: liked_by.length>1? " and ":null, style: GoogleFonts.varela(color: Theme.of(context).colorScheme.secondary)),
                liked_by.length>1? liked_by[1]: TextSpan(text: null),
                TextSpan(
                    text: " liked this",
                    style: GoogleFonts.varela(fontWeight: FontWeight.w300, color:Theme.of(context).colorScheme.secondary)
                ),

              ]
            ),

          ),
        ],
      ),
    );
  }
  Widget comment_row() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        StoryWidget(boxDec: usermap.containsKey("profile")? customImageDec(usermap["profile"].toString()):defaultImageDec(), size: 24, second_spacing: 0,first_spacing: 0,),
       Gap(10),
       Flexible(child:  GestureDetector(
         onTap: ()=>Navigator.of(context).push(MaterialPageRoute(builder: (context) => CommentPage(ref:"posts/${widget.post["uid"]}/${widget.post["key"]}/comments", usermap: usermap, has_comments: comment_list.length>0),)),
         child: Container(width: double.maxFinite, padding: EdgeInsets.symmetric(horizontal: 15, vertical: 10), decoration: BoxDecoration(color: Theme.of(context).colorScheme.tertiary, borderRadius: BorderRadius.circular(25)),
            child: Text("Add Comment", style: GoogleFonts.varelaRound(color: Theme.of(context).colorScheme.secondary, fontSize: 11)),),),
        )
      ],
    );
  }

  @override
  Widget build(BuildContext context) {

    String caption = "";
    List<String> parts = [];
    List<TextSpan> textSpans = [];
    if (widget.post.containsKey("caption")) {
      caption = widget.post["caption"].toString();
      RegExp mentionRegex = RegExp(r'@([a-zA-Z_]+)');
      RegExp hashRegex = RegExp(r'#([a-zA-Z_]+)');
      RegExp linkRegex = RegExp(r'https?:\/\/\S+');
      // Split the caption into parts based on mentions and hashtags:
      parts = caption.split(RegExp(r'\s+'));
      // Create a list of TextSpan widgets with appropriate styles:
      textSpans = parts.map<TextSpan>((part) {
        if (mentionRegex.hasMatch(part) || hashRegex.hasMatch(part) || linkRegex.hasMatch(part)) {
          return TextSpan(
              text: part + ' ',
              style: GoogleFonts.varelaRound(color: Colors.blue, fontWeight: FontWeight.w200));
        } else {
          return TextSpan(
              text: part + ' ',
              style: GoogleFonts.varela(color: Theme.of(context).colorScheme.primary,fontStyle: FontStyle.normal, fontWeight: FontWeight.w200));
        }
      }).toList();
    }
    return VisibilityDetector(
      key: Key(widget.post["key"].toString()),
      onVisibilityChanged: (info) {
       final bool isVisible = info.visibleFraction>0.5;
       if(isVisible){
         //if the first attachment is a video:
         //we play the current controller that is being viewed

         log("files are : ${files.toString()}");
         Map<dynamic,dynamic> file = files[current_page_index];
         if(!isImage(file["attachment"].toString()) && file.containsKey("controller")){
           if(file["controller"].value.isInitialized){
             if (file["controller"].value.isPlaying) {
               file["controller"].play();
             }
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
        width: MediaQuery.of(context).size.width,
        padding: const EdgeInsets.fromLTRB(0, 0, 0, 10),
        margin: EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(color: Theme.of(context).colorScheme.background),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Visibility(
              visible: image_height<=600,
                child: header_widget()),
            page_view(),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 17, vertical: 2),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Gap(10),
                  Visibility(
                    visible: image_height<=600,
                      child: reactions_row()),
                  Gap(7),
                  like_row(liked_by),
                  Gap(7),
                  caption_text(textSpans),
                  Gap(20),
                  comment_row(),
                  Gap(15)

                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  //All voids and methods
  Future<io.File> load_cache_image(String url)async{
    var file_image = await DefaultCacheManager().getSingleFile(url);
    return file_image;
  }
  Future<void> toggle_play(VideoPlayerController controller) async {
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
  Future<String> getVideoThumbnail(String video_file) async {
    final thumbnail = await VideoThumbnail.thumbnailData(
        maxWidth: 10,
        maxHeight: 10,
        video: video_file,
        imageFormat: ImageFormat.JPEG,
        quality: 30);
    return base64UrlEncode(thumbnail!.toList());
  }
  Future<void> fetch_all_friends_and_followers() async{
    FirebaseDatabase.instance.ref("users").child(widget.usermap["uid"].toString()).child("following").once().then((event) {
      DataSnapshot snap = event.snapshot;
      for(final DataSnapshot snap_child in snap.children){
        Map<dynamic, dynamic> user = snap_child.value as Map<dynamic,dynamic>;
        setState(() {
          following_or_friend.add(snap_child.key.toString());
        });
      }
    });
    FirebaseDatabase.instance.ref("users").child(widget.usermap["uid"].toString()).child("friends").once().then((event) {
      DataSnapshot snap = event.snapshot;
      for(final DataSnapshot snap_child in snap.children){
        Map<dynamic, dynamic> user = snap_child.value as Map<dynamic,dynamic>;
        setState(() {
          following_or_friend.add(snap_child.key.toString());
        });
      }
    });
  }
  Future<void> initialize_attachments() async{
    //initialize attachments and settings
    var _attachments = json.decode(widget.post["attachments"]);
    setState(() {
      settings = json.decode(widget.post["settings"]);
    });
    List<Map<dynamic,dynamic>> _files = [];
    for (final String _attachment in _attachments){
      Map<dynamic,dynamic> _file = {};
      _file["attachment"] = _attachment;
      String attachment = _attachment;
      if(!isImage(_attachment)){
        io.Directory temp = await getTemporaryDirectory();
        String output_path = "${temp.path + widget.post["key"].toString() + "${_attachments.indexOf(_attachment)}.mp4"}";
        attachment = await cached_video(_attachment);
        log("cached file is $attachment");
        VideoPlayerController  controller = VideoPlayerController.file(io.File(attachment), videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true));
        controller.initialize().then((_){
          setState(() {});
          log("controller initialized");
        });
        controller.setVolume(1);
        controller.addListener(() {
          if (controller.value.isInitialized) {
            setState(() {
              _file["progress"] = ((controller.value.position.inSeconds.toDouble()/controller.value.duration.inSeconds.toDouble())).toDouble();
            });
          }
        });
        controller.setLooping(true);
        _file["controller"] = controller;
      }
      _files.add(_file);
    }

    setState(() {
      files = _files;
    });
  }
  Future<String> cached_video(String url)async{
    var cache_manager = await DefaultCacheManager();
    FileInfo  cache_file_info = await cache_manager.downloadFile(url);
    final cached_video_path = cache_file_info.file.path;

    return cached_video_path;
  }

  Future<void> check_for_updated_user() async {
    user_event = FirebaseDatabase.instance.ref("users").onValue.listen((event) {
      DataSnapshot snap = event.snapshot;
      for (final snap_child in snap.children) {
        if (snap_child.key == widget.post["uid"].toString()) {
          Map<dynamic, dynamic> _user = snap_child.value as Map<dynamic, dynamic>;
          setState(() {
            has_loaded_data = true;
            user = _user;
          });
        }
      }
    });
  }
  Future<void> like() async {
    Player.play_asset_sound_with_volume("audio/bubble.mp3", 0.5);
    setState(() {
      is_animating = true;
    });
    if (!liked) {
      String uid = widget.post["uid"].toString();
      String key = widget.post["key"].toString();
      DatabaseReference post_ref = FirebaseDatabase.instance
          .ref("handles/posts")
          .child(uid)
          .child(key)
          .child("likes");
      var map = {
        "name": usermap["nickname"].toString(),
        "uid": usermap["uid"].toString(),
      };
      usermap.containsKey("profile")
          ? map["profile"] = usermap["profile"].toString()
          : null;
      post_ref.child(usermap["uid"].toString()).set(map).whenComplete(() {

      });
    }
  }
  Future<void> unlike() async {
    if (liked) {
      setState(() {
        is_animating = true;
        liked = false;
      });
      String uid = widget.post["uid"].toString();
      String key = widget.post["key"].toString();
      DatabaseReference post_ref = FirebaseDatabase.instance
          .ref("handles/posts")
          .child(uid)
          .child(key)
          .child("likes");
      post_ref.child(usermap["uid"].toString()).remove();
    }
  }
  Future<void> fetch_stats() async {
    String uid = widget.post["uid"].toString();
    String key = widget.post["key"].toString();

    DatabaseReference post_ref = FirebaseDatabase.instance
        .ref("handles/posts")
        .child(uid);
    post_event = post_ref.onValue.listen((event) {
      setState(() {
        liked = false;
      });
      var _people_i_know = <Map<dynamic,dynamic>>[];
      for (final child in event.snapshot.children) {
        if (child.key == key) {
          DataSnapshot like_snap = child.child("likes");
          DataSnapshot comment_snap = child.child("comments");
          if(child.hasChild("likes")){
            var likes = <Map<dynamic, dynamic>>[];
            for(final _like in like_snap.children){
              Map<dynamic, dynamic> _Like = _like.value as Map<dynamic, dynamic>;
              //first of all we remove unnecessary keys to prevent memory consumption
              var keys_to_delete = <String>[];
              _Like.forEach((key, value) {
                if(key != "name" && key !="nickname" && key != "profile" && key != "uid"){
                  keys_to_delete.add(key);
                }
              });
              for(var key in keys_to_delete){
                _Like.remove(key.toString());
              }

              if(_like.key == usermap["uid"].toString()){
                setState(() {
                  liked = true;
                });
              }
              if(following_or_friend.contains(_like.key)){
                _people_i_know.add(_Like);
              }
              likes.add(_Like);
            }
            setState(() {
              likes_list = likes;
              people_i_know = _people_i_know;
              liked_by = [...List.generate(_people_i_know.length>1?2:_people_i_know.length, (index) => TextSpan(text: _people_i_know[index]["name"].toString(),style: GoogleFonts.varelaRound(fontWeight: FontWeight.w600)))];

            });
          }
          if(child.hasChild("comments")){
            var _comments = <Map<dynamic, dynamic>>[];
            for(final _comment in comment_snap.children){
              Map<dynamic, dynamic> _Comment = _comment.value as Map<dynamic, dynamic>;
              _comments.add(_Comment);
            }
            setState(() {
              comment_list = _comments;
            });
          }
        }
      }

    });
  }

  // PageView.builder(
  // itemCount: files.length,
  // scrollDirection: Axis.horizontal,
  // onPageChanged: (value) {
  // setState(() {
  // current_page_index = value;
  // });
  // //we pause all controllers
  // for(final file in files){
  // if(file.containsKey("controller")){
  // file["controller"].pause();
  // }
  // }
  // if(files[value].containsKey("controller")){
  // files[value]["controller"].play();
  // log("played video");
  // }
  // },
  // itemBuilder: (context, index) {
  // final Map<dynamic,dynamic> file = files[index];
  // final bool is_image = !file.containsKey("controller");
  // if (is_image) {
  // return LayoutBuilder(
  // builder: (context, constraints) {
  // return FittedBox(
  // fit: BoxFit.cover,
  // child: image_widget(file["attachment"].toString(), constraints),
  // );
  // }
  // );
  // }
  // else {
  // final VideoPlayerController video_controller = file["controller"];
  // log("controller [${index+1}] is initialized: ${video_controller.value.isInitialized}");
  // return video_controller.value.isInitialized? LayoutBuilder(
  // builder: (context, constraints) {
  // //to dynamically fit he video and adjust where possible,
  // //we get the boundaryWidth, boundaryHeight, videoHeight and videoWidth
  // double boundaryWidth = constraints.maxWidth;
  // double boundaryHeight = constraints.maxHeight;
  // double videoWidth = video_controller.value.size.width;
  // double videoHeight = video_controller.value.size.height;
  // //The calculated width of video in respect to the screen width
  // double calculated_width = (videoWidth / videoHeight) * boundaryHeight;
  // //To check if video width respect to the height is greater than screen width
  // if (calculated_width >= boundaryWidth) {
  // calculated_width = boundaryWidth;
  // //calculating the video height based on the video above
  // videoHeight = (calculated_width / videoWidth) * videoHeight;
  // }
  // double vertical_margin = (boundaryHeight - videoHeight) / 2;
  //
  // return GestureDetector(
  // onTap: ()=>toggle_play(video_controller),
  // child: Container(
  // padding: EdgeInsets.symmetric(
  // horizontal: ((boundaryWidth - calculated_width) / 2)/2,
  // vertical: (vertical_margin > boundaryHeight * 0.2
  // ? vertical_margin
  //     : 0)/2,),
  // color: Colors.black,
  // width: constraints.maxWidth,
  // height: constraints.maxHeight,
  // child: SizedBox(
  // width: calculated_width,
  // height: videoHeight,
  // child: VideoWidget(
  // controller: video_controller,
  // ),
  // ),
  // ),
  // );
  // },
  // ):LottieBuilder.asset("lottie/second_loading.json", fit: BoxFit.contain, repeat: true, width: double.maxFinite, alignment: Alignment.center, height: 50);
  // }
  // })
}
