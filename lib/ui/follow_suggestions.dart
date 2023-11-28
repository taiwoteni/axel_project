import 'dart:async';
import 'dart:convert';
import 'dart:developer';

import 'package:axel_project/ui/custom_widgets/heart_animation.dart';
import 'package:flutter/cupertino.dart';
import 'package:gap/gap.dart';

import 'custom_widgets/image_decorations.dart';
import 'custom_widgets/story_widget.dart';
import 'custom_widgets/verified_icon.dart';
import 'home.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'custom_widgets/header_text.dart';

class FollowSuggestions extends StatefulWidget {
  const FollowSuggestions({super.key});

  @override
  State<FollowSuggestions> createState() => _FollowSuggestionsState();
}

class _FollowSuggestionsState extends State<FollowSuggestions> {
  late List<Map<dynamic, dynamic>> famous_users = [];
  bool has_just_followed = false;
  Map<dynamic, dynamic> usermap = {};
  DatabaseReference famous_users_reference = FirebaseDatabase.instance.ref("users");
  late StreamSubscription<DatabaseEvent> check_if_following;
  Future<void> list_famous_people() async {
    famous_users_reference.once(DatabaseEventType.value).then((event) {
      List<Map<dynamic, dynamic>> _famous_people = [];
      DataSnapshot snap = event.snapshot;
      for (final snap_child in snap.children) {
        Map<dynamic, dynamic> person =
            snap_child.value as Map<dynamic, dynamic>;
        if (person["uid"] != usermap["uid"] && _famous_people.length<=20) {
          _famous_people.add(person);
        }
      }
      _famous_people.sort((a, b) {
        if ((b.containsKey("verified") ? (b["verified"] == true ? 1 : 0) : 0) ==
            (a.containsKey("verified") ? (a["verified"] == true ? 1 : 0) : 0)) {
          //That is if both of the users are verified:
          if (a.containsKey("followers") && b.containsKey("followers")) {
            Map<dynamic, dynamic> a_followers =
                a["followers"] as Map<dynamic, dynamic>;
            Map<dynamic, dynamic> b_followers =
                a["followers"] as Map<dynamic, dynamic>;
            return b_followers.length.compareTo(a_followers.length);
          } else {
            return (b.containsKey("followers") ? 1 : 0)
                .compareTo((a.containsKey("followers") ? 1 : 0));
          }
        } else {
          return (b.containsKey("verified")
                  ? (b["verified"] == true ? 1 : 0)
                  : 0)
              .compareTo((a.containsKey("verified")
                  ? (a["verified"] == true ? 1 : 0)
                  : 0));
        }
      });
      setState(() {
        famous_users = _famous_people;
      });
    });
  }

  void initializeUserdata() async {
    final SharedPreferences user_store = await SharedPreferences.getInstance();
    String gsonString = user_store.getString("userdata").toString();
    usermap = json.decode(gsonString);
    check_if_following = famous_users_reference.child( usermap["uid"].toString()).child("following").onValue.listen((event) {
      bool _has_just_followed = false;
      DataSnapshot snap = event.snapshot;
      if(snap.children.isNotEmpty){
        _has_just_followed = true;
      }
      has_just_followed = _has_just_followed;
      setState(() {});
    });
  }

  @override
  void initState() {
    initializeUserdata();
    list_famous_people();
    super.initState();
  }

