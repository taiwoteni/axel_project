import 'package:flutter/material.dart';
class VisibilityNotifier with ChangeNotifier {
  bool _isVisible = false;

  bool get isVisible => _isVisible;

  void setVisibility(bool isVisible) {
    _isVisible = isVisible;
    notifyListeners();
  }
}