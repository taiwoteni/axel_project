import 'dart:async';
import 'dart:convert';

import 'package:axel_project/ui/custom_widgets/heart_animation.dart';
import 'package:axel_project/ui/custom_widgets/verified_icon.dart';
import 'package:flutter/cupertino.dart';
import 'package:gap/gap.dart';
import 'package:lottie/lottie.dart';

import 'header_text.dart';
import 'story_widget.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'image_decorations.dart';

class CommentPage extends StatefulWidget {
  final Map<dynamic,dynamic> usermap;
  final String ref;
  bool has_comments;
  CommentPage({super.key, required this.ref, required this.usermap, this.has_comments = false});

  @override
  State<CommentPage> createState() => _CommentPageState();
}

class _CommentPageState extends State<CommentPage> {
  late TextEditingController comment_controller;
  Map<dynamic, dynamic> usermap = {};
  List<Map<dynamic, dynamic>> comment_list = [];
  DatabaseReference comment_ref = FirebaseDatabase.instance.ref("handles");
  late StreamSubscription<DatabaseEvent> comment_subscription;

  @override
  void initState() {
    super.initState();
    usermap = widget.usermap;
    comment_controller = new TextEditingController();
    fetch_comments();

  }
  @override
  void dispose() {
    comment_controller.dispose();
    comment_subscription.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Scaffold(
        resizeToAvoidBottomInset: false,
        backgroundColor: Theme.of(context).colorScheme.background,
        appBar: app_bar(),
        body: comment_list.length>0? comments(): no_comment(),
        bottomNavigationBar: bottom_app_bar(),
      ),
    );
  }

  // Widgets
  PreferredSizeWidget app_bar(){
    return PreferredSize(
      preferredSize: Size.fromHeight(70),
      child: Container(
        width: MediaQuery.of(context).size.width,
        padding: const EdgeInsets.only(left: 9,bottom: 10, right: 20),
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
                iconSize: 27),
            Text( "Comments",style: GoogleFonts.varelaRound(
                fontSize: 19, color: Theme.of(context).colorScheme.primary, fontWeight: FontWeight.w900)),
          ],
        ),
      ),

    );
  }
  Widget comments(){
    return Container(
      width: double.maxFinite,
      height: double.maxFinite,
      child:SingleChildScrollView(
        scrollDirection: Axis.vertical,
        physics: const AlwaysScrollableScrollPhysics(),
        child:Column(
          mainAxisSize: MainAxisSize.max,
          children: [
            Gap(30),
            ...List.generate(comment_list.length, (index) {

              final comment = comment_list[index];
              bool show_profile_and_name = false;
              BorderRadius radius;
              double top_left = 25;
              double bottom_left = 25;
              double bottom_right = 25;
              double top_right = 25;


              if(index==0){
                show_profile_and_name = true;
              }
              else{
                //if the user who posted the previous comment is not the same as the current comment:
                if(comment_list[index]["uid"].toString() != comment_list[index-1]["uid"].toString()){
                  show_profile_and_name = true;
                }

                //if the comment is not the last comment:
                if(index+1 <comment_list.length){
                  //if the user who posted the next comment is not the same as the current comment:
                  if(comment_list[index]["uid"].toString() != comment_list[index+1]["uid"].toString()){
                  }
                }
                else{
                }
              }
              //that is if the comment isn't the last one
              // if(index<comment_list.length-1){
              //   //then by default the top corners are 25;
              //   if(index!=0){
              //     //if the sender of the next message is equal to the sender of the current message?
              //     if(comment_list[index+1]["uid"].toString() == comment_list[index]["uid"]){
              //       //then by default the corners are 25
              //       //then if the sender of the previous comment is not equal to the current comment's sender
              //       if(comment_list[index-1]["uid"].toString() != comment_list[index]["uid"].toString()){
              //         if(comment_list[index]["uid"].toString()==usermap["uid"].toString()){bottom_right=0;}else{bottom_left=0;}
              //       }
              //
              //     }
              //     else{
              //       //else if not, if the sender is not the current user using the phone?
              //       if(index == comment_list.length-2) {
              //         if (comment_list[index]["uid"].toString() == usermap["uid"].toString()) {
              //           top_right = 0;
              //         } else {
              //           top_left = 0;
              //         }
              //       }
              //       else{
              //         if(comment_list[index +1]["uid"].toString() != comment_list[index]["uid"].toString()){
              //           if (comment_list[index]["uid"].toString() == usermap["uid"].toString()) {
              //             top_right = 0;
              //           } else {
              //             top_left = 0;
              //           }
              //         }
              //       }
              //
              //     }
              //   }
              //   else{
              //     if(comment_list[0]["uid"].toString() == usermap["uid"].toString()){bottom_right=0;}else{bottom_left=0;}
              //   }
              // }
              // else{
              //   if(index !=0){
              //     //if the user of the previous comment  is equal to the user of the current comment?
              //     if(comment_list[index]["uid"].toString() == comment_list[index-1]["uid"].toString()){
              //       if(comment_list[index]["uid"].toString()==usermap["uid"].toString()){top_right=0;}else{top_left=0;}
              //
              //     }else{ if(comment_list[index]["uid"].toString()==usermap["uid"].toString()){bottom_right=0;}else{bottom_left=0;}}
              //   }
              //   else {
              //     if (comment_list[index]["uid"].toString() == usermap["uid"].toString()) {bottom_right = 0;} else {bottom_left = 0;}
              //   }
              // }

              radius = BorderRadius.only(bottomLeft: Radius.circular(bottom_left), bottomRight: Radius.circular(bottom_right), topLeft: Radius.circular(top_left), topRight: Radius.circular(top_right));


              return Padding(
                padding: EdgeInsets.only(bottom: 0, top: !show_profile_and_name?3:10),
                child: CommentWidget(comment: comment, border_radius: radius, show_profile_and_name : show_profile_and_name, usermap: usermap, key: UniqueKey(), path: "handles/" + widget.ref +"/" + comment["key"],),
              );
            }),
          ],
        ),
      ),
    );
  }
  Widget no_comment(){
    return Container(
      width: double.maxFinite,
      height: double.maxFinite,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Lottie.asset(
            repeat: false,
            alignment: Alignment.center,
            !widget.has_comments?"lottie/no_comment.json":"lottie/second_loading.json",
            height: 170,
            width: double.maxFinite,
            fit: BoxFit.contain
          ),
          Gap(10),
          !widget.has_comments?Text("No Comments \n Post a Comment", textAlign: TextAlign.center,
          style: GoogleFonts.varelaRound(
            fontSize: 14, color: Theme.of(context).colorScheme.primary,
          ),):Gap(0)
        ],
      ),
    );
  }
  Widget bottom_app_bar(){
    return BottomAppBar(
      color: Theme.of(context).colorScheme.background,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Divider(),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: StoryWidget(
                    boxDec: usermap.containsKey("profile")
                        ? customImageDec(usermap["profile"].toString())
                        : defaultImageDec(),
                    size: 30,
                    first_spacing: 0,
                    second_spacing: 0),
              ),
              Expanded(
                child: Container(
                  constraints: BoxConstraints(
                    maxHeight: 400,
                  ),
                  child: TextFormField(
                    style: GoogleFonts.varelaRound(
                        color: Theme.of(context).colorScheme.primary,
                        fontWeight: FontWeight.w500,
                        fontSize: 12),
                    controller: comment_controller,
                    maxLines: null,
                    scrollPhysics: AlwaysScrollableScrollPhysics(),
                    decoration: InputDecoration(
                        border: InputBorder.none,
                        hintText: "Type Your Comment",
                        hintStyle: GoogleFonts.varelaRound(
                            color: Theme.of(context).colorScheme.secondary, fontWeight: FontWeight.w500),
                        filled: true,
                        fillColor: Colors.transparent,
                        contentPadding: EdgeInsets.zero),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 5),
                child: GestureDetector(
                  onTap: ()=>send_comment(),
                  child: Icon(
                    Icons.send_rounded,
                    color: Theme.of(context).colorScheme.primary,
                    size: 25,
                  ),
                ),
              )
            ],
          )
        ],
      ),
    );
  }

  //methods and voids
  void initializeUserdata() async {
    final SharedPreferences user_store = await SharedPreferences.getInstance();
    String gsonString = user_store.getString("userdata").toString();
    usermap = json.decode(gsonString);
  }
  Future<void> send_comment()async{
    final String text =  comment_controller.text.toString();
    final String key = comment_ref.child(widget.ref).push().key.toString();
    Map<dynamic, dynamic> comment = {
      "name": usermap["nickname"].toString(),
      "time": DateTime.now().toString(),
      "uid": usermap["uid"].toString(),
      "comment": text,
      "key": key,
    };
    if (usermap.containsKey("profile")) {
      comment["profile"] = usermap["profile"].toString();
    }
    if (usermap.containsKey("verified")) {
      comment["verified"] = usermap["verified"];
    }
    comment_ref.child(widget.ref).child(key).set(comment).whenComplete(() {
      // SnackBar snackBar = SnackBar(
      //   behavior: SnackBarBehavior.floating,
      //   margin:
      //   EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      //   elevation: 0,
      //   content: Text(
      //     "Shared Comment",
      //     style: GoogleFonts.varelaRound(
      //         fontSize: 13,
      //         color: Colors.white,
      //         fontWeight: FontWeight.w500),
      //   ),
      //   duration: Duration(seconds: 2),
      //   shape: RoundedRectangleBorder(
      //       borderRadius: BorderRadius.circular(10)),
      //   backgroundColor: Colors.blue,
      // );
      // ScaffoldMessenger.of(context).showSnackBar(snackBar);
      setState(() {
        comment_controller.text = "";

      });
    });
  }
  Future<void> fetch_comments() async {
    comment_subscription = comment_ref.child(widget.ref).onValue.listen((event) {
      DataSnapshot snapshot = event.snapshot;
      if(snapshot.children.length==0){
        setState(() {
          widget.has_comments = false;
        });
      }
      else{
        setState(() {
          widget.has_comments = false;
        });
      }
      List<Map<dynamic, dynamic>> comments = [];
      for (final child in snapshot.children) {
        final Map<dynamic, dynamic> _comment = child.value as Map<dynamic, dynamic>;
        comments.add(_comment);
      }
      comments.sort((a, b) {
        return b["time"].toString().compareTo(a["time"].toString());
      });
      comment_list = comments;
      setState(() {});
    });
  }

}
class CommentWidget extends StatefulWidget {
  final Map<dynamic, dynamic> comment, usermap;
  var border_radius, show_profile_and_name;
  final String path;
  CommentWidget({super.key, required this.comment, required this.border_radius, this.show_profile_and_name, required this.usermap, required this.path});

