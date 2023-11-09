import 'dart:async';
import 'dart:convert';
import 'dart:developer';
import 'dart:ui';
import 'dart:io' as io;

import 'package:flutter_cache_manager/flutter_cache_manager.dart';

import '../custom_widgets/frosted_glass.dart';
import '../custom_widgets/story_widget.dart';
import 'package:axel_project/main.dart';
import 'package:axel_project/ui/profile_page.dart';
import '../saved_accounts.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:axel_project/classes/player.dart';
import '../custom_widgets/image_decorations.dart';
import '../handle_pages/all.dart';
import '../handle_pages/only_posts.dart';
import '../handle_pages/only_reels.dart';
import '../handle_pages/tagges.dart';

class HandlePage extends StatefulWidget {
  final Map<dynamic, dynamic> usermap;
  HandlePage({super.key, required this.usermap});

  @override
  State<HandlePage> createState() => _HandlePageState();
}

class _HandlePageState extends State<HandlePage> with TickerProviderStateMixin {

  FirebaseAuth auth = FirebaseAuth.instance;
  DatabaseReference posts_ref = FirebaseDatabase.instance.ref();
  DatabaseReference stories_ref = FirebaseDatabase.instance.ref();
  late StreamSubscription<DatabaseEvent> post_events, user_event;
  late TabController tab_controller;
  late SharedPreferences pref;

  GlobalKey key1 = GlobalKey();

  int followers = 0, following = 0;
  int pages_index = 0;
  double expanded_height = 0;
  double radius = 3;
  bool _followiNG = false;
  String name = "";
  String bio = "Add Bio?";
  bool public_friendship = false;

  var usermap = <dynamic, dynamic>{};
  var me = <dynamic,dynamic>{};
  var followers_list = <Map<dynamic, dynamic>>[];
  var following_list = <Map<dynamic, dynamic>>[];
  late var story_list = <Map<dynamic, dynamic>>[];
  late var posts_list = <Map<dynamic, dynamic>>[];
  late var request_list = <String>[];
  late var friends_list = <String>[];
  var popup_list = <Map<dynamic,dynamic>>[
    {"icon": Icons.settings, "title": "Settings"},
    {"icon": Icons.privacy_tip_rounded, "title": "Privacy"},
    {"icon": Icons.verified_outlined, "title": "Request Verify"},
    {"icon": Icons.logout, "title": "Logout"}
  ];



  void initializeUserdata() async {
    final SharedPreferences user_store = await SharedPreferences.getInstance();
    String gsonString = user_store.getString("userdata").toString();
    me = json.decode(gsonString);
  }

