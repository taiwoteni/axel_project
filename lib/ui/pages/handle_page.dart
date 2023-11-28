import 'dart:async';
import 'dart:convert';
import 'dart:developer';
import 'dart:ui';
import 'dart:io' as io;

import 'package:axel_project/ui/custom_widgets/verified_icon.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:gap/gap.dart';

import '../custom_widgets/frosted_glass.dart';

import 'package:axel_project/classes/user.dart';
import '../custom_widgets/heart_animation.dart';
import '../custom_widgets/story_widget.dart';
import 'package:axel_project/main.dart';
import 'package:axel_project/ui/profile_page.dart';
import '../saved_accounts.dart';
import 'package:firebase_auth/firebase_auth.dart' as Fauth;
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
  final Map<dynamic,dynamic>? current_user_map;
  HandlePage({super.key, required this.usermap, this.current_user_map});

  @override
  State<HandlePage> createState() => _HandlePageState();
}

class _HandlePageState extends State<HandlePage> with TickerProviderStateMixin {

  Fauth.FirebaseAuth auth = Fauth.FirebaseAuth.instance;
  DatabaseReference posts_ref = FirebaseDatabase.instance.ref();
  DatabaseReference stories_ref = FirebaseDatabase.instance.ref();
  late StreamSubscription<DatabaseEvent> post_events, handle_user_event, current_user_event, reel_event;
  late TabController tab_controller;
  late SharedPreferences pref;

  GlobalKey key1 = GlobalKey();
  late User current_user, handle_user;

  int followers = 0, following = 0, pages_index = 0;
  double expanded_height = 0, radius = 3;
  bool is_following = false, public_friendship = false, is_animating_follow = false, is_expanded = false;
  String name = "",bio = "Add Bio?";


  var usermap = <dynamic, dynamic>{};
  var me = <dynamic,dynamic>{};
  var followers_list = <Map<dynamic, dynamic>>[];
  var following_list = <Map<dynamic, dynamic>>[];
  var story_list = <Map<dynamic, dynamic>>[];
  var posts_list = <Map<dynamic, dynamic>>[];
  var request_list = <String>[];
  var friends_list = <String>[];
  late var pages = [];
  var popup_list = <Map<dynamic,dynamic>>[
    {"icon": Icons.settings, "title": "Settings"},
    {"icon": Icons.privacy_tip_rounded, "title": "Privacy"},
    {"icon": Icons.verified_outlined, "title": "Request Verify"},
    {"icon": Icons.logout, "title": "Logout"}
  ];




  @override
  void initState() {
    tab_controller = TabController(length: 3, vsync: this);
    initializeUserdata();
    if(widget.current_user_map != null){
      current_user = User.fromJson(widget.current_user_map!);
    }
    usermap = widget.usermap;
    handle_user = User.fromJson(usermap);
    pages = [
      AllPosts(usermap: usermap),
      OnlyReels(usermap: usermap),
      Tagged(usermap: usermap),
    ];
    showStats();

    tab_controller.addListener(() {
      setState(() {});
    });
    WidgetsFlutterBinding.ensureInitialized().addPostFrameCallback((_) {
      expanded_height =
          (key1.currentContext!.findRenderObject() as RenderBox).size.height;
    });
    super.initState();

  }

