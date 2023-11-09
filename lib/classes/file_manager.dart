import 'dart:async';
import 'dart:developer';

import 'package:shared_preferences/shared_preferences.dart';

class UserPreferences {
  late SharedPreferences user_store;

  Future<void> init() async {
    user_store = await SharedPreferences.getInstance();
    log("User preference initialized");
  }

  Future<void> save_data(String file_name, String value) async {
    user_store = await SharedPreferences.getInstance();
    log("User preference initialized");
    await user_store.setString(file_name, value);

    /*Directory dir = await getApplicationDocumentsDirectory();
String path = "${dir.path}/${file_name}";

  final File file = File(path);
  try{
    await file.writeAsString(value);
    print("File saved");
  }
  catch(e){
    print("File error saying: ${e}");
  }   */
  }

  String read_data(String file_name) {
    String str = user_store.getString(file_name).toString();
    /*Directory dir = await getApplicationDocumentsDirectory();
  String path = "${dir.path}/${file_name}";

  final File file = File(path);
  try{
    str = await file.readAsString();
  }
  catch(e){
    print("File error saying: ${e}");
  }*/
    return str;
  }
}