  @override
  void initState() {
    tab_controller = TabController(length: 3, vsync: this);
    initializeUserdata();
    usermap = widget.usermap;
    showStats();
    tab_controller.addListener(() {
      setState(() {});
    });
    WidgetsFlutterBinding.ensureInitialized().addPostFrameCallback((_) {
      expanded_height =
          (key1.currentContext!.findRenderObject() as RenderBox).size.height;
    });
    super.initState();
    SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle.light.copyWith(
        systemNavigationBarIconBrightness: Brightness.dark,
        systemNavigationBarColor: Colors.white,
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light));
  }

  @override
  void dispose() {
    post_events.cancel();
    user_event.cancel();
    tab_controller.removeListener(() {});
    tab_controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    //first we convert all mentions and hashtags in the user's bio to varying colours
    String _bio = "";
    bool has_requested_friend = request_list.contains(me["uid"].toString());
    bool is_friend = friends_list.contains(me["uid"].toString()) && !has_requested_friend;
    log("is requested is: " + has_requested_friend.toString());
    log("is friend: " + is_friend.toString());

    List<String> parts = [];
    List<TextSpan> textSpans = [];
    if (usermap.containsKey("bio")) {
      _bio = usermap["bio"].toString();
      RegExp mentionRegex = RegExp(r'@([a-zA-Z_]+)');
      RegExp hashRegex = RegExp(r'#([a-zA-Z_]+)');
      RegExp linkRegex = RegExp(r'https?:\/\/\S+');
// Split the caption into parts based on mentions and hashtags:
      parts = _bio.split(' ');
// Create a list of TextSpan widgets with appropriate styles:
      textSpans = parts.map<TextSpan>((part) {
        if (mentionRegex.hasMatch(part) ||
            hashRegex.hasMatch(part) ||
            linkRegex.hasMatch(part)) {
          return TextSpan(
              text: part + ' ',
              style: GoogleFonts.varelaRound(color: Colors.white70));
        } else {
          return TextSpan(
              text: part + ' ',
              style: GoogleFonts.varelaRound(
                  color: Colors.white.withOpacity(0.95)));
        }
      }).toList();
    }
    // Done...


//Our custom box decorations:
    BoxDecoration _customImageDec() {
      return BoxDecoration(
          shape: BoxShape.rectangle,
          image: DecorationImage(
            image: NetworkImage(usermap['profile'].toString()),
            fit: BoxFit.cover,
          ));
    }

    BoxDecoration _defaultImageDec() {
      return const BoxDecoration(
          shape: BoxShape.rectangle, gradient: LinearGradient(colors: [Colors.blueAccent, Colors.purpleAccent], begin: Alignment.topLeft, end: Alignment.bottomRight));
    }

    Future<BoxDecoration> load_cache_image(String url)async {
      io.File cached_image = await DefaultCacheManager().getSingleFile(url);
      return BoxDecoration(
          shape: BoxShape.rectangle,
          image: DecorationImage(image: FileImage(
            cached_image,
          ),
          fit: BoxFit.cover),
      );
    }

//Our header widget where the user's profile picture, name, and stats are shown.
    Widget header = Stack(
      children: [
        usermap.containsKey("profile")? FutureBuilder(
          future: load_cache_image(usermap["profile"].toString()),
          builder: (context, snapshot){
          if(snapshot.hasData){
            return Container(
              width: double.maxFinite,
              height: expanded_height + 50,
              decoration: snapshot.requireData,
            );
          }
          else{
            return Container(
              width: double.maxFinite,
              height: expanded_height + 50,
              decoration: BoxDecoration(color: Colors.black),
            );
          }
        },):
        Container(
          width: double.maxFinite,
          height: expanded_height + 50,
          decoration: _defaultImageDec(),
        ),
        BackdropFilter(
          filter: ImageFilter.blur(sigmaY: 5, sigmaX: 5),
          child: Container(
            width: double.maxFinite,
            height: expanded_height + 50,
            color: Colors.black.withOpacity(0.15),
          ),
        ),
        Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: MediaQuery.of(context).size.width,
              padding: const EdgeInsets.only(top: 60, left: 9, right: 20),
              height: 85,
              alignment: Alignment.bottomCenter,
              decoration: const BoxDecoration(
                color: Colors.transparent,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  IconButton(
                      onPressed: ()=>Navigator.pop(context),
                      icon: const Icon(
                        Icons.arrow_back_rounded,
                        color: Colors.white,
                      ),
                      iconSize: 30),
                  Expanded(child: Container()),
                  Visibility(
                    visible: usermap["uid"].toString() ==
                        FirebaseAuth.instance.currentUser!.uid,
                    child: IconButton(
                        onPressed: () => showBottomBar(),
                        icon: Icon(
                          Icons.menu_rounded,
                          color: Colors.white,
                          size: 27,
                        )),
                  ),
                ],
              ),
            ),
            const SizedBox(
              height: 20,
            ),
            StoryWidget(
              boxDec: usermap.containsKey("profile")
                  ? customImageDec(usermap['profile'].toString())
                  : defaultImageDec(),
              spacing_color: Colors.black,
              size: usermap.containsKey("story") ? 90 : 85,
              story_is_seen: false,
              second_spacing: usermap.containsKey("story") ? 4 : 0,
              first_spacing: usermap.containsKey("story") ? 2 : 0,
            ),
            SizedBox(
              height: 10,
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  usermap["nickname"].toString(),
                  style: GoogleFonts.varelaRound(
                      fontSize: 14,
                      color: Colors.white,
                      fontWeight: FontWeight.w600),
                ),
                const SizedBox(
                  width: 4,
                ),
                Visibility(
                    visible: usermap!["verified"] == true,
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
                    )),
              ],
            ),
            SizedBox(
              height: 10,
            ),
            Padding(
              padding: EdgeInsets.symmetric(
                  horizontal: MediaQuery.of(context).size.width * 0.25),
              child: Visibility(
                visible: usermap["uid"].toString() ==
                        FirebaseAuth.instance.currentUser!.uid
                    ? true
                    : (usermap.containsKey("bio") ? true : false),
                child: GestureDetector(
                  onTap: () => !usermap.containsKey("bio")
                      ? Navigator.of(context).push(MaterialPageRoute(
                          builder: (context) => ProfilePage()))
                      : null,
                  child: usermap.containsKey("bio")
                      ? RichText(
                          maxLines: 5,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          text: TextSpan(
                              style: GoogleFonts.varelaRound(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                              children: textSpans))
                      : Text(
                          "Add a bio + ",
                          style: GoogleFonts.varelaRound(
                            fontSize: 12,
                            color: Colors.blue,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                ),
              ),
            ),
            SizedBox(
              height: 15,
            ),
            Container(
              constraints: BoxConstraints(maxHeight: 80),
              alignment: Alignment.center,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 70,
                    margin: EdgeInsets.only(right: 10),
                    padding: EdgeInsets.all(5),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Text(
                          followers.toString(),
                          style: GoogleFonts.varelaRound(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: Colors.white),
                          textAlign: TextAlign.center,
                        ),
                        SizedBox(
                          height: 4,
                        ),
                        Text(
                          "Followers",
                          style: GoogleFonts.varelaRound(
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                              color: Colors.white),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    width: 70,
                    margin: EdgeInsets.symmetric(horizontal: 10),
                    padding: EdgeInsets.all(5),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Text(
                          following.toString(),
                          style: GoogleFonts.varelaRound(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: Colors.white),
                          textAlign: TextAlign.center,
                        ),
                        SizedBox(
                          height: 4,
                        ),
                        Text(
                          "Following",
                          style: GoogleFonts.varelaRound(
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                              color: Colors.white),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    width: 70,
                    margin: EdgeInsets.only(left: 10),
                    padding: EdgeInsets.all(5),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Text(
                          posts_list.length.toString(),
                          style: GoogleFonts.varelaRound(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: Colors.white),
                          textAlign: TextAlign.center,
                        ),
                        SizedBox(
                          height: 4,
                        ),
                        Text(
                          "Posts",
                          style: GoogleFonts.varelaRound(
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                              color: Colors.white),
                        ),
                      ],
                    ),
                  )
                ],
              ),
            ),
            Row(
              children: [
                Visibility(
                  visible: me["uid"].toString() == usermap["uid"].toString(),
                  child: Expanded(
                    child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 30),
                        child: GestureDetector(
                          onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => ProfilePage(),
                              )),
                          child: FrostedGlass(
                            child: Text(
                              "Edit Profile",
                              style: GoogleFonts.varelaRound(
                                  color: Colors.white,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600),
                            ),
                            colors: [
                              Colors.blue.withOpacity(0.45),
                              Colors.blue.withOpacity(0.55)
                            ],
                            width: double.maxFinite,
                            height: 40,
                          ),
                        )),
                  ),
                ),
                Visibility(
                  visible: me["uid"].toString() != usermap["uid"].toString(),
                  child: Expanded(
                    child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 15),
                        child: GestureDetector(
                          onTap: () => _followiNG ? unfollow() : follow(),
                          child: FrostedGlass(
                            child: Text(
                              _followiNG ? "Unfollow" : "Follow",
                              style: GoogleFonts.varelaRound(
                                  color: Colors.white,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600),
                            ),
                            colors: _followiNG
                                ? [
                                    Colors.white.withOpacity(0.25),
                                    Colors.white.withOpacity(0.55)
                                  ]
                                : [
                                    Colors.blue.withOpacity(0.45),
                                    Colors.blue.withOpacity(0.55)
                                  ],
                            width: double.maxFinite,
                            height: 40,
                          ),
                        )),
                  ),
                ),
                Visibility(
                  visible: me["uid"].toString() != usermap["uid"].toString() && public_friendship && !is_friend,
                  child: Expanded(
                    child: Padding(
                        padding: EdgeInsets.symmetric(horizontal: 15),
                        child: GestureDetector(
                          onTap: () => has_requested_friend? delete_request(): request_friend(),
                          child: FrostedGlass(
                            child: Text(
                              has_requested_friend?"Request Sent":"Add friend",
                              style: GoogleFonts.varelaRound(
                                  color: Colors.white,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600),
                            ),
                            colors: has_requested_friend? [
                              Colors.white.withOpacity(0.25),
                              Colors.white.withOpacity(0.55)
                            ]: [
                              Colors.purpleAccent.withOpacity(0.45),
                              Colors.purpleAccent.withOpacity(0.55)
                            ],
                            width: double.maxFinite,
                            height: 40,
                          ),
                        )),
                  ),
                ),

              ],
            ),
            /**Button Container**/
          ],
        ),
      ],
    );

    return Scaffold(
        backgroundColor: Theme.of(context).colorScheme.background,
        body: NestedScrollView(
          physics: NeverScrollableScrollPhysics(),
          headerSliverBuilder: (context, innerBoxIsScrolled) {
            return [
              SliverAppBar(
                leading: null,
                automaticallyImplyLeading: false,
                backgroundColor: Colors.transparent,
                elevation: 0,
                iconTheme: null,
                expandedHeight: expanded_height + 50,
                flexibleSpace: FlexibleSpaceBar(
                  background: Column(
                    children: [
                      Container(
                        key: key1,
                        color: Colors.transparent,
                        child: header,
                      )
                    ],
                  ),
                ),
                bottom: PreferredSize(
                    child: Container(
                      color: Colors.transparent,
                      child: Container(
                        padding: EdgeInsets.only(top: 12),
                        decoration: BoxDecoration(
                            color:Theme.of(context).colorScheme.background,
                            borderRadius: BorderRadius.vertical(
                                top: Radius.circular(30))),
                        child: TabBar(
                          controller: tab_controller,
                          tabs: [
                            Tab(
                              icon: Icon(
                                tab_controller.index == 0
                                    ? CupertinoIcons.photo_fill
                                    : CupertinoIcons.photo,
                                color: tab_controller.index == 0
                                    ? Colors.blue
                                    : Theme.of(context).colorScheme.primary,
                              ),
                            ),
                            Tab(
                              icon: Icon(
                                tab_controller.index == 1
                                    ? CupertinoIcons.square_list_fill
                                    : CupertinoIcons.square_list,
                                color: tab_controller.index == 1
                                    ? Colors.blue
                                    : Theme.of(context).colorScheme.primary,
                              ),
                            ),
                            Tab(
                              icon: Icon(
                                CupertinoIcons.memories,
                                color: tab_controller.index == 2
                                    ? Colors.blue
                                    : Theme.of(context).colorScheme.primary,
                              ),
                            ),
                          ],
                          indicatorColor: Colors.transparent,
                        ),
                      ),
                    ),
                    preferredSize: Size(double.maxFinite, 50)),
              ),
            ];
          },
          body: MediaQuery.removePadding(
            context: context,
            removeTop: true,
            child: TabBarView(
              controller: tab_controller,
              children: [
                AllPosts(
                  usermap: usermap,
                ),
                OnlyPosts(
                  usermap: usermap,
                ),
                OnlyReels(
                  usermap: usermap,
                ),
              ],
            ),
          ),
        ));
  }

  Future<void> follow() async {
//Note in this case that usermap is Map<dynamic,dynamic> of the followee while me is Map<dynamic,dynamic> of the peron who is about to follow someon
    if (!_followiNG) {
      DatabaseReference followers_ref = FirebaseDatabase.instance
          .ref()
          .child("users")
          .child(usermap["uid"].toString())
          .child("followers")
          .child(me["uid"].toString());
      var map = {
        "uid": me["uid"].toString(),
        "name": me["nickname"].toString(),
      };
      me.containsKey("profile")
          ? map["profile"] = me["profile"].toString()
          : null;
      me.containsKey("verified")
          ? map["verified"] = me["verified"].toString()
          : null;
      followers_ref.set(map);
      DatabaseReference following_ref = FirebaseDatabase.instance
          .ref()
          .child("users")
          .child(me["uid"].toString())
          .child("following")
          .child(usermap["uid"].toString());
      var _map = {
        "uid": usermap["uid"].toString(),
        "name": usermap["nickname"].toString(),
      };
      usermap.containsKey("profile")
          ? _map["profile"] = usermap["profile"].toString()
          : null;
      usermap.containsKey("verified")
          ? _map["verified"] = usermap["verified"].toString()
          : null;
      following_ref.set(_map).whenComplete(() {
        SnackBar snackBar = SnackBar(
          behavior: SnackBarBehavior.floating,
          elevation: 0,
          content: Text(
            "Followed ${usermap["nickname"].toString()} 👍",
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
        user_event.resume();
      });
    }
  }
  Future<void> request_friend() async{
    DatabaseReference request_ref = FirebaseDatabase.instance.ref().child("requests").child(widget.usermap["uid"].toString());

    var map = <dynamic, dynamic>{
      "name":me["nickname"].toString(),
      "uid":me["uid"].toString(),
      "time":DateTime.now().toString()
    };
    if(me.containsKey("profile")){
      map["profile"] = me["profile"].toString();
    }
    if(me.containsKey("verified")){
      map["verified"] = me["verified"];
    }

    request_ref.child(me["uid"].toString()).set(map).whenComplete((){
      SnackBar snackBar = SnackBar(
        behavior: SnackBarBehavior.floating,
        elevation: 0,
        content: Text(
          "Requested ${usermap["nickname"].toString()} 👍",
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
      request_ref.once(DatabaseEventType.value).then((value){
        DataSnapshot snapshot = value.snapshot;
        var _requests = <String>[];
        for(final request_snap in snapshot.children){
          _requests.add(request_snap.key.toString());
        }
        print(_requests.toString());
        setState(() {
          request_list = _requests;
        });
      });

    });

  }
  Future<void> delete_request() async{
    DatabaseReference request_ref = FirebaseDatabase.instance.ref().child("requests").child(widget.usermap["uid"].toString());

    request_ref.child(me["uid"].toString()).remove().whenComplete(() {
      request_ref.once(DatabaseEventType.value).then((value){
        DataSnapshot snapshot = value.snapshot;
        var _requests = <String>[];
        for(final request_snap in snapshot.children){
          _requests.add(request_snap.key.toString());
        }
        setState(() {
          request_list = _requests;
        });
      });
    });
  }

  Future<void> unfollow() async {
    if (_followiNG) {
      DatabaseReference followers_ref = FirebaseDatabase.instance
          .ref()
          .child("users")
          .child(usermap["uid"].toString())
          .child("followers")
          .child(me["uid"].toString());
      followers_ref.remove();
      DatabaseReference following_ref = FirebaseDatabase.instance
          .ref()
          .child("users")
          .child(me["uid"].toString())
          .child("following")
          .child(usermap["uid"].toString());
      following_ref.remove().whenComplete(() {
        SnackBar snackBar = SnackBar(
          behavior: SnackBarBehavior.floating,
          elevation: 0,
          content: Text(
            "Unfollowed ${usermap["nickname"].toString()} 😰😭",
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
        user_event.resume();
      });
    }
  }

  Future<void> showStats() async {
    DatabaseReference posts_ref = FirebaseDatabase.instance.ref().child("handles").child("posts");
    DatabaseReference user_ref = FirebaseDatabase.instance.ref().child("users").child(widget.usermap["uid"].toString());
    DatabaseReference request_ref = FirebaseDatabase.instance.ref().child("requests").child(widget.usermap["uid"].toString());
    DatabaseReference friends_ref = user_ref.child("friends");



    friends_ref.once(DatabaseEventType.value).then((value){
      DataSnapshot snapshot = value.snapshot;
      var _friends = <String>[];
      for(final friend_snap in snapshot.children){
        _friends.add(friend_snap.key.toString());
      }
      setState(() {
        friends_list = _friends;
      });
    });
    request_ref.once(DatabaseEventType.value).then((value){
      DataSnapshot snapshot = value.snapshot;
      var _requests = <String>[];
      for(final request_snap in snapshot.children){
        _requests.add(request_snap.key.toString());
      }
      setState(() {
        request_list = _requests;
      });
    });

    user_event = user_ref.onValue.listen((event) {
      setState(() {
        _followiNG = false;
      });
      DataSnapshot snap_child = event.snapshot;
      DataSnapshot followers_snap = snap_child.child("followers");
      DataSnapshot following_snap = snap_child.child("following");
      setState(() {
        followers = snap_child.child("followers").children.length;
        following = snap_child.child("following").children.length;
      });

      setState(() {
        public_friendship = (snap_child.child("public_friendship").value) != false;
      });

      //to know if the viewer  is following the account
      for (final _f in event.snapshot.child("followers").children) {
        if (_f.key == me["uid"].toString()) {
          setState(() {
            _followiNG = true;
          });
        }
      }

      final Map<dynamic, dynamic> _user = snap_child.value as Map<dynamic, dynamic>;
      var keys = <String>[];
      _user.forEach((key, value) {
        if (key == "followers" ||
            key == "following" ||
            key == "friends" ||
            key == "story") {
          keys.add(key);
        }
      });
      for (var key in keys) {
        _user.remove(key);
      }
      setState(() {
        usermap = _user;
      });
    });
    post_events = posts_ref.onValue.listen((value) {
      List<Map<dynamic, dynamic>> post_list = [];
      for (final child in value.snapshot.children) {
        if (child.key == usermap["uid"].toString()) {
          Map<dynamic, dynamic> source_map =
              child.value as Map<dynamic, dynamic>;
          source_map.forEach((key, value) {
            Map<dynamic, dynamic> post = value;
            if (post.containsKey("likes")) {
              post.remove("likes");
            }
            if (post.containsKey("comments")) {
              post.remove("comments");
            }
            post_list.add(post);
          });
        }
      }
      setState(() {
        posts_list = post_list;
      });
    });
  }

  Future<void> logout() async {
    final SharedPreferences user_store = await SharedPreferences.getInstance();
    await auth.signOut().whenComplete(() {
      user_store.remove("userdata");
      if (user_store.containsKey("saved_users")) {
        List saved_users = [];
        saved_users =
            json.decode(user_store.getString("saved_users").toString());
        if (saved_users.length > 0) {
          Navigator.of(context).pushAndRemoveUntil(
            MaterialPageRoute(builder: (context) => SavedAccounts()),
            (route) => false,
          );
        } else {
          Navigator.of(context).pushAndRemoveUntil(
            MaterialPageRoute(builder: (context) => FirstPage()),
            (route) => false,
          );
        }
      } else {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (context) => FirstPage()),
          (route) => false,
        );
      }
    });
  }

  void showBottomBar() {
    showModalBottomSheet(
        context: context,
        enableDrag: true,
        isDismissible: false,
        isScrollControlled: true,
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(30))),
        builder: (context) => SingleChildScrollView(
            scrollDirection: Axis.vertical,
            padding: EdgeInsets.symmetric(horizontal: 15),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Align(
                  alignment: Alignment.center,
                  child: Container(
                    margin: EdgeInsets.only(top: 20, bottom: 20),
                    width: 85,
                    height: 08,
                    decoration: BoxDecoration(
                        color: Colors.grey.shade400.withOpacity(0.6),
                        borderRadius: BorderRadius.circular(10)),
                  ),
                ),
                Text(
                  "Menu",
                  style: GoogleFonts.varelaRound(
                      color: Colors.black,
                      fontSize: 17,
                      fontWeight: FontWeight.w700),
                ),
                SizedBox(
                  height: 13,
                ),
                Divider(),
                ListView.separated(
                  physics: NeverScrollableScrollPhysics(),
                    shrinkWrap: true,
                    itemBuilder: (context, index) => ListTile(
                  horizontalTitleGap: 0,
                  onTap: () {
                    if (popup_list[index]["title"]
                        .toString()
                        .toLowerCase() ==
                        "logout") {
                      logout();
                    }
                  },
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    popup_list[index]["icon"],
                    color: Colors.black,
                    size: 30,
                  ),
                  title: Text(popup_list[index]["title"].toString()),
                  titleTextStyle: GoogleFonts.varelaRound(
                      color: Colors.black,
                      fontSize: 15,
                      fontWeight: FontWeight.w600),
                ),
                    separatorBuilder: (context, index) => Divider(height: 1,),
                    itemCount: popup_list.length),
                SizedBox(
                  height: 30,
                ),
              ],
            )));
  }
}

