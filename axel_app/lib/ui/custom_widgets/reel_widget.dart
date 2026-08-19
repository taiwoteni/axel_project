import 'dart:async';
import 'dart:convert';
import 'dart:developer';
import 'dart:io' as io;
import 'package:axel_project/ui/custom_widgets/verified_icon.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:gap/gap.dart';
import 'package:lottie/lottie.dart';
import 'package:visibility_detector/visibility_detector.dart';

import 'package:axel_project/classes/posts.dart';
import '../../classes/user.dart';
import 'story_widget.dart';
import 'video_player.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_player/video_player.dart';

import 'comment_page.dart';
import 'heart_animation.dart';
import 'image_decorations.dart';

class ReelWidget extends StatefulWidget {
  Map<dynamic, dynamic> reel;
  int index;
  VideoPlayerController? controller;
  User current_user;

  ReelWidget(
      {super.key,
        required this.reel,
        required this.index,
        required this.current_user,
        this.controller});

  @override
  State<ReelWidget> createState() => _ReelWidgetState();
}

class _ReelWidgetState extends State<ReelWidget> {
  bool has_loaded_data = false;
  bool is_animating_volume = false;
  bool liked = false;

  bool is_animating = false, controller_has_initialized = false;
  List likes_list = [];
  List comment_list = [];
  bool is_expanded = false;
  String video_url = "";
  late Reel reel;
  late VideoPlayerController controller;
  Map<dynamic, dynamic> usermap = {};
  Map<dynamic, dynamic> user = {};
  double volume = 0;
  late StreamSubscription<DatabaseEvent> reel_event, user_check_event;

  void toggle_volume(VideoPlayerController controller) async {
    final SharedPreferences user_store = await SharedPreferences.getInstance();
    if (controller.value.volume == 0) {
      volume = 1;
      controller.setVolume(volume);
      user_store.setDouble("volume", volume);
    }
    else {
      volume = 0;
      controller.setVolume(volume);
      user_store.setDouble("volume", volume);
    }
    setState(() {
      is_animating_volume = true;
      volume;
    });
  }
  void initializeUserdata() async {
    final SharedPreferences user_store = await SharedPreferences.getInstance();
    String gsonString = user_store.getString("userdata").toString();
    usermap = json.decode(gsonString);

  }

