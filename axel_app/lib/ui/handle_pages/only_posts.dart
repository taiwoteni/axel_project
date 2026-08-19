import "dart:convert";
import "dart:developer";

import "package:firebase_auth/firebase_auth.dart";
import 'package:firebase_database/firebase_database.dart';
import "package:flutter/material.dart";
import "package:google_fonts/google_fonts.dart";
import "package:lottie/lottie.dart";
import "package:shared_preferences/shared_preferences.dart";

import "../custom_widgets/post_widget.dart";

class OnlyPosts extends StatefulWidget {
  Map<dynamic, dynamic> usermap;
  OnlyPosts({super.key, required this.usermap});
  @override
  State<OnlyPosts> createState() => _OnlyPostsState();
}

class _OnlyPostsState extends State<OnlyPosts> {
  FirebaseAuth auth = FirebaseAuth.instance;
  DatabaseReference reference = FirebaseDatabase.instance.ref().child("handles").child("posts");
  late Map<dynamic, dynamic> usermap = {};
  List<Map<dynamic, dynamic>> posts = [];

  void initializeUserdata() async {
    final SharedPreferences user_store = await SharedPreferences.getInstance();
    String gsonString = user_store.getString("userdata").toString();
    usermap = json.decode(gsonString);
    setState(() {
      usermap = json.decode(gsonString);
    });
  }

  @override
  void initState() {
    usermap = widget.usermap;
    DatabaseReference ref = FirebaseDatabase.instance.ref().child("handles").child("posts");
    listPosts(ref);
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return posts.length != 0
        ? ListView.separated(
            separatorBuilder: (context, index) => SizedBox(height: 10,),
            shrinkWrap: true,
            itemCount: posts.length,
            physics: AlwaysScrollableScrollPhysics(),
            itemBuilder: (context, index) {
              return PostWidget(post: posts[index], usermap: usermap,);
            },
          )
        : Container(
            height: double.maxFinite,
            width: 260,
            alignment: Alignment.center,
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
    DatabaseReference ref =
        FirebaseDatabase.instance.ref().child("handles").child("posts");
    List<Map<dynamic, dynamic>> list = [];

    ref.orderByKey().once(DatabaseEventType.value).then((event) {
      for (final child in event.snapshot.children) {
        if (child.key == usermap["uid"].toString()) {
          Map<dynamic, dynamic> source_map =
              child.value as Map<dynamic, dynamic>;
          source_map.forEach((key, value) {
            Map<dynamic, dynamic> map = value;
            if (map.containsKey("likes")) {
              map.remove("likes");
            }
            if (map.containsKey("comments")) {
              map.remove("comments");
            }
            list.add(map);
          });
        }
      }
      list.sort((a, b) => b["time"].toString().compareTo(a["time"].toString()));
      setState(() {
        posts = list;
      });
    });
  }
}
