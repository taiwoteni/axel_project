import "dart:convert";
import "dart:developer";
import 'dart:io' as io;
import 'package:firebase_database/firebase_database.dart';
import "package:flutter/cupertino.dart";
import "package:flutter/material.dart";
import "package:flutter_cache_manager/flutter_cache_manager.dart";
import "package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart";
import "package:gap/gap.dart";
import 'package:axel_project/classes/video_thumb.dart';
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

  Future<String> video_thumbnail(String video_file) async {
    final _thumbnail = await CachedThumbnail.get_thumbnail_data(video_file);
    if(_thumbnail.isNotEmpty && _thumbnail != null){
      log("using saved thumbnail");
      return base64UrlEncode(_thumbnail);
    }
    else{
      log("loading_thumbnail");
      final thumbnail = await VideoThumbnail.thumbnailData(video: video_file, imageFormat: ImageFormat.JPEG, quality: 60);
      var bytes = base64UrlEncode(thumbnail!.toList());
      CachedThumbnail.save_thumbnail_data(video_file, thumbnail!.toList());
      return bytes;
    }

  }

  bool isImage(String file_path) {
    return file_path.contains(".IMG?");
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
        ? Container(
          child: GridView.builder(
      padding: const EdgeInsets.symmetric(horizontal:0),
       gridDelegate: items_delegate(),
          itemCount: posts.length,
          physics: NeverScrollableScrollPhysics(),
          itemBuilder: (context, index) {
            var attachment = jsonDecode(posts[index]["attachment"].toString());

            return Stack(
              children: [
                isImage(attachment[0])? FutureBuilder(
                  future: loadCacheImage(attachment[0]),
                  builder: (context, snapshot) {
                    return snapshot.hasData? Image.file(
                      fit: BoxFit.cover,
                      width: double.maxFinite,
                      height: double.maxFinite,
                      snapshot.requireData,
                    ):Container(width: double.maxFinite, height: double.maxFinite, color: Theme.of(context).colorScheme.tertiary,);
                  }
                ):
                FutureBuilder(
                    future: video_thumbnail(attachment[0]),
                    builder: (context, snapshot) {
                      return snapshot.hasData? Image.memory(
                        base64Decode(snapshot.requireData),
                        fit: BoxFit.cover,
                        width: double.maxFinite,
                        height: double.maxFinite,
                      ):Container(width: double.maxFinite, height: double.maxFinite, color: Theme.of(context).colorScheme.tertiary,);
                    }
                ),
                Positioned(
                    top: 7,
                    right: 7,
                    child: Visibility(
                      visible: attachment.length>1 || !isImage(attachment[0]),
                        child: Icon(!isImage(attachment[0])?CupertinoIcons.play_arrow:CupertinoIcons.square_fill_on_square_fill,  color:Colors.white, size: 22,)))
              ],
            );
          },
    ),
        )
        : Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: double.maxFinite,
                  height: 170,
                  decoration: BoxDecoration(
                    image: DecorationImage(image: AssetImage("images/illustrations/no-post.png"),
                        fit: BoxFit.contain),
                  ),
                ),
                Gap(10),
                Text(
                  "No Post 😥",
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
        var post = <dynamic, dynamic>{"uid": child.key, "time": source_map["time"].toString(), "name": source_map["name"].toString(), "profile": source_map["profile"]};
        post["attachment"] =source_map['attachments'].toString();
        post["likes"] = likes_snapshot.children.length;
        post_list.add(post);
        // for(final attachment in attachments){
        //   var post = <dynamic, dynamic>{"uid": child.key, "time": source_map["time"].toString(), "name": source_map["name"].toString(), "profile": source_map["profile"]};
        //   post["attachment"] = attachment.toString();
        //   post["likes"] = likes_snapshot.children.length;
        //   post_list.add(post);
        // }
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
    io.File cache_file = await DefaultCacheManager().getSingleFile(url);
    return cache_file;
  }

}
