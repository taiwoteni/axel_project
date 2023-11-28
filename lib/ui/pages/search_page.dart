import '../custom_widgets/image_decorations.dart';
import '../custom_widgets/story_widget.dart';
import '../custom_widgets/verified_icon.dart';
import '../pages/handle_page.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lottie/lottie.dart';

import '../custom_widgets/header_text.dart';

class SearchPage extends StatefulWidget {
  Map<dynamic,dynamic> usermap;
  SearchPage({super.key, required this.usermap});

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  DatabaseReference searcher = FirebaseDatabase.instance.ref();
  User? current_user = FirebaseAuth.instance.currentUser;
  late TextEditingController search_controller;
  bool has_searched = false;
  bool can_find_result = true;
  List<Map<dynamic, dynamic>> search_results = [];
  String search_type = "users";

  @override
  void initState() {
    search_controller = TextEditingController();
    search_bar_on_changed("");
    super.initState();
  }

  Widget header_section() => Column(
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
          HeaderText(text: "Search"),
          const SizedBox(
            height: 20,
          ),
        ],
      );

  Widget Function(BuildContext context, int index) user_item_builder(
          List array) =>
      (context, index) {
        late List followers = [];
        FirebaseDatabase.instance
            .ref()
            .child("users")
            .child(array[index]["uid"])
            .child("followers")
            .onValue
            .listen((value) {
          List _followers = [];
          for (final snap in value.snapshot.children) {
            Map<dynamic, dynamic> map = snap.value as Map<dynamic, dynamic>;
            _followers.add(map);
          }
          followers = _followers;
        });
        return ListTile(
          onTap: () => Navigator.of(context).push(MaterialPageRoute(
            builder: (context) => HandlePage(usermap: array[index], current_user_map: widget.usermap,),
          )),
          contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 0),
          leading: StoryWidget(
            boxDec: array[index].containsKey("profile")
                ? customImageDec(array[index]["profile"].toString())
                : defaultImageDec(),
            size: 47,
            first_spacing: 0,
            second_spacing: 0,
          ),
          horizontalTitleGap: 5,
          title: Row(
            children: [
              Text(array[index]["name"].toString()),
              SizedBox(
                width: 5,
              ),
              Visibility(
                visible: array[index]!["verified"] == true,
                child: VerifiedIcon()
              ),
            ],
          ),
          subtitle: Text(" ${array[index]["nickname"].toString()}", style: GoogleFonts.varelaRound(
            color: Theme.of(context).colorScheme.secondary,
            fontWeight: FontWeight.w500,
            fontSize: 12,
          ),),
          titleTextStyle: GoogleFonts.varelaRound(
            color: Theme.of(context).colorScheme.primary,
            fontWeight: FontWeight.w600,
            fontSize: 14,
          ),
        );
      };
  Widget Function(BuildContext context, int index) post_item_builder(
          List array) =>
      (context, index) => ListTile();
  Widget Function(BuildContext context, int index) reels_item_builder(
          List array) =>
      (context, index) => ListTile();

  Future<void> search_bar_on_changed(String text) async {
    if (search_type == "users") {
      searcher.child("users").once(DatabaseEventType.value).then((value) {
        List<Map<dynamic, dynamic>> result = [];
        DataSnapshot snap = value.snapshot;
        for (final snap_child in snap.children) {
          Map<dynamic, dynamic> user =
              snap_child.value as Map<dynamic, dynamic>;
          if (text.trim() == "" ||
              user["name"].toString().toLowerCase().contains(text.trim().toLowerCase()) ||
              user["nickname"].toString().toLowerCase().contains(text.trim().toLowerCase())) {
            if (current_user!.uid != user["uid"].toString()) {
              result.add(user);
              setState(() {
                can_find_result = true;
              });
            } else {
              if (result.length == 0) {
                setState(() {
                  can_find_result = false;
                });
              }
            }
          } else {
            if (result.length == 0) {
              setState(() {
                can_find_result = false;
              });
            }
          }
        }
        result.sort((a, b) {
          if ((b.containsKey("verified")
                  ? (b["verified"] == true ? 1 : 0)
                  : 0) ==
              (a.containsKey("verified")
                  ? (a["verified"] == true ? 1 : 0)
                  : 0)) {
            if (a.containsKey("followers") && b.containsKey("followers")) {
              Map<dynamic, dynamic> a_followers =
                  a["followers"] as Map<dynamic, dynamic>;
              Map<dynamic, dynamic> b_followers =
                  a["followers"] as Map<dynamic, dynamic>;
              return b_followers.length.compareTo(a_followers.length);
            } else {
              return (b.containsKey("followers") ? 1 : 0)
                  .compareTo((a.containsKey("followers") ? 1 : 0));
            }
          } else {
            return (b.containsKey("verified")
                    ? (b["verified"] == true ? 1 : 0)
                    : 0)
                .compareTo((a.containsKey("verified")
                    ? (a["verified"] == true ? 1 : 0)
                    : 0));
          }
        });
        setState(() {
          search_results = result;
        });
      });
    }
  }

  @override
  void dispose() {
    search_controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.background,
      body: Container(
        width: MediaQuery.of(context).size.width,
        height: MediaQuery.of(context).size.height,
        child: SingleChildScrollView(
          physics: BouncingScrollPhysics(),
          child: Column(
            children: [
              header_section(),
              Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 0),
                  child: search_bar(search_controller, "Search..")),
              Padding(
                padding: EdgeInsets.symmetric(
                    horizontal: search_type != "posts" ? 6 : 0),
                child: ListView.builder(
                  itemCount: search_results.length,
                  shrinkWrap: true,
                  physics: NeverScrollableScrollPhysics(),
                  itemBuilder: search_type == "users"
                      ? user_item_builder(search_results)
                      : (search_type == "posts"
                          ? post_item_builder(search_results)
                          : reels_item_builder(search_results)),
                ),
              ),
              Visibility(
                  visible: !can_find_result,
                  child: Lottie.asset("lottie/search.json",
                      repeat: true,
                      width: double.maxFinite,
                      height: 220,
                      fit: BoxFit.contain))
            ],
          ),
        ),
      ),
    );
  }

  Widget search_bar(
    TextEditingController controller,
    String hint) =>
      Container(
        width: double.maxFinite,
        // height: 40,
        padding: EdgeInsets.only(left:15, right: 10),
        alignment: Alignment.centerLeft,
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(15), color: Theme.of(context).colorScheme.tertiary),
        child: TextFormField(
          controller: controller,
          enableSuggestions: true,
          onChanged: (new_value) => search_bar_on_changed(new_value),
          obscureText: false,
          autocorrect: false,
          maxLines: 1,
          scrollPadding: EdgeInsets.zero,

          textAlign: TextAlign.left,
          textInputAction: TextInputAction.unspecified,
          cursorColor: Colors.blue,
          style: GoogleFonts.varelaRound(fontSize: 10, color: Theme.of(context).colorScheme.primary, fontWeight: FontWeight.w600),
          decoration: InputDecoration(
            border: InputBorder.none,
            contentPadding: EdgeInsets.zero,
            hintText: hint,
            hintStyle: GoogleFonts.varelaRound(color: Theme.of(context).colorScheme.secondary, fontWeight: FontWeight.w600),
            filled: false,
            fillColor: Colors.transparent,
            floatingLabelBehavior: FloatingLabelBehavior.never,
          ),
        ),
      );
}
