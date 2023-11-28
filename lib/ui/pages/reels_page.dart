import 'dart:convert';
import 'dart:developer';

import 'package:flutter_cache_manager/flutter_cache_manager.dart';

import 'dart:io' as io;

import '../custom_widgets/reel_widget.dart';
import 'package:axel_project/classes/user.dart';
import 'package:firebase_auth/firebase_auth.dart' as Fauth;
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_player/video_player.dart';
import 'package:visibility_detector/visibility_detector.dart';

class ReelsPage extends StatefulWidget {
  Map<dynamic,dynamic> usermap;
  ReelsPage({super.key, required this.usermap});

  @override
  State<ReelsPage> createState() => _ReelsPageState();
}

class _ReelsPageState extends State<ReelsPage>{
  DatabaseReference reels_ref = FirebaseDatabase.instance.ref("handles/reels");
  DatabaseReference users_ref = FirebaseDatabase.instance.ref();

  String name = "";
  double volume = 0;
  late User current_user;

  Map<dynamic, dynamic> usermap = {};
  List<Map<dynamic, dynamic>> current_reels_list = [];
  List<Map<dynamic, dynamic>> total_reels_list = [];

  var post_limit = 5;
  var is_loading_more_posts = false;

  PageController controller = new PageController();

  @override
  void initState() {
    // TODO: implement initState
    current_user = User.fromJson(widget.usermap);
    initializeUserdata();
    show_reels(limit: post_limit);

    super.initState();

  }

  @override
  void dispose() {
    super.dispose();
  }



  @override
  Widget build(BuildContext context) {
    return Scaffold(
        backgroundColor: Colors.black,
        body: PageView.builder(
            itemCount: current_reels_list.length,
            physics: BouncingScrollPhysics(),
            scrollDirection: Axis.vertical,
            itemBuilder: (context, index){
              if(index +1 <=current_reels_list.length-1){
                var next_reel_video_path = cached_video(current_reels_list[index+1]["attachments"].toString()).toString();
              }

              return ReelWidget(
                reel: current_reels_list[index],
                index: index, current_user: current_user,
              );
            }));
  }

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
  Future<void> show_reels({required int limit}) async {
    reels_ref.once(DatabaseEventType.value).then((value) async {
      List<Map<dynamic, dynamic>> _reel_list = [];
      DataSnapshot snap = value.snapshot;
      for (final snap_child in snap.children) {
        Map<dynamic, dynamic> user_posts = snap_child.value as Map<dynamic, dynamic>;
        var index = 0;
        user_posts.forEach((key, value) {
          if (index <= limit) {
            index ++;
            _reel_list.add(value);
          }
        });
      }
      _reel_list.sort((a, b) => b["time"].toString().compareTo(a["time"].toString()));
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
      setState(() {
        total_reels_list = _reel_list;
      });
      /*
      _reel_list.sort((a, b) =>
          ((b["uid"].toString() == usermap["uid"].toString()) ? 1 : 0)
              .compareTo(
                  (a["uid"].toString() == usermap["uid"].toString()) ? 1 : 0));*/
      for(var reel in total_reels_list){
        if(current_reels_list.length<=limit){
          setState(() {
            current_reels_list.add(reel);
          });
        }
      }
      for (final reel in current_reels_list) {
        String _reel = await cached_video(reel["attachment"].toString());
      }
    });
  }
  void load_more_reels(int _post_limit){
    for(var reel in total_reels_list){
      if(!total_reels_list.contains(reel)){
        if(total_reels_list.length<=_post_limit){
          setState(() {
            current_reels_list.add(reel);
          });
        }
      }
    }
  }

  Future<String> cached_video(String url)async{
    var cache_manager = await DefaultCacheManager();
    FileInfo  cache_file_info = await cache_manager.downloadFile(url);
    final cached_video_path = cache_file_info.file.path;

    return cached_video_path;
  }

}
