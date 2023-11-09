import 'package:audioplayers/audioplayers.dart';

class Player{
  static play_asset_sound(String asset)async{
    final audioPlayer = AudioPlayer();
    await audioPlayer.play(AssetSource(asset));
  }
  static play_asset_sound_with_volume(String asset, double volume)async{
    final audioPlayer = AudioPlayer();
    audioPlayer.setPlayerMode(PlayerMode.lowLatency);
    audioPlayer.setVolume(volume);
    await audioPlayer.play(AssetSource(asset));
  }
}