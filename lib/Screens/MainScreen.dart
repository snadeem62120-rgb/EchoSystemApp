import 'package:flutter/material.dart';
import 'package:translator/translator.dart';
import 'settingScreen.dart';
import 'transcriptscreen.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package.translator/translator.dart';
import '../app_settings.dart';
import 'package:permission_handler/permission_handler.dart';

// STEP 1: Naya DatabaseHelper import karein
import '../database_helper.dart';

final translator = GoogleTranslator();

// STEP 2: Purani Conversation class aur global list ko delete kar dein
/*
class Conversation {
  ...
}
List<Conversation> savedConversations = [];
*/

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  bool isListening = false;
  String subtitleText = "Live subtitles will appear here...";
  String translatedText = "ترجمہ یہاں ظاہر ہوگا...";
  bool showTranslation = false;
  late stt.SpeechToText _speech;
  String recognizedText = "";
  bool isUrduMode = true; // Toggle between Urdu and English
  String currentLocale = 'ur-PK'; // Default to Urdu
  final AppSettings _appSettings = AppSettings();
  
  // STEP 3: Database se conversation count fetch karne ke liye state variable
  int _savedConversationsCount = 0;


  @override
  void initState() {
    super.initState();
    _speech = stt.SpeechToText();
    _loadInitialData(); // Settings aur conversation count load karein
    _appSettings.addListener(_onSettingsChanged);
  }

  // Naya function data load karne ke liye
  Future<void> _loadInitialData() async {
    await _loadSettings();
    await _updateConversationCount();
  }

  // Naya function conversation count update karne ke liye
  Future<void> _updateConversationCount() async {
      final dbHelper = DatabaseHelper();
      final conversations = await dbHelper.getConversations(isPremium: _appSettings.isPremium);
      if (mounted) {
          setState(() {
              _savedConversationsCount = conversations.length;
          });
      }
  }


  @override
  void dispose() {
    _appSettings.removeListener(_onSettingsChanged);
    _speech.cancel();
    super.dispose();
  }

  // Load settings on app start
  Future<void> _loadSettings() async {
    await _appSettings.loadSettings();
    if (mounted) {
      setState(() {
        isUrduMode = _appSettings.selectedLanguage == 'Urdu';
        currentLocale = isUrduMode ? 'ur-PK' : 'en-US';
      });
    }
  }

  // Listen to settings changes
  void _onSettingsChanged() {
    if (mounted) {
      setState(() {
        isUrduMode = _appSettings.selectedLanguage == 'Urdu';
        currentLocale = isUrduMode ? 'ur-PK' : 'en-US';
      });
    }
  }

  // Check microphone permissions (Aapka original code, behtreen hai)
  Future<bool> _checkMicrophonePermission() async {
    PermissionStatus status = await Permission.microphone.status;
    
    if (status.isGranted) {
      return true;
    } 
    if (status.isDenied) {
      PermissionStatus result = await Permission.microphone.request();
      return result.isGranted;
    } 
    if (status.isPermanentlyDenied) {
      if (mounted) {
        showDialog(
          context: context,
          builder: (BuildContext context) {
            return AlertDialog(
              title: Text(
                'Microphone Permission Required',
                style: TextStyle(
                  color: AppSettings().primaryColor,
                  fontWeight: FontWeight.bold,
                ),
              ),
              content: Text(
                'Microphone access has been permanently denied. Please enable it in your device settings to use voice recording.',
                style: TextStyle(fontSize: 16),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text('Cancel'),
                ),
                TextButton(
                  onPressed: () async {
                    Navigator.pop(context);
                    await openAppSettings();
                  },
                  child: Text(
                    'Settings',
                    style: TextStyle(
                      color: AppSettings().primaryColor,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            );
          },
        );
      }
      return false;
    }
    return false;
  }

  void toggleListening() async {
    if (!isListening) {
      bool hasPermission = await _checkMicrophonePermission();
      if (!hasPermission) {
        if(mounted) {
            setState(() {
              subtitleText = isUrduMode 
                  ? "مائیکروفون کی اجازت درکار ہے۔"
                  : "Microphone permission required.";
            });
        }
        return;
      }
      
      bool available = await _speech.initialize(
        onError: (error) {
          print('Speech recognition error: $error');
        },
        onStatus: (status) {
          if (status == 'done' || status == 'notListening') {
            if (isListening) {
              Future.delayed(const Duration(milliseconds: 500), () {
                if (isListening && mounted) {
                  _restartListening();
                }
              });
            } else {
              if (mounted) setState(() => isListening = false);
            }
          }
        },
      );
      
      if (available) {
        if (mounted) {
          setState(() {
            isListening = true;
            subtitleText = isUrduMode ? "سن رہا ہوں..." : "Listening...";
          });
        }
        _startListening();
      }
    } else {
      if (mounted) setState(() => isListening = false);
      await _speech.stop();
      if (recognizedText.trim().length > 2) {
        await saveConversation(recognizedText);
      }
    }
  }

  void _startListening() {
    _speech.listen(
      onResult: (result) {
        if (mounted && result.recognizedWords.isNotEmpty) {
          setState(() {
            subtitleText = result.recognizedWords;
            recognizedText = result.recognizedWords;
            showTranslation = false;
          });
          
          if (result.finalResult && result.recognizedWords.trim().length > 2) {
            saveConversation(result.recognizedWords);
          }
        }
      },
      localeId: currentLocale,
      listenFor: const Duration(hours: 24),
      pauseFor: const Duration(seconds: 10),
      partialResults: true,
    );
  }

  void _restartListening() {
    if (isListening && mounted) {
      _startListening();
    }
  }

  void switchLanguage() async {
    setState(() {
      isUrduMode = !isUrduMode;
      currentLocale = isUrduMode ? 'ur-PK' : 'en-US';
      subtitleText = isUrduMode 
          ? "یہاں اردو میں آواز سنائی دے گی..." 
          : "Live subtitles will appear here...";
    });
    
    String newLanguage = isUrduMode ? 'Urdu' : 'English';
    await _appSettings.setSelectedLanguage(newLanguage);
  }

  // STEP 4: saveConversation function ko update karein taake yeh database istemal kare
  Future<void> saveConversation(String text, {String? translated}) async {
    String cleanText = text.trim();
    List<String> excludeList = [
      "Live subtitles will appear here...", "یہاں اردو میں آواز سنائی دے گی...",
      "Listening... Please speak", "سن رہا ہوں... بولیں",
      "Listening...", "سن رہا ہوں...",
    ];
    
    bool shouldSave = cleanText.isNotEmpty && 
                      !excludeList.contains(cleanText) &&
                      !cleanText.contains("error") &&
                      !cleanText.contains("not available") &&
                      !cleanText.contains("permission") &&
                      !cleanText.contains("محفوظ شدہ") &&
                      !cleanText.contains("Total saved") &&
                      cleanText.length > 2;
    
    if (shouldSave) {
      final dbHelper = DatabaseHelper();
      final conversationToSave = Conversation(
        text: cleanText,
        translatedText: translated ?? (showTranslation ? translatedText : null),
        timestamp: DateTime.now(),
        language: isUrduMode ? 'Urdu' : 'English',
      );
      
      await dbHelper.saveConversation(conversationToSave);
      await _updateConversationCount();

      if (mounted) {
        Future.delayed(const Duration(seconds: 1), () {
          if (mounted && !isListening) {
             setState(() {
                subtitleText = isUrduMode 
                    ? "آواز محفوظ ہو گئی! کل: $_savedConversationsCount"
                    : "Voice saved! Total: $_savedConversationsCount";
            });
          }
        });
      }
      
      print('✅ Conversation saved to DB successfully!');
    } else {
      print('❌ Conversation not saved due to filtering');
    }
  }

  void translateText() async {
    if(subtitleText.isEmpty || subtitleText.contains("Listening") || subtitleText.contains("سن رہا ہوں")) return;
    
    String targetLanguage = isUrduMode ? 'en' : 'ur';
    
    final translation = await translator.translate(subtitleText, to: targetLanguage);

    if (mounted) {
      setState(() {
        translatedText = translation.text;
        showTranslation = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    // Aapka original UI code bilkul perfect hai, isko waise hi rehne diya hai
    final screenSize = MediaQuery.of(context).size;
    final isTablet = screenSize.width > 600;
    final isLandscape = screenSize.width > screenSize.height;
    
    final Color primaryBackgroundColor = _appSettings.primaryBackgroundColor;
    final Color secondaryBackgroundColor = _appSettings.secondaryBackgroundColor;
    final Color foregroundColor = _appSettings.textColor;
    final Color primaryAccentColor = _appSettings.primaryAccentColor;
    final Color secondaryAccentColor = _appSettings.secondaryAccentColor;
    final Color cardBackgroundColor = _appSettings.cardColor;
    final Color gradientStartColor = _appSettings.gradientStartColor;
    final Color gradientEndColor = _appSettings.gradientEndColor;
    
    final double baseFontSize = _appSettings.fontSize;
    final double largeFontSize = isTablet ? baseFontSize * 1.5 : baseFontSize;
    final double buttonFontSize = isTablet ? baseFontSize * 1.1 : (baseFontSize * 0.9);
    final double titleFontSize = isTablet ? baseFontSize * 1.2 : baseFontSize;
    final double languageFontSize = isTablet ? baseFontSize * 0.8 : (baseFontSize * 0.7);

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [ primaryBackgroundColor, secondaryBackgroundColor, ],
        ),
      ),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          flexibleSpace: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                colors: [ gradientStartColor, gradientEndColor, ],
              ),
            ),
          ),
          title: Row(
            children: [
              Icon(Icons.remove_red_eye, color: Colors.white, size: isTablet ? 40 : 32),
              SizedBox(width: isTablet ? 16 : 12),
              Flexible(
                child: Text(
                  'EchoSee Mobile',
                  style: TextStyle(
                    fontSize: titleFontSize,
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          actions: [
            IconButton(
              icon: Text(
                isUrduMode ? 'اردو' : 'EN',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: languageFontSize,
                  fontWeight: FontWeight.bold,
                ),
              ),
              tooltip: isUrduMode ? 'Switch to English' : 'Switch to Urdu',
              onPressed: switchLanguage,
            ),
            IconButton(
              icon: Icon(Icons.history, color: Colors.white, size: isTablet ? 40 : 32),
              tooltip: 'Transcripts',
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => TranscriptScreen(isPremium: _appSettings.isPremium)),
                ).then((_) {
                  // STEP 5: Transcript screen se wapas aane par count update karein
                  _updateConversationCount();
                });
              },
            ),
            IconButton(
              icon: Icon(Icons.settings, color: Colors.white, size: isTablet ? 40 : 32),
              tooltip: 'Settings',
              onPressed: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => SettingsScreen(isPremium: _appSettings.isPremium)),
                );
                // Settings se wapas aane par bhi settings ko reload karna behtar hai
                _loadSettings();
              },
            ),
          ],
        ),
        body: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.all(isTablet ? 24.0 : 18.0),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: screenSize.height - AppBar().preferredSize.height - 
                         MediaQuery.of(context).padding.top - (isTablet ? 48.0 : 36.0),
            ),
          child: isLandscape && !isTablet
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 3, child: _buildTextDisplay(context, largeFontSize, primaryAccentColor, secondaryAccentColor, foregroundColor, cardBackgroundColor, gradientStartColor, gradientEndColor)),
                    const SizedBox(width: 16),
                    Expanded(flex: 2, child: _buildControlButtons(context, buttonFontSize, primaryAccentColor, secondaryAccentColor, gradientStartColor, gradientEndColor)),
                  ],
                )
              : Column(
                  children: [
                    _buildTextDisplay(context, largeFontSize, primaryAccentColor, secondaryAccentColor, foregroundColor, cardBackgroundColor, gradientStartColor, gradientEndColor),
                    SizedBox(height: isTablet ? 32 : 24),
                    _buildControlButtons(context, buttonFontSize, primaryAccentColor, secondaryAccentColor, gradientStartColor, gradientEndColor),
                  ],
                ),
          ),
        ),
      ),
    );
    }

  Widget _buildTextDisplay(BuildContext context, double fontSize, Color primaryAccent, Color secondaryAccent, Color foregroundColor, Color cardBackground, Color gradientStart, Color gradientEnd) {
    // Yeh poora widget aapke original code se hai aur bilkul theek hai.
    final screenSize = MediaQuery.of(context).size;
    final isTablet = screenSize.width > 600;
    
    return Container(
      width: double.infinity,
      constraints: BoxConstraints(
        minHeight: isTablet ? 300 : 250,
        maxHeight: isTablet ? 500 : 400,
      ),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            cardBackground,
            cardBackground.withValues(alpha: 0.8),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          width: 2,
          color: Colors.transparent,
        ),
        boxShadow: [
          BoxShadow(
            color: primaryAccent.withValues(alpha: 0.3),
            blurRadius: 15,
            spreadRadius: 2,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      padding: EdgeInsets.all(isTablet ? 32 : 24),
      child: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              child: SizedBox(
                width: double.infinity,
                child: SelectableText(
                  subtitleText,
                  style: TextStyle(
                    fontSize: fontSize,
                    color: foregroundColor,
                    fontWeight: FontWeight.w600,
                    height: 1.4,
                    letterSpacing: 0.5,
                  ),
                  textAlign: TextAlign.center,
                  semanticsLabel: subtitleText,
                ),
              ),
            ),
          ),
          if (showTranslation) ...[
            SizedBox(height: isTablet ? 24 : 20),
            Container(
              constraints: BoxConstraints(
                maxHeight: isTablet ? 150 : 120,
              ),
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                child: Container(
                  width: double.infinity,
                  padding: EdgeInsets.all(isTablet ? 20 : 16),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                      colors: [
                        gradientStart,
                        gradientEnd,
                      ],
                    ),
                    borderRadius: BorderRadius.circular(15),
                    boxShadow: [
                      BoxShadow(
                        color: gradientStart.withValues(alpha: 0.4),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: SelectableText(
                    translatedText,
                    style: TextStyle(
                      fontSize: fontSize * 0.9,
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                      height: 1.4,
                      letterSpacing: 0.3,
                    ),
                    textAlign: TextAlign.center,
                    semanticsLabel: translatedText,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildControlButtons(BuildContext context, double buttonFontSize, Color primaryAccent, Color secondaryAccent, Color gradientStart, Color gradientEnd) {
    // Yeh widget bhi aapke original code se hai.
    final isTablet = MediaQuery.of(context).size.width > 600;
    final buttonHeight = isTablet ? 70.0 : 60.0;
    final iconSize = isTablet ? 40.0 : 32.0;
    final spacing = isTablet ? 24.0 : 18.0;
    
    return Container(
      constraints: BoxConstraints(
        minHeight: buttonHeight * 2 + spacing,
      ),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: Column(
          children: [
            Container(
              width: double.infinity,
              height: buttonHeight,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  colors: [
                    secondaryAccent,
                    secondaryAccent.withValues(alpha: 0.8),
                  ],
                ),
                borderRadius: BorderRadius.circular(15),
                boxShadow: [
                  BoxShadow(
                    color: secondaryAccent.withValues(alpha: 0.4),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: ElevatedButton.icon(
                icon: Icon(Icons.translate, size: iconSize, color: Colors.white),
                label: Text(
                  'Translate',
                  style: TextStyle(
                    fontSize: buttonFontSize,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  shadowColor: Colors.transparent,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(15),
                  ),
                ),
                onPressed: translateText,
              ),
            ),
            SizedBox(height: spacing),
            Container(
              width: double.infinity,
              height: buttonHeight,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  colors: isListening
                      ? [Colors.redAccent, Colors.red.shade700]
                      : [gradientStart, gradientEnd],
                ),
                borderRadius: BorderRadius.circular(15),
                boxShadow: [
                  BoxShadow(
                    color: (isListening ? Colors.redAccent : gradientStart).withValues(alpha: 0.4),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: ElevatedButton.icon(
                icon: Icon(
                  isListening ? Icons.stop : Icons.mic,
                  size: iconSize,
                  color: Colors.white,
                ),
                label: Text(
                  isListening ? 'Stop Listening' : 'Start Listening',
                  style: TextStyle(
                    fontSize: buttonFontSize,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  shadowColor: Colors.transparent,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(15),
                  ),
                ),
                onPressed: toggleListening,
              ),
            ),
            SizedBox(height: spacing / 4),
            if (isListening) 
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Colors.red.withValues(alpha: 0.8), Colors.orange.withValues(alpha: 0.8)],
                  ),
                  borderRadius: BorderRadius.circular(15),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.red.withValues(alpha: 0.3),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.radio_button_checked,
                      color: Colors.white,
                      size: 16,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      isUrduMode ? 'لامحدود سننا فعال' : 'Infinite Listening Active',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: isTablet ? 13 : 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            SizedBox(height: spacing / 2),
            // STEP 6: Yahan par _savedConversationsCount istemal karein
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Saved: $_savedConversationsCount conversations',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: isTablet ? 14 : 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

