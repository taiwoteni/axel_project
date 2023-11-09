import 'dart:async';
import 'dart:developer';


import 'package:axel_project/classes/player.dart';
import 'package:intl/intl.dart';
import 'custom_widgets/frosted_glass.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lottie/lottie.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:audioplayers/audioplayers.dart';

import 'custom_widgets/image_decorations.dart';
import 'custom_widgets/story_widget.dart';
import 'custom_widgets/verified_icon.dart';

class Chat extends StatefulWidget {
  var friend;
  var usermap;
 Chat({super.key, required this.friend, required this.usermap});

  @override
  State<Chat> createState() => _ChatState();
}

class _ChatState extends State<Chat> {
  late TextEditingController chat_controller;
  ScrollController chats_scroll_controller = new ScrollController();
  var friend = <dynamic, dynamic>{};
  Map<dynamic, dynamic> usermap = {};
  var chats = <Map<dynamic,dynamic>>[];
  bool has_typed = false;
  double pixels = 0;

  DatabaseReference my_end = FirebaseDatabase.instance.ref("chats");
  DatabaseReference their_end = FirebaseDatabase.instance.ref("chats");

  late StreamSubscription<DatabaseEvent> chats_event;

  @override
  void initState() {
    chat_controller = TextEditingController();
    friend = widget.friend;
    usermap = widget.usermap;
    their_end = FirebaseDatabase.instance.ref("chats").child(friend["uid"].toString()).child(usermap["uid"].toString());
    my_end = FirebaseDatabase.instance.ref("chats").child(usermap["uid"].toString()).child(friend["uid"].toString());
    fetch_chats();
    chats_scroll_controller.addListener(() {
      setState(() {
        pixels = chats_scroll_controller.position.pixels;
      });
    });
    super.initState();

    WidgetsFlutterBinding.ensureInitialized().addPostFrameCallback((timeStamp) {
      FocusScope.of(context).addListener(() {
        if(FocusScope.of(context).isFirstFocus){
          chats_scroll_controller.animateTo(chats_scroll_controller.position.maxScrollExtent, duration: const Duration(milliseconds: 300), curve: Curves.easeIn);
        }
      });
    });
  }
  
