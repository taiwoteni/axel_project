import 'dart:async';
import 'dart:convert';
import 'dart:developer';

import 'package:axel_project/ui/pages/notifications_page.dart';
import 'package:gap/gap.dart';

import '../custom_widgets/header_text.dart';
import '../custom_widgets/post_widget.dart';
import '../custom_widgets/story_widget.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lottie/lottie.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../custom_widgets/image_decorations.dart';
import 'handle_page.dart';

class HomePage extends StatefulWidget {

  Map<dynamic,dynamic> usermap;
  HomePage({super.key, required this.usermap});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  //Firebase
  DatabaseReference posts_ref = FirebaseDatabase.instance.ref("handles/posts");
  DatabaseReference users_ref = FirebaseDatabase.instance.ref();
  FirebaseAuth auth = FirebaseAuth.instance;


  //Objects and data variables
  var post_limit = 10;
  var is_loading_more_posts = false;
  Map<dynamic, dynamic> usermap = {};
  List<Map<dynamic, dynamic>> story_list = [];
  List<Map<dynamic, dynamic>> current_posts_list = [];
  List<Map<dynamic, dynamic>> total_posts_list = [];

  //controllers and subscribers;
  late StreamSubscription<DatabaseEvent> post_events;
  ScrollController posts_scroll_controller = new ScrollController();

