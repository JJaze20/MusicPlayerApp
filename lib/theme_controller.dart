import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ThemeController {
  ThemeController._();
  static final ThemeController instance = ThemeController._();

  final ValueNotifier<Color> primaryColor = ValueNotifier<Color>(Colors.blue);
  final ValueNotifier<bool> doubleTapSkipEnabled = ValueNotifier<bool>(true);
  final ValueNotifier<bool> miniPlayerEnabled = ValueNotifier<bool>(true);

  String _key() {
    final uid = FirebaseAuth.instance.currentUser?.uid ?? 'guest';
    return 'theme_color_v1_' + uid;
  }

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final value = prefs.getInt(_key());
    if (value != null) {
      primaryColor.value = Color(value);
    }
    final dt = prefs.getBool(_doubleTapKey());
    if (dt != null) {
      doubleTapSkipEnabled.value = dt;
    }
    final mp = prefs.getBool(_miniKey());
    if (mp != null) {
      miniPlayerEnabled.value = mp;
    }
  }

  Future<void> setColor(Color color) async {
    primaryColor.value = color;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_key(), color.value);
  }

  Future<void> setDoubleTapEnabled(bool enabled) async {
    doubleTapSkipEnabled.value = enabled;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_doubleTapKey(), enabled);
  }

  Future<void> setMiniPlayerEnabled(bool enabled) async {
    miniPlayerEnabled.value = enabled;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_miniKey(), enabled);
  }

  String _doubleTapKey() {
    final uid = FirebaseAuth.instance.currentUser?.uid ?? 'guest';
    return 'double_tap_v1_' + uid;
  }

  String _miniKey() {
    final uid = FirebaseAuth.instance.currentUser?.uid ?? 'guest';
    return 'mini_player_v1_' + uid;
  }
}





