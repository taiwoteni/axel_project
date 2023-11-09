import 'dart:async';
import 'dart:convert';
import 'dart:developer';

import 'pages/camera_post.dart';
import 'pages/chat_page.dart';
import 'pages/handle_page.dart';
import 'pages/home_page.dart';
import 'pages/notifications_page.dart';
import 'pages/reels_page.dart';
import 'pages/search_page.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:visibility_detector/visibility_detector.dart';

class Root extends StatefulWidget {
  const Root({super.key});

  @override
  State<Root> createState() => _RootState();
}

class _RootState extends State<Root> {
  int page_index = 0;
  Map<dynamic, dynamic> usermap = {};
  double def_icon_size = 25;
  var pages;

  Future<void> initializeUserdata() async {
    final SharedPreferences user_store = await SharedPreferences.getInstance();
    String gsonString = user_store.getString("userdata").toString();
    usermap = json.decode(gsonString);
    pages = <Map<dynamic,dynamic>>[
      {
        "page":HomePage(usermap: usermap),
        "label":"Home",
        "selected_icon":CupertinoIcons.house_fill,
        "unselected_icon":CupertinoIcons.house,
      },
      {
        "page":ChatPage(),
        "label":"Chats",
        "selected_icon":CupertinoIcons.chat_bubble_text_fill,
        "unselected_icon":CupertinoIcons.chat_bubble_text,
      },
      {
        "page":CameraPost(),
        "label":"Post",
        "selected_icon":CupertinoIcons.plus_app_fill,
        "unselected_icon":CupertinoIcons.plus_app,
      },
      {
        "page":SearchPage(),

        "label":"Search",
        "selected_icon":CupertinoIcons.search_circle_fill,
        "unselected_icon":CupertinoIcons.search_circle,
      },
      {
        "page":ReelsPage(),
        "label":"Reels",
        "selected_icon":CupertinoIcons.play_fill,
        "unselected_icon":CupertinoIcons.play,
      },
    ];
    setState(() {});
  }
  @override
  void initState() {
    initializeUserdata();
    super.initState();
  }

  @override
  void dispose() {
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    Color icon_color = Theme.of(context).colorScheme.primary;
    Color tab_color = Theme.of(context).colorScheme.background;

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.background,
      body: Column(
        children: [
          Expanded(
            child: Container(
              width: double.maxFinite,
              height: double.maxFinite,
              child: pages[page_index]["page"],
            ),
          ),
          Container(
            padding: const EdgeInsets.all(5),
            child: BottomNavigationBar(
                iconSize: def_icon_size,
                currentIndex: page_index,
                onTap: (value) => setState(()=>page_index = value),
                backgroundColor: Colors.transparent,
                type: BottomNavigationBarType.fixed,
                elevation: 0,
                showSelectedLabels: false,
                showUnselectedLabels: false,
                fixedColor: Colors.transparent,
                items: [
                  ...List.generate(pages.length, (index) =>
                      BottomNavigationBarItem(icon: Icon(
                        page_index==index? pages[index]["selected_icon"]: pages[index]["unselected_icon"],
                        color: page_index==index? Colors.blue:icon_color,
                        size: def_icon_size,
                      ), label: pages[index]["label"].toString())
                  )]),
          )
        ],
      ),


    );
  }
}
