// import 'dart:developer';
// import 'dart:io' as io;
//
// import 'package:flutter/cupertino.dart';
// import 'package:flutter/material.dart';
// import 'package:flutter/services.dart';
// import 'package:google_fonts/google_fonts.dart';
// import 'package:path/path.dart' as path;
// import 'package:video_thumbnail/video_thumbnail.dart';
//
// import 'custom_widgets/header_text.dart';
//
// class Gallery extends StatefulWidget {
//   String mediaType;
//
//   Gallery({this.mediaType = 'all', super.key});
//
//   @override
//   State<Gallery> createState() => _GalleryState();
// }
//
// class _GalleryState extends State<Gallery> {
//   bool is_first = true;
//   List<String> media_folders = [];
//   List<String> naviagtion_history = ["Gallery"];
//   @override
//   void initState() {
//     // TODO: implement initState
//     SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle.light.copyWith(
//         systemNavigationBarIconBrightness: Brightness.dark,
//         systemNavigationBarColor: Colors.white,
//         statusBarIconBrightness: Brightness.dark));
//     super.initState();
//     fetch_media_folders();
//   }
//
//   Future<void> fetch_media_folders() async {
//     List<StorageInfo> storage_info = await PathProviderEx.getStorageInfo();
//     final String external_storage_path =
//         storage_info.length > 0 ? storage_info[1].rootDir : "";
//     final String internal_storage_path = storage_info[0].rootDir;
//     final external_storage_list = external_storage_path != ""
//         ? io.Directory(external_storage_path).listSync()
//         : [];
//
//     List<String> media_folder = [];
//     final media_folder_1 = await listFileDirectories(internal_storage_path);
//     final media_folder_2 = await listFileDirectories(external_storage_path);
//
//     for (var entity in media_folder_1) {
//       media_folder.add(entity);
//     }
//     for (var entity in media_folder_2) {
//       media_folder.add(entity);
//     }
//
//     setState(() {
//       media_folders = media_folder;
//     });
//   }
//
//   List<String> extractFiles(String source_string) {
//     List<String> paths = [];
//
//     void check(String source_string) {
//       for (var subordinate_string in io.Directory(source_string).listSync()) {
//         if (path.basename(subordinate_string.path).startsWith(".")) {
//         } else {
//           if (!path
//               .extension(subordinate_string.path)
//               .toLowerCase()
//               .contains(".")) {
//             if (!io.Directory(subordinate_string.path).listSync().isEmpty) {
//               check(subordinate_string.path);
//             }
//           }
//           if (path
//               .extension(subordinate_string.path)
//               .toLowerCase()
//               .contains(".")) {
//             bool has_mime_files = false;
//             var file = subordinate_string;
//             if (widget.mediaType == 'all') {
//               if ((path.basename(file.path.toLowerCase()).endsWith("mp4") ||
//                       path.basename(file.path.toLowerCase()).endsWith("jpg")) ||
//                   (path.basename(file.path.toLowerCase()).endsWith("img") ||
//                       path.basename(file.path.toLowerCase()).endsWith("png")) ||
//                   path.basename(file.path.toLowerCase()).endsWith("jpeg")) {
//                 has_mime_files = true;
//               }
//             }
//             if (widget.mediaType == 'image') {
//               if (path.basename(file.path.toLowerCase()).endsWith("jpg") ||
//                   (path.basename(file.path.toLowerCase()).endsWith("img") ||
//                       path.basename(file.path.toLowerCase()).endsWith("png")) ||
//                   path.basename(file.path.toLowerCase()).endsWith("jpeg")) {
//                 has_mime_files = true;
//               }
//             }
//             if (widget.mediaType == 'video') {
//               if (path.basename(file.path.toLowerCase()).endsWith("mp4")) {
//                 has_mime_files = true;
//               }
//             }
//             if (!paths.contains(path.dirname(subordinate_string.path))) {
//               if (has_mime_files) {
//                 if (is_first) {
//                   paths.add(path.dirname(subordinate_string.path));
//                 } else {
//                   paths.add(subordinate_string.path);
//                 }
//               }
//             }
//           }
//         }
//       }
//     }
//
//     for (var subordinate_string in io.Directory(source_string).listSync()) {
//       if (path.basename(subordinate_string.path).startsWith(".")) {
//       } else {
//         if (!path
//             .extension(subordinate_string.path)
//             .toLowerCase()
//             .contains(".")) {
//           if (!io.Directory(subordinate_string.path).listSync().isEmpty) {
//             check(subordinate_string.path);
//           }
//         }
//         if (path
//             .extension(subordinate_string.path)
//             .toLowerCase()
//             .contains(".")) {
//           bool has_mime_files = false;
//           var file = subordinate_string;
//           if (widget.mediaType == 'all') {
//             if ((path.basename(file.path.toLowerCase()).endsWith("mp4") ||
//                     path.basename(file.path.toLowerCase()).endsWith("jpg")) ||
//                 (path.basename(file.path.toLowerCase()).endsWith("img") ||
//                     path.basename(file.path.toLowerCase()).endsWith("png")) ||
//                 path.basename(file.path.toLowerCase()).endsWith("jpeg")) {
//               has_mime_files = true;
//             }
//           }
//           if (widget.mediaType == 'image') {
//             if (path.basename(file.path.toLowerCase()).endsWith("jpg") ||
//                 (path.basename(file.path.toLowerCase()).endsWith("img") ||
//                     path.basename(file.path.toLowerCase()).endsWith("png")) ||
//                 path.basename(file.path.toLowerCase()).endsWith("jpeg")) {
//               has_mime_files = true;
//             }
//           }
//           if (widget.mediaType == 'video') {
//             if (path.basename(file.path.toLowerCase()).endsWith("mp4")) {
//               has_mime_files = true;
//             }
//           }
//           if (!paths.contains(path.dirname(subordinate_string.path))) {
//             if (has_mime_files) {
//               if (is_first) {
//                 paths.add(path.dirname(subordinate_string.path));
//               } else {
//                 paths.add(subordinate_string.path);
//               }
//             }
//           }
//         }
//       }
//     }
//
//     log("paths: $paths");
//     return paths;
//   }
//
//   Future<List<String>> listFileDirectories(String storage_path) async {
//     /**final storage_list = io.Directory(storage_path).listSync();
//
//     final List<String> paths = [];
//     void extractFolders(String source_string) async {
//       for (var subordinate_string in io.Directory(source_string).listSync()) {
//         if (path.basename(subordinate_string.path).startsWith(".")) {
//         } else {
//           if (await io.Directory(subordinate_string.path).exists()) {
//             if (!io.Directory(subordinate_string.path).listSync().isEmpty) {
//               extractFolders(subordinate_string.path);
//             }
//           }
//           if (await io.File(subordinate_string.path).exists()) {
//             bool has_mime_files = false;
//             var file = subordinate_string;
//             if (widget.mediaType == 'all') {
//               if ((path.basename(file.path.toLowerCase()).endsWith("mp4") ||
//                       path.basename(file.path.toLowerCase()).endsWith("jpg")) ||
//                   (path.basename(file.path.toLowerCase()).endsWith("img") ||
//                       path.basename(file.path.toLowerCase()).endsWith("png")) ||
//                   path.basename(file.path.toLowerCase()).endsWith("jpeg")) {
//                 has_mime_files = true;
//               }
//             }
//             if (widget.mediaType == 'image') {
//               if (path.basename(file.path.toLowerCase()).endsWith("jpg") ||
//                   (path.basename(file.path.toLowerCase()).endsWith("img") ||
//                       path.basename(file.path.toLowerCase()).endsWith("png")) ||
//                   path.basename(file.path.toLowerCase()).endsWith("jpeg")) {
//                 has_mime_files = true;
//               }
//             }
//             if (widget.mediaType == 'video') {
//               if (path.basename(file.path.toLowerCase()).endsWith("mp4")) {
//                 has_mime_files = true;
//               }
//             }
//             if (!paths.contains(path.dirname(subordinate_string.path))) {
//               if (has_mime_files) {
//                 if (is_first) {
//                   paths.add(path.dirname(subordinate_string.path));
//                 } else {
//                   paths.add(subordinate_string.path);
//                 }
//               }
//             }
//           }
//         }
//       }
//     }
//
//     for (var source_string in storage_list) {
//       if (!path.basename(source_string.path).startsWith(".")) {
//         if (await io.Directory(source_string.path).exists() &&
//             !io.Directory(source_string.path).listSync().isEmpty) {
//           extractFolders(source_string.path);
//         } else {
//           if (await io.File(source_string.path).exists()) {
//             bool has_mime_files = false;
//             var file = source_string;
//             if (widget.mediaType == 'all') {
//               if ((path.basename(file.path.toLowerCase()).endsWith("mp4") ||
//                       path.basename(file.path.toLowerCase()).endsWith("jpg")) ||
//                   (path.basename(file.path.toLowerCase()).endsWith("img") ||
//                       path.basename(file.path.toLowerCase()).endsWith("png")) ||
//                   path.basename(file.path.toLowerCase()).endsWith("jpeg")) {
//                 has_mime_files = true;
//               }
//             }
//             if (widget.mediaType == 'image') {
//               if (path.basename(file.path.toLowerCase()).endsWith("jpg") ||
//                   (path.basename(file.path.toLowerCase()).endsWith("img") ||
//                       path.basename(file.path.toLowerCase()).endsWith("png")) ||
//                   path.basename(file.path.toLowerCase()).endsWith("jpeg")) {
//                 has_mime_files = true;
//               }
//             }
//             if (widget.mediaType == 'video') {
//               if (path.basename(file.path.toLowerCase()).endsWith("mp4")) {
//                 has_mime_files = true;
//               }
//             }
//             if (!paths.contains(path.dirname(source_string.path))) {
//               if (has_mime_files) {
//                 if (is_first) {
//                   paths.add(path.dirname(source_string.path));
//                 } else {
//                   paths.add(source_string.path);
//                 }
//               }
//             }
//           }
//         }
//       }
//     }
//
//     log("paths: $paths");**/
//
//     final storage_list = io.Directory(storage_path).listSync();
//
//     final List<String> paths = [];
//     void extractFolders(String source_string) async {
//       for (var subordinate_string in io.Directory(source_string).listSync()) {
//         if (path.basename(subordinate_string.path).startsWith(".")) {
//         } else {
//           if (await io.Directory(subordinate_string.path).exists()) {
//             if (!io.Directory(subordinate_string.path).listSync().isEmpty) {
//               extractFolders(subordinate_string.path);
//             }
//           }
//           if (await io.File(subordinate_string.path).exists()) {
//             bool has_mime_files = false;
//             var file = subordinate_string;
//             if (widget.mediaType == 'all') {
//               if ((path.basename(file.path.toLowerCase()).endsWith("mp4") ||
//                       path.basename(file.path.toLowerCase()).endsWith("jpg")) ||
//                   (path.basename(file.path.toLowerCase()).endsWith("img") ||
//                       path.basename(file.path.toLowerCase()).endsWith("png")) ||
//                   path.basename(file.path.toLowerCase()).endsWith("jpeg")) {
//                 has_mime_files = true;
//               }
//             }
//             if (widget.mediaType == 'image') {
//               if (path.basename(file.path.toLowerCase()).endsWith("jpg") ||
//                   (path.basename(file.path.toLowerCase()).endsWith("img") ||
//                       path.basename(file.path.toLowerCase()).endsWith("png")) ||
//                   path.basename(file.path.toLowerCase()).endsWith("jpeg")) {
//                 has_mime_files = true;
//               }
//             }
//             if (widget.mediaType == 'video') {
//               if (path.basename(file.path.toLowerCase()).endsWith("mp4")) {
//                 has_mime_files = true;
//               }
//             }
//             if (!paths.contains(subordinate_string.path)) {
//               paths.add(subordinate_string.path);
//             }
//           }
//         }
//       }
//     }
//
//     for (var source_string in storage_list) {
//       if (!path.basename(source_string.path).startsWith(".")) {
//         if (await io.Directory(source_string.path).exists() &&
//             !io.Directory(source_string.path).listSync().isEmpty) {
//           extractFolders(source_string.path);
//         } else {
//           if (await io.File(source_string.path).exists()) {
//             bool has_mime_files = false;
//             var file = source_string;
//             if (widget.mediaType == 'all') {
//               if ((path.basename(file.path.toLowerCase()).endsWith("mp4") ||
//                       path.basename(file.path.toLowerCase()).endsWith("jpg")) ||
//                   (path.basename(file.path.toLowerCase()).endsWith("img") ||
//                       path.basename(file.path.toLowerCase()).endsWith("png")) ||
//                   path.basename(file.path.toLowerCase()).endsWith("jpeg")) {
//                 has_mime_files = true;
//               }
//             }
//             if (widget.mediaType == 'image') {
//               if (path.basename(file.path.toLowerCase()).endsWith("jpg") ||
//                   (path.basename(file.path.toLowerCase()).endsWith("img") ||
//                       path.basename(file.path.toLowerCase()).endsWith("png")) ||
//                   path.basename(file.path.toLowerCase()).endsWith("jpeg")) {
//                 has_mime_files = true;
//               }
//             }
//             if (widget.mediaType == 'video') {
//               if (path.basename(file.path.toLowerCase()).endsWith("mp4")) {
//                 has_mime_files = true;
//               }
//             }
//             if (!paths.contains(path.dirname(source_string.path))) {
//               if (has_mime_files) {
//                 if (is_first) {
//                   paths.add(path.dirname(source_string.path));
//                 } else {
//                   paths.add(source_string.path);
//                 }
//               }
//             }
//           }
//         }
//       }
//     }
//
//     log("paths: $paths");
//
//     return paths;
//   }
//
//   Future<String> getVideoThumbnail(String video_file) async {
//     final thumbnail = await VideoThumbnail.thumbnailFile(
//         video: video_file, imageFormat: ImageFormat.JPEG, quality: 30);
//     return thumbnail.toString();
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       backgroundColor: Colors.white,
//       body: SingleChildScrollView(
//           physics: const BouncingScrollPhysics(),
//           scrollDirection: Axis.vertical,
//           child: Column(children: [
//             Container(
//               width: MediaQuery.of(context).size.width,
//               padding: const EdgeInsets.only(top: 60, left: 9, right: 20),
//               height: 90,
//               alignment: Alignment.bottomCenter,
//               decoration: const BoxDecoration(
//                 color: Colors.white,
//               ),
//               child: Row(
//                 crossAxisAlignment: CrossAxisAlignment.center,
//                 children: [
//                   IconButton(
//                       onPressed: () async {
//                         /**if (naviagtion_history.length == 1) {
//                           Navigator.of(context).pop();
//                         } else {
//                           List<String> _nav = naviagtion_history;
//                           if (_nav.length == 2) {
//                             _nav.removeLast();
//                             setState(() {
//                               media_folders = [];
//                             });
//                             fetch_media_folders();
//                             setState(() {
//                               is_first = true;
//                               naviagtion_history = _nav;
//                               log("navigation history: $_nav");
//                             });
//                           } else {
//                             _nav.removeAt(_nav.length - 1);
//                             setState(() {
//                               media_folders = [];
//                             });
//                             final med = await listFileDirectories(_nav.last);
//                             setState(() {
//                               media_folders = med;
//                               naviagtion_history = _nav;
//                             });
//                           }
//                         }**/
//                         Navigator.of(context).pop();
//                       },
//                       icon: const Icon(
//                         Icons.arrow_back_rounded,
//                         color: Colors.black,
//                       ),
//                       iconSize: 30),
//                   Expanded(child: Container()),
//                 ],
//               ),
//             ),
//             const SizedBox(
//               height: 20,
//             ),
//             HeaderText(
//                 text: path.basename(
//                     naviagtion_history[naviagtion_history.length - 1])),
//             const SizedBox(
//               height: 10,
//             ),
//             Padding(
//               padding: const EdgeInsets.only(left: 20, right: 8),
//               child: GridView.builder(
//                 physics: NeverScrollableScrollPhysics(),
//                 shrinkWrap: true,
//                 gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
//                     crossAxisCount: 3, crossAxisSpacing: 7, mainAxisSpacing: 7),
//                 itemCount: media_folders.length,
//                 itemBuilder: (context, index) {
//                   late var current_file;
//                   current_file = io.File(media_folders[index]);
//                   bool is_file = false;
//                   if (!path.extension(media_folders[index]).contains(".")) {
//                     var files = io.Directory(media_folders[index]).listSync();
//                     current_file = files[0];
//                     if (path.extension(files[0].path).contains(".")) {
//                       if (widget.mediaType == 'all') {
//                         if (path.extension(files[0].path).endsWith("mp4") ||
//                             current_file.path.toLowerCase().endsWith("png") ||
//                             current_file.path.toLowerCase().endsWith("jpeg") ||
//                             current_file.path.toLowerCase().endsWith("jpg") ||
//                             current_file.path.toLowerCase().endsWith("img")) {
//                         } else {
//                           for (var entity in files) {
//                             if (path
//                                 .extension(path.basename(entity.path))
//                                 .contains(".")) {
//                               if (widget.mediaType == 'all') {
//                                 if (path
//                                         .extension(entity.path)
//                                         .endsWith("mp4") ||
//                                     entity.path.toLowerCase().endsWith("png") ||
//                                     entity.path
//                                         .toLowerCase()
//                                         .endsWith("jpeg") ||
//                                     entity.path.toLowerCase().endsWith("jpg") ||
//                                     entity.path.toLowerCase().endsWith("img")) {
//                                   current_file = entity;
//                                 }
//                               }
//                               if (widget.mediaType == 'video') {
//                                 if (path
//                                     .extension(entity.path)
//                                     .endsWith("mp4")) {
//                                   current_file = entity;
//                                 }
//                               }
//                               if (widget.mediaType == 'image') {
//                                 if (entity.path.toLowerCase().endsWith("png") ||
//                                     entity.path
//                                         .toLowerCase()
//                                         .endsWith("jpeg") ||
//                                     entity.path.toLowerCase().endsWith("jpg") ||
//                                     entity.path.toLowerCase().endsWith("img")) {
//                                   current_file = entity;
//                                 }
//                               }
//                             }
//                           }
//                         }
//                       }
//                       if (widget.mediaType == 'video') {
//                         if (path.extension(files[0].path).endsWith("mp4")) {
//                         } else {
//                           for (var entity in files) {
//                             if (path
//                                 .extension(path.basename(entity.path))
//                                 .contains(".")) {
//                               if (widget.mediaType == 'all') {
//                                 if (path
//                                         .extension(entity.path)
//                                         .endsWith("mp4") ||
//                                     entity.path.toLowerCase().endsWith("png") ||
//                                     entity.path
//                                         .toLowerCase()
//                                         .endsWith("jpeg") ||
//                                     entity.path.toLowerCase().endsWith("jpg") ||
//                                     entity.path.toLowerCase().endsWith("img")) {
//                                   current_file = entity;
//                                 }
//                               }
//                               if (widget.mediaType == 'video') {
//                                 if (path
//                                     .extension(entity.path)
//                                     .endsWith("mp4")) {
//                                   current_file = entity;
//                                 }
//                               }
//                               if (widget.mediaType == 'image') {
//                                 if (entity.path.toLowerCase().endsWith("png") ||
//                                     entity.path
//                                         .toLowerCase()
//                                         .endsWith("jpeg") ||
//                                     entity.path.toLowerCase().endsWith("jpg") ||
//                                     entity.path.toLowerCase().endsWith("img")) {
//                                   current_file = entity;
//                                 }
//                               }
//                             }
//                           }
//                         }
//                       }
//                       if (widget.mediaType == 'image') {
//                         if (current_file.path.toLowerCase().endsWith("png") ||
//                             current_file.path.toLowerCase().endsWith("jpeg") ||
//                             current_file.path.toLowerCase().endsWith("jpg") ||
//                             current_file.path.toLowerCase().endsWith("img")) {
//                         } else {
//                           for (var entity in files) {
//                             if (path
//                                 .extension(path.basename(entity.path))
//                                 .contains(".")) {
//                               if (widget.mediaType == 'all') {
//                                 if (path
//                                         .extension(entity.path)
//                                         .endsWith("mp4") ||
//                                     entity.path.toLowerCase().endsWith("png") ||
//                                     entity.path
//                                         .toLowerCase()
//                                         .endsWith("jpeg") ||
//                                     entity.path.toLowerCase().endsWith("jpg") ||
//                                     entity.path.toLowerCase().endsWith("img")) {
//                                   current_file = entity;
//                                 }
//                               }
//                               if (widget.mediaType == 'video') {
//                                 if (path
//                                     .extension(entity.path)
//                                     .endsWith("mp4")) {
//                                   current_file = entity;
//                                 }
//                               }
//                               if (widget.mediaType == 'image') {
//                                 if (entity.path.toLowerCase().endsWith("png") ||
//                                     entity.path
//                                         .toLowerCase()
//                                         .endsWith("jpeg") ||
//                                     entity.path.toLowerCase().endsWith("jpg") ||
//                                     entity.path.toLowerCase().endsWith("img")) {
//                                   current_file = entity;
//                                 }
//                               }
//                             }
//                           }
//                         }
//                       }
//                     } else {
//                       for (var entity in files) {
//                         if (path
//                             .extension(path.basename(entity.path))
//                             .contains(".")) {
//                           if (widget.mediaType == 'all') {
//                             if (path.extension(entity.path).endsWith("mp4") ||
//                                 entity.path.toLowerCase().endsWith("png") ||
//                                 entity.path.toLowerCase().endsWith("jpeg") ||
//                                 entity.path.toLowerCase().endsWith("jpg") ||
//                                 entity.path.toLowerCase().endsWith("img")) {
//                               current_file = entity;
//                             }
//                           }
//                           if (widget.mediaType == 'video') {
//                             if (path.extension(entity.path).endsWith("mp4")) {
//                               current_file = entity;
//                             }
//                           }
//                           if (widget.mediaType == 'image') {
//                             if (entity.path.toLowerCase().endsWith("png") ||
//                                 entity.path.toLowerCase().endsWith("jpeg") ||
//                                 entity.path.toLowerCase().endsWith("jpg") ||
//                                 entity.path.toLowerCase().endsWith("img")) {
//                               current_file = entity;
//                             }
//                           }
//                         }
//                       }
//                     }
//                   } else {
//                     if (path.extension(media_folders[index]).contains(".")) {
//                       is_file = true;
//                       current_file = io.File(media_folders[index]);
//                     }
//                   }
//
//                   bool is_image_file =
//                       current_file.path.toLowerCase().endsWith("png") ||
//                           current_file.path.toLowerCase().endsWith("jpeg") ||
//                           current_file.path.toLowerCase().endsWith("jpg") ||
//                           current_file.path.toLowerCase().endsWith("img");
//                   return GestureDetector(
//                     onTap: () async {
//                       /**if (!is_file) {
//                         List<String> _nav = naviagtion_history;
//                         _nav.add(media_folders[index]);
//                         final med =
//                             await listFileDirectories(media_folders[index]);
//                         setState(() {
//                           naviagtion_history = _nav;
//                           media_folders = [];
//                           media_folders = med;
//                           is_first = false;
//                           log("navigation history: $_nav");
//                         });
//                       }**/
//                     },
//                     child: is_image_file
//                         ? Container(
//                             width: 75,
//                             height: 75,
//                             padding:
//                                 EdgeInsets.only(left: 8, bottom: 10, right: 8),
//                             alignment: Alignment.bottomCenter,
//                             decoration: BoxDecoration(
//                                 shape: BoxShape.rectangle,
//                                 borderRadius: BorderRadius.circular(15),
//                                 image: DecorationImage(
//                                     image:
//                                         FileImage(io.File(current_file.path)),
//                                     fit: BoxFit.cover)),
//                             child: Row(
//                               children: [
//                                 Icon(
//                                   CupertinoIcons.folder_fill,
//                                   color: Colors.white,
//                                   size: 15,
//                                 ),
//                                 SizedBox(
//                                   width: 3,
//                                 ),
//                                 Expanded(
//                                   child: Text(
//                                     path.basename(media_folders[index]),
//                                     maxLines: 1,
//                                     style: GoogleFonts.varelaRound(
//                                         color: Colors.white,
//                                         textStyle: TextStyle(
//                                           overflow: TextOverflow.ellipsis,
//                                         ),
//                                         shadows: [
//                                           Shadow(
//                                               color:
//                                                   Colors.black.withOpacity(0.7),
//                                               blurRadius: 1,
//                                               offset: Offset(1, 1))
//                                         ],
//                                         fontWeight: FontWeight.bold,
//                                         fontSize: 10),
//                                   ),
//                                 )
//                               ],
//                             ),
//                           )
//                         : FutureBuilder(
//                             future: getVideoThumbnail(current_file.path),
//                             builder: (context, snapshot) => snapshot.hasData &&
//                                     snapshot.connectionState ==
//                                         ConnectionState.done
//                                 ? Container(
//                                     width: 75,
//                                     height: 75,
//                                     padding: EdgeInsets.only(
//                                         left: 8, bottom: 10, right: 8),
//                                     alignment: Alignment.bottomCenter,
//                                     decoration: BoxDecoration(
//                                         shape: BoxShape.rectangle,
//                                         borderRadius: BorderRadius.circular(15),
//                                         image: DecorationImage(
//                                             image: FileImage(io.File(
//                                                 snapshot.data.toString())),
//                                             fit: BoxFit.cover)),
//                                     child: Row(
//                                       children: [
//                                         Icon(
//                                           CupertinoIcons.folder_fill,
//                                           color: Colors.white,
//                                           size: 15,
//                                         ),
//                                         SizedBox(
//                                           width: 3,
//                                         ),
//                                         Expanded(
//                                           child: Text(
//                                             path.basename(media_folders[index]),
//                                             maxLines: 1,
//                                             style: GoogleFonts.varelaRound(
//                                                 color: Colors.white,
//                                                 textStyle: TextStyle(
//                                                   overflow:
//                                                       TextOverflow.ellipsis,
//                                                 ),
//                                                 shadows: [
//                                                   Shadow(
//                                                       color: Colors.black
//                                                           .withOpacity(0.7),
//                                                       blurRadius: 1,
//                                                       offset: Offset(1, 1))
//                                                 ],
//                                                 fontWeight: FontWeight.bold,
//                                                 fontSize: 10),
//                                           ),
//                                         )
//                                       ],
//                                     ),
//                                   )
//                                 : Container(
//                                     width: 75,
//                                     height: 75,
//                                     padding: EdgeInsets.only(
//                                         left: 8, bottom: 10, right: 8),
//                                     alignment: Alignment.bottomCenter,
//                                     decoration: BoxDecoration(
//                                         shape: BoxShape.rectangle,
//                                         borderRadius: BorderRadius.circular(15),
//                                         color: Colors.grey.withOpacity(0.15)),
//                                     child: Row(
//                                       children: [
//                                         Icon(
//                                           CupertinoIcons.folder_fill,
//                                           color: Colors.white,
//                                           size: 15,
//                                         ),
//                                         SizedBox(
//                                           width: 3,
//                                         ),
//                                         Expanded(
//                                           child: Text(
//                                             path.basename(media_folders[index]),
//                                             maxLines: 1,
//                                             style: GoogleFonts.varelaRound(
//                                                 color: Colors.white,
//                                                 textStyle: TextStyle(
//                                                   overflow:
//                                                       TextOverflow.ellipsis,
//                                                 ),
//                                                 shadows: [
//                                                   Shadow(
//                                                       color: Colors.black
//                                                           .withOpacity(0.7),
//                                                       blurRadius: 1,
//                                                       offset: Offset(1, 1))
//                                                 ],
//                                                 fontWeight: FontWeight.bold,
//                                                 fontSize: 10),
//                                           ),
//                                         )
//                                       ],
//                                     ),
//                                   )),
//                   );
//                 },
//               ),
//             )
//           ])),
//     );
//   }
// }
