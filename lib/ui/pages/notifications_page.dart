import 'dart:convert';
import 'dart:developer';

import '../custom_widgets/header_text.dart';
import '../custom_widgets/image_decorations.dart';
import '../custom_widgets/story_widget.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lottie/lottie.dart';
import 'package:shared_preferences/shared_preferences.dart';

class NotificationsPage extends StatefulWidget {
  const NotificationsPage({super.key});

  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  late SharedPreferences pref;
  late var usermap = <dynamic, dynamic>{};
  var notifications = <Map<dynamic, dynamic>>[];
  DatabaseReference request_reference = FirebaseDatabase.instance.ref().child("requests");

  void initializeUserdata() async {
    final SharedPreferences user_store = await SharedPreferences.getInstance();
    String gsonString = user_store.getString("userdata").toString();
    usermap = json.decode(gsonString);
    fetch_notifications();
  }
  Widget animation_layout() {
    return Visibility(
      visible: notifications.length == 0 ? true : false,
      child: Container(
        constraints: BoxConstraints(minHeight: 250),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Lottie.asset("lottie/start_chat.json",
                width: MediaQuery.of(context).size.width,
                height: 220,
                fit: BoxFit.contain),
            Text(
              "No notifications",
              textAlign: TextAlign.center,
              style: GoogleFonts.varelaRound(
                  fontSize: 15, color: Colors.black, fontWeight: FontWeight.bold),
            )
          ],
        )
      ),
    );
  }
  Future<void> fetch_notifications()async{
    var _notifications = <Map<dynamic,dynamic>>[];
    print("usermap is " + usermap.toString());
    var _requests = <Map<dynamic,dynamic>>[];
    request_reference.child(usermap["uid"].toString()).once(DatabaseEventType.value).then((value){
      for(final snap_child in value.snapshot.children){
        Map<dynamic, dynamic> _request = snap_child.value as Map<dynamic, dynamic>;
        var notification = <dynamic, dynamic>{
          "type": "Friend Request",
          "message": _request["name"].toString() + " requested to be your friend",
          "uid":snap_child.key.toString(),
          "time":_request["time"],
        };
        if(_request.containsKey("profile")){
          notification["profile"] = _request["profile"].toString();
        }
        _notifications.add(notification);
      }
      notifications.sort((a, b) => b["time"].toString().compareTo(a["time"].toString()));
      print(notifications.toString());
      setState(() {
        notifications = _notifications;
      });
    });
  }

  @override
  void initState() {
    initializeUserdata();
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.background,
      body: Container(
        width: double.maxFinite,
        height: double.maxFinite,
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: MediaQuery.of(context).size.width,
                padding: const EdgeInsets.only(top: 60, left: 9, right: 20),
                height: 90,
                alignment: Alignment.bottomCenter,

                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    IconButton(
                        onPressed: ()=>Navigator.pop(context),
                        icon: Icon(
                          Icons.arrow_back_rounded,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                        iconSize: 30),
                    Expanded(child: Container()),

                  ],
                ),
              ),
              const SizedBox(
                height: 15,
              ),
              HeaderText(text: "Notifications"),
              const SizedBox(
                height: 20,
              ),
              ListView.separated(
                scrollDirection: Axis.vertical,
                itemCount: notifications.length,
                shrinkWrap: true,
                separatorBuilder: (context, index) => Divider(thickness: 0.75,),
                physics: const NeverScrollableScrollPhysics(),
                itemBuilder: (context, index) {
                  var notification = notifications[index];
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: NotificationWidget(usermap: usermap, notification: notification, re_check_notifications:(){
                      fetch_notifications();
                    }),
                  );
                },
              ),
              animation_layout()
            ],
          ),
        ),
      ),
    );
  }
}

class NotificationWidget extends StatefulWidget {
  var usermap = <dynamic,dynamic>{};
  var notification = <dynamic,dynamic>{};
  VoidCallback? re_check_notifications;

