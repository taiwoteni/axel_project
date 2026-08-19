import "dart:convert";
import "dart:developer";

import "package:flutter/cupertino.dart";
import "package:flutter/material.dart";
import "package:gap/gap.dart";
import "package:google_fonts/google_fonts.dart";
import "package:lottie/lottie.dart";
import "package:firebase_database/firebase_database.dart";
import "package:video_thumbnail/video_thumbnail.dart";

import "../../classes/video_thumb.dart";

class OnlyReels extends StatefulWidget {
  Map<dynamic, dynamic> usermap;
  OnlyReels({super.key, required this.usermap});

  @override
  State<OnlyReels> createState() => _OnlyReelsState();
}

class _OnlyReelsState extends State<OnlyReels> {
  late Map<dynamic, dynamic> usermap;
  var posts = <Map<dynamic,dynamic>>[];
  DatabaseReference reference = FirebaseDatabase.instance.ref().child("handles").child("reels");

  @override
  void initState() {
    usermap = widget.usermap;
    listPosts(reference);
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return posts.length != 0
        ? GridView.builder(
      padding: const EdgeInsets.symmetric(horizontal:0),
      gridDelegate: items_delegate(),
      itemCount: posts.length,
      physics: NeverScrollableScrollPhysics(),
      itemBuilder: (context, index) {
        var attachment = posts[index]["attachments"].toString();
        return Stack(
          children: [
            FutureBuilder(
                future: video_thumbnail(attachment.toString()),
                builder: (context, snapshot) {
                  return snapshot.hasData? Image.memory(
                    base64Decode(snapshot.requireData),
                    fit: BoxFit.cover,
                    width: double.maxFinite,
                    height: double.maxFinite,
                  ):Container(width: double.maxFinite, height: double.maxFinite, color: Theme.of(context).colorScheme.tertiary,);
                }
            ),
            Positioned(
                bottom: 7,
                right: 7,
                child: Icon(CupertinoIcons.play_arrow,  color:Colors.white, size: 22,))
          ],
        );
      },
    )
        : Expanded(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: double.maxFinite,
            height: 170,
            decoration: BoxDecoration(
              image: DecorationImage(image: AssetImage("images/illustrations/no-reels.png"),
                  fit: BoxFit.contain),
            ),
          ),
          Gap(10),
          Text(
            "No Reels",
            textAlign: TextAlign.center,
            style: GoogleFonts.varelaRound(
                fontSize: 15,
                color: Theme.of(context).colorScheme.primary,
                fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }
  SliverGridDelegateWithFixedCrossAxisCount items_delegate() {
    return const SliverGridDelegateWithFixedCrossAxisCount(
      crossAxisCount: 3,
      crossAxisSpacing: 2,
      mainAxisSpacing: 2,
      childAspectRatio: 0.75,
    );
  }

  Future<String> video_thumbnail(String video_file) async {
    final _thumbnail = await CachedThumbnail.get_thumbnail_data(video_file);
    if(_thumbnail.isNotEmpty && _thumbnail != null){
      log("using saved thumbnail");
      return base64UrlEncode(_thumbnail);
    }
    else{
      log("loading_thumbnail");
      final thumbnail = await VideoThumbnail.thumbnailData(video: video_file, imageFormat: ImageFormat.JPEG, quality: 60);
      var bytes = base64UrlEncode(thumbnail!.toList());
      CachedThumbnail.save_thumbnail_data(video_file, thumbnail!.toList());
      return bytes;
    }

  }
  Future<void> listPosts(DatabaseReference reference) async {
    DatabaseReference ref =
    FirebaseDatabase.instance.ref().child("handles").child("reels");
    List<Map<dynamic, dynamic>> list = [];

    ref.orderByKey().once(DatabaseEventType.value).then((event) {
      for (final child in event.snapshot.children) {
        if (child.key == usermap["uid"].toString()) {
          Map<dynamic, dynamic> source_map =
          child.value as Map<dynamic, dynamic>;
          source_map.forEach((key, value) {
            Map<dynamic, dynamic> map = value;
            if (map.containsKey("likes")) {
              map.remove("likes");
            }
            if (map.containsKey("comments")) {
              map.remove("comments");
            }
            list.add(map);
          });
        }
      }
      list.sort((a, b) => b["time"].toString().compareTo(a["time"].toString()));
      setState(() {
        posts = list;
      });
    });
  }

}
