import 'create_account.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lottie/lottie.dart';

import 'custom_widgets/header_text.dart';
import 'custom_widgets/text_widgets.dart';

class CreateProfile extends StatefulWidget {
  const CreateProfile({super.key});

  @override
  CreateProfileState createState() => CreateProfileState();
}

class CreateProfileState extends State<CreateProfile> {
  DatabaseReference users_ref = FirebaseDatabase.instance.ref("users");
  TextEditingController nameController = TextEditingController();
  TextEditingController nicknameController = TextEditingController();
  String errorText = "";

  @override
  void dispose() {
    nameController.dispose();
    nicknameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.background,
      body: Container(
        width: MediaQuery.of(context).size.width,
        height: MediaQuery.of(context).size.height,
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: MediaQuery.of(context).size.width,
                padding: const EdgeInsets.only(top: 60, left: 9, right: 20),
                height: 90,
                alignment: Alignment.bottomCenter,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    IconButton(
                        onPressed: () {
                          Navigator.of(context).maybePop();
                        },
                        icon: Icon(
                          Icons.arrow_back_rounded,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                        iconSize: 30),
                    Expanded(child: Container()),
                  ],
                ),
              ),
              const SizedBox(
                height: 20,
              ),
              HeaderText(text: "Create User"),
              const SizedBox(
                height: 30,
              ),
              Align(
                  alignment: Alignment.center,
                  child: Lottie.asset(
                    "lottie/create.json",
                    width: 100,
                    height: 100,
                    repeat: false,
                    fit: BoxFit.fitWidth,
                  )),
              const SizedBox(
                height: 20,
              ),
              Text(
                errorText,
                style: GoogleFonts.varelaRound(
                    fontWeight: FontWeight.w600,
                    color: Colors.red.shade600,
                    fontSize: 16),
              ),
              const SizedBox(
                height: 10,
              ),
              Container(
                margin: EdgeInsets.symmetric(horizontal: 30),
                child: inputEditText(
                    text: "Enter name",
                    icon: Icons.person_2_rounded,
                    isPasswordType: false,
                    controller: nameController),
              ),
              const SizedBox(
                height: 20,
              ),
              Container(
                margin: EdgeInsets.symmetric(horizontal: 30),
                child: inputEditText(
                    text: "Enter nickname",
                    icon: Icons.person_2_outlined,
                    isPasswordType: false,
                    controller: nicknameController),
              ),
              const SizedBox(
                height: 20,
              ),
              GestureDetector(
                onTap: next,
                child: Container(
                  margin: EdgeInsets.symmetric(horizontal: 30),
                  height: 45,
                  width: double.maxFinite,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                      color: Colors.blue,
                      borderRadius: BorderRadius.circular(15)),
                  child: Text(
                    "Next",
                    style: GoogleFonts.varelaRound(
                        color: Colors.white, fontWeight: FontWeight.bold),
                  ),
                ),
              )
            ],
          ),
        ),
      ),
    );
  }

  void next() {
    if (nameController.text.toString().isEmpty ||
        nicknameController.text.isEmpty) {
      setState(() {
        errorText = "Please enter all details";
      });
    } else {
      setState(() {
        errorText = "";
      });

      Navigator.of(context).push(MaterialPageRoute(
          builder: ((context) => CreateAccount(
                name: nameController.text.trim(),
                nickname: nicknameController.text.trim(),
              ))));
    }
  }
}
