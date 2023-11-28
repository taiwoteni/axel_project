import 'package:axel_project/utils/theme/theme.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ThemeProvider with ChangeNotifier {
  ThemeData default_theme = lightmode;

  Future<ThemeData?> theme(BuildContext context) async{
    ThemeData theme_data = default_theme;
    final SharedPreferences pref = await SharedPreferences.getInstance();
    String theme = pref.getString("theme").toString() ?? "system";

    Brightness system_brightness = MediaQuery.of(context).platformBrightness;

    if(system_brightness == Brightness.light){
      theme_data = lightmode;
    }
    else{
      theme_data = darkmode;
    }

    if(theme == "light"){
      return lightmode;
    }
    else if(theme == "dark"){
      return darkmode;
    }
    else{
      return theme_data;
    }
  }


  void toggle_theme(){
    if(default_theme == lightmode){
      default_theme = darkmode;
    }
    else{
      default_theme = lightmode;
    }
  }
}