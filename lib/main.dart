import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';

Future<void> main() async {
  // Needed before using plugins (shared_preferences) ahead of runApp.
  WidgetsFlutterBinding.ensureInitialized();

  // Load saved data once at startup, so the watchlist is available
  // synchronously everywhere (no loading state for local data).
  final prefs = await SharedPreferences.getInstance();

  runApp(App(prefs: prefs));
}
