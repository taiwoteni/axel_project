import 'package:axel_project/utils/theme/theme.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ThemeProvider with ChangeNotifier {
  ThemeData default_theme = lightmode;

  ThemeData get theme =>default_theme;


  void toggle_theme(){
    if(default_theme == lightmode){
      default_theme = darkmode;
    }
    else{
      default_theme = lightmode;
    }
  }
}