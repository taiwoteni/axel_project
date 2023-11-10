import "dart:async";
import "dart:convert";
import "dart:developer";
import "dart:ui" as ui;
import "dart:io" as io;
import 'package:ffmpeg_kit_flutter/ffmpeg_kit.dart';
import "package:axel_project/ui/custom_widgets/verified_icon.dart";
import "package:ffmpeg_kit_flutter/ffmpeg_kit_config.dart";
import "package:ffmpeg_kit_flutter/ffmpeg_session.dart";
import "package:ffmpeg_kit_flutter/return_code.dart";
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import "package:gap/gap.dart";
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
  Widget image_widget(final String img){
    return FutureBuilder(
      future: load_cache_image(img),
      builder: (context, snapshot) {
        if(snapshot.hasData && snapshot.data!=null) {
          return Image.file(
            snapshot.requireData,
            width: MediaQuery
                .of(context)
                .size
                .width,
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
            width: MediaQuery.of(context).size.width,
            height: image_height,
            color: Theme.of(context).colorScheme.tertiary,
          );
        }
      }
    );
  }
  Widget volume_widget(VideoPlayerController controller){
    return GestureDetector(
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
            size: 15,
          )),
    );
  }
  Widget header_widget() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 0, horizontal: 12),
      child: ListTile(
        contentPadding: EdgeInsets.zero,
        leading: StoryWidget(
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
        title: Row(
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
                  fontSize: 13,
                  color: Theme.of(context).colorScheme.primary,
                  fontWeight: FontWeight.w600),
            ),
            const SizedBox(
              width: 5,
            ),
            Visibility(
              visible: !has_loaded_data
                  ? (widget.post!["verified"] == true)
                  : user!["verified"] == true,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Container(width: 10, height: 10, decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle),),
                  Icon(
                    Icons.verified_rounded,
                    color: Colors.blue,
                    size: 16,
                  ),
                ],
              ),
            ),
          ],
        ),
        subtitle: widget.post.containsKey("location")?Row(children: [
          Icon(
            CupertinoIcons.location_solid,
            size: 15,
            color: Theme.of(context).colorScheme.primary,
          ),
          SizedBox(width: 5,),
          Text(widget.post["location"].toString(), style: GoogleFonts.varelaRound(color: Theme.of(context).colorScheme.primary, fontSize: 10),)
        ],):null,
        trailing: Icon(
          Icons.more_vert_rounded,
          color: Theme.of(context).colorScheme.primary,
        ),
      ),
    );
  }
  Widget count_row(){
    return Visibility(
      visible: files.length > 1,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          ...List.generate(
              files.length,
              growable: false,
                  (index) => PageIndicator(
                  active: current_page_index == index ? true : false))
        ],
      ),
    );
  }
  Widget page_view(){
    return Stack(
      alignment: Alignment.center,
      children: [
        Container(
          width: MediaQuery.of(context).size.width,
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
                final bool is_image = !file.containsKey("controller");
                if (is_image) {
                  return FittedBox(
                    fit: BoxFit.cover,
                    child: GestureDetector(
                      onDoubleTap: () => liked? unlike():like(),
                      child:  image_widget(file["attachment"].toString()),
                    ),
                  );
                }
                else {
                  final VideoPlayerController video_controller = file["controller"];
                  log("controller [${index+1}] is initialized: ${video_controller.value.isInitialized}");
                  return  LayoutBuilder(
                    builder: (context, constraints) {
                      //to dynamically fit he video and adjust where possible,
                      //we get the boundaryWidth, boundaryHeight, videoHeight and videoWidth
                      final double boundaryWidth = constraints.maxWidth;
                      final double boundaryHeight = constraints.maxHeight;
                      log("boundary height of video[${index}] is : " + boundaryHeight.toString());
                      double videoWidth = video_controller.value.size.width;
                      double videoHeight = video_controller.value.size.height;
                      log("video height of controller[${index}]  is : " + videoHeight.toString());
                      if (videoWidth <= boundaryWidth) {
                        videoHeight = videoHeight * boundaryWidth / videoWidth;
                        videoWidth = boundaryWidth;
                      }
                      if (videoHeight > boundaryHeight) {
                        videoWidth = videoWidth * boundaryHeight / videoHeight;
                        videoHeight = boundaryHeight;
                      }
                      return GestureDetector(
                        onDoubleTap: ()=>liked?unlike():like(),
                        onTap: ()=>toggle_volume(video_controller),
                        child: Container(
                          alignment: Alignment.center,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              SizedBox(
                                width: double.maxFinite,
                                height: double.maxFinite,
                                child: AspectRatio(
                                  aspectRatio: video_controller.value.aspectRatio,
                                  child: VideoWidget(
                                    controller: video_controller,
                                  ),
                                ),
                              ),
                              BackdropFilter(filter: ui.ImageFilter.blur(sigmaX: 10, sigmaY: 10), child: Container( width:double.maxFinite, height: double.maxFinite,color: Colors.white.withOpacity(0.0),)),
                              Positioned(
                                left: (boundaryWidth - videoWidth) / 2,
                                top: (boundaryHeight - videoHeight) / 2,
                                child: SizedBox(
                                  width: videoWidth,
                                  height: videoHeight,
                                  child: VideoWidget(
                                    controller: video_controller,
                                  ),
                                ),
                              ),
                              Positioned(
                                  bottom: 20,
                                  right: 20,
                                  child: volume_widget(video_controller)),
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
                                      child: Icon(video_controller.value.volume == 0
                                            ? CupertinoIcons.volume_off
                                            : CupertinoIcons.volume_up,
                                        size: 16,
                                        color: Colors.white.withOpacity(0.8),
                                      ),
                                    )),
                              ),),

                            ],
                          ),
                        ),
                      );
                    },
                  );
                }
              }),
        ),
        Visibility(
          visible: files.length>1,
          child: Positioned(
              top:20,
              left:20,
              child: Container(
              padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(color: Colors.black.withOpacity(0.7), shape: BoxShape.circle),
              child: Text("${current_page_index+1}/${files.length}", style: GoogleFonts.varelaRound(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 10),))),
        ),
        Positioned(
            right: 0,
            left: 0,
            bottom: 0,
            child: Container(
                width: double.maxFinite,
                padding: EdgeInsets.all(10),
                color: Colors.black12.withOpacity(0.01),
                child: count_row())),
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
        )
      ],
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
                fontSize: 15,
                color: Theme.of(context).colorScheme.primary,
              ),
              children: [
                TextSpan(
                    text: !has_loaded_data
                        ? widget.post["name"].toString()
                        : user["nickname"].toString() + " ",
                    style:
                    GoogleFonts.varelaRound(fontWeight: FontWeight.w500)),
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
            children: [
            ...List.generate(people_i_know.length>=2? 2:people_i_know.length, (index){
              Map<dynamic, dynamic> like = people_i_know[index];
              return Align(widthFactor: 0.7,
                  child: StoryWidget(boxDec: like.containsKey("profile")? customImageDec(like["profile"].toString()): defaultImageDec(), size: 27, first_spacing: 0, second_spacing: 1.7, spacing_color: Theme.of(context).colorScheme.background,),
              );
            }),
          ],),
          SizedBox(width: 10,),
          RichText(
            text: TextSpan(
              style: GoogleFonts.varelaRound(
                fontSize: 14.5,
                color: Theme.of(context).colorScheme.primary,
                fontWeight: FontWeight.w500,
              ),
              children:[
                TextSpan(
                  text: "Also liked by "
                ),
                liked_by.length>0? liked_by[0]: TextSpan(text: null),
                TextSpan(text: liked_by.length>1? " and ":null),
                liked_by.length>1? liked_by[1]: TextSpan(text: null)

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
      parts = caption.split(' ');
      // Create a list of TextSpan widgets with appropriate styles:
      textSpans = parts.map<TextSpan>((part) {
        if (mentionRegex.hasMatch(part) || hashRegex.hasMatch(part) || linkRegex.hasMatch(part)) {
          return TextSpan(
              text: part + ' ',
              style: GoogleFonts.varelaRound(color: Colors.blue, fontWeight: FontWeight.normal));
        } else {
          return TextSpan(
              text: part + ' ',
              style: GoogleFonts.varelaRound(color: Theme.of(context).colorScheme.primary, fontWeight: FontWeight.normal));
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
        width: MediaQuery.of(context).size.width,
        padding: const EdgeInsets.fromLTRB(0, 0, 0, 10),
        margin: EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(color: Theme.of(context).colorScheme.background),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            header_widget(),
            Gap(2),
            page_view(),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Gap(5),
                  AnimatedContainer(
                    width: double.maxFinite,
                    height: comment_list.length!=0 || likes_list.length!=0 || repost_list.length!=0?30: 0 ,
                    duration: const Duration(milliseconds: 300),
                    curve: comment_list.length!=0 || likes_list.length!=0 || repost_list.length!=0? Curves.easeIn: Curves.easeOut,
                    child: Row(
                      children: [
                        Visibility(
                          visible:likes_list.length!=0,
                          child: Align(
                            widthFactor: 0.75,
                            child: Container(
                              width: 20,
                              height: 20,
                              padding: EdgeInsets.all(1.5),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: Theme.of(context).colorScheme.background,
                              ),
                              child: Container(
                                width: double.maxFinite,
                                height: double.maxFinite,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: Colors.red.shade700,
                                ),
                                alignment: Alignment.center,
                                child: Icon(
                                  CupertinoIcons.heart_fill,
                                  color: Colors.white,
                                  size: 10,
                                ),
                              ),
                            ),
                          ),
                        ),
                        Visibility(
                          visible: comment_list.length!=0,
                          child: Align(
                            widthFactor: 0.75,
                            child: Container(
                                width: 20,
                                height: 20,
                                padding: EdgeInsets.all(1.5),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: Theme.of(context).colorScheme.background,
                                ),
                                child: Container(
                                  width: double.maxFinite,
                                  height: double.maxFinite,
                                  decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: Colors.blue),
                                  alignment: Alignment.center,
                                  child: Icon(
                                    CupertinoIcons.chat_bubble_fill,
                                    color: Colors.white,
                                    size: 10,
                                  ),
                                )),
                          ),
                        ),
                        Visibility(
                          visible: repost_list.length==0,
                          child: Align(
                              widthFactor: 0.75,
                              child: Container(
                                width: 20,
                                height: 20,
                                padding: EdgeInsets.all(1.5),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: Theme.of(context).colorScheme.background,
                                ),
                                child: Container(
                                  width: double.maxFinite,
                                  height: double.maxFinite,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: Colors.purple.withOpacity(0.8),
                                  ),
                                  alignment: Alignment.center,
                                  child: Icon(
                                    CupertinoIcons.repeat,
                                    color: Colors.white,
                                    size: 10,
                                  ),
                                ),
                              )),
                        ),
                        SizedBox(width: 10,),
                        Text(
                          "${likes_list.length + comment_list.length + repost_list.length}" +
                              " " +
                              ((likes_list.length + comment_list.length + repost_list.length) == 1 ? "reaction" : "reactions:"),
                          style: GoogleFonts.varelaRound(
                            fontSize: 13,
                            color: Theme.of(context).colorScheme.primary,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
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
                                fontSize: 13,
                                color: Theme.of(context).colorScheme.primary,
                                fontWeight: FontWeight.w500,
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
                                    fontSize: 13,
                                    color: Theme.of(context).colorScheme.primary,
                                    fontWeight: FontWeight.w500,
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
                                    fontSize: 13,
                                    color: Theme.of(context).colorScheme.primary,
                                    fontWeight: FontWeight.w500,
                                  ),
                                )
                              ],
                            )),
                      ],
                    ),
                  ),//reactions_bar
                  Gap(5),
                  like_row(liked_by),
                  Gap(5),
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
  Future<void> toggle_volume(VideoPlayerController controller) async {
    final SharedPreferences user_store = await SharedPreferences.getInstance();
    if (volume == 0) {
      volume = 1;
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
    final SharedPreferences user_store = await SharedPreferences.getInstance();
    volume = user_store.getDouble("volume")?? 1;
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
        controller.setVolume(volume);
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


}
