import 'dart:async';
import 'dart:convert';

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
  VideoPlayerController controller;
  List<VideoPlayerController> controllers;

  ReelWidget(
      {super.key,
      required this.reel,
      required this.controller,
      required this.controllers});

  @override
  State<ReelWidget> createState() => _ReelWidgetState();
}

class _ReelWidgetState extends State<ReelWidget> {
  bool has_loaded_data = false;
  bool is_animating_volume = false;
  bool liked = false;

  bool is_animating = false;
  List likes_list = [];
  List comment_list = [];
  bool is_expanded = false;
  String video_url = "";
  late VideoPlayerController controller;
  Map<dynamic, dynamic> usermap = {};
  Map<dynamic, dynamic> user = {};
  double volume = 0;
  late StreamSubscription<DatabaseEvent> reel_event, user_check_event;
  void toggle_volume(VideoPlayerController controller) async {
    final SharedPreferences user_store = await SharedPreferences.getInstance();
    if (controller.value.volume == 0) {
      volume = 1;
      for (final controller in widget.controllers) {
        controller.setVolume(volume);
      }
      user_store.setDouble("volume", volume);
    } else {
      volume = 0;
      for (final controller in widget.controllers) {
        controller.setVolume(volume);
      }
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
    setState(() {
      usermap = json.decode(gsonString);
    });
  }

  void like() async {
    setState(() {
      is_animating = true;
    });
    if (!liked) {
      String uid = widget.reel["uid"].toString();
      String key = widget.reel["key"].toString();
      DatabaseReference reel_ref = FirebaseDatabase.instance
          .ref("handles/reels")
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
      reel_ref.child(usermap["uid"].toString()).set(map);
    }
  }

  void unlike() async {
    if (liked) {
      setState(() {
        liked = false;
      });
      String uid = widget.reel["uid"].toString();
      String key = widget.reel["key"].toString();
      DatabaseReference reel_ref = FirebaseDatabase.instance
          .ref("handles/reels")
          .child(uid)
          .child(key)
          .child("likes");
      reel_ref.child(usermap["uid"].toString()).remove();
    }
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
    String uid = widget.reel["uid"].toString();
    String key = widget.reel["key"].toString();

    DatabaseReference reel_ref = FirebaseDatabase.instance
        .ref("handles/reels")
        .child(uid);
    reel_event = reel_ref.onValue.listen((event) {

      for (final child in event.snapshot.children) {
        if (child.key == key) {
          DataSnapshot like_snap = child.child("likes");
          DataSnapshot comment_snap = child.child("comments");
          if(child.hasChild("likes")){
            var likes = <Map<dynamic, dynamic>>[];
            for(final _like in like_snap.children){
              Map<dynamic, dynamic> _Like = _like.value as Map<dynamic, dynamic>;
              likes.add(_Like);
            }
            setState(() {
              likes_list = likes;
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

  Widget interaction_row() => Positioned(
      top: MediaQuery.of(context).size.height * 0.55,
      right: 25,
      child: Column(
        children: [
          GestureDetector(
            onTap: () => liked ? unlike() : like(),
            child: HeartAnimation(
                is_animating: liked,
                child: Icon(
                  liked ? CupertinoIcons.heart_fill : CupertinoIcons.heart,
                  color: liked ? Colors.red : Colors.white,
                  size: 29,
                )),
          ),
          const SizedBox(
            height: 5,
          ),
          Text(
            "${likes_list.length}",
            style: GoogleFonts.varelaRound(
              fontWeight: FontWeight.w600,
              fontSize: 14,
              color: Colors.white,
            ),
          ),
          const SizedBox(
            height: 20,
          ),
          GestureDetector(
            onTap: () => show_comment_bottom_sheet(context),
            child: Icon(
              CupertinoIcons.chat_bubble_text,
              color: Colors.white,
              size: 26,
            ),
          ),
          const SizedBox(
            height: 5,
          ),
          Text(
            "${comment_list.length}",
            style: GoogleFonts.varelaRound(
              fontWeight: FontWeight.w600,
              fontSize: 14,
              color: Colors.white,
            ),
          ),
          const SizedBox(
            height: 20,
          ),
          GestureDetector(
            child: Icon(
              CupertinoIcons.arrow_turn_up_right,
              color: Colors.white,
              size: 26,
            ),
          ),
        ],
      ));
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

  @override
  void initState() {
    controller = widget.controller;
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
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    String caption = "";
    List<String> parts = [];
    List<TextSpan> textSpans = [];
    if (widget.reel.containsKey("caption")) {
      caption = widget.reel["caption"].toString();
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
              style: GoogleFonts.varelaRound(
                  color: Colors.white.withOpacity(0.7)));
        } else {
          return TextSpan(
              text: part + ' ',
              style: GoogleFonts.varelaRound(color: Colors.white));
        }
      }).toList();
    }
    return Container(
      width: MediaQuery.of(context).size.width,
      height: MediaQuery.of(context).size.height,
      color: Colors.black,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: MediaQuery.of(context).size.width,
            height: MediaQuery.of(context).size.height,
            child: controller.value.isInitialized
                ? LayoutBuilder(builder: (context, constraints) {
                    double screenWidth = MediaQuery.of(context).size.width;
                    double screenHeight = MediaQuery.of(context).size.height;
                    double videoWidth = controller.value.size.width;
                    double videoHeight = controller.value.size.height;
                    double calculated_width = (videoWidth / videoHeight) * screenHeight;
                    if (calculated_width > screenWidth) {
                      calculated_width = screenWidth;
                      videoHeight =
                          (calculated_width / videoWidth) * videoHeight;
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
                : SizedBox(),
          ),
          GestureDetector(
            onDoubleTap: () => like(),
            onTap: () => toggle_volume(controller),
            child: Container(
              width: MediaQuery.of(context).size.width,
              height: MediaQuery.of(context).size.height,
              color: Colors.black.withOpacity(0.09),
            ),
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
                      boxDec: has_loaded_data
                          ? (widget.reel.containsKey("profile")
                              ? customImageDec(
                                  widget.reel["profile"].toString())
                              : defaultImageDec())
                          : (user.containsKey("profile")
                              ? customImageDec(user["profile"].toString())
                              : defaultImageDec()),
                      size: 30,
                      first_spacing: 0,
                      second_spacing: 0,
                    ),
                    title: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          has_loaded_data
                              ? widget.reel["name"].toString()
                              : user["nickname"].toString(),
                          style: GoogleFonts.varelaRound(
                              fontSize: 13,
                              color: Colors.white,
                              fontWeight: FontWeight.w500),
                        ),
                        const SizedBox(
                          width: 5,
                        ),
                        Visibility(
                          visible: !has_loaded_data
                              ? widget.reel!["verified"] == true
                              : user!["verified"] == true,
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
                    onTap: () => setState(() => is_expanded = !is_expanded),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 15),
                      child: RichText(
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
                    ),
                  ),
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
                        has_loaded_data
                            ? ("${widget.reel["name"].toString().length >= 16 ? widget.reel["name"].toString().substring(0, 13) + "..." : widget.reel["name"].toString()}'s Sound")
                            : ("${user["nickname"].toString().length >= 16 ? user["nickname"].toString().substring(0, 13) + "..." : user["nickname"].toString()}'s Sound"),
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
          interaction_row(),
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
                    controller.value.volume == 0
                        ? CupertinoIcons.volume_off
                        : CupertinoIcons.volume_up,
                    size: 30,
                    color: Colors.white.withOpacity(0.8),
                  ),
                )),
          ),
        ],
      ),
    );
  }
}
