import 'dart:convert';

import 'package:axel_project/ui/custom_widgets/verified_icon.dart';
import 'package:gap/gap.dart';

import 'image_decorations.dart';
import 'story_widget.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

class CommentWidget extends StatefulWidget {
  final Map<dynamic, dynamic> comment;
  CommentWidget({super.key, required this.comment});

  @override
  State<CommentWidget> createState() => _CommentWidgetState();
}
class _CommentWidgetState extends State<CommentWidget> {
  bool has_loaded_data = false;
  Map<dynamic, dynamic> user = {};
  Map<dynamic, dynamic> comment = {};
  Map<dynamic, dynamic> usermap = {};

  Future<void> initializeUserdata() async {
    final SharedPreferences user_store = await SharedPreferences.getInstance();
    String gsonString = user_store.getString("userdata").toString();
    usermap = json.decode(gsonString);

  }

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

  @override
  void initState() {
    comment = widget.comment;
    initializeUserdata();
    check_for_updated_user();
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: StoryWidget(
        boxDec: comment.containsKey("profile")
            ? customImageDec(comment["profile"].toString())
            : defaultImageDec(),
        size: 30,
        first_spacing: 0,
        second_spacing: 0,
      ),
      title: Row(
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
            child:VerifiedIcon(size: 20),
          ),
        ],
      ),
      subtitle: Text(comment["comment"].toString(), style: GoogleFonts.varelaRound(
          fontSize: 14, color: Theme.of(context).colorScheme.secondary, fontWeight: FontWeight.w500),),

    );
  }
}
