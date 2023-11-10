import 'dart:async';
import 'dart:convert';
import 'dart:developer';


import 'package:provider/provider.dart';
import 'package:axel_project/classes/file_manager.dart';
import 'package:axel_project/utils/theme/theme.dart';
import 'ui/follow_suggestions.dart';
import 'ui/home.dart';
import 'ui/login_page.dart';
import 'ui/saved_accounts.dart';
import 'package:camera/camera.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lottie/lottie.dart';
import 'utils/theme/theme_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

late List<CameraDescription> cameras = [];

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if(kIsWeb){
    await Firebase.initializeApp(
        options: FirebaseOptions(
          apiKey: "AIzaSyD4F30IisfG39xorrzXzY_no6k2EZWfIso",
          authDomain: "axel-2023.firebaseapp.com",
          databaseURL: "https://axel-2023-default-rtdb.firebaseio.com/",
          projectId: "axel-2023",
          storageBucket: "axel-2023.appspot.com",
          messagingSenderId: "539622284033",
          appId: "1:539622284033:web:3aeeb73a5434da05775900",
        )
    );
  }
  else {
    await Firebase.initializeApp();
  }


  runApp(ChangeNotifierProvider<ThemeProvider>(
      create: (BuildContext context)=>ThemeProvider(),
      child: const MyApp()));
  cameras = await availableCameras();
  UserPreferences().init();
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  @override
  void initState() {
    requestPermission();

    super.initState();
  }

  void requestPermission() async {
    Map<Permission, PermissionStatus> permissions = await [
      Permission.camera,
      Permission.manageExternalStorage,
      Permission.storage,
      Permission.microphone,
    ].request();
    log(permissions.toString());
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: "Axel",
      theme: Provider.of<ThemeProvider>(context).default_theme,
      darkTheme: darkmode,
      home: FirstPage(),
    );
  }
}

class FirstPage extends StatefulWidget {
  FirstPage({super.key});
  @override
  State<FirstPage> createState() => FirstPageState();
}

class FirstPageState extends State<FirstPage> {
  final DatabaseReference user_ref = FirebaseDatabase.instance.ref().child("users");
  User? user = FirebaseAuth.instance.currentUser;

  @override
  void initState() {
    startTimer(context);
    super.initState();
  }

  @override
  void dispose() {
    super.dispose();
  }

  Future<void> startTimer(BuildContext _context) async {
    await Future.delayed(const Duration(seconds: 5));
    final SharedPreferences user_store = await SharedPreferences.getInstance();
    if (user_store.containsKey("userdata")) {
      user_ref.once().then((value) {
        DataSnapshot snap = value.snapshot;
        for (final snap_child in snap.children) {
          if (snap_child.key == user!.uid) {
            Map<dynamic, dynamic> map =
            snap_child.value as Map<dynamic, dynamic>;
            user_ref
                .child(map["uid"].toString())
                .update({"online": true}).whenComplete(() {
              map["online"] = true;
              saveUserData(map);
              if (map.containsKey("following") ||
                  map.containsKey("followers")) {
                Navigator.of(context).pushReplacement(MaterialPageRoute(
                  builder: (context) => Root(),
                ));
              } else {
                Navigator.of(_context).pushReplacement(MaterialPageRoute(
                  builder: (context) => FollowSuggestions(),
                ));
              }
            });
          }
        }
      });
    } else {
      if (user_store.containsKey("saved_users")) {
        Navigator.of(_context).pushReplacement(MaterialPageRoute(
          builder: (context) => SavedAccounts(),
        ));
      } else {
        Navigator.of(_context).pushReplacement(MaterialPageRoute(
          builder: (context) => SecondPage(),
        ));
      }
    }

  }

  void saveUserData(Map<dynamic, dynamic> gson) async {
    final SharedPreferences user_store = await SharedPreferences.getInstance();
    if(gson.containsKey("followers")){
      gson.remove("followers");
    }
    if(gson.containsKey("following")){
      gson.remove("following");
    }
    if(gson.containsKey("story")){
      gson.remove("story");
    }
    if(gson.containsKey("friends")){
      gson.remove("friends");
    }
    List saved_users = [];
    if (user_store.containsKey("saved_users")) {
      saved_users = json.decode(user_store.getString("saved_users").toString());
      var index = 0;
      bool found_user = false;
      for (final suser in saved_users) {
        if (suser["uid"].toString() == gson["uid"].toString()) {
          found_user = true;
          gson.forEach((key, value) {
            saved_users[index][key] = value;
          });
        }
        index++;
      }
      user_store.setString("saved_users", json.encode(saved_users));
    }
    user_store.setString("userdata", json.encode(gson));
    user_store.setDouble("volume", 0);
  }

  @override
  Widget build(BuildContext context) {
    SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle(
        systemNavigationBarColor: Theme.of(context).colorScheme.background,
        systemNavigationBarIconBrightness: Theme.of(context).colorScheme.brightness,
        statusBarColor: Theme.of(context).colorScheme.background,
        statusBarIconBrightness: Theme.of(context).colorScheme.brightness
    ));
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.background,
      body: Center(
        child: Container(
          alignment: Alignment.center,
          color: Colors.transparent,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 100,
                height: 100,
                decoration: BoxDecoration(shape: BoxShape.circle, image: DecorationImage(image: AssetImage("images/illustrations/app_icon.png"))),
              ),
              SizedBox(height: 20,),
              Text(
                "axel",
                style: GoogleFonts.varelaRound(
                    fontSize: 30,
                    color: Colors.blue,
                    fontWeight: FontWeight.w800),
              )
            ],
          ),
        ),
      ),
    );
  }
}
