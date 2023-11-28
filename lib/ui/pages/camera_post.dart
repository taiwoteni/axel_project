import 'dart:async';
import 'dart:developer';
import 'dart:io' as io;
import 'package:lottie/lottie.dart';
import 'package:path/path.dart' as path;
import 'package:axel_project/main.dart';
import '../post.dart';
import '../reel_post.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:camera/camera.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker_plus/image_picker_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:video_player/video_player.dart';

import 'package:axel_project/classes/player.dart';

class CameraPost extends StatefulWidget {
  var usermap = <dynamic,dynamic>{};
  CameraPost({super.key, required this.usermap});

  @override
  State<CameraPost> createState() => _CameraPostState();
}

class _CameraPostState extends State<CameraPost>
    with TickerProviderStateMixin{
  late TabController tab_controller;
  late TabBar tab;
  IconData camera_icon = Icons.camera;
  Color cam_color = Colors.blue;
  bool camera_denied = false;
  bool just_captured = false;
  bool flash_mode = true;
  String current_video = "";
  late VideoPlayerController controller;
  late Timer t;
  bool selfie_mode = false;
  String type = "PICTURE";
  int seconds = 0;
  List<XFile> camera_captures = [];
  late CameraController camera_controller;
  String mode = "POST";

  void initializeCamera() {
    log(cameras.toString());

    for (final camera in cameras) {
      if (!selfie_mode) {
        if (camera.lensDirection == CameraLensDirection.back) {
          camera_controller =
              CameraController(camera, ResolutionPreset.ultraHigh);
        }
      } else {
        camera_controller =
            CameraController(cameras[0], ResolutionPreset.ultraHigh);
      }
    }

    camera_controller.initialize().then((_) {
      if (!mounted) {
        return;
      }
      camera_controller.setFlashMode(flash_mode==true?FlashMode.always:FlashMode.off);
      setState(() {});
      log(camera_controller.value.aspectRatio.toString());
      log("Camera not denied");
    }).catchError((Object e) {
      if (e is CameraException) {
        switch (e.code) {
          case 'CameraAccessDenied':
            log("Camera Denied");
            setState(() {
              camera_denied = true;
            });
            break;
          default:
            log(e.description.toString());
            break;
        }
      }
    });
  }
  Future<void> displayImage(SelectedImagesDetails b) async {
    List<String> files = [];
    for (SelectedByte b in b.selectedFiles) {
      files.add(b.selectedFile.path);
    }
    if (mode == "POST") {
      await Navigator.of(context).push(new MaterialPageRoute(
        builder: (context) => PostPage(files: files, usermap: widget.usermap,),
      ));
    }
    if (mode == "REEL") {
      await Navigator.of(context).push(new MaterialPageRoute(
        builder: (context) => ReelPost(video: files[0], usermap: widget.usermap,),
      ));
    }
    setState(() {
      camera_captures = [];
    });
  }
  Future<void> use_camera_capture(List<XFile> files) async {
    List<String> captures = [];
    for (XFile file in files) {
      captures.add(file.path);
    }
    if(mode == "POST") {
      await Navigator.of(context).push(new MaterialPageRoute(
        builder: (context) => PostPage(files: captures, usermap: widget.usermap,),
      ));
    }
    if(mode == "REEL") {
      await Navigator.of(context).push(new MaterialPageRoute(
        builder: (context) => ReelPost(video: captures[0], usermap: widget.usermap,),
      ));
    }
    setState(() {
      just_captured = false;
      type = "PICTURE";
      camera_captures = [];
    });

  }

  @override
  void initState() {
    // TODO: implement initState
    tab_controller = TabController(
      length: 3,
      vsync: this,
      initialIndex: 1,
    );
    initializeCamera();
    super.initState();
  }
  @override
  void dispose() {
    if(mounted) {
      camera_controller.dispose();
      log("camera disposed");
    }
    tab_controller.dispose();


    super.dispose();
  }

  Future<void> toggle_selfie() async {
    try {
      await camera_controller.dispose();
    } on CameraException catch (e) {
      log("error $e");
    }
    initializeCamera();
  }
  Future<void> take_picture() async {
    try {
      if (flash_mode) {
        camera_controller.setFlashMode(FlashMode.auto);
      } else {
        camera_controller.setFlashMode(FlashMode.off);
      }
      camera_controller.takePicture().then((value) {
        Player.play_asset_sound('audio/take_picture_1.wav');
        XFile picture = value;
        camera_captures.add(picture);
        setState(() {
          type = "PICTURE";
          just_captured = true;
        });
      });

    } on CameraException catch (e) {
      log("Camera error: $e");
      return null;
    }
  }
  Future<void> record_video() async{
    try {
      if (flash_mode) {
        camera_controller.setFlashMode(FlashMode.auto);
      } else {
        camera_controller.setFlashMode(FlashMode.off);
      }
      //video name
      String _path = path.join((await getApplicationDocumentsDirectory()).path, "${DateTime.now()}.mp4");
      //start recording video
      await camera_controller.startVideoRecording();
      startTimer();
      setState(() {
        type = "VIDEO";
      });

    } on CameraException catch (e) {
      log("Camera error: $e");
      return null;
    }
  }
  Future<void> stop_video() async{
    try{
      await camera_controller.stopVideoRecording().then((video){
        stopTimer();
        setState(() {});
        camera_captures.add(video);
        use_camera_capture(camera_captures);
      });
    }on CameraException catch (e) {
      log("Camera error: $e");
      return null;
    }
}
  Future<VideoPlayerController> initialize_video()async{
    VideoPlayerController _controller = VideoPlayerController.file(io.File(camera_captures.last.path));
    await _controller.initialize().then((_) {setState(() {});});
    _controller.addListener(() { });
    _controller.setLooping(true);
    _controller.setVolume(1);
    setState(() {
      controller = _controller;
    });
    return _controller;

  }
  void startTimer(){
    t = new Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() {
        seconds++;
      });
    });
}
  void stopTimer(){
    t?.cancel();
    setState(() {
      seconds =0;
    });
}
  SliverGridDelegateWithFixedCrossAxisCount _sliverGrid3Delegate() {
    return const SliverGridDelegateWithFixedCrossAxisCount(
      crossAxisCount: 3,
      crossAxisSpacing: 2,
      mainAxisSpacing: 2,
      childAspectRatio: 0.75,
    );
  }
  void show_media_bottom_sheet() {
    showModalBottomSheet(
        context: context,
        constraints: BoxConstraints(maxHeight: 200),
        enableDrag: true,
        isScrollControlled: true,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(30))),
        backgroundColor: Theme.of(context).colorScheme.tertiary,
        builder: (BuildContext context) {
          return SingleChildScrollView(
            child: Column(
              children: [
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 20, vertical: 20),
                  child: Text(
                    "Select media",
                    textAlign: TextAlign.start,
                    style: GoogleFonts.varelaRound(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).colorScheme.primary),
                  ),
                ),
                GestureDetector(
                  onTap: () async {
                    ImagePickerPlus picker = ImagePickerPlus(context);
                    SelectedImagesDetails? details = await picker.pickImage(
                        galleryDisplaySettings: GalleryDisplaySettings(
                           maximumSelection: 7,
                            appTheme: AppTheme(
                                focusColor: Theme.of(context).colorScheme.primary,
                                primaryColor: Theme.of(context).colorScheme.background),
                            gridDelegate: _sliverGrid3Delegate()),
                        source: ImageSource.gallery,
                        multiImages: true);
                    if (details != null) {
                      await displayImage(details);
                    }
                  },
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: Colors.green,
                      radius: 23,
                      child: Icon(
                        Icons.image_rounded,
                        size: 22,
                        color: Colors.white,
                      ),
                    ),
                    title: Text("Image"),
                    titleTextStyle: GoogleFonts.varelaRound(
                        color: Theme.of(context).colorScheme.primary,
                        fontSize: 15,
                        fontWeight: FontWeight.w700),
                  ),
                ),
                SizedBox(
                  height: 5,
                ),
                GestureDetector(
                  onTap: () async {
                    ImagePickerPlus picker = ImagePickerPlus(context);
                    SelectedImagesDetails? details = await picker.pickVideo(
                        galleryDisplaySettings: GalleryDisplaySettings(
                            appTheme: AppTheme(
                                focusColor: Theme.of(context).colorScheme.primary,
                                primaryColor: Theme.of(context).colorScheme.background),
                            gridDelegate: _sliverGrid3Delegate()),
                        source: ImageSource.gallery,
                        multiVideos: true);
                    if (details != null) {
                      await displayImage(details);
                    }
                  },
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: Colors.redAccent,
                      radius: 23,
                      child: Icon(
                        CupertinoIcons.play_circle_fill,
                        size: 22,
                        color: Colors.white,
                      ),
                    ),
                    title: Text("Video"),
                    titleTextStyle: GoogleFonts.varelaRound(
                        color: Theme.of(context).colorScheme.primary,
                        fontSize: 15,
                        fontWeight: FontWeight.w700),
                  ),
                ),
                SizedBox(height: 20,)
              ],
            ),
          );
        });
  }
  List<Tab> tabs = [
    Tab(
      text: "Reel",
    ),
    Tab(
      text: "Post",
    ),
    Tab(
      text: "Story",
    ),

  ];
  Widget bottom_section() {
    return Container(

      alignment: Alignment.center,
      decoration: BoxDecoration(color: Theme.of(context).colorScheme.background.withOpacity(0.3), borderRadius: BorderRadius.circular(30)),
      padding: EdgeInsets.symmetric(vertical: 25, horizontal: 5),
      child: Column(
        mainAxisSize: MainAxisSize.max,
        crossAxisAlignment: CrossAxisAlignment.center,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
        ...List.generate(tabs.length, (index) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 15),
          child: GestureDetector(
            onTap: ()=>setState(()=>mode = tabs[index].text.toString().toUpperCase()),
            child: Text(
              tabs[index].text.toString(),
                style: GoogleFonts.roboto(fontWeight: FontWeight.w700, fontSize: 12, color:mode.toLowerCase()==tabs[index].text.toString().toLowerCase()? Theme.of(context).colorScheme.primary: Theme.of(context).colorScheme.secondary)),
          ),))
      ],)
    );
  }
  Widget empty_camera() {
    return Column(
      mainAxisSize: MainAxisSize.max,
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Lottie.asset(width: 100, height: 100, "lottie/second_loading.json", reverse: true, repeat: true),

      ],
    );
  }
  Widget captured_picture() {
    return Stack(
      children: [
        Container(
          width:MediaQuery.of(context).size.width,
          height: double.maxFinite,
          child:type!="VIDEO"?
          Image.file(io.File(camera_captures.last.path), width: double.maxFinite, height: double.maxFinite, fit: BoxFit.cover,):
          FutureBuilder(
            future: initialize_video(),
            builder: (context, snapshot) {
              if(snapshot.hasData) {
                snapshot.requireData.play();
                return AspectRatio(aspectRatio: controller.value.aspectRatio,
                    child: VideoPlayer(snapshot.requireData));
              }
              else{
                return empty_camera();
              }
            },),
        ),
        Positioned(
          bottom: 40,
          right: 0,
          left: 0,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              GestureDetector(
                onTap: () {
                  setState(() {
                    camera_captures.removeLast();
                    just_captured = false;
                  });
                },
                child: Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.background.withOpacity(0.3),
                    shape: BoxShape.circle,
                  ),
                  margin: EdgeInsets.only(right: 20),
                  alignment: Alignment.center,
                  child: Icon(
                    CupertinoIcons.clear_thick,
                    color: Colors.white,
                    size: 30,
                  ),
                ),
              ),
              GestureDetector(
                onTap: () {
                  use_camera_capture(camera_captures);
                },
                child: Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.background.withOpacity(0.3),
                    shape: BoxShape.circle,
                  ),
                  margin: EdgeInsets.only(left: 20),
                  alignment: Alignment.center,
                  child: Icon(
                    Icons.send_rounded,
                    color: Colors.white,
                    size: 30,
                  ),
                ),
              ),
            ],
          ),
        )
      ],
    );
  }
  @override
  Widget build(BuildContext context) {
    DecorationImage def_decoration() {
      return DecorationImage(
          image: AssetImage("images/illustrations/avatar.png"),
          fit: BoxFit.cover);
    }
    Widget camera_view() {
      return Stack(
        alignment: Alignment.center,
          children: [
        Container(
          width: MediaQuery.of(context).size.width,
          height: double.maxFinite,
          child: AspectRatio(
            aspectRatio: camera_controller.value.aspectRatio,
            child: CameraPreview(camera_controller),
          ),
        ),
            Positioned(
              right: 10,
              top: 0,
              bottom: 0,
              child: Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.background.withOpacity(0.3),
                  shape: BoxShape.circle
                ),
                child: IconButton(
                    onPressed: () {
                      setState(() {
                        flash_mode = !flash_mode;
                      });
                    },
                    icon: Icon(
                      shadows: [
                        Shadow(
                            color: Colors.black87,
                            offset: Offset(0.5, 0.5),
                            blurRadius: 1)
                      ],
                      !flash_mode
                          ? CupertinoIcons.bolt_slash_fill
                          : CupertinoIcons.bolt_badge_a_fill,
                      size: 23,
                      color: Colors.white,
                    )),
              ),
            ),
            Positioned (bottom:20, left:20 , child:
            Container(
              width: 40,
              height: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.background.withOpacity(0.3),
                  shape: BoxShape.circle
              ),
              child: IconButton(
              onPressed: () async {
                if (mode != "REEL") {
                  show_media_bottom_sheet();
                } else {
                  ImagePickerPlus picker = ImagePickerPlus(context);
                  SelectedImagesDetails? details = await picker.pickVideo(
                      galleryDisplaySettings: GalleryDisplaySettings(
                          appTheme: AppTheme(
                              focusColor: Theme.of(context).colorScheme.background,
                              primaryColor: Theme.of(context).colorScheme.background),
                          gridDelegate: _sliverGrid3Delegate()),
                      source: ImageSource.gallery,
                      multiVideos: false);
                  if (details != null) {
                    await displayImage(details);
                  }
                }
              },
              icon: Icon(
                mode != "REEL"
                    ? Icons.add_photo_alternate_outlined
                    : CupertinoIcons.videocam_circle_fill,
                size: 23,
                color: Colors.white,
              )),
            ),),
            Positioned (bottom:20, right:20 , child:  Container(
              width: 40,
              height: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.background.withOpacity(0.3),
                  shape: BoxShape.circle
              ),
          child: IconButton(
              onPressed: () {
                setState(() {
                  selfie_mode = !selfie_mode;
                });
                toggle_selfie();
              },
              icon: Icon(
                CupertinoIcons.camera_rotate,
                size: 23,
                color: Colors.white,
              )),
        ),),
            Positioned(left:20, child: bottom_section()),
            Positioned(
          bottom: 20,
          left: 0,
          right: 0,
          child: GestureDetector(
            onTap: () {
              if(!camera_controller.value.isRecordingVideo) {
                take_picture();
              }
              else{
                stop_video();
              }
            },
            onLongPress: ()=>camera_controller.value.isRecordingVideo? null:record_video(),
            child: Container(
              width: 74,
              height:74,
              decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.transparent, border: Border.all(color: Colors.white, width: 3)),
              padding: EdgeInsets.all(6),
              child: Container(
                width: double.maxFinite,
                height: double.maxFinite,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: camera_controller.value.isRecordingVideo? Colors.red:Colors.white,
                ),
              ),
            ),
          ),
        ),
            Visibility(
          visible: camera_controller.value.isRecordingVideo,
            child:
        Positioned(top: 40, right: 0, left: 0,
        child: Text(
          seconds>=60?"${(seconds/60).floor().toString().padLeft(2, "0")} : ${(seconds - ((seconds/60).floor() *60)).toString().padLeft(2,"0")}": "00 : ${seconds.toString().padLeft(2, "0")}",
          style: GoogleFonts.varelaRound(color: Colors.white, fontWeight: FontWeight.w500, fontSize: 16),
          textAlign: TextAlign.center,
        ),)),
        Visibility(
          visible: camera_captures.length != 0,
          child: Positioned(
              top: 40,
              left: 20,
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(15),
                    border: Border.all(
                        width: 1.5,
                        style: BorderStyle.solid,
                        color: Colors.white),
                    image: camera_captures.length != 0
                        ? DecorationImage(
                            image: FileImage(io.File(
                                camera_captures[camera_captures.length - 1]
                                    .path)),
                            fit: BoxFit.cover)
                        : def_decoration()),
              )),
        ),
        Visibility(
          visible: camera_captures.length != 0,
          child: Positioned(
              top: 40,
              right: 20,
              child: GestureDetector(
                onTap: () {
                  use_camera_capture(camera_captures);
                },
                child: Container(
                  padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                      color: Colors.blue,
                      borderRadius: BorderRadius.circular(20)),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        "Send",
                        style: GoogleFonts.varelaRound(
                          fontSize: 15,
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      SizedBox(
                        width: 5,
                      ),
                      Icon(
                        CupertinoIcons.paperplane,
                        color: Colors.white,
                        size: 18,
                      )
                    ],
                  ),
                ),
              )),
        ),
      ]);
    }

    return Scaffold(
        backgroundColor: Colors.black,
        body: Container(
            width: MediaQuery.of(context).size.width,
            height: double.maxFinite,
            child: camera_controller.value.isInitialized
                ? Container(
                    width: MediaQuery.of(context).size.width,
                    height: double.maxFinite,
                    child: !just_captured
                        ? camera_view()
                        : captured_picture())
                : empty_camera()));
  }
}
