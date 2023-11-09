import 'dart:convert';
import 'dart:developer';

import '../custom_widgets/reel_widget.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_player/video_player.dart';
import 'package:visibility_detector/visibility_detector.dart';

class ReelsPage extends StatefulWidget {
  const ReelsPage({super.key});

  @override
  State<ReelsPage> createState() => _ReelsPageState();
}

class _ReelsPageState extends State<ReelsPage>{
  DatabaseReference reels_ref = FirebaseDatabase.instance.ref("handles/reels");
  Map<dynamic, dynamic> usermap = {};
  List<Map<dynamic, dynamic>> reel_list = [];
  String name = "";
  double volume = 0;
  List<VideoPlayerController> controllers = [];
  FirebaseAuth auth = FirebaseAuth.instance;
  DatabaseReference users_ref = FirebaseDatabase.instance.ref();
  void initializeUserdata() async {
    final SharedPreferences user_store = await SharedPreferences.getInstance();
    volume = (await user_store.getDouble("volume"))!;
    String gsonString = user_store.getString("userdata").toString();
    log("user data is : ${gsonString}");
    usermap = json.decode(gsonString);
    log("user map data is :${usermap.toString()}");
    name = usermap["nickname"].toString();
    setState(() {
      usermap = json.decode(gsonString);
      name = usermap["nickname"].toString();
    });
  }

  Future<void> show_reels() async {
    reels_ref.once(DatabaseEventType.value).then((value) {
      List<Map<dynamic, dynamic>> _reel_list = [];
      DataSnapshot snap = value.snapshot;
      for (final snap_child in snap.children) {
        Map<dynamic, dynamic> user_posts =
            snap_child.value as Map<dynamic, dynamic>;
        user_posts.forEach((key, value) {
          _reel_list.add(value);
        });
      }
      _reel_list.sort(
        (a, b) => b["time"].toString().compareTo(a["time"].toString()),
      );
      _reel_list.sort((a, b) {
        bool following_a = false;
        bool following_b = false;
        DatabaseReference a_user_ref = FirebaseDatabase.instance
            .ref("users")
            .child(a["uid"].toString())
            .child("followers");
        DatabaseReference b_user_ref = FirebaseDatabase.instance
            .ref("users")
            .child(b["uid"].toString())
            .child("followers");
        a_user_ref.once(DatabaseEventType.value).then((value) {
          DataSnapshot snap = value.snapshot;
          for (final snap_child in snap.children) {
            if (snap_child.key == usermap["uid"].toString()) {
              following_a = true;
            }
          }
        });
        b_user_ref.once(DatabaseEventType.value).then((value) {
          DataSnapshot snap = value.snapshot;
          for (final snap_child in snap.children) {
            if (snap_child.key == usermap["uid"].toString()) {
              following_b = true;
            }
          }
        });
        if ((following_b ? 1 : 0) == (following_a ? 1 : 0)) {
          return b["time"].toString().compareTo(a["time"].toString());
        } else {
          return (following_b ? 1 : 0).compareTo(following_a ? 1 : 0);
        }
      });
      /*
      _reel_list.sort((a, b) =>
          ((b["uid"].toString() == usermap["uid"].toString()) ? 1 : 0)
              .compareTo(
                  (a["uid"].toString() == usermap["uid"].toString()) ? 1 : 0));*/
      for (final reel in _reel_list) {
        VideoPlayerController controller = VideoPlayerController.networkUrl(
            Uri.parse(reel["attachments"].toString()));
        controller.initialize().then((_) => mounted ?setState(() {}): null);
        controller.addListener(() {});
        controller.setVolume(volume);
        controller.setLooping(true);
        controllers.add(controller);
      }
      setState(() {
        controllers = controllers;
        reel_list = _reel_list;
      });
    });
  }

  @override
  void initState() {
    // TODO: implement initState
   /*
    initializeUserdata();
    show_reels();
    */

    super.initState();

  }

  @override
  void dispose() {
    for (final controller in controllers) {
      controller.dispose();
    }
    super.dispose();
  }



  @override
  Widget build(BuildContext context) {
    return Scaffold(
        backgroundColor: Colors.black,
        body: PageView.builder(
            itemCount: reel_list.length,
            physics: BouncingScrollPhysics(),
            scrollDirection: Axis.vertical,
            itemBuilder: (context, index) => VisibilityDetector(
                  key: Key("reel-${index.toString()}"),
                  onVisibilityChanged: (info) {
                    if (info.visibleFraction != null && controllers[index].value.isInitialized) {
                      if (info.visibleFraction == 0) {
                        controllers[index].pause();
                      } else {
                        controllers[index].play();
                      }
                    }
                  },
                  child: ReelWidget(
                    reel: reel_list[index],
                    controller: controllers[index],
                    controllers: controllers,
                  ),
                )));
  }
}