  NotificationWidget({super.key, required this.usermap, required this.notification, this.re_check_notifications});

  @override
  State<NotificationWidget> createState() => _NotificationWidgetState();
}

class _NotificationWidgetState extends State<NotificationWidget> with SingleTickerProviderStateMixin{
  var usermap = <dynamic,dynamic>{};
  var notification = <dynamic,dynamic>{};
  bool is_expanded = false;


  @override
  void initState() {
    usermap = widget.usermap;
    notification = widget.notification;
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        ListTile(
          onTap: () {
            setState(() {
              is_expanded = !is_expanded;
            });
          },
          titleAlignment: ListTileTitleAlignment.center,
          contentPadding: EdgeInsets.zero,
          style: ListTileStyle.drawer,
          leading: GestureDetector(
            onTap: (){
            },
              child: StoryWidget(boxDec: notification.containsKey("profile")? customImageDec(notification["profile"].toString()): defaultImageDec(), size: 43, second_spacing: 0, first_spacing: 0,)),
          horizontalTitleGap: 5,
          title: Text(notification["type"].toString()),
          titleTextStyle: GoogleFonts.varelaRound(fontSize: 14, fontWeight: FontWeight.w600, color: Theme.of(context).colorScheme.primary),
          subtitle: Text(notification["message"].toString(), style: GoogleFonts.varelaRound(fontSize: 12, fontWeight: FontWeight.w500, color: Theme.of(context).colorScheme.secondary),),
          trailing: RotatedBox(
              quarterTurns: 1,
              child: Icon(
                is_expanded?Icons.arrow_back_ios_new_rounded: Icons.arrow_forward_ios_outlined,
                size: 22,
                color: Theme.of(context).colorScheme.primary,
              ),
          )),
        AnimatedContainer(
          height: is_expanded? 60: 0,
            curve: Curves.easeIn,
            duration: const Duration(milliseconds: 100),
          child: Column(
            children: [
              Divider(),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Expanded(child: GestureDetector(
                      onTap: (){
                        if(notification["type"].toString()=="Friend Request"){
                          final DatabaseReference friend_base = FirebaseDatabase.instance.ref("users");
                          var friend = <dynamic, dynamic>{};
                          var me = <dynamic, dynamic>{};

                          friend_base.child(notification["uid"].toString()).once(DatabaseEventType.value).then((value){
                            // initialize var user to the map from the snapshot
                            var user = <dynamic,dynamic>{};
                            user = value.snapshot.value as Map<dynamic, dynamic>;

                            //we unselect unnecessary keys and assign them to the corresponding map
                            user.forEach((key, value) {
                              if(key !="friends" && key!="story" && key != "followers" && key != "following" && key!="bio"){
                                friend[key]=value;
                              }
                            });
                            usermap.forEach((key, value) {
                              if(key !="friends" && key!="story" && key != "followers" && key != "following" && key!="bio"){
                                me[key]=value;
                              }
                            });

                            //we add friend to each user's corresponding account
                            friend_base.child(notification["uid"].toString()).child("friends").child(usermap["uid"].toString()).set(me);
                            friend_base.child(usermap["uid"].toString()).child("friends").child(notification["uid"].toString()).set(friend).whenComplete((){
                              //when complete, we delete the request
                              setState(() {
                                is_expanded =  false;

                              });
                              FirebaseDatabase.instance.ref("requests").child(usermap["uid"].toString()).child(notification["uid"].toString()).remove();
                              widget.re_check_notifications!;
                            });
                          });
                        }
                      },
                      child: Text("accept", textAlign: TextAlign.center, style: GoogleFonts.varelaRound(color: Colors.blue, fontWeight: FontWeight.w600),))),
                  SizedBox(width: 30,),
                  Expanded(child: Text("reject",textAlign: TextAlign.center, style: GoogleFonts.varelaRound(color: Colors.red, fontWeight: FontWeight.w600),))
                ],
              ),
            ],
          ),
        )
      ],
    );
  }
}

