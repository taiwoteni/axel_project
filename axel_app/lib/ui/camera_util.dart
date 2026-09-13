import 'dart:async';
import 'dart:developer';
import 'dart:io' as io;
import 'package:lottie/lottie.dart';
import 'package:path/path.dart' as path;
import 'package:axel_project/main.dart';
import 'post.dart';
import 'reel_post.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:camera/camera.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker_plus/image_picker_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:video_player/video_player.dart';

import '../classes/player.dart';

class CameraUtils extends StatefulWidget {
  bool can_record_video;
  CameraUtils({super.key, this.can_record_video = false});

  @override
  State<CameraUtils> createState() => _CameraUtilsState();
}

class _CameraUtilsState extends State<CameraUtils>{
  IconData camera_icon = Icons.camera;
  Color cam_color = Colors.blue;
  bool camera_denied = false;
  bool just_captured = false;
  bool flash_mode = true;
  late Timer t;
  String type = "PICTURE";
  bool selfie_mode = true;
  int seconds = 0;
  List<XFile> camera_captures = [];
  late CameraController camera_controller;

  void initializeCamera() {
    log(cameras.toString());

    for (final camera in cameras) {
      if (selfie_mode) {
        if (camera.lensDirection == CameraLensDirection.back) {
          camera_controller =
              CameraController(camera, ResolutionPreset.ultraHigh);
        }
      } else {
        if (camera.lensDirection == CameraLensDirection.front) {
          camera_controller =
              CameraController(camera, ResolutionPreset.ultraHigh);
        }
      }
    }
    camera_controller.initialize().then((_) {
      if (!mounted) {
        return;
      }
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
  Future<void> use_camera_capture(List<XFile> files) async {
   Navigator.pop(context, files);

  }

  @override
  void initState() {
    // TODO: implement initState

    initializeCamera();
    super.initState();
  }
  @override
  void dispose() {
    camera_controller.dispose();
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
        XFile picture = value;
        camera_captures.add(picture);
        setState(() {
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
          SizedBox(),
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
                    color: Colors.red,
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
                  setState(() {
                    just_captured = false;
                  });
                },
                child: Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                  margin: EdgeInsets.symmetric(horizontal: 15),
                  alignment: Alignment.center,
                  child: Icon(
                    Icons.add_a_photo_rounded,
                    color: Colors.black,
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
                    color: Colors.blue,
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
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(20)
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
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
                SizedBox(height: 20,),
                IconButton(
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
              ],
            ),
          ),
        ),
            Positioned(
          bottom: 15,
          left: 0,
          right: 0,
          child: GestureDetector(
            onTap: () {
              if(!camera_controller.value.isRecordingVideo) {
                Player.play_asset_sound('audio/take_picture_1.wav');
                take_picture();
              }
              else{
                stop_video();
              }
            },
            onLongPress: ()=>camera_controller.value.isRecordingVideo? null:widget.can_record_video? record_video():null,
            child: Container(
              width: 76,
              height:76,
              decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.transparent, border: Border.all(color: Colors.white, width: 3)),
              padding: EdgeInsets.all(5),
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
                      borderRadius: BorderRadius.circular(30)),
                  child: Text(
                    "Done",
                    style: GoogleFonts.varelaRound(
                      fontSize: 15,
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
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
                child: Column(
                  mainAxisSize: MainAxisSize.max,
                  children: [
                    Expanded(
                        child: !just_captured
                            ? camera_view()
                            : captured_picture()),
                  ],
                ))
                : empty_camera()));
  }
}
