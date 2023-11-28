import 'dart:developer';

import 'package:axel_project/classes/saved_hive_boxes.dart';
import 'package:hive/hive.dart';
import 'package:hive_flutter/hive_flutter.dart';

part 'video_thumb.g.dart';

@HiveType(typeId: 1)
class CachedThumbnail{
  @HiveField(0)
  String video_url;
  @HiveField(1)
  List<int> thumbnail_data;
 CachedThumbnail(this.video_url, this.thumbnail_data);


  static Future<void> save_thumbnail_data(String videoUrl, List<int> thumbnailData) async {
    log("saving thumbnail data");
    final box = thumbnail_box;
    final thumbnail = CachedThumbnail(videoUrl, thumbnailData);
    await box.put(videoUrl, thumbnail);
  }
  static Future<List<int>> get_thumbnail_data(String videoUrl) async {
    final box = thumbnail_box;
    final thumbnail = box.get(videoUrl);
    log("getting cached thumbnail");
    return thumbnail?.thumbnail_data?? [];
  }

}