import 'dart:async';
import 'dart:convert';
import 'dart:developer';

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
        if (person["uid"] != usermap["uid"]) {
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
    check_if_following = famous_users_reference.onValue.listen((event) {
      bool _has_just_followed = false;
      DataSnapshot snap = event.snapshot;
      for (final snap_child in snap.children) {
        if (snap_child.key == usermap["uid"]) {
          Map<dynamic, dynamic> _map =
              (snap_child.value as Map<dynamic, dynamic>);
          if (_map.containsKey("following")) {
            Map<dynamic, dynamic> map =
                _map["following"] as Map<dynamic, dynamic>;
            map.forEach((key, value) {
              if (key == usermap["uid"]) {
                _has_just_followed = true;
              }
            });
          }
        }
      }
      setState(() {
        has_just_followed = _has_just_followed;
      });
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
                      builder: (context) => Root(),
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
            const SizedBox(
              height: 30,
            ),
            HeaderText(
              text: "Popular users"
            ),
            const SizedBox(
              height: 30,
            ),
            Expanded(
                child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  ...List.generate(
                      famous_users.length,
                      (index) => index<=20?suggestion(
                            usermap: usermap,
                            famous_person: famous_users[index],
                          ):SizedBox())
                ],
              ),
            ))
          ],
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
  List<String> following = [];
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


  @override
  void dispose() {

    super.dispose();
  }

  @override
  void initState() {
    famous_person = widget.famous_person;
    usermap = widget.usermap;

    refresh_following();

    super.initState();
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
          ? map["verified"] = usermap["verified"].toString()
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
          ? _map["verified"] = famous_person["verified"].toString()
          : null;
      following_ref.set(_map).whenComplete(() {
        SnackBar snackBar = SnackBar(
          behavior: SnackBarBehavior.floating,
          elevation: 0,
          content: Text(
            "Followed ${famous_person["nickname"].toString()} 👍",
            style: GoogleFonts.varelaRound(
                fontSize: 13, color: Colors.white, fontWeight: FontWeight.w600),
          ),
          margin: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          duration: Duration(seconds: 2),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          backgroundColor: Colors.black87,
        );
        ScaffoldMessenger.of(context).showSnackBar(snackBar);
        setState(() {
          following.add(famous_person["uid"]);
        });
      });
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
      following_ref.remove().whenComplete(() {
        SnackBar snackBar = SnackBar(
          behavior: SnackBarBehavior.floating,
          elevation: 0,
          content: Text(
            "Unfollowed ${famous_person["nickname"].toString()} 😰😭",
            style: GoogleFonts.varelaRound(
                fontSize: 13, color: Colors.white, fontWeight: FontWeight.w600),
          ),
          margin: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          duration: Duration(seconds: 2),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          backgroundColor: Colors.black87,
        );
        ScaffoldMessenger.of(context).showSnackBar(snackBar);
        setState(() {
          following.remove(famous_person["uid"]);
        });
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
        margin: EdgeInsets.symmetric(horizontal: 10),
        width: 160,
        height: 160,
        padding: EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.background,
          shape: BoxShape.rectangle,
          borderRadius: BorderRadius.circular(10),
          boxShadow: [
            BoxShadow(
                color: Theme.of(context).colorScheme.tertiary.withOpacity(0.2),
                offset: Offset(0.7, 0.7),
                blurRadius: 2)
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            StoryWidget(
              size: 60,
              first_spacing: 0,
              second_spacing: 0,
              boxDec: famous_person.containsKey("profile")
                  ? customImageDec(famous_person["profile"].toString())
                  : defaultImageDec(),
              spacing_color: Theme.of(context).colorScheme.background,
            ),
            SizedBox(
              height: 5,
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  famous_person["nickname"].toString().length >= 13
                      ? "${famous_person["nickname"].toString().substring(0, 13)}..."
                      : famous_person["nickname"].toString(),
                  style: GoogleFonts.varelaRound(
                      color: Theme.of(context).colorScheme.primary, fontSize: 13),
                  overflow: TextOverflow.ellipsis,
                  softWrap: true,
                  maxLines: 1,
                ),
                SizedBox(
                  width: 5,
                ),
                Visibility(
                  visible: famous_person!["verified"] == true,
                  child: VerifiedIcon(size: 16,)
                ),
              ],
            ),
            SizedBox(height: 7),
            Container(
              height: 27,
              width: double.maxFinite,
              decoration:
                  BoxDecoration(borderRadius: BorderRadius.circular(10)),
              child: ElevatedButton(
                onPressed: () => !following.contains(famous_person["uid"])
                    ? follow()
                    : unfollow(),
                style: ButtonStyle(
                    elevation: MaterialStateProperty.all(0),
                    backgroundColor:
                        MaterialStateProperty.resolveWith((states) {
                      return following.contains(famous_person["uid"])
                          ? Theme.of(context).colorScheme.tertiary.withOpacity(0.3)
                          : Colors.blue.withOpacity(1);
                    }),
                    shape: MaterialStateProperty.all<RoundedRectangleBorder>(
                        RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                            side: const BorderSide(
                                width: 0, style: BorderStyle.none)))),
                child: Text(
                  following.contains(famous_person["uid"])
                      ? "Unfollow"
                      : "Follow",
                  style: GoogleFonts.varelaRound(
                      color: Theme.of(context).colorScheme.primary,
                      fontSize: 13,
                      fontWeight: FontWeight.w500),
                ),
              ),
            )
          ],
        ));
  }
}
