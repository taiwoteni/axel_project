import 'package:flutter/material.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';

class StoryWidget extends StatefulWidget{
  BoxDecoration boxDec;
  double size, first_spacing, second_spacing;
  Color spacing_color;
  bool story_is_seen;
  EdgeInsets margin;
  List<Color>? colors;
  StoryWidget(
      {required this.boxDec,
        required this.size,
        this.colors,
        this.spacing_color = Colors.white,
        this.story_is_seen = false,
        this.first_spacing = 2.5,
        this.second_spacing = 2,
        this.margin = const EdgeInsets.symmetric(horizontal: 5),
        super.key});
  @override
  createState()=>StoryWidgetState();
}

class StoryWidgetState extends State<StoryWidget> {
  late BoxDecoration boxDec;
  late double size, first_spacing, second_spacing;
  late Color spacing_color;
  late bool story_is_seen;
  late EdgeInsets margin;
  late DecorationImage image;
  late List<Color>colors;

  @override
  void initState() {
    boxDec = widget.boxDec;
    image = boxDec.image!;
    size = widget.size;

    first_spacing = widget.first_spacing;
    second_spacing = widget.second_spacing;
    spacing_color = widget.spacing_color;
    story_is_seen = widget.story_is_seen;
    margin = widget.margin;
    colors = widget.colors ?? [Colors.blue, Colors.purpleAccent];
    loadCachedImage(boxDec);
    super.initState();
  }

  Future<void> loadCachedImage(BoxDecoration decoration) async{
    if(decoration.image!.image is NetworkImage){
      NetworkImage networkImage = decoration.image!.image as NetworkImage;
      var cached_file= await DefaultCacheManager().getSingleFile(networkImage.url);
      if(cached_file.existsSync() && cached_file != null){
        setState(() {
          image = DecorationImage(image: FileImage(
            cached_file,
          ), fit: BoxFit.cover);
        });
      }
      else{
        setState(() {
          image = DecorationImage(image: AssetImage(
           "images/illustrations/avatar.png",
          ), fit: BoxFit.cover);
        });
      }

    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
        width: size,
        height: size,
        margin: margin,
        padding: EdgeInsets.all(first_spacing),
        decoration: story_is_seen
            ? BoxDecoration(
                shape: BoxShape.circle,
                color: Theme.of(context).colorScheme.tertiary,
              )
            : BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                    end: Alignment.bottomCenter,
                    begin: Alignment.topCenter,
                    colors: colors)),
        child: Container(
          padding: EdgeInsets.all(second_spacing),
          decoration:
              BoxDecoration(color: spacing_color, shape: BoxShape.circle),
          child: Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
                image: image),
          ),
        ));
  }


}
