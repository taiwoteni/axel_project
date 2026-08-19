import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

class VideoWidget extends StatelessWidget {
  VideoPlayerController controller;
  VideoWidget({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    return controller.value.isInitialized
        ? VideoPlayer(controller)
        : Container(
      color: Theme.of(context).colorScheme.tertiary.withOpacity(0.3),
      width: double.maxFinite,
      height: double.maxFinite,
    );
  }
}