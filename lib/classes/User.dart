import "package:flutter/material.dart";
import 'package:shared_preferences/shared_preferences.dart';

class User{
  /*String name;
  String nickname;
  String profile;
  String email;
  String password;
  String uid;
  String bio;
  List<Map<dynamic, dynamic>> followers;
  List<Map<dynamic, dynamic>> following;
  List<Map<dynamic, dynamic>> friends;*/

  Map<dynamic, dynamic> user;

  User({
    required this.user,
   /*required this.name,
    required this.nickname,
    required this.email,
    required this.uid,
    this.bio = "",
    this.password = "",
    this.profile = "",
    this.followers = const [],
    this.following = const [],
    this.friends = const [],*/
  });

  bool containsDetail(String detail){
    return user.containsKey(detail);
  }
  dynamic detail(String detail){
    return user[detail];
  }
  Map<dynamic, dynamic> data(){
    return user;
  }


}