  @override
  void initState() {
    usermap = widget.usermap;
   show_posts(post_limit);
   posts_scroll_controller.addListener(() async{
     if(posts_scroll_controller.position.pixels == posts_scroll_controller.position.maxScrollExtent){
       setState(() {
         is_loading_more_posts = true;
       });
       await Future.delayed(const Duration(seconds: 5));
       post_limit = post_limit + 10;
       load_more_posts(post_limit);
     }
   });
   super.initState();
  }
  @override
  void dispose() {
    super.dispose();
  }
  @override
  Widget build(BuildContext context){
    return Scaffold(
        backgroundColor: Theme.of(context).colorScheme.background,
        body: Container(
          width: double.maxFinite,
          height: double.maxFinite,
          child: SingleChildScrollView(
            controller: posts_scroll_controller,
            physics: AlwaysScrollableScrollPhysics(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: MediaQuery.of(context).size.width,
                  padding: const EdgeInsets.only(top: 60, left: 9, right: 20),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      IconButton(
                          onPressed: ()=>Navigator.pop(context),
                          icon: Icon(
                        Icons.arrow_back_rounded,
                        size: 30,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                          iconSize: 30
                      ),
                      Expanded(child: Container()),
                      IconButton(onPressed: ()=>Navigator.push(context, MaterialPageRoute(builder: (context) => NotificationsPage(),)), icon: Icon(
                        CupertinoIcons.bell,
                        size: 25,
                        color: Theme.of(context).colorScheme.primary,
                      )),
                      SizedBox(width: 5,),
                      avatarTab(),
                      SizedBox(width: 5,),
                    ],
                  ),
                ),
                Container(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      HeaderText(text: "Axel"),
                      Gap(20),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Container(
                            padding: const EdgeInsets.only(left: 20),
                            height: 90,
                            child: Row(
                              children: [
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Stack(children: [
                                      StoryWidget(
                                        boxDec: usermap.containsKey("profile")? customImageDec(usermap["profile"].toString()): defaultImageDec(),
                                        size: usermap.containsKey("story")? 67: 64,
                                        first_spacing: usermap.containsKey("story")? 2:0,
                                        second_spacing: usermap.containsKey("story")? 2:0,),
                                      Positioned(
                                          bottom: -1,
                                          right: 3,
                                          child: Container(
                                            width: 24,
                                            height: 24,
                                            decoration: BoxDecoration(
                                                shape: BoxShape.circle,
                                                color: Theme.of(context).colorScheme.background
                                            ),
                                            padding: EdgeInsets.all(3),
                                            child: Container(
                                              width: double.maxFinite,
                                              height: double.maxFinite,
                                              decoration: BoxDecoration(
                                                  shape: BoxShape.circle,
                                                  color: Colors.blue
                                              ),
                                              child: Icon(CupertinoIcons.plus, color: Colors.white, size: 13,),
                                            ),
                                          ))
                                    ],),
                                    const SizedBox(
                                      height: 5,
                                    ),
                                    Text(
                                      "Create story",
                                      style: GoogleFonts.varelaRound(
                                          color: Theme.of(context).colorScheme.primary,
                                          fontSize: 13,
                                          fontWeight: FontWeight.bold),
                                    )
                                  ],
                                ),
                                ...List.generate(
                                    story_list.length,
                                        (index) => Column(
                                      crossAxisAlignment: CrossAxisAlignment.center,
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        StoryWidget(
                                            boxDec: story_list[index]
                                                .containsKey('profile')
                                                ? customImageDec(story_list[index]
                                            ["profile"]
                                                .toString())
                                                : defaultImageDec(),
                                            size: 67),
                                        const SizedBox(
                                          height: 3,
                                        ),
                                        Text(
                                          story_list[index]["name"].toString(),
                                          style: GoogleFonts.varelaRound(
                                              color: Theme.of(context).colorScheme.primary,
                                              fontSize: 13,
                                              fontWeight: FontWeight.bold),
                                        )
                                      ],
                                    ))
                              ],
                            )),
                      ),
                      Gap(30),

                  ],),),
                Divider(),
                ...List.generate(current_posts_list.length, (index) => PostWidget(
                  post: current_posts_list[index],
                  show_if_its_me: true,
                  can_play: false,
                  usermap: usermap,
                )),
                Visibility(
                  visible: current_posts_list.length == 0 ? true : false,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        alignment: Alignment.center,
                        width: MediaQuery.of(context).size.width,
                        height: 270,
                        child: Lottie.asset("lottie/second_loading.json",
                            width: MediaQuery.of(context).size.width,
                            height: 250,
                            fit: BoxFit.contain),
                      ),
                      Text(
                        "No Posts Available",
                        textAlign: TextAlign.center,
                        style: GoogleFonts.varelaRound(
                            fontSize: 15,
                            color: Theme.of(context).colorScheme.primary,
                            fontWeight: FontWeight.bold),
                      )
                    ],
                  ),
                ),
                AnimatedContainer(duration: const Duration(milliseconds: 300), curve: Curves.easeOut, height: is_loading_more_posts? 70:0,
                child: LottieBuilder.asset("lottie/second_loading.json", fit: BoxFit.contain, repeat: true, width: double.maxFinite, alignment: Alignment.center, height: double.maxFinite),)
              ],
            ),
          ),
        ));
  }

  Widget avatarTab() {
    return GestureDetector(
      onTap: ()=>Navigator.push(context, MaterialPageRoute(builder: (context) => HandlePage(usermap: usermap, current_user_map: usermap),)),
      child: StoryWidget(
        size: 28,
        boxDec: usermap.containsKey("profile")? customImageDec(usermap["profile"].toString()): defaultImageDec(),
        first_spacing: 0,
        second_spacing: 2,
        spacing_color: Theme.of(context).colorScheme.primary
      ),
    );
  }

  //methods and voids
  Future<void> show_posts(int _post_limit) async {
    posts_ref.once(DatabaseEventType.value).then((value) {
      List<Map<dynamic, dynamic>> _posts_list = [];
      DataSnapshot snap = value.snapshot;
      for (final snap_child in snap.children) {
        Map<dynamic, dynamic> user_posts = snap_child.value as Map<dynamic, dynamic>;
        user_posts.forEach((key, value) {
         _posts_list.add(value);
        });
      }
      _posts_list.sort(
            (a, b) => b["time"].toString().compareTo(a["time"].toString()),
      );
      _posts_list.sort((a, b) {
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
      _posts_list.sort((a, b) =>
          ((b["uid"].toString() == usermap["uid"].toString()) ? 1 : 0)
              .compareTo(
                  (a["uid"].toString() == usermap["uid"].toString()) ? 1 : 0));*/
      setState(() {
        total_posts_list = _posts_list;
      });
      for(var post in total_posts_list){
        if(current_posts_list.length<=_post_limit){
          setState(() {
            current_posts_list.add(post);
          });
        }
      }

    });
  }
  void load_more_posts(int _post_limit){
    for(var post in total_posts_list){
     if(!current_posts_list.contains(post)){
       if(current_posts_list.length<=_post_limit){
         setState(() {
           current_posts_list.add(post);
         });
       }
     }
    }
  }


}
