import 'package:flutter/material.dart';
// import 'package:shared_preferences/shared_preferences.dart'; // STEP 1: Purana import delete karein
import 'database_helper.dart'; // STEP 2: Naya DatabaseHelper import karein

// Helper Extension abhi bhi aage kaam aa sakta hai, isko rehne dein.
extension ColorPersistenceExtension on Color {
  // Use ARGB to integer conversion (32-bit int)
  int toARGB32() => value;

  // Custom extension required by your MainScreen for gradient effects
  Color withValues({int? alpha, int? red, int? green, int? blue}) {
    return Color.fromARGB(
      alpha ?? this.alpha,
      red ?? this.red,
      green ?? this.green,
      blue ?? this.blue,
    );
  }
}

class AppSettings extends ChangeNotifier {
  // Singleton pattern
  static final AppSettings _instance = AppSettings._internal();
  factory AppSettings() => _instance;
  AppSettings._internal();

  // Settings properties (yeh waise hi rahenge)
  double _fontSize = 24;
  bool _isDarkMode = false;
  String _selectedLanguage = "English";
  String _subtitlePosition = "Bottom";
  Color _subtitleColor = Colors.white;
  String _userName = "User Name";
  bool _isPremium = false;

  // Getters (yeh waise hi rahenge)
  double get fontSize => _fontSize;
  bool get isDarkMode => _isDarkMode;
  String get selectedLanguage => _selectedLanguage;
  String get subtitlePosition => _subtitlePosition;
  Color get subtitleColor => _subtitleColor;
  String get userName => _userName;
  bool get isPremium => _isPremium;

  // --- Theme Colors and Getters (yeh sab waise hi rahenge) ---
  
  // Base Colors
  Color get backgroundColor => _isDarkMode ? Colors.black : Colors.white;
  Color get textColor => _isDarkMode ? Colors.white : Colors.black;
  Color get cardColor => _isDarkMode ? Colors.grey[900]! : Colors.grey[100]!;

  // App Bar/Accent Colors
  Color get primaryAccentColor => const Color(0xFF6C63FF);
  Color get secondaryAccentColor => const Color(0xFF4ECDC4);
  
  // Background/Gradient Colors
  Color get primaryBackgroundColor => _isDarkMode ? const Color(0xFF0F0F23) : const Color(0xFF6C63FF);
  Color get secondaryBackgroundColor => _isDarkMode ? const Color(0xFF1A1A2E) : const Color(0xFF667EEA);
  Color get gradientStartColor => _isDarkMode ? const Color(0xFF1A1A2E) : const Color(0xFF667EEA);
  Color get gradientEndColor => _isDarkMode ? const Color(0xFF0F0F23) : const Color(0xFF764BA2);
  
  MaterialColor get primaryColor {
    final color = primaryAccentColor;
    return MaterialColor(color.value, {
      50: color.withOpacity(0.1), 100: color.withOpacity(0.2),
      200: color.withOpacity(0.3), 300: color.withOpacity(0.4),
      400: color.withOpacity(0.5), 500: color,
      600: color.withOpacity(0.8), 700: color.withOpacity(0.9),
      800: color.withOpacity(0.95), 900: color.withOpacity(1.0),
    });
  }

  // --- Persistence Methods (YAHAN TABDEELI HAI) ---

  // STEP 3: loadSettings function ko Database se connect karein
  Future<void> loadSettings() async {
    final dbHelper = DatabaseHelper();
    final settings = await dbHelper.loadSettings();
    
    _fontSize = settings.fontSize;
    _isDarkMode = settings.isDarkMode;
    _selectedLanguage = settings.selectedLanguage;
    _subtitlePosition = settings.subtitlePosition;
    _userName = settings.userName;
    _isPremium = settings.isPremium;
    _subtitleColor = settings.subtitleColor;
    
    notifyListeners();
  }

  // STEP 4: saveSettings function ko Database se connect karein
  Future<void> saveSettings() async {
    final dbHelper = DatabaseHelper();
    // Maujooda settings se ek model banayein
    final currentSettings = AppSettingsModel(
        userName: _userName,
        isPremium: _isPremium,
        fontSize: _fontSize,
        isDarkMode: _isDarkMode,
        selectedLanguage: _selectedLanguage,
        subtitlePosition: _subtitlePosition,
        subtitleColor: _subtitleColor,
    );
    // Is model ko database mein save karein
    await dbHelper.saveSettings(currentSettings);
    
    notifyListeners();
  }

  // --- Setters with auto-save (In mein koi tabdeeli nahi, yeh khud hi naye saveSettings() ko call karenge) ---

  Future<void> setFontSize(double size) async {
    _fontSize = size;
    await saveSettings();
  }

  Future<void> setDarkMode(bool isDark) async {
    _isDarkMode = isDark;
    await saveSettings();
  }

  Future<void> setSelectedLanguage(String language) async {
    _selectedLanguage = language;
    await saveSettings();
  }

  Future<void> setSubtitlePosition(String position) async {
    _subtitlePosition = position;
    await saveSettings();
  }

  Future<void> setSubtitleColor(Color color) async {
    _subtitleColor = color;
    await saveSettings();
  }

  Future<void> setUserName(String name) async {
    _userName = name;
    await saveSettings();
  }

  Future<void> setPremium(bool premium) async {
    _isPremium = premium;
    await saveSettings();
  }

  // Theme data based on current settings (Is mein koi tabdeeli nahi)
  ThemeData get themeData {
    final primarySwatch = primaryColor; 

    return ThemeData(
      brightness: _isDarkMode ? Brightness.dark : Brightness.light,
      primarySwatch: primarySwatch,
      primaryColor: primaryAccentColor,
      colorScheme: ColorScheme.fromSwatch(
        primarySwatch: primarySwatch,
        brightness: _isDarkMode ? Brightness.dark : Brightness.light,
      ).copyWith(
        secondary: secondaryAccentColor, 
        background: backgroundColor,
      ),
      scaffoldBackgroundColor: backgroundColor,
      appBarTheme: AppBarTheme(
        backgroundColor: primaryBackgroundColor,
        foregroundColor: _isDarkMode ? textColor : Colors.white,
        elevation: 0,
      ),
      cardColor: cardColor,
      useMaterial3: true,
      textTheme: TextTheme(
        bodyMedium: TextStyle(color: textColor, fontSize: _fontSize * 0.75),
        displayLarge: TextStyle(color: textColor, fontSize: _fontSize),
      ),
    );
  }
}