  @override
  void dispose() {
    chat_controller.dispose();
    chats_scroll_controller.removeListener(() { });
    chats_scroll_controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {

    //custom re-buildable widgets
    Widget empty_chats(){
      return Column(
          mainAxisSize: MainAxisSize.max,
          crossAxisAlignment: CrossAxisAlignment.center,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Lottie.asset("lottie/chatting.json", width: double.maxFinite, height: 200, fit: BoxFit.contain),
            SizedBox(width: 10,),
            Text("Say Hi 👋", style: GoogleFonts.varelaRound(fontSize: 14, color: Colors.black, fontWeight: FontWeight.w600),),
          ],
      );
    }
    Widget chats_view(){
      return  Column(
        children: [
          Container(
            width: double.maxFinite,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(height: 30,),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    StoryWidget(
                      boxDec: friend.containsKey("profile")? customImageDec(friend["profile"].toString()): defaultImageDec(),
                      size: 85,
                      margin: EdgeInsets.zero,
                      first_spacing: 0,
                      second_spacing: 5,
                      spacing_color: Theme.of(context).colorScheme.background,
                    )

                  ],
                ),
                SizedBox(height: 10,),
                Text("@ ${friend["nickname"].toString()}", style: GoogleFonts.varelaRound(color: Theme.of(context).colorScheme.primary),),
                SizedBox(height: 10,),
                Text("You both are friends on Axel", style: GoogleFonts.varelaRound(color: Theme.of(context).colorScheme.secondary, fontSize: 12),),
                SizedBox(height: 30,),
              ],
            ),
          ),
          ...List.generate(chats.length, (index){

            DateTime chat_date = DateTime.parse(chats[index]["time"].toString());
            DateTime current_date = DateTime.now();

            var chat_year = int.parse(DateFormat("yy").format(chat_date));
            var chat_month = int.parse(DateFormat("MM").format(chat_date));
            var chat_day = int.parse(DateFormat("dd").format(chat_date));
            var current_year = int.parse(DateFormat("yy").format(current_date));
            var current_month = int.parse(DateFormat("MM").format(current_date));
            var current_day = int.parse(DateFormat("dd").format(current_date));

            bool is_same_day = false;
            String time_text = DateFormat().add_MMMEd().format(chat_date);

            Duration time_difference;
            if(index==0){
              if(chat_year == current_year){
                if(current_month == chat_month){
                  if(current_day == chat_day){
                    is_same_day = true;
                    time_text = "Today";
                  }
                  else{
                    if(current_day == chat_day+1){
                      time_text = "Yesterday";
                    }
                  }
                }

              }
            }
            else {
              var previous_chat_date = DateTime.parse(chats[index-1]["time"].toString());
              var previous_chat_year = int.parse(DateFormat("yy").format(previous_chat_date));
              var previous_chat_month = int.parse(DateFormat("MM").format(previous_chat_date));
              var previous_chat_day = int.parse(DateFormat("dd").format(previous_chat_date));

              if(chat_year == previous_chat_year){
                if(chat_month == previous_chat_month){
                  if(chat_day == previous_chat_day){
                    is_same_day = true;
                  }
                  else{
                    if(current_day == chat_day && chat_month == current_month && chat_year == current_year){
                      time_text = "Today";
                    }
                    if(chat_day == (current_day-1)){
                      time_text = "Yesterday";
                    }
                  }
                }

              }
            }

            BorderRadius radius;
            double top_left = 25;
            double bottom_left = 25;
            double bottom_right = 25;
            double top_right = 25;

            //that is if the chat isn't the last one
            if(index<chats.length-1){
              //then by default the top corners are 25;
              if(index!=0){
                //if the sender of the next message is equal to the sender of the current message?
                if(chats[index+1]["uid"].toString() == chats[index]["uid"]){
                  //then by default the corners are 25
                  if(chats[index-1]["uid"].toString() != chats[index]["uid"].toString()){
                    if(chats[index]["uid"].toString()==usermap["uid"].toString()){bottom_right=0;}else{bottom_left=0;}
                  }

                }
                else{
                  //else if not, if the sender is not the current user using the phone?
                  if(index == chats.length-2) {
                    if (chats[index]["uid"].toString() == usermap["uid"].toString()) {
                      top_right = 0;
                    } else {
                      top_left = 0;
                    }
                  }
                  else{
                    if(chats[index +1]["uid"].toString() != chats[index]["uid"].toString()){
                      if (chats[index]["uid"].toString() == usermap["uid"].toString()) {
                        top_right = 0;
                      } else {
                        top_left = 0;
                      }
                    }
                  }

                }
              }
              else{
                if(chats[0]["uid"].toString() == usermap["uid"].toString()){bottom_right=0;}else{bottom_left=0;}
              }
            }
            else{
              if(index !=0){
                //if the user of the previous message  is equal to the user of the current message?
                if(chats[index]["uid"].toString() == chats[index-1]["uid"].toString()){
                  if(chats[index]["uid"].toString()==usermap["uid"].toString()){top_right=0;}else{top_left=0;}

                }else{ if(chats[index]["uid"].toString()==usermap["uid"].toString()){bottom_right=0;}else{bottom_left=0;}}
              }
              else {
                if (chats[index]["uid"].toString() == usermap["uid"].toString()) {bottom_right = 0;} else {bottom_left = 0;}
              }
            }

            radius = BorderRadius.only(bottomLeft: Radius.circular(bottom_left), bottomRight: Radius.circular(bottom_right), topLeft: Radius.circular(top_left), topRight: Radius.circular(top_right));

            if(!chats[index].containsKey("seen") && chats[index]["uid"].toString() != usermap["uid"].toString()){
              mark_as_read(chats[index]);
            }
            return Column(
              children: [
                Visibility(
                  visible: !is_same_day,
                  child: Column(
                    children: [
                      Container(
                        margin: const EdgeInsets.symmetric(vertical: 4),
                        padding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                        decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(30),
                            color: Theme.of(context).colorScheme.primary.withOpacity(0.1)
                        ),
                        child: Text(time_text,
                          style: GoogleFonts.varelaRound(color: Theme.of(context).colorScheme.primary, fontSize: 10),),
                      ),
                      SizedBox(height: 10,),
                    ],
                  ),
                ),
                Padding(
                  padding: EdgeInsets.only(bottom: index<chats.length-1?chats[index+1]["uid"].toString()==chats[index]["uid"].toString()? 3:10: index==0 && chats.length>1?chats[0]["uid"].toString()==chats[1]["uid"].toString()? 2:10:10),
                  child: ChatWidget(chat: chats[index], border_radius: radius, usermap: usermap, friend: friend),
                ),
              ],
            );
          }),
          SizedBox(height: 20,)
          // ListView.builder(
          //   itemCount: chats.length,
          //   shrinkWrap: true,
          //   controller: chats_scroll_controller,
          //   padding: EdgeInsets.zero,
          //   itemBuilder: (context, index) {
          //
          //   },)
        ],
      );
    }
    Widget header_section(){
      return  Container(
        width: double.maxFinite,
        height: 100,
        alignment: Alignment.bottomCenter,
        color: Theme.of(context).colorScheme.background,
        child: ListTile(
          horizontalTitleGap: 8,
          contentPadding:EdgeInsets.only(right: 12, left: 4),
          trailing: Row( mainAxisSize: MainAxisSize.min, children: [
            Icon(CupertinoIcons.phone, color: Theme.of(context).colorScheme.primary),
            SizedBox(width: 20,),
            Icon(CupertinoIcons.video_camera_solid, color: Theme.of(context).colorScheme.primary, size: 32,),
          ]),
          titleAlignment: ListTileTitleAlignment.titleHeight,
          leading: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(onPressed: ()=>Navigator.maybePop(context), icon: Icon(CupertinoIcons.back, size: 27,  color: Theme.of(context).colorScheme.primary,)),
              StoryWidget(boxDec: friend.containsKey("profile")? customImageDec(friend["profile"].toString()):defaultImageDec(), size: 35, first_spacing: 0, second_spacing: 0, margin: EdgeInsets.zero,),
            ],
          ),
          title: Row(children: [
            Text(friend["name"].toString().length>17? friend["name"].toString().substring(0, 14) + "....": friend["name"].toString(), overflow: TextOverflow.ellipsis,),
            SizedBox(width: 4,),
            Visibility(
                visible: friend!["verified"] == true,
                child: VerifiedIcon())
          ],),
          subtitle:Text(" In Chat", style: GoogleFonts.varelaRound(fontWeight: FontWeight.w400, fontSize: 10, color: Theme.of(context).colorScheme.primary)),
          titleTextStyle: GoogleFonts.varelaRound(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: Theme.of(context).colorScheme.primary
          ),
        ),
      );
    }
    Widget middle_section(){
      return SingleChildScrollView(
        physics: AlwaysScrollableScrollPhysics(),
        controller: chats_scroll_controller,
        padding: EdgeInsets.only(left: 10, right: 10, top: 10),
        child: chats.length>0?chats_view():empty_chats()
      );
    }
    Widget bottom_section(){
      return BottomAppBar(

          padding: EdgeInsets.only(left: !has_typed?20:10, right: has_typed?20:10, bottom: 10),
          color: Theme.of(context).colorScheme.background,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Divider(color: Theme.of(context).colorScheme.tertiary,),
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Visibility(visible:chat_controller.text.toString().trim().isEmpty, child: Icon(CupertinoIcons.photo_camera, color: Theme.of(context).colorScheme.primary,)),
                  SizedBox(width: 10,),
                  Expanded(child: Container(
                    constraints: BoxConstraints(maxHeight: 200),
                    child: SingleChildScrollView(
                      scrollDirection: Axis.vertical,
                      physics: AlwaysScrollableScrollPhysics(),
                      child: TextFormField(
                        controller: chat_controller,
                        enableSuggestions: true,
                        scrollPhysics: AlwaysScrollableScrollPhysics(),
                        obscureText: false,
                        onChanged: (value) => setState(()=>has_typed=value.trim().toString().length!=0),
                        autocorrect: false,
                        maxLines: null,
                        textInputAction: TextInputAction.unspecified,
                        cursorColor: Theme.of(context).colorScheme.primary,
                        style: GoogleFonts.varelaRound(fontSize: 14, color: Theme.of(context).colorScheme.primary, fontWeight: FontWeight.w500),
                        decoration: InputDecoration(
                          border: InputBorder.none,
                          contentPadding: EdgeInsets.only(right: 6, bottom: 6, top: 6, left: 7),
                          hintText: chats.length <=0?"Say Hi👋": "Type A Message",
                          hintStyle: GoogleFonts.varelaRound(color: Theme.of(context).colorScheme.secondary, fontWeight: FontWeight.w500),
                          filled: false,
                          constraints: BoxConstraints(maxHeight: 300),
                          fillColor: Colors.transparent,
                          floatingLabelBehavior: FloatingLabelBehavior.never,
                        ),
                      ),
                    ),
                  )),
                  Visibility(visible:chat_controller.text.toString().trim().isEmpty, child: Icon(CupertinoIcons.plus_app_fill, color: Theme.of(context).colorScheme.primary,)),
                  SizedBox(width: 20,),
                  Visibility(visible:chat_controller.text.toString().trim().isEmpty, child: Icon(CupertinoIcons.mic_solid, color: Theme.of(context).colorScheme.primary,)),
                  SizedBox(width: 10,),
                  Visibility(visible:chat_controller.text.trim().isNotEmpty, child: IconButton(
                      onPressed: () => send(chat_controller.text.toString()),
                      icon: Icon(CupertinoIcons.paperplane, color: Theme.of(context).colorScheme.primary,))),
                ],),
            ],
          ),

      );
    }
    
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Scaffold(
        resizeToAvoidBottomInset: false,
        backgroundColor: Theme.of(context).colorScheme.background,
        appBar: PreferredSize(
          preferredSize: Size.fromHeight(100),
          child: header_section(),
        ),
        body: GestureDetector(
          onTap: () => FocusScope.of(context).unfocus(),
          child: Container(
            height: double.maxFinite,
            width: double.maxFinite,
            child: Stack(
              children: [
                middle_section(),
                Positioned(
                  bottom: 10,
                  right: 10,
                  child: Visibility(
                    visible: chats_scroll_controller.hasClients? pixels<chats_scroll_controller.position.maxScrollExtent? true:false:true,
                    child: GestureDetector(
                      onTap: ()=>chats_scroll_controller.animateTo(chats_scroll_controller.position.maxScrollExtent, duration: const Duration(milliseconds: 300), curve: Curves.easeInOut),
                      child: Container(
                        padding: EdgeInsets.all(8),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(color: Theme.of(context).colorScheme.tertiary.withOpacity(0.6), shape: BoxShape.circle),
                        child: RotatedBox(quarterTurns: 3,child: Icon(CupertinoIcons.back, color: Theme.of(context).colorScheme.primary, size: 25,)),
                      ),
                    ),
                  ),
                )
              ],
            ),
          ),
        ),
        bottomNavigationBar:   bottom_section(),
      ),
    );

  }

  //methods and voids
  void initializeUserdata() async {
    final SharedPreferences user_store = await SharedPreferences.getInstance();
    String gsonString = user_store.getString("userdata").toString();
    usermap = json.decode(gsonString);



  }
  Future<void> fetch_chats()async{
    chats_event = my_end.onValue.listen((event) {
      bool has_unseen_messages = false;
      var _chats = <Map<dynamic,dynamic>>[];
      DataSnapshot overall_snapshot = event.snapshot;
      for(final single_snapshot in overall_snapshot.children){
        var _chat = single_snapshot.value as Map<dynamic,dynamic>;
        if(_chat.containsKey("seen")){}
        else{
          if(_chat["uid"].toString() == friend["uid"].toString())
          has_unseen_messages = true;
        }
        _chats.add(_chat);
      }
      _chats.sort((a, b) => a["time"].toString().compareTo(b["time"].toString()),);
      setState(() {
        chats = _chats;
      });
      chats_scroll_controller.animateTo(chats_scroll_controller.position.maxScrollExtent, duration: const Duration(milliseconds: 300), curve: Curves.easeIn);
      if(has_unseen_messages){
        Player.play_asset_sound_with_volume("audio/new_message.mp3", 0.7);
      }
    });
  }
  Future<void> send(final String messsage)async{
    var chat = <dynamic,dynamic>{
      "name":usermap["name"].toString(),
      "time":DateTime.now().toString(),
      "uid":usermap["uid"].toString(),
      "type":"text",
      "message":messsage,
      "key":FirebaseDatabase.instance.ref().child("chats").push().key.toString()
    };
    if(usermap.containsKey("profile")){
      chat["profile"] = usermap["profile"].toString();
    }
    if(usermap.containsKey("verified")){
      chat["verified"] = usermap["verified"].toString();
    }
    
    my_end.child(chat["key"].toString()).set(chat);
    their_end.child(chat["key"].toString()).set(chat).whenComplete(() {
      setState(() {
        chat_controller.text = "";
      });
      Player.play_asset_sound_with_volume("audio/bubble.mp3", 0.7);
    });
    FocusScope.of(context).unfocus();


  }
  Future<void>mark_as_read(Map<dynamic, dynamic> chat)async{
    var _chat = chat;
    _chat["seen"] = DateTime.now().toString();
    DatabaseReference my_end = FirebaseDatabase.instance.ref("chats").child(usermap["uid"].toString()).child(friend["uid"].toString());
    DatabaseReference their_end = FirebaseDatabase.instance.ref("chats").child(friend["uid"].toString()).child(usermap["uid"].toString());

    my_end.child(_chat["key"].toString()).set(_chat);
    their_end.child(_chat["key"].toString()).set(_chat);

  }


}

