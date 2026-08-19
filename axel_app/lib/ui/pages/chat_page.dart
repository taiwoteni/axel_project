import 'dart:async';
import 'dart:convert';
import 'dart:developer';

import '../custom_widgets/header_text.dart';
import '../friends.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:lottie/lottie.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../chats.dart';
import '../custom_widgets/image_decorations.dart';
import '../custom_widgets/story_widget.dart';

class ChatPage extends StatefulWidget {
  const ChatPage({super.key});

  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  late SharedPreferences pref;
  Map<dynamic, dynamic> usermap = {};

  // ignore: non_constant_identifier_names
  List<Map<dynamic, dynamic>> chats = [];
  List<Map<dynamic, dynamic>> friends = [];
  String name = "";
  late StreamSubscription<DatabaseEvent> chats_event, friend_events;
  FirebaseAuth auth = FirebaseAuth.instance;
  DatabaseReference chats_ref = FirebaseDatabase.instance.ref("chats");
  DatabaseReference friends_ref = FirebaseDatabase.instance.ref("users");
  TextEditingController search_controller = TextEditingController();


  Widget animation_layout() {
    return Visibility(
      visible: chats.length == 0 ? true : false,
      child: Container(
        constraints: BoxConstraints(minHeight: 250),
        child: Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Lottie.asset("lottie/start_chat.json",
                  width: MediaQuery.of(context).size.width,
                  height: 220,
                  fit: BoxFit.contain),
              Text(
                "Start a chat",
                textAlign: TextAlign.center,
                style: GoogleFonts.varelaRound(
                    fontSize: 15, color: Theme.of(context).colorScheme.primary, fontWeight: FontWeight.bold),
              )
            ],
          ),
        ),
      ),
    );
  }

  @override
  void initState() {
    initializeUserdata();

    super.initState();
  }
  @override
  void dispose() {
    search_controller.dispose();
    friend_events.cancel();
    chats_event.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {

    BoxDecoration defaultImageDec() {
      return const BoxDecoration(
          shape: BoxShape.circle,
          image: DecorationImage(
              image: AssetImage("images/illustrations/avatar.png"),
              fit: BoxFit.cover));
    }

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.background,
      body: Container(
        width: double.maxFinite,
        height: double.maxFinite,
        child: SingleChildScrollView(
          physics: AlwaysScrollableScrollPhysics(),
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
                    Expanded(child: Container()),

                  ],
                ),
              ),
              const SizedBox(
                height: 15,
              ),
              HeaderText(text: "Chats"),
              const SizedBox(
                height: 20,
              ),
              /**Container(
                  padding: const EdgeInsets.symmetric(
                  horizontal: 17,
                  ),
                  alignment: Alignment.center,
                  margin:
                  const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
                  decoration: BoxDecoration(
                  color: Colors.blueGrey.shade100.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(10),
                  ),
                  height: 40,
                  child: TextFormField(
                  controller: search_controller,
                  scrollPadding: EdgeInsets.all(0),
                  style: GoogleFonts.varelaRound(
                  color: Colors.black.withOpacity(0.8),
                  fontWeight: FontWeight.w500),
                  decoration: InputDecoration(
                  hintText: "Search",
                  border: InputBorder.none,
                  hintStyle: GoogleFonts.varelaRound(
                  color: Colors.grey.shade700,
                  fontWeight: FontWeight.w400),
                  ),
                  textInputAction: TextInputAction.search,
                  onFieldSubmitted: (value) => search(),
                  )),**/
              /** Online Column**/
              Container(
                padding: EdgeInsets.only(left: 8),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      ...List.generate(friends.length, (index) {
                        var friend = friends[index];
                        return Container(
                          margin: const EdgeInsets.symmetric(horizontal: 15),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Stack(
                                children: [
                                  StoryWidget(boxDec: friend.containsKey("profile")? customImageDec(friend["profile"].toString()) : defaultImageDec(), size: 65, second_spacing: 0, first_spacing: 0, margin: EdgeInsets.zero,),
                                  Positioned(
                                      bottom: -2,
                                      right: 0,
                                      child: Container(
                                        width: 22,
                                        height: 22,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          border: Border.all(
                                              color: Theme.of(context).colorScheme.background, width: 3),
                                          color: Colors.green,
                                        ),
                                      )),
                                ],
                              ),
                              SizedBox(height: 10,),
                              Text(friend["name"].toString().trim().contains(" ")? friend["name"].toString().substring(0,friend["name"].toString().trim().indexOf(" ")): friend["name"].toString(), style: GoogleFonts.varelaRound(color: Theme.of(context).colorScheme.primary, fontSize: 13, fontWeight: FontWeight.w600),)
                            ],
                          ),
                        );
                      })
                    ],
                  ),
                )
              ),
              SizedBox(height: 20,),
              Divider(),
              ListView.builder(
                scrollDirection: Axis.vertical,
                itemCount: chats.length,
                shrinkWrap: true,
                padding: EdgeInsets.zero,
                physics: const NeverScrollableScrollPhysics(),
                itemBuilder: (context, index) {
                  int unseen_messages = 0;
                  var chat = chats[index];
                  var messages = jsonDecode(chat["messages"]) as List<dynamic>;
                  messages.sort((a, b) => a["time"].toString().compareTo(b["time"].toString()),);

                  for(final message in messages){
                    if(!message.containsKey("seen") && message["uid"].toString() != usermap["uid"].toString()){
                      unseen_messages ++;
                    }
                    else{
                      unseen_messages =0;
                    }
                  }

                  var friend = <dynamic, dynamic>{};
                  for(final _friend in friends){
                    if(_friend["uid"].toString() == chat["uid"].toString()){
                      friend = _friend;
                    }
                  }

                  DateTime date = DateTime.parse(messages.last["time"].toString());
                  final Duration difference = DateTime.now().difference(date);
                  String time = difference.inMinutes.toString() == "0"? "now": difference.inMinutes>=60? difference.inHours>=24? difference.inDays>=7?DateFormat().add_MMMEd().format(date).toString(): difference.inDays.toString()+"d": difference.inHours.toString() + "h": difference.inMinutes.toString() + "m";

                  var last_sender_is_you = messages.last["uid"].toString() == usermap["uid"].toString();


                  return ListTile(
                    onTap: ()=>Navigator.of(context).push(MaterialPageRoute(builder: (context) => Chat(friend:friend, usermap: usermap,),)),
                    horizontalTitleGap: 15,
                    contentPadding:EdgeInsets.symmetric(horizontal: 10),
                    leading: StoryWidget(boxDec: chat.containsKey("profile")? customImageDec(chat["profile"].toString()):defaultImageDec(), size: 50, first_spacing: 0, second_spacing: 0,),
                    title: Row(mainAxisAlignment:MainAxisAlignment.start, children: [
                      Text(chat["name"].toString().trim().contains(" ")?chat["name"].toString().trim().substring(0, chat["name"].toString().trim().indexOf(" ")) :chat["name"].toString()),
                      Visibility(
                        visible: chat!["verified"] == true,
                        child:  Row(
                          children: [
                            SizedBox(width: 4,),
                            Stack(
                              alignment: Alignment.center,
                              children: [
                                Container(width: 10, height: 10, decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle),),
                                Icon(
                                  Icons.verified_rounded,
                                  color: Colors.blue,
                                  size: 18,
                                ),
                              ],
                            ),
                          ],
                        ),),
                      Container(
                        width: 3,
                        height: 3,
                        margin: EdgeInsets.symmetric(horizontal: 8),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Theme.of(context).colorScheme.secondary
                        ),
                      ),
                      Text(time, style: GoogleFonts.varelaRound(color: last_sender_is_you?Theme.of(context).colorScheme.secondary:Theme.of(context).colorScheme.primary, fontSize: 11, fontWeight:!messages.last.containsKey("seen") && !last_sender_is_you? FontWeight.w600:FontWeight.w500),)
                    ],),
                    titleAlignment: ListTileTitleAlignment.center,
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(height: 3,),
                        Text(
                          textAlign: TextAlign.left,
                          overflow: TextOverflow.ellipsis,
                          maxLines: 1,
                          "${last_sender_is_you?messages.last["message"].toString(): unseen_messages>1?"${unseen_messages} new messages":messages.last["message"].toString()}",
                          style: GoogleFonts.varelaRound(color: last_sender_is_you?Theme.of(context).colorScheme.secondary: Theme.of(context).colorScheme.primary, fontSize: 13, fontWeight:!last_sender_is_you && unseen_messages !=0?FontWeight.w600:FontWeight.w400),
                        ),

                      ],
                    ),
                    titleTextStyle: GoogleFonts.varelaRound(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Theme.of(context).colorScheme.primary
                    ),

                  );
                },
              ),
              animation_layout()
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.of(context).push(MaterialPageRoute(builder: (context) => Friends(),));
        },
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
        child: Icon(
          CupertinoIcons.plus_bubble_fill,
          size: 25,
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
    );
  }


  //methods and voids
  void initializeUserdata() async {
    final SharedPreferences user_store = await SharedPreferences.getInstance();
    String gsonString = user_store.getString("userdata").toString();
    usermap = json.decode(gsonString);
    chats_ref = FirebaseDatabase.instance.ref("chats").child(usermap["uid"].toString());
    friends_ref = FirebaseDatabase.instance.ref("users").child(usermap["uid"].toString()).child("friends");


    fetch_chats();
  }

  Future<void> fetch_chats()async{
    var users = <Map<dynamic,dynamic>>[];
    FirebaseDatabase.instance.ref("users").once(DatabaseEventType.value).then((value) {
      users = [];
      DataSnapshot overall_snapshot = value.snapshot;
      for(final single_snapshot in overall_snapshot.children){
        var user = single_snapshot.value as Map<dynamic, dynamic>;
        var keys= <String>[];
        user.forEach((key, value) {
          if(key != "name" || key!="uid" || key!="profile" || key=="verified" || key=="online"){
          }
          else{
            keys.add(key);
          }
        });
        for(final key in keys){
          user.remove(key);
        }
        users.add(user);
      }
      chats_event = chats_ref.onValue.listen((event) {
        var _chats = <Map<dynamic,dynamic>>[];
        DataSnapshot overall_snapshot = event.snapshot;
        for(final single_snapshot in overall_snapshot.children){
          //for each friend that sends a chat, we get the uid, name and profile(if he/she has one) by using the uid key to retrieve user details
          //from an array of  sensitive user details stored
          var _chat = <dynamic,dynamic>{};
          var _messages = <Map<dynamic, dynamic>>[];
          for(final user in users){
            if(user["uid"].toString() == single_snapshot.key.toString()){
              _chat["uid"] = user["uid"].toString();
              _chat["name"] = user["name"].toString();
              if(user.containsKey("profile")){
                _chat["profile"] = user["profile"].toString();

              }
              if(user.containsKey("verified")){
                _chat["verified"] = user["verified"];

              }

            }
          }
          //then we get the chats for the purpose of showing the numbers of unseen messages while removing unnecessary keys in the process
          for(final _snap in single_snapshot.children){
            var _message = _snap.value as Map<dynamic, dynamic>;
            var keys = <String>[];
            _message.forEach((key, value) {
              if(key=="key" || key=="name" || key=="profile"){
                keys.add(key);
              }
            });
            for(var key in keys){
              _message.remove(key);
            }
            if(_messages.length==0){
              _messages.add(_message);
            }
            else{
              if(_snap.hasChild("seen") && single_snapshot.children.last!= _snap){
                _messages.add(_message);
              }
              else{
                if(!_snap.hasChild("seen")){
                  _messages.add(_message);
                }
              }
            }
          }
          _messages.sort((a, b) => a["time"].toString().compareTo(b["time"].toString()),);
          _chat["messages"] = json.encode(_messages);
          _chats.add(_chat);
        }
        _chats.sort((a, b) {
          var a_messages = <dynamic>[];
          var b_messages = <dynamic>[];

          a_messages = json.decode(a["messages"].toString());
          b_messages = json.decode(b["messages"].toString());

          return b_messages.last["time"].toString().compareTo(a_messages.last["time"].toString());

        });
        setState(() {
          chats = _chats;
        });
        print(_chats);
      });
    });
    friend_events = friends_ref.onValue.listen((event) {
      var _friends = <Map<dynamic, dynamic>>[];
      DataSnapshot overall_snapshot = event.snapshot;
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
