import 'dart:convert';

import 'package:axel_project/ui/custom_widgets/verified_icon.dart';

import 'chats.dart';
import 'custom_widgets/image_decorations.dart';
import 'custom_widgets/story_widget.dart';
import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lottie/lottie.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'custom_widgets/header_text.dart';

class Friends extends StatefulWidget {
  const Friends({super.key});

  @override
  State<Friends> createState() => _FriendsState();
}

class _FriendsState extends State<Friends> {
  var usermap = <dynamic,dynamic>{};

  var friends = <Map<dynamic, dynamic>>[];
  DatabaseReference friends_reference = FirebaseDatabase.instance.ref("users");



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
    //custom re-buildable views
    Widget animation_layout() {
      return Visibility(
        visible: friends.length == 0 ? true : false,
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


    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.background,
      body: Container(
        width: double.maxFinite,
        height: double.maxFinite,
        child: SingleChildScrollView(
          scrollDirection: Axis.vertical,
          physics: AlwaysScrollableScrollPhysics(),
          child: Container(
            width: double.maxFinite,
            height: double.maxFinite,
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
                HeaderText(text: "Friends"),
                const SizedBox(
                  height: 20,
                ),
                ListView.builder(
                  itemCount: friends.length,
                  shrinkWrap: true,
                    physics: NeverScrollableScrollPhysics(),
                    itemBuilder: (context, index) {
                    var friend = friends[index];
                    return ListTile(
                      onTap: ()=>Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (context) => Chat(friend: friend, usermap: usermap,),)),
                      horizontalTitleGap: 8,
                      contentPadding:EdgeInsets.symmetric(horizontal: 8),
                      leading: Stack(
                        children: [
                          StoryWidget(boxDec: friend.containsKey("profile")? customImageDec(friend["profile"].toString()):defaultImageDec(), size: 50, first_spacing: 0, second_spacing: 0,),
                          Positioned(bottom: -2, right: 5,
                              child: Container(width: 17, height: 17,decoration: BoxDecoration(color: friend["online"]==true? Colors.green: Colors.red, shape: BoxShape.circle, border: Border.all(color: Theme.of(context).colorScheme.background, width: 2)),))
                        ],
                      ),
                      title: Row(children: [
                        Text(friend["name"].toString()),
                        SizedBox(width: 4,),
                        Visibility(
                            visible: friend!["verified"] == true,
                            child: VerifiedIcon(size: 20,))
                      ],),
                      subtitle: RichText(text: TextSpan(
                        style: GoogleFonts.varelaRound(color: Theme.of(context).colorScheme.secondary, fontSize: 13, fontWeight: FontWeight.w500),
                        children: [
                          TextSpan(text: "Say hi👋 to your friend "),
                          TextSpan(text: friend["nickname"].toString(), style: GoogleFonts.varelaRound(fontWeight: FontWeight.w600))
                        ]
                      )),
                      titleTextStyle: GoogleFonts.varelaRound(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: Theme.of(context).colorScheme.primary
                      ),
                    );
                    },)
              ],
            ),
          ),
        ),
      ),
    );
  }


  //methods and voids
  void initializeUserdata() async {
    final SharedPreferences user_store = await SharedPreferences.getInstance();
    String gsonString = user_store.getString("userdata").toString();
    usermap = json.decode(gsonString);
    list_friends();
  }
  void list_friends() async{
    friends_reference.child(usermap["uid"].toString()).child("friends").once(DatabaseEventType.value).then((value){
      var _friends = <Map<dynamic,dynamic>>[];
      DataSnapshot overall_snapshot = value.snapshot;
      for(final single_snapshot in overall_snapshot.children){
        var friend = single_snapshot.value as Map<dynamic, dynamic>;
        _friends.add(friend);

      }
      setState(() {
        friends = _friends;
      });
    });
  }

}