class MyDelegate extends SliverPersistentHeaderDelegate {
  TabBar tabBar;
  MyDelegate(this.tabBar);
  @override
  Widget build(
      BuildContext context, double shrinkOffset, bool overlapsContent) {
// TODO: implement build
    return Container(
      color: Colors.blue.shade50,
      child: Container(
        padding: EdgeInsets.only(top: 12),
        decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.background,
            borderRadius: BorderRadius.vertical(top: Radius.circular(30))),
        child: tabBar,
      ),
    );
  }

  @override
  double get maxExtent => tabBar.preferredSize.height + 13;

  @override
  double get minExtent => tabBar.preferredSize.height + 13;

  @override
  bool shouldRebuild(covariant SliverPersistentHeaderDelegate oldDelegate) {
    return true;
  }
}

class CircleDecoration extends Decoration {
  final double radius;
  CircleDecoration({required this.radius});
  @override
  BoxPainter createBoxPainter([VoidCallback? onChanged]) {
    return new box_painter(radius: radius);
  }
}

class box_painter extends BoxPainter {
  double radius;
  box_painter({required this.radius});

  @override
  void paint(Canvas canvas, Offset offset, ImageConfiguration configuration) {
    Paint p = Paint();
    p.color = Colors.blue;
    p.isAntiAlias = true;
    Offset _offset = Offset(configuration.size!.width / 2 + radius / 2,
        configuration.size!.height - radius * 2);
    return canvas.drawCircle(_offset, radius, p);
  }
}
