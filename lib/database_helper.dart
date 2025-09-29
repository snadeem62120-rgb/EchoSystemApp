// STEP 1: Yeh 2 zaroori imports add karein
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
// STEP 2: Yeh import bhi zaroori hai 'Color' class ke liye
import 'package:flutter/material.dart'; 
import 'dart:async';

// Conversation Model (MainScreen.dart se)
class Conversation {
  final int? id; // Database ke liye ID
  final String text;
  final String? translatedText;
  final DateTime timestamp;
  final String language;

  Conversation({
    this.id,
    required this.text,
    this.translatedText,
    required this.timestamp,
    required this.language,
  });
  
  // Database se data read karne ke liye
  factory Conversation.fromMap(Map<String, dynamic> map) {
    return Conversation(
      id: map['transcript_id'],
      text: map['original_text'],
      translatedText: map['translated_text'],
      timestamp: DateTime.parse(map['timestamp']),
      language: map['language'],
    );
  }

  // Database mein data save karne ke liye
  Map<String, dynamic> toMap() {
    return {
      'transcript_id': id,
      'original_text': text,
      'translated_text': translatedText,
      'language': language,
      'timestamp': timestamp.toIso8601String(),
    };
  }
}

// AppSettings Model (app_settings.dart se)
class AppSettingsModel {
    int id;
    String userName;
    bool isPremium;
    double fontSize;
    bool isDarkMode;
    String selectedLanguage;
    String subtitlePosition;
    Color subtitleColor;

    AppSettingsModel({
        this.id = 1, // We only have one user setting
        required this.userName,
        required this.isPremium,
        required this.fontSize,
        required this.isDarkMode,
        required this.selectedLanguage,
        required this.subtitlePosition,
        required this.subtitleColor,
    });

    Map<String, dynamic> toMap() {
        return {
            'id': id,
            'userName': userName,
            'isPremium': isPremium ? 1 : 0,
            'fontSize': fontSize,
            'isDarkMode': isDarkMode ? 1 : 0,
            'selectedLanguage': selectedLanguage,
            'subtitlePosition': subtitlePosition,
            'subtitleColor': subtitleColor.value, // Color ko int mein save karein
        };
    }

    factory AppSettingsModel.fromMap(Map<String, dynamic> map) {
        return AppSettingsModel(
            id: map['id'],
            userName: map['userName'],
            isPremium: map['isPremium'] == 1,
            fontSize: map['fontSize'],
            isDarkMode: map['isDarkMode'] == 1,
            selectedLanguage: map['selectedLanguage'],
            subtitlePosition: map['subtitlePosition'],
            subtitleColor: Color(map['subtitleColor']), // int se Color banayein
        );
    }
}


class DatabaseHelper {
  static final DatabaseHelper _instance = DatabaseHelper._internal();
  factory DatabaseHelper() => _instance;
  DatabaseHelper._internal();

  static Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDb();
    return _database!;
  }

  Future<Database> _initDb() async {
    String path = join(await getDatabasesPath(), 'app_database.db');
    return await openDatabase(
      path,
      version: 1,
      onCreate: _onCreate,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE UserSettings (
          id INTEGER PRIMARY KEY,
          userName TEXT,
          isPremium INTEGER NOT NULL DEFAULT 0,
          fontSize REAL,
          isDarkMode INTEGER,
          selectedLanguage TEXT,
          subtitlePosition TEXT,
          subtitleColor INTEGER
      )
    ''');
    await db.execute('''
      CREATE TABLE Transcripts (
          transcript_id INTEGER PRIMARY KEY AUTOINCREMENT,
          original_text TEXT NOT NULL,
          translated_text TEXT,
          language TEXT,
          timestamp TEXT NOT NULL
      )
    ''');
    
    // Default settings pehli baar daal dein
    await db.insert('UserSettings', AppSettingsModel(
        userName: 'User Name',
        isPremium: false,
        fontSize: 24.0,
        isDarkMode: false,
        selectedLanguage: 'English',
        subtitlePosition: 'Bottom',
        subtitleColor: Colors.white,
    ).toMap());
  }

  // --- UserSettings Functions ---
  Future<void> saveSettings(AppSettingsModel settings) async {
    final db = await database;
    await db.update(
      'UserSettings',
      settings.toMap(),
      where: 'id = ?',
      whereArgs: [1],
    );
  }

  Future<AppSettingsModel> loadSettings() async {
    final db = await database;
    try {
        final List<Map<String, dynamic>> maps = await db.query('UserSettings', where: 'id = ?', whereArgs: [1]);
        if (maps.isNotEmpty) {
            return AppSettingsModel.fromMap(maps.first);
        }
    } catch (e) {
        print("Error loading settings: $e");
    }
    // Agar kisi wajah se settings nahi hain ya error aata hai, to default return karein
    return AppSettingsModel(
        userName: 'User Name', isPremium: false, fontSize: 24.0, isDarkMode: false,
        selectedLanguage: 'English', subtitlePosition: 'Bottom', subtitleColor: Colors.white
    );
  }

  // --- Transcripts Functions ---
  Future<void> saveConversation(Conversation conversation) async {
    final db = await database;
    await db.insert('Transcripts', conversation.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List<Conversation>> getConversations({bool isPremium = false}) async {
    final db = await database;
    final List<Map<String, dynamic>> maps;
    
    if (isPremium) {
      maps = await db.query('Transcripts', orderBy: 'timestamp DESC');
    } else {
      maps = await db.query('Transcripts', orderBy: 'timestamp DESC', limit: 5);
    }
    
    return List.generate(maps.length, (i) {
      return Conversation.fromMap(maps[i]);
    });
  }
  
  Future<void> clearAllConversations() async {
      final db = await database;
      await db.delete('Transcripts');
  }
}
