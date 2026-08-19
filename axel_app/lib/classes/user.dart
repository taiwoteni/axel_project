import 'dart:convert';

import 'package:firebase_database/firebase_database.dart';
import 'dart:async';

import 'package:flutter/cupertino.dart';
class User{

   Map<dynamic, dynamic>? user;

   User.fromJson(final Map<dynamic,dynamic> json){
    this.user = json;
  }
   User.fromJsonString(final String jsonString){
     this.user = jsonDecode(jsonString) as Map<dynamic,dynamic>;
   }

   void setDetail({required String key, required String value})=> user![key] = value;

  get name =>  user!["name"].toString();
  get profile => user!["profile"].toString();
  get bio => user!["bio"].toString();
  get nickname => user!["nickname"].toString();
  get uid => user!["uid"].toString();
  get email =>user!["email"].toString();


  List<Map<dynamic,dynamic>> followers(){
    var _followers = <Map<dynamic,dynamic>>[];
    var _followers_gson = (user!["followers"]??{}) as Map<dynamic,dynamic>;

    _followers_gson.forEach((key, value) {
      _followers.add(value);
    });

    return _followers;
  }
  List<Map<dynamic,dynamic>> followings(){
    var _followers = <Map<dynamic,dynamic>>[];
    var _followers_gson = (user!["following"]??{}) as Map<dynamic,dynamic>;

    _followers_gson.forEach((key, value) {
      _followers.add(value);
    });

    return _followers;
  }
  get hasBio => user!["bio"] != null;
  get isOnline =>user!["online"];
  get isVerified =>user!["verified"]?? false;
  get hasStory =>  user!.containsKey("story");
  bool isFollowing({required User current_user}){
    bool _following = false;
    for(final follower in followers()){
      if(follower["uid"].toString() == current_user.uid){
        _following = true;
      }
    }

    return _following;
  }

  Future<void> follow({required User current_user})async{
    DatabaseReference user_ref = FirebaseDatabase.instance.ref("users/${uid}/followers");
    user_ref.child(current_user.uid).set({
      "name":current_user.nickname,
      "profile":current_user.profile,
      "uid":current_user.uid
    }).whenComplete(() =>debugPrint("successfully followed ${nickname}"));
  }
  Future<void> unfollow({required User current_user})async{
    DatabaseReference user_ref = FirebaseDatabase.instance.ref("users/${uid}/followers");
    user_ref.child(current_user.uid).remove().whenComplete(() =>debugPrint("successfully unfollowed ${nickname}"));
  }
  Future<void> send_friend_request({required User current_user})async{
     var request_ref = FirebaseDatabase.instance.ref("requests/${uid}");
     request_ref.child(current_user.uid).set({
       "name":current_user.nickname,
       "profile":current_user.profile,
       "uid":current_user.uid,
       "time":DateTime.now().toString(),
       "verified":current_user.isVerified,
     }).whenComplete(() =>debugPrint("sent friend request to ${nickname}"));
   }
  Future<void> delete_friend_request({required User current_user})async{
     var request_ref = FirebaseDatabase.instance.ref("requests/${uid}");
     request_ref.child(current_user.uid).remove().whenComplete(() =>debugPrint("deleted friend request to ${nickname}"));
   }


}