  @override
  void initState() {
    reel = Reel.fromJson(gson: widget.reel);
    initialize_reel();
    check_for_updated_user();
    initializeUserdata();
    fetch_stats();
    super.initState();
  }
  @override
  void dispose() {
    controller.dispose();
    user_check_event.cancel();
    reel_event.cancel();
    log("controller-${widget.index} disposed");
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {


    String caption = "";
    List<String> parts = [];
    List<TextSpan> textSpans = [];
    if (reel.caption != null) {
      caption = reel.caption;
      RegExp mentionRegex = RegExp(r'@([a-zA-Z_]+)');
      RegExp hashRegex = RegExp(r'#([a-zA-Z_]+)');
      RegExp linkRegex = RegExp(r'https?:\/\/\S+');
      // Split the caption into parts based on mentions and hashtags:
      parts = caption.split(' ');
      // Create a list of TextSpan widgets with appropriate styles:
      textSpans = parts.map<TextSpan>((part) {
        if (mentionRegex.hasMatch(part) ||
            hashRegex.hasMatch(part) ||
            linkRegex.hasMatch(part)) {
          return TextSpan(
              text: part + ' ',
              style: TextStyle(
                  color: Colors.white, fontWeight: FontWeight.w700));
        } else {
          return TextSpan(
              text: part + ' ',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.lerp(FontWeight.w200, FontWeight.w300, 3.45)));
        }
      }).toList();
    }


    return VisibilityDetector(
      key: Key("reel-${widget.index}"),
      onVisibilityChanged: (info) {
        final visibleFraction = info.visibleFraction;
        if (controller != null) {
          if(visibleFraction>0.5){
            controller.play();
          }
          else{
            controller.pause();
          }
        }
      },
      child: Container(
        width: MediaQuery.of(context).size.width,
        height: double.maxFinite,
        color: Colors.black,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Container(
              width: MediaQuery.of(context).size.width,
              height: double.maxFinite,
              child: controller_has_initialized?
                LayoutBuilder(builder: (context, constraints) {
                      double screenWidth = MediaQuery.of(context).size.width;
                      double screenHeight = constraints.maxHeight;
                      double videoWidth = controller.value.size.width;
                      double videoHeight = controller.value.size.height;
                      double calculated_width = (videoWidth / videoHeight) * screenHeight;
                      if (calculated_width > screenWidth) {
                        calculated_width = screenWidth;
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
                    })
                  : Container(height:50, child: Lottie.asset("lottie/second_loading.json",width: MediaQuery.of(context).size.width, height: double.maxFinite, fit: BoxFit.contain, repeat: true,  )),
            ),
            GestureDetector(
              onDoubleTap: () => reel.like(current_user: widget.current_user),
              child: Container(
                width: MediaQuery.of(context).size.width,
                height: MediaQuery.of(context).size.height,
                decoration: BoxDecoration(
                    gradient: LinearGradient(colors: [
                      Colors.transparent,
                      Colors.transparent,
                      Colors.transparent,
                      Colors.black.withOpacity(0.2),
                      Colors.black.withOpacity(0.9)

                    ],
                        tileMode: TileMode.mirror,
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter)
                ),
              ),
            ),
            Container(
              width: MediaQuery.of(context).size.width,
              height: double.maxFinite,
              child: Row(
                mainAxisSize: MainAxisSize.max,
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  details(textSpans),
                  interaction_row()
                ],
              ),
            ),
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
                    size: 100,
                    color: Colors.white,
                  )),
            ),
            Opacity(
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
                    width: 70,
                    height: 70,
                    decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.black.withOpacity(0.5)),
                    alignment: Alignment.center,
                    child: Icon(
                     controller_has_initialized?(controller.value.volume == 0
                         ? CupertinoIcons.volume_off
                         : CupertinoIcons.volume_up)
                         : CupertinoIcons.volume_up,
                      size: 30,
                      color: Colors.white.withOpacity(0.8),
                    ),
                  )),
            ),
          ],
        ),
      ),
    );
  }

  void show_comment_bottom_sheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      enableDrag: true,
      isDismissible: false,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(30))),
      builder: (context) {
        DatabaseReference post_ref = FirebaseDatabase.instance
            .ref("handles/reels")
            .child(widget.reel["uid"])
            .child(widget.reel["key"])
            .child("comments");
        return CommentPage(ref: post_ref.path, usermap: usermap,);
      },
    );
  }
  Future<void> fetch_stats() async {
    String uid = reel.poster_id;
    String key = reel.post_key;
    var likes = reel.likes();

    DatabaseReference reel_ref = FirebaseDatabase.instance
        .ref("handles/reels")
        .child(uid);
    reel_event = reel_ref.onValue.listen((event) {
      for (final child in event.snapshot.children) {
        if (child.key == key) {

          final reel_gson = child.value as Map<dynamic,dynamic>;
          setState(() {
            reel = Reel.fromJson(gson: reel_gson);
            likes_list = reel.likes();
            comment_list = reel.comments();
            liked = reel.isLiked(current_user: widget.current_user);
          });
          //
          // DataSnapshot like_snap = child.child("likes");
          // DataSnapshot comment_snap = child.child("comments");
          // if(child.hasChild("likes")){
          //   var likes = <Map<dynamic, dynamic>>[];
          //   for(final _like in like_snap.children){
          //     Map<dynamic, dynamic> _Like = _like.value as Map<dynamic, dynamic>;
          //     likes.add(_Like);
          //   }
          //   setState(() {
          //     likes_list = likes;
          //   });
          // }
          // if(child.hasChild("comments")){
          //   var _comments = <Map<dynamic, dynamic>>[];
          //   for(final _comment in comment_snap.children){
          //     Map<dynamic, dynamic> _Comment = _comment.value as Map<dynamic, dynamic>;
          //     _comments.add(_Comment);
          //   }
          //   setState(() {
          //     comment_list = _comments;
          //   });
          // }
        }
      }
    });
  }
  Future<void> initialize_reel()async{
    String _reel = await cached_video(widget.reel["attachments"].toString());
    final VideoPlayerController _controller = VideoPlayerController.file(io.File(_reel), videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true));
    _controller.initialize().then((_) =>setState(() {controller_has_initialized = true;}));
    _controller.addListener(() {});
    _controller.setVolume(1);
    _controller.setLooping(true);
    _controller.play();
    setState(() {
      controller = _controller;
    });
  }
  Future<String> cached_video(String url)async{
    var cache_manager = await DefaultCacheManager();
    FileInfo  cache_file_info = await cache_manager.downloadFile(url);
    final cached_video_path = cache_file_info.file.path;

    return cached_video_path;
  }
  Widget interaction_row(){
    return Padding(
      padding: const EdgeInsets.only(right: 12, bottom: 40),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          GestureDetector(
            onTap: () => reel.isLiked(current_user: widget.current_user) ? reel.unlike(current_user: widget.current_user) : reel.like(current_user: widget.current_user),
            child: HeartAnimation(
                is_animating: liked,
                child: SvgPicture.asset("images/svg/heart.svg",
                  width: 34,
                  height: 34,
                  color: liked? Colors.red: Colors.white,
                  fit: BoxFit.cover,
                )),
          ),
          Gap(5),
          Text(
            "${likes_list.length !=0? likes_list.length:"like"}",
            style: GoogleFonts.varelaRound(
              fontWeight: FontWeight.w600,
              fontSize: 12,
              color: Colors.white,
            ),
          ),
          Gap(30),
          GestureDetector(
            onTap: () => show_comment_bottom_sheet(context),
            child: SvgPicture.asset("images/svg/comment.svg",
              width: 32,
              height: 32,
              color: Colors.white,
              fit: BoxFit.cover,
            ),
          ),
          Gap(5),
          Text(
            "${comment_list.length != 0?comment_list.length:"react"}",
            style: GoogleFonts.varelaRound(
              fontWeight: FontWeight.w600,
              fontSize: 12,
              color: Colors.white,
            ),
          ),
          Gap(30),
          GestureDetector(
            child: SvgPicture.asset("images/svg/forward.svg",
              width: 33,
              height: 33,
              color: Colors.white,
              fit: BoxFit.cover,
            ),
          ),
          Gap(30)
        ],
      ),
    );
  }
  Widget details(List<TextSpan> caption_text_spans){
    return Expanded(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 10, vertical: 0),
              child: Row(
                children: [
                  StoryWidget(
                    boxDec: !has_loaded_data
                        ? customImageDec(widget.reel["profile"].toString())
                        :customImageDec(user["profile"].toString()),
                    size: 28,
                    first_spacing: 0,
                    second_spacing: 0,
                    margin: EdgeInsets.only(left: 5),
                    spacing_color: Colors.black,
                  ),
                  Gap(10),
                  Text(
                    has_loaded_data?
                    user["nickname"].toString():widget.reel["name"].toString(),
                    style: GoogleFonts.varelaRound(
                        fontSize: 14.5,
                        color: Colors.white,
                        fontWeight: FontWeight.w600),
                  ),
                  Gap(10),
                  Visibility(
                    visible: !has_loaded_data
                        ? widget.reel!["verified"]??false
                        : user!["verified"]??false,
                    child: VerifiedIcon(size: 20),
                  ),
                ],
              ),
            ),
            Gap(15),
            GestureDetector(
              onTap: () => setState(() => is_expanded = !is_expanded),
              child: Padding(
                padding: const EdgeInsets.only(left: 15),
                child: RichText(
                  maxLines: !is_expanded?4:null,
                  overflow: !is_expanded?TextOverflow.ellipsis:TextOverflow.clip,
                  textAlign: TextAlign.start,
                  text: TextSpan(
                      style: GoogleFonts.heebo(
                        fontSize: 13.7,
                        color: Colors.white,
                      ),
                      children: caption_text_spans),
                ),
              ),
            ),
            Gap(15),
            Container(
                padding: EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                margin: EdgeInsets.only(left: 15),
                decoration: BoxDecoration(color: Colors.black.withOpacity(0.4),borderRadius: BorderRadius.circular(13)),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    LottieBuilder.asset("lottie/audio_wave.json", width: 28, height: 28, fit: BoxFit.contain, repeat: true,),
                    Gap(5),
                    Text(
                      has_loaded_data
                          ? ("${widget.reel["name"].toString().length >= 16 ? widget.reel["name"].toString().substring(0, 13) + "..." : widget.reel["name"].toString()}'s Sound")
                          : ("${user["nickname"].toString().length >= 16 ? user["nickname"].toString().substring(0, 13) + "..." : user["nickname"].toString()}'s Sound"),
                      style: GoogleFonts.varelaRound(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 11,
                      ),
                    ),
                  ],
                )
            ),
            Gap(15),
          ],
        )
    );

  }
  Future<void> check_for_updated_user() async {
    user_check_event =  FirebaseDatabase.instance.ref("users").onValue.listen((event) {
      DataSnapshot snap = event.snapshot;
      for (final snap_child in snap.children) {
        if (snap_child.key == widget.reel["uid"].toString()) {
          Map<dynamic, dynamic> _user =
          snap_child.value as Map<dynamic, dynamic>;
          setState(() {
            has_loaded_data = true;
            user = _user;
          });
        }
      }
    });
  }
}
