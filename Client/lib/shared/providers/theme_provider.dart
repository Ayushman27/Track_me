import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Provider to manage the application's theme mode.
final themeModeProvider = StateProvider<ThemeMode>((ref) => ThemeMode.system);