//Chat Widget :  the custom chat widget
class ChatWidget extends StatefulWidget {
  var chat, usermap, friend;
  var border_radius;
  ChatWidget({super.key, required this.chat, required this.border_radius, required this.usermap, required this.friend});

  @override
  State<ChatWidget> createState() =>ChatWidgetState();
}

class ChatWidgetState extends State<ChatWidget>{
  var chat, usermap, friend;
  var border_radius;
  bool is_expanded = false;

  @override
  void initState() {
    chat = widget.chat;
    usermap = widget.usermap;
    friend = widget.friend;
    border_radius = widget.border_radius;
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    var recipient_colors= <Color>[Theme.of(context).colorScheme.tertiary, Theme.of(context).colorScheme.tertiary];
    var read_colors = <Color>[Colors.lightBlue, Colors.purpleAccent.shade400];
    var unread_colors = <Color>[Colors.blue, Colors.blue];
    return Container(
      width: double.maxFinite,
      padding: EdgeInsets.symmetric(horizontal: 15),
      alignment: chat["uid"].toString() == usermap["uid"].toString()? Alignment.centerRight:Alignment.centerLeft,
      child: GestureDetector(
        onTap: ()=>setState(()=>is_expanded = !is_expanded),
        child: Container(
          constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.65),
          decoration: BoxDecoration(
              gradient: LinearGradient(
                  colors: chat.containsKey("seen") && chat["uid"].toString() == usermap["uid"].toString()? read_colors: chat["uid"].toString() == usermap["uid"].toString()?unread_colors:recipient_colors,
                  begin: Alignment.centerLeft,

                  end: Alignment.centerRight
              ),
              borderRadius: border_radius),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Visibility(
                visible: chat.containsKey("attachment"),
                child: Container(
                  width: MediaQuery.of(context).size.width * 0.65,
                  margin: const EdgeInsets.only(left: 4,right: 4,top: 4),
                  constraints: BoxConstraints(
                    maxWidth: MediaQuery.of(context).size.width * 0.65,
                    minWidth: MediaQuery.of(context).size.width * 0.65,
                    maxHeight: 300,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: border_radius,
                    image: DecorationImage(image: AssetImage("images/illustrations/spike.jpg"), fit: BoxFit.cover)
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 15, vertical: 8),
                child: Text(
                  chat["message"].toString().trim().length >=200 && !is_expanded?chat["message"].toString().trim().substring(0, 293) + "...(Read more)": chat["message"].toString().trim() ,
                  textAlign: TextAlign.start,
                  style: GoogleFonts.varelaRound(
                      color: chat["uid"].toString() ==usermap["uid"].toString()?Colors.white:Theme.of(context).colorScheme.primary,
                      fontSize: 13,
                      fontWeight: FontWeight.w500),),
              ),
            ],
          ),
        ),
      ),

    );
  }

}
// class _ChatWidgetState extends State<ChatWidget> {
//   var chat = <dynamic,dynamic>{};
//   var usermap = <dynamic,dynamic>{};
//   var friend = <dynamic,dynamic>{};
//   var border_radius;
//
//
//   @override
//   void initState() {
//     chat = widget.chat;
//     friend = widget.friend;
//     usermap = widget.usermap;
//     border_radius = widget.border_radius;
//
//
//     super.initState();
//   }
//
//   @override
//   void dispose() {
//
//     super.dispose();
//   }
//
//
//   @override
//   Widget build(BuildContext context) {
//     var recipient_colors= <Color>[Colors.grey.shade400.withOpacity(0.3), Colors.grey.shade400.withOpacity(0.3)];
//     var read_colors = <Color>[Colors.lightBlue, Colors.purpleAccent.shade400];
//     var unread_colors = <Color>[Colors.blue, Colors.blue];
//     return Container(
//       width: double.maxFinite,
//       padding: EdgeInsets.symmetric(horizontal: 15),
//       alignment: chat["uid"].toString() == usermap["uid"].toString()? Alignment.centerRight:Alignment.centerLeft,
//       child: Container(
//         constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.65),
//         decoration: BoxDecoration(
//             gradient: LinearGradient(
//                 colors: chat.containsKey("seen") && chat["uid"].toString() == usermap["uid"].toString()? read_colors: chat["uid"].toString() == usermap["uid"].toString()?unread_colors:recipient_colors,
//               begin: Alignment.centerLeft,
//               end: Alignment.centerRight
//             ),
//             borderRadius: border_radius),
//         padding: EdgeInsets.symmetric(horizontal: 15, vertical: 10),
//         child: Text(
//           chat["message"].toString(),
//           textAlign: TextAlign.start,
//           style: GoogleFonts.varelaRound(
//               color: chat["uid"].toString() ==usermap["uid"].toString()?Colors.white:Colors.black,
//               fontSize: 14,
//               fontWeight: FontWeight.w500),),
//       ),
//
//     );
//   }
//
//   //methods and voids
// }