  @override
  void dispose() {
    reel_event.cancel();
    post_events.cancel();
    handle_user_event.cancel();
    current_user_event.cancel();
    tab_controller.removeListener(() {});
    tab_controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    //first we convert all mentions and hashtags in the user's bio to varying colours
    String _bio = "";
    bool has_story = handle_user.hasStory;
    bool is_me = handle_user.uid == current_user.uid;
    bool has_requested_friend = request_list.contains(current_user.uid);
    bool is_friend = friends_list.contains(current_user.uid) && !has_requested_friend;


    List<String> parts = [];
    List<TextSpan> textSpans = [];
    if (handle_user.hasBio) {
      _bio = handle_user.bio;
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
              style: GoogleFonts.varelaRound(color: Colors.blue));
        } else {
          return TextSpan(
              text: part + ' ',
              style: GoogleFonts.varelaRound(
                  color: Theme.of(context).colorScheme.primary));
        }
      }).toList();
    }
    //Our header widget where the user's profile picture, name, and stats are shown.
    Widget header(){
      return Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: MediaQuery.of(context).size.width,
            padding: const EdgeInsets.only( left: 9, right: 20),
            height: 70,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: Colors.transparent,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                IconButton(
                    onPressed: ()=>Navigator.pop(context),
                    icon: Icon(
                      Icons.arrow_back_rounded,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    iconSize: 25),
                Expanded(child: Container()),
                IconButton(
                    onPressed: (){
                      if(is_me){
                        showBottomBar();
                      }
                      if(has_requested_friend){
                        handle_user.delete_friend_request(current_user: current_user);
                      }
                      if(is_friend){

                      }
                      else{
                        handle_user.send_friend_request(current_user: current_user);
                      }
                    },
                    icon: Icon(
                      is_me? CupertinoIcons.line_horizontal_3: has_requested_friend? Icons.person_add_disabled: is_friend? CupertinoIcons.chat_bubble: Icons.person_add_alt_1,
                      color: Theme.of(context).colorScheme.primary,
                      size: 27,
                    ))
              ],
            ),
          ),
          GestureDetector(
            onTap: (){
              if(has_story){
                //TODO: view_story
              }
              else{
                if(is_me){
                  Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => ProfilePage(usermap: usermap,),
                      ));
                }
                else{
                  setState(()=>is_animating_follow = true);
                  if(handle_user.isFollowing(current_user: current_user)){
                    handle_user.unfollow(current_user: current_user);
                  }
                  else{
                    handle_user.follow(current_user: current_user);
                  }
                }
              }
            },
            onDoubleTap: (){
              if(has_story && !is_me){
                setState(()=>is_animating_follow = true);
                if(handle_user.isFollowing(current_user: current_user)){
                  handle_user.unfollow(current_user: current_user);
                }
                else{
                  handle_user.follow(current_user: current_user);
                }
              }else{
                if(has_story){
                  Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => ProfilePage(usermap: usermap,),
                      ));
                }
              }
            },
            child: HeartAnimation(
              is_animating: is_animating_follow,
              duration: const Duration(milliseconds: 400),
              onEnd: () => setState(()=>is_animating_follow = false),
              child: Stack(
                children: [
                  StoryWidget(
                    margin: EdgeInsets.zero,
                    boxDec: customImageDec(handle_user.profile),
                    spacing_color: Theme.of(context).colorScheme.background,
                    size:has_story? 90 : 85,
                    story_is_seen: false,
                    second_spacing: has_story ? 4 : 0,
                    first_spacing: has_story ? 2 : 0,
                  ),
                  Positioned(
                      bottom: 0,
                      right: 0,
                      child:Container(
                        width: 27,
                        height: 27,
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
                              color:!is_following || is_me?Colors.blue: Colors.purpleAccent
                          ),
                          child: Icon(is_me? Icons.edit:is_following? CupertinoIcons.hand_thumbsup_fill:CupertinoIcons.plus, color: Colors.white, size: 12,),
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
               "@${handle_user.nickname}",
                style: GoogleFonts.varelaRound(
                    fontSize: 16,
                    color: Theme.of(context).colorScheme.primary,
                    fontWeight: FontWeight.w600),
              ),
              Gap(2),
              Visibility(
                  visible: handle_user.isVerified,
                  child: VerifiedIcon(size: 18,)),
            ]
          ),
          Gap(10),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: MediaQuery.of(context).size.width * 0.25),
            child: Visibility(
              visible: handle_user.uid ==  current_user.uid? true : (usermap.containsKey("bio") ? true : false),
              child: GestureDetector(
                onTap: () => !handle_user.hasBio?
                Navigator.of(context).push(MaterialPageRoute(
                    builder: (context) => ProfilePage(usermap: usermap,)))
                    : setState(()=>is_expanded = !is_expanded),
                child: handle_user.hasBio?
                    RichText(
                    maxLines: 10,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    text: TextSpan(
                        style: GoogleFonts.varelaRound(
                          fontSize: 13,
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
          Gap(15),
          Container(
            width: double.maxFinite,
            margin: EdgeInsets.symmetric(horizontal: MediaQuery.of(context).size.width * 0.12),
            height: 60,
            alignment: Alignment.center,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Expanded(
                   child: Column(
                     crossAxisAlignment: CrossAxisAlignment.center,
                     mainAxisAlignment: MainAxisAlignment.center,
                     children: [
                       Text(following_list.length.toString(),
                         style: GoogleFonts.varela(
                           fontSize: 16,
                           fontWeight: FontWeight.w600,
                           color: Theme.of(context).colorScheme.primary
                         ),
                         ),
                       Gap(6),
                       Text("Following",
                         style: GoogleFonts.varela(
                             fontSize: 11,
                             fontWeight: FontWeight.w500,
                             color: Theme.of(context).colorScheme.primary
                         ),
                       ),

                     ],
                     )
               ),
                Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(followers_list.length.toString(),
                          style: GoogleFonts.varela(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: Theme.of(context).colorScheme.primary
                          ),
                        ),
                        Gap(6),
                        Text("Followers",
                          style: GoogleFonts.varela(
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                              color: Theme.of(context).colorScheme.primary
                          ),
                        ),

                      ],
                    )
                ),
                Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(posts_list.length.toString(),
                          style: GoogleFonts.varela(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: Theme.of(context).colorScheme.primary
                          ),
                        ),
                        Gap(6),
                        Text("Posts",
                          style: GoogleFonts.varela(
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                              color: Theme.of(context).colorScheme.primary
                          ),
                        ),

                      ],
                    )
                )
              ],
            ),
          ),
          Gap(20),
          /**Button Container**/
        ],
      );
    }

    return Padding(
      padding: EdgeInsets.only(top: MediaQuery.of(context).padding.top),
      child: Scaffold(
          backgroundColor: Theme.of(context).colorScheme.background,
          body: NestedScrollView(
            physics: NeverScrollableScrollPhysics(),
              headerSliverBuilder: (context, innerBoxIsScrolled) {
                return [
                  SliverOverlapAbsorber(
                    handle: NestedScrollView.sliverOverlapAbsorberHandleFor(context),
                    sliver: SliverAppBar(
                      leading: null,
                      automaticallyImplyLeading: false,
                      backgroundColor:  Theme.of(context).colorScheme.background,
                      elevation: 0,
                      iconTheme: null,
                      expandedHeight: expanded_height,
                      flexibleSpace: FlexibleSpaceBar(
                        background: Column(
                          children: [
                            Container(
                              key: key1,
                              color: Theme.of(context).colorScheme.background,
                              child: header(),
                            )
                          ],
                        ),
                      ),
                    ),

                  ),
                  SliverPersistentHeader(
                    delegate: TabDelegate(TabBar(
                      controller: tab_controller,
                      tabs: [
                        Tab(
                          icon: Icon(
                            tab_controller.index == 0
                                ? CupertinoIcons.square_split_2x2_fill
                                : CupertinoIcons.square_split_2x2,
                            color: tab_controller.index == 0
                                ? Theme.of(context).colorScheme.primary
                                : Theme.of(context).colorScheme.secondary,
                          ),
                        ),
                        Tab(
                          icon: Icon(
                            tab_controller.index == 1
                                ? CupertinoIcons.play_arrow_solid
                                : CupertinoIcons.play_arrow,
                            color: tab_controller.index == 1
                                ? Theme.of(context).colorScheme.primary
                                : Theme.of(context).colorScheme.secondary,
                          ),
                        ),
                        Tab(
                          icon: Icon(
                            CupertinoIcons.at,
                            color: tab_controller.index == 2
                                ? Theme.of(context).colorScheme.primary
                                : Theme.of(context).colorScheme.secondary,
                          ),
                        ),
                      ],
                      onTap: (value) => setState(()=>pages_index = value),
                      indicatorColor: Theme.of(context).colorScheme.primary,
                      indicatorSize: TabBarIndicatorSize.label,
                    )),
                    pinned: true,
                  )

            ];
          },
              body: Builder(builder: (context) {
                return CustomScrollView(
                  slivers: [
                    SliverOverlapInjector(handle: NestedScrollView.sliverOverlapAbsorberHandleFor(context)),
                    SliverFillRemaining(
                      child: pages[pages_index],
                    )
                  ],
                );
              },))
      ),
    );
  }


  void initializeUserdata() async {
    final SharedPreferences user_store = await SharedPreferences.getInstance();
    String gsonString = user_store.getString("userdata").toString();
    current_user = User.fromJsonString(gsonString);
    me = jsonDecode(gsonString);
  }
  Future<void> showStats() async {
    var posts_ref = FirebaseDatabase.instance.ref().child("handles").child("posts").child(handle_user.uid.toString());
    var reels_ref = FirebaseDatabase.instance.ref().child("handles").child("reels").child(handle_user.uid.toString());
    var handle_user_ref = FirebaseDatabase.instance.ref().child("users").child(handle_user.uid.toString());
    var current_user_ref = FirebaseDatabase.instance.ref().child("users").child(current_user.uid.toString());
    var request_ref = FirebaseDatabase.instance.ref().child("requests").child(widget.usermap["uid"].toString());
    var friends_ref = handle_user_ref.child("friends");

    var _reels_list = <Map<dynamic,dynamic>>[];
    var _posts_list = <Map<dynamic,dynamic>>[];


    //to check friend requests and friend's list update:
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

    //to update user stats when followed or follows someone:
    handle_user_event = handle_user_ref.onValue.listen((event) {
      DataSnapshot snap_child = event.snapshot;
      var users_map = snap_child.value as Map<dynamic,dynamic>;
      setState(() {
        public_friendship = (snap_child.child("public_friendship").value) != false;
        handle_user = User.fromJson(users_map);
        followers_list = handle_user.followers();
        following_list = handle_user.followings();
      });
    });
    current_user_event = current_user_ref.onValue.listen((event) {
      DataSnapshot snap_child = event.snapshot;
      var users_map = snap_child.value as Map<dynamic,dynamic>;
      setState(() {
        current_user = User.fromJson(users_map);
      });
    });

    post_events = posts_ref.onValue.listen((value) {
      _posts_list = [];
      for (final child in value.snapshot.children) {
        var post = child.value as Map<dynamic,dynamic>;
        if (post.containsKey("likes")) {
          post.remove("likes");
        }
        if (post.containsKey("comments")) {
          post.remove("comments");
        }
        _posts_list.add(post);
      }
      setState(() {
        posts_list = [..._posts_list, ..._reels_list];
      });
    });
    reel_event = reels_ref.onValue.listen((value) {
      _reels_list = [];
      for (final child in value.snapshot.children) {
        var reel = child.value as Map<dynamic,dynamic>;
        if (reel.containsKey("likes")) {
          reel.remove("likes");
        }
        if (reel.containsKey("comments")) {
          reel.remove("comments");
        }
        _reels_list.add(reel);
      }
      setState(() {
        posts_list = [..._posts_list, ..._reels_list];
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

class TabDelegate extends SliverPersistentHeaderDelegate {
  final TabBar tabBar;
  TabDelegate(this.tabBar);
  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
// TODO: implement build
    return Container(color:Theme.of(context).colorScheme.background, child: tabBar);
  }

  @override
  double get maxExtent => tabBar.preferredSize.height;

  @override
  double get minExtent => tabBar.preferredSize.height;

  @override
  bool shouldRebuild(covariant SliverPersistentHeaderDelegate oldDelegate) {
    return false;
  }
}

//   Future<void> toggle_follow() async {
// //Note in this case that usermap is Map<dynamic,dynamic> of the followee while me is Map<dynamic,dynamic> of the peron who is about to follow someon
//     if (!is_following) {
//       DatabaseReference followers_ref = FirebaseDatabase.instance
//           .ref()
//           .child("users")
//           .child(usermap["uid"].toString())
//           .child("followers")
//           .child(me["uid"].toString());
//       var map = {
//         "uid": me["uid"].toString(),
//         "name": me["nickname"].toString(),
//       };
//       me.containsKey("profile")
//           ? map["profile"] = me["profile"].toString()
//           : null;
//       me.containsKey("verified")
//           ? map["verified"] = me["verified"].toString()
//           : null;
//       followers_ref.set(map);
//       DatabaseReference following_ref = FirebaseDatabase.instance
//           .ref()
//           .child("users")
//           .child(me["uid"].toString())
//           .child("following")
//           .child(usermap["uid"].toString());
//       var _map = {
//         "uid": usermap["uid"].toString(),
//         "name": usermap["nickname"].toString(),
//       };
//       usermap.containsKey("profile")
//           ? _map["profile"] = usermap["profile"].toString()
//           : null;
//       usermap.containsKey("verified")
//           ? _map["verified"] = usermap["verified"].toString()
//           : null;
//       following_ref.set(_map).whenComplete(() {
//         user_event.resume();
//       });
//     }
//     else{
//       DatabaseReference followers_ref = FirebaseDatabase.instance
//           .ref()
//           .child("users")
//           .child(usermap["uid"].toString())
//           .child("followers")
//           .child(me["uid"].toString());
//       followers_ref.remove();
//       DatabaseReference following_ref = FirebaseDatabase.instance
//           .ref()
//           .child("users")
//           .child(me["uid"].toString())
//           .child("following")
//           .child(usermap["uid"].toString());
//       following_ref.remove().whenComplete(() {
//         user_event.resume();
//       });
//     }
//   }