  @override
  State<CommentWidget> createState() => _CommentWidgetState();
}
class _CommentWidgetState extends State<CommentWidget> {
  bool has_loaded_data = false;
  Map<dynamic, dynamic> user = {};
  var border_radius;
  bool is_expanded = false;
  bool is_animating = false;
  bool liked = false;
  late StreamSubscription<DatabaseEvent> like_event;
  var like_list = <String>[];



  @override
  void initState() {

    border_radius = widget.border_radius;
    check_for_updated_user();
    check_stats();
    super.initState();
  }

  @override
  void dispose() {
    like_event.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final usermap = widget.usermap;
    final comment = widget.comment;
    var unread_colors = <Color>[Colors.blue, Colors.blue];
    var recipient_colors= <Color>[Theme.of(context).colorScheme.tertiary, Theme.of(context).colorScheme.tertiary];


    return Container(
      width: double.maxFinite,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
         widget.show_profile_and_name?StoryWidget(
            boxDec: comment.containsKey("profile")
                ? customImageDec(comment["profile"].toString())
                : defaultImageDec(),
            size: 30,
            first_spacing: 0,
            second_spacing: 0,
          ):SizedBox(width: 40,),
          Gap(10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Visibility(
                visible: widget.show_profile_and_name,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      !has_loaded_data? comment["name"].toString(): user["nickname"].toString(),
                      style: GoogleFonts.varelaRound(
                          fontSize: 12, color: Theme.of(context).colorScheme.primary, fontWeight: FontWeight.w600),
                    ),
                    Gap(5),
                    Visibility(
                      visible: !has_loaded_data
                          ? (comment!["verified"] == true)
                          : user!["verified"] == true,
                      child:VerifiedIcon(size: 15),
                    ),
                  ],
                ),
              ),
              Gap(widget.show_profile_and_name?5:0),
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Container(
                    width: MediaQuery.of(context).size.width * 0.65,
                    alignment: Alignment.centerLeft,
                    child: GestureDetector(
                      onTap: ()=>setState(()=>is_expanded = !is_expanded),
                      child: Container(
                        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.65),
                        decoration: BoxDecoration(
                            gradient: LinearGradient(
                                colors: comment["uid"].toString() == usermap["uid"].toString()? unread_colors:recipient_colors,
                                begin: Alignment.centerLeft,
                                end: Alignment.centerRight
                            ),
                            borderRadius: border_radius),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Visibility(
                              visible: comment.containsKey("attachment"),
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
                              padding: EdgeInsets.symmetric(horizontal: 15, vertical: 6),
                              child: Text(
                                comment["comment"].toString().trim().length >=200 && !is_expanded?comment["comment"].toString().trim().substring(0, 292) + "...(Read more)": comment["comment"].toString().trim() ,
                                textAlign: TextAlign.start,
                                style: GoogleFonts.varelaRound(
                                    color: comment["uid"].toString()==usermap["uid"].toString()?Colors.white:Theme.of(context).colorScheme.primary,
                                    fontSize: 11,
                                    fontWeight: FontWeight.normal),),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Text("${like_list.length>0? like_list.length:""}", style: GoogleFonts.varela(fontSize: 10, color: Theme.of(context).colorScheme.secondary, fontWeight: FontWeight.w200),),
                  Gap(5),
                  GestureDetector(
                      onTap: () {
                        setState(()=>is_animating = true);
                        like();
                        },
                      child: HeartAnimation(
                        is_animating: is_animating,
                        scale_multiplier: 1.5,
                        duration: const Duration(milliseconds: 500),
                        onEnd: () => setState(()=>is_animating = false),
                        child: Icon(
                          !liked?CupertinoIcons.hand_thumbsup:CupertinoIcons.hand_thumbsup_fill,
                          color: !liked?Theme.of(context).colorScheme.secondary: Colors.blue,
                          size: 16,
                        ),
                      )
                  )
                ],
              )
            ],
          ),

        ],
      ),

    );
  }

  //voids and methods
  Future<void> check_for_updated_user() async {
    FirebaseDatabase.instance.ref("users").onValue.listen((event) {
      DataSnapshot snap = event.snapshot;
      for (final snap_child in snap.children) {
        if (snap_child.key == widget.comment["uid"].toString()) {
          Map<dynamic, dynamic> _user =
          snap_child.value as Map<dynamic, dynamic>;
          setState(() {
            has_loaded_data = true;
            user = _user;
          });
        }
      }
    });
  }
  Future<void> like() async{
    DatabaseReference like_base = FirebaseDatabase.instance.ref(widget.path).child("likes");
    // to know if a user liked the comment

    if(liked){
      //unlike()
      like_base.child(widget.usermap["uid"]).remove();
    }else{
      //like()
      like_base.child(widget.usermap["uid"]).set("");
    }
  }
  Future<void>check_stats() async{
    like_event = FirebaseDatabase.instance.ref(widget.path).child("likes").onValue.listen((event){
      DataSnapshot snapshot = event.snapshot;
      var _liked = false;
      var _like_list = <String>[];
      for(final snap in snapshot.children){
        if(snap.key.toString() == widget.usermap["uid"].toString()){
          _liked = true;
        }
        _like_list.add(snap.key.toString());
      }
      setState(() {
        like_list = _like_list;
        liked = _liked;
      });
    });
  }

}