  @override
  void dispose() {
    check_if_following.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.background,
      body: Container(
        width: MediaQuery.of(context).size.width,
        height: MediaQuery.of(context).size.height,
        child:  SingleChildScrollView(
          scrollDirection: Axis.vertical,
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            children: [
              Container(
                width: MediaQuery.of(context).size.width,
                padding: const EdgeInsets.only(top: 60, left: 9, right: 20),
                height: 90,
                alignment: Alignment.bottomCenter,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(child: Container()),
                    GestureDetector(
                      onTap: () =>
                          Navigator.of(context).pushReplacement(MaterialPageRoute(
                        builder: (context) => Root(usermap: usermap,),
                      )),
                      child: Text(
                        !has_just_followed ? "SKIP" : "NEXT",
                        style: GoogleFonts.rozhaOne(
                            fontSize: 20,
                            color: Theme.of(context).colorScheme.primary,
                            fontWeight: FontWeight.w700),
                      ),
                    )
                  ],
                ),
              ),
              Gap(30),
              HeaderText(
                text: "Popular users"
              ),
              Gap(30),
              Wrap(
                children: [
                  ...List.generate(
                      famous_users.length,
                          (index) => index<=20?suggestion(
                        usermap: usermap,
                        famous_person: famous_users[index],
                      ):SizedBox())
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class suggestion extends StatefulWidget {
  Map<dynamic, dynamic> famous_person, usermap;
  suggestion({
    super.key,
    required this.famous_person,
    required this.usermap,
  });

  @override
  State<suggestion> createState() => _suggestionState();
}

class _suggestionState extends State<suggestion> {
  late Map<dynamic, dynamic> famous_person = {};
  Map<dynamic, dynamic> usermap = {};
  var following = <String> [];
  var followers = <String> [];

  bool is_animating = false;
  late StreamSubscription<DatabaseEvent> followers_event;

  @override
  void dispose() {
    followers_event.cancel();
    super.dispose();
  }

  @override
  void initState() {
    famous_person = widget.famous_person;
    usermap = widget.usermap;

    refresh_following();
    fetch_followers();
    super.initState();
  }

  Future<void> fetch_followers()async{
    followers_event = FirebaseDatabase.instance.ref()
        .child("users")
        .child(famous_person["uid"].toString())
        .child("followers").onValue.listen((event) {
      DataSnapshot snapshot = event.snapshot;
      var _followers = <String>[];
      for(final snap in snapshot.children){
        _followers.add(snap.key.toString());
      }
      setState(() {
        followers = _followers;
      });
    });
  }
  Future<void> refresh_following() async {
    if (usermap.containsKey("following")) {
      log("has following");
      Map<dynamic, dynamic> followings =
      usermap["following"] as Map<dynamic, dynamic>;
      followings.forEach((key, value) {
        following.add(key);
      });
    }
  }
  Future<void> follow() async {
    if (!following.contains(famous_person["uid"])) {
      DatabaseReference followers_ref = FirebaseDatabase.instance
          .ref()
          .child("users")
          .child(famous_person["uid"].toString())
          .child("followers")
          .child(usermap["uid"].toString());
      var map = {
        "name": usermap["nickname"].toString(),
      };
      usermap.containsKey("profile")
          ? map["profile"] = usermap["profile"].toString()
          : null;
      usermap.containsKey("verified")
          ? map["verified"] = usermap["verified"]
          : null;
      followers_ref.set(map);
      DatabaseReference following_ref = FirebaseDatabase.instance
          .ref()
          .child("users")
          .child(usermap["uid"].toString())
          .child("following")
          .child(famous_person["uid"].toString());
      var _map = {
        "name": famous_person["nickname"].toString(),
      };
      famous_person.containsKey("profile")
          ? _map["profile"] = famous_person["profile"].toString()
          : null;
      famous_person.containsKey("verified")
          ? _map["verified"] = famous_person["verified"]
          : null;
      following_ref.set(_map).whenComplete(() => setState(()=>following.add(famous_person["uid"])));
    }
  }
  Future<void> unfollow() async {
    if (following.contains(famous_person["uid"])) {
      DatabaseReference followers_ref = FirebaseDatabase.instance
          .ref()
          .child("users")
          .child(famous_person["uid"].toString())
          .child("followers")
          .child(usermap["uid"].toString());
      followers_ref.remove();
      DatabaseReference following_ref = FirebaseDatabase.instance
          .ref()
          .child("users")
          .child(usermap["uid"].toString())
          .child("following")
          .child(famous_person["uid"].toString());
      following_ref.remove().whenComplete(() => setState(()=>following.remove(famous_person["uid"])));
    }
  }

  @override
  Widget build(BuildContext context) {
    bool _following = following.contains(famous_person["uid"].toString()) || followers.contains(usermap["uid"].toString());
    return Container(
        margin: EdgeInsets.symmetric(horizontal: 5, vertical: 10),
        width: 180,
        height: 180,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.rectangle,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            GestureDetector(
              onTap: (){
                _following?unfollow():follow();
                setState(()=>is_animating = true);
              },
              child: HeartAnimation(
                is_animating: is_animating,
                duration: const Duration(milliseconds: 200),
                onEnd: () => setState(()=>is_animating = false),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    StoryWidget(
                      margin: EdgeInsets.zero,
                      size: 100,
                      first_spacing: 0,
                      second_spacing: 0,
                      colors: [Theme.of(context).colorScheme.background, Theme.of(context).colorScheme.background],
                      boxDec: famous_person.containsKey("profile") ? customImageDec(famous_person["profile"].toString()) : defaultImageDec(),
                      spacing_color: Theme.of(context).colorScheme.background,
                    ),
                    Positioned(
                      bottom: 0,
                      right: 0,
                      child:Container(
                        width: 30,
                        height: 30,
                        decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Theme.of(context).colorScheme.background
                        ),
                        padding: EdgeInsets.all(4),
                        child: Container(
                          width: double.maxFinite,
                          height: double.maxFinite,
                          decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: _following? Colors.purple: Colors.blue
                          ),
                          child: Icon(_following? CupertinoIcons.hand_thumbsup_fill:CupertinoIcons.plus, color: Colors.white, size: 13,),
                        ),
                      )
                    ),
                  ],
                ),
              ),
            ),
            Gap(10),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  famous_person["nickname"].toString().length >= 18
                      ? "${famous_person["nickname"].toString().substring(0, 18)}..."
                      : famous_person["nickname"].toString(),
                  style: GoogleFonts.varelaRound(
                      color: Theme.of(context).colorScheme.primary, fontSize: 13),
                  overflow: TextOverflow.ellipsis,
                  softWrap: true,
                  maxLines: 1,
                ),
                Gap(2),
                Visibility(
                    visible: famous_person!["verified"] == true,
                    child: VerifiedIcon(size: 13,)
                ),

              ],
            ),
            Gap(7),
            Text(
              "${followers.length} followers",
              style: GoogleFonts.varelaRound(
                  color: Theme.of(context).colorScheme.secondary, fontSize: 13),
              overflow: TextOverflow.ellipsis,
              softWrap: true,
              maxLines: 1,
            ),


          ],
        ));
  }
}
