import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'app_theme.dart';


class ThemeProvider extends StatefulWidget {
  final Widget Function(BuildContext, ThemeManager) builder;

  const ThemeProvider({super.key, required this.builder});

  @override
  State<ThemeProvider> createState() => _ThemeProviderState();

  static ThemeManager of(BuildContext context) =>
      context.findAncestorStateOfType<_ThemeProviderState>()!.theme;
}

class _ThemeProviderState extends State<ThemeProvider> {
  late final ThemeManager theme;

  @override
  void initState() {
    super.initState();
    theme = ThemeManager();
    theme.addListener(_onThemeChanged); // 👈 Listen to changes
  }

  @override
  void dispose() {
    theme.removeListener(_onThemeChanged); // 👈 Clean up
    super.dispose();
  }

  void _onThemeChanged() {
    setState(() {}); // 👈 Rebuilds the app with the new theme
  }

  @override
  Widget build(BuildContext context) {
    return widget.builder(context, theme);
  }
}


class ThemeManager extends ChangeNotifier {
  ThemeMode mode = ThemeMode.system;

  ThemeData get lightTheme => AppTheme.lightTheme;
  ThemeData get darkTheme => AppTheme.darkTheme;

  ThemeManager() {
    _loadTheme(); // Load saved theme when ThemeManager is created
  }

  void toggleTheme() async {
    if (mode == ThemeMode.dark) {
      mode = ThemeMode.light;
    } else {
      mode = ThemeMode.dark;
    }
    notifyListeners();
    _saveTheme(); // Save the new theme preference
  }

  Future<void> _loadTheme() async {
    final prefs = await SharedPreferences.getInstance();
    final savedTheme = prefs.getString('theme_mode');

    if (savedTheme == 'light') {
      mode = ThemeMode.light;
    } else if (savedTheme == 'dark') {
      mode = ThemeMode.dark;
    } else {
      mode = ThemeMode.system;
    }
    notifyListeners(); // Notify after loading saved preference
  }

  Future<void> _saveTheme() async {
    final prefs = await SharedPreferences.getInstance();
    final themeString = mode == ThemeMode.light
        ? 'light'
        : mode == ThemeMode.dark
        ? 'dark'
        : 'system';
    await prefs.setString('theme_mode', themeString);
  }
}
