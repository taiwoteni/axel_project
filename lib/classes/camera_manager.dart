import 'dart:developer';

import 'package:camera/camera.dart';

class CameraManager {
  late List<CameraDescription> cameras;
  late CameraController camera_controller;
  Future<void> create_camera() async {
    cameras = await availableCameras();
    log("camera is initialized");
  }

  CameraController initialize_camera() {
    camera_controller = CameraController(cameras[0], ResolutionPreset.max);
    return camera_controller;
  }
}
