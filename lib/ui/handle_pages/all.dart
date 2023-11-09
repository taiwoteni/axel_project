import "dart:convert";
import "dart:developer";
import 'dart:io' as io;
import 'package:firebase_database/firebase_database.dart';
import "package:flutter/cupertino.dart";
import "package:flutter/material.dart";
import "package:flutter_cache_manager/flutter_cache_manager.dart";
import "package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart";
import "package:google_fonts/google_fonts.dart";
import "package:lottie/lottie.dart";
import "package:shared_preferences/shared_preferences.dart";
import "package:video_thumbnail/video_thumbnail.dart";

class AllPosts extends StatefulWidget {
  Map<dynamic, dynamic> usermap;
  AllPosts({super.key, required this.usermap});
  @override
  State<AllPosts> createState() => _AllPostsState();
}

class _AllPostsState extends State<AllPosts> {
  late Map<dynamic, dynamic> usermap;
  List<Map<dynamic, dynamic>> posts = [];
  void initializeUserdata() async {
    final SharedPreferences user_store = await SharedPreferences.getInstance();
    String gsonString = user_store.getString("userdata").toString();
    log("user data is : ${gsonString}");
    usermap = json.decode(gsonString);
    log("user map data is :${usermap.toString()}");
    setState(() {
      usermap = json.decode(gsonString);
    });
  }

  Future<String> getVideoThumbnail(String video_file) async {
    final thumbnail = await VideoThumbnail.thumbnailData(
        video: video_file, imageFormat: ImageFormat.JPEG, quality: 70);
    return base64UrlEncode(thumbnail!.toList());
  }

  bool isImage(String file_path) {
    bool is_image = false;
    if (file_path.contains(".IMG")) {
      is_image = true;
    }
    return is_image;
  }

  @override
  void initState() {
    usermap = widget.usermap;
    DatabaseReference ref =
        FirebaseDatabase.instance.ref().child("handles").child("posts");
    listPosts(ref);
    super.initState();
  }
  SliverGridDelegateWithFixedCrossAxisCount items_delegate() {
    return const SliverGridDelegateWithFixedCrossAxisCount(
      crossAxisCount: 3,
      crossAxisSpacing: 2,
      mainAxisSpacing: 2,
      childAspectRatio: 1,
    );
  }

  @override
  Widget build(BuildContext context) {
    return posts.length != 0
        ? GridView.builder(
      padding: const EdgeInsets.symmetric(horizontal:2),
       gridDelegate: items_delegate(),
        itemCount: posts.length,
        physics: NeverScrollableScrollPhysics(),
        itemBuilder: (context, index) {
          String attachment = posts[index]["attachment"].toString();
          return Stack(
            children: [
              FutureBuilder(
                future: loadCacheImage(attachment),
                builder: (context, snapshot) {
                  return snapshot.hasData? Image.file(
                    fit: BoxFit.cover,
                    width: double.maxFinite,
                    height: double.maxFinite,
                    snapshot.requireData,
                  ):Container(width: double.maxFinite, height: double.maxFinite, color: Theme.of(context).colorScheme.tertiary,);
                }
              ),
            ],
          );
        },
    )
        : Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Lottie.asset("lottie/nothin.json",
                    repeat: true,
                    width: MediaQuery.of(context).size.width,
                    height: 200,
                    fit: BoxFit.contain),
                Text(
                  "No Posts Available",
                  textAlign: TextAlign.center,
                  style: GoogleFonts.varelaRound(
                      fontSize: 15,
                      color: Theme.of(context).colorScheme.primary,
                      fontWeight: FontWeight.bold),
                ),
              ],
            ),
          );
  }

  Future<void> listPosts(DatabaseReference reference) async {
    DatabaseReference posts_ref = FirebaseDatabase.instance.ref().child("handles").child("posts").child(usermap["uid"].toString());
    DatabaseReference reels_ref = FirebaseDatabase.instance.ref().child("handles").child("reels").child(usermap["uid"].toString());


    List<Map<dynamic, dynamic>> list = [];
    List<Map<dynamic, dynamic>> post_list = [];
    List<Map<dynamic, dynamic>> reels_list = [];

    // receives once a snapshot of data
    posts_ref.once(DatabaseEventType.value).then((event) {
      for (final child in event.snapshot.children) {
        final Map<dynamic, dynamic> source_map = child.value as Map<dynamic, dynamic>; // source_map is = to the map(post)
        List attachments = jsonDecode(source_map["attachments"].toString()); //get all attachments in the post
        DataSnapshot likes_snapshot = child.child("likes");
        print(likes_snapshot.children.length);
        for(final attachment in attachments){
          var post = <dynamic, dynamic>{"uid": child.key, "time": source_map["time"].toString(), "name": source_map["name"].toString(), "profile": source_map["profile"]};
          post["attachment"] = attachment.toString();
          post["likes"] = likes_snapshot.children.length;
          post_list.add(post);
        }
      }
      list = post_list;
      list.sort((a, b) => b["time"].toString().compareTo(a["time"].toString()));
      setState(() {
        posts = list;
        print(posts);
      });
    });
    /*reels_ref.once(DatabaseEventType.value).then((event) {
      for (final child in event.snapshot.children) {
        final Map<dynamic, dynamic> source_map = child.value as Map<dynamic, dynamic>; // source_map is = to the map(post)
        final Map<dynamic, dynamic> post = source_map;
        var keys = <String>[];
        source_map.forEach((key, value) {
         keys.add(key);
        });
        for (var key in keys){
          if(key == "friends" || key=="followers" || key == "following" || key =="story"){
            post.remove(key);
          }
        }
        reels_list.add(post);
      }
      list = [...post_list, ...reels_list];
      list.sort((a, b) => b["time"].toString().compareTo(a["time"].toString()));
      setState(() {
        posts = list;
      });
    });*/

  }
  Future<io.File>loadCacheImage(String url) async{
    io.File cahce_file = await DefaultCacheManager().getSingleFile(url);
    return cahce_file;
  }
}
