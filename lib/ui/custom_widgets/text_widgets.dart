import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class inputEditText extends StatefulWidget {
  String text;
  IconData icon;
  bool isPasswordType;
  bool isEnabled;
  TextEditingController controller;
  inputEditText(
      {super.key,
      required this.text,
      required this.icon,
      required this.isPasswordType,
      required this.controller,
      this.isEnabled = true});
  @override
  State<inputEditText> createState() => inout_state();
}

class inout_state extends State<inputEditText> {
  late String text;
  late IconData icon;
  late bool isPasswordType, isEnabled;
  late TextEditingController controller;
  bool show_password = false;
  @override
  void initState() {
    text = widget.text;
    icon = widget.icon;
    isPasswordType = widget.isPasswordType;
    controller = widget.controller;
    isEnabled = widget.isEnabled;
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      enableSuggestions: !isPasswordType,
      obscureText: isPasswordType ? (show_password ? false : true) : false,
      autocorrect: !isPasswordType,
      cursorColor: Colors.blue,
      readOnly: !isEnabled,
      style: GoogleFonts.varelaRound(color: Theme.of(context).colorScheme.primary),
      decoration: InputDecoration(
          contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          hintText: text,
          hintStyle: GoogleFonts.varelaRound(color: Theme.of(context).colorScheme.secondary),
          prefixIcon: Icon(
            icon,
            color: Colors.blue,
          ),
          suffixIcon: isPasswordType
              ? IconButton(
                  onPressed: () {
                    setState(() {
                      show_password = !show_password;
                    });
                  },
                  icon: Icon(
                    !show_password
                        ? CupertinoIcons.eye_fill
                        : CupertinoIcons.eye_slash_fill,
                    color: Theme.of(context).colorScheme.secondary,
                  ))
              : null,
          suffixIconColor: Theme.of(context).colorScheme.secondary,
          filled: true,
          fillColor: Theme.of(context).colorScheme.tertiary,
          floatingLabelBehavior: FloatingLabelBehavior.never,
          border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(15),
              borderSide: BorderSide(width: 0, style: BorderStyle.none))),
      keyboardType:
          isPasswordType ? TextInputType.visiblePassword : TextInputType.text,
    );
  }
}

Container loginButton(BuildContext context, String text, bool enabled,
    EdgeInsets margin, Function onTap) {
  return Container(
    margin: margin,
    height: 50,
    width: MediaQuery.of(context).size.width,
    decoration: BoxDecoration(borderRadius: BorderRadius.circular(30)),
    child: ElevatedButton(
      onPressed: enabled ? onTap() : () {},
      style: ButtonStyle(
          backgroundColor: MaterialStateProperty.resolveWith((states) {
            return Colors.blue.shade800..withOpacity(1);
          }),
          shape: MaterialStateProperty.all<RoundedRectangleBorder>(
              RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(30),
                  side: const BorderSide(width: 0, style: BorderStyle.none)))),
      child: Text(
        text,
        style: GoogleFonts.varelaRound(
            color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
      ),
    ),
  );
}
