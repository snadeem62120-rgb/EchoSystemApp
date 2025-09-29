import 'package:flutter/material.dart';
import '../app_settings.dart';

class SettingsScreen extends StatefulWidget {
  // isPremium ab constructor mein zaroori nahi, hum isko AppSettings se manage karenge
  const SettingsScreen({super.key, required bool isPremium});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final AppSettings _appSettings = AppSettings();
  
  // Local state variables for UI
  late double fontSize;
  late bool isDarkMode;
  late String selectedLanguage;
  late String subtitlePosition;
  late Color subtitleColor;
  late String userName;
  late bool isPremium; // Yeh local state hai naye switch ke liye
  late TextEditingController _nameController;

  // Aapki original colors list
  final List<Color> colors = [
    Colors.white, Colors.amber, Colors.blue, Colors.green, Colors.red, Colors.black
  ];

  @override
  void initState() {
    super.initState();
    // Screen khulte waqt AppSettings se values load karein
    _loadInitialSettings();
    _nameController = TextEditingController(text: userName);
  }

  // initState mein call karne ke liye helper function
  void _loadInitialSettings() {
    fontSize = _appSettings.fontSize;
    isDarkMode = _appSettings.isDarkMode;
    selectedLanguage = _appSettings.selectedLanguage;
    subtitlePosition = _appSettings.subtitlePosition;
    subtitleColor = _appSettings.subtitleColor;
    userName = _appSettings.userName;
    isPremium = _appSettings.isPremium; // Database se premium status load karein
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  // Save settings to global app settings, jo database mein save karega
  Future<void> _saveSettings() async {
    await _appSettings.setFontSize(fontSize);
    await _appSettings.setDarkMode(isDarkMode);
    await _appSettings.setSelectedLanguage(selectedLanguage);
    await _appSettings.setPremium(isPremium); // Sab se ahem, premium status save karein

    // Premium settings sirf tab save hon jab user premium ho
    if (isPremium) {
      await _appSettings.setSubtitlePosition(subtitlePosition);
      await _appSettings.setSubtitleColor(subtitleColor);
      await _appSettings.setUserName(_nameController.text);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Aapka original build method
    final screenSize = MediaQuery.of(context).size;
    final isTablet = screenSize.width > 600;
    
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            _appSettings.primaryBackgroundColor,
            _appSettings.secondaryBackgroundColor,
          ],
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
                colors: [
                  _appSettings.gradientStartColor,
                  _appSettings.gradientEndColor,
                ],
              ),
            ),
          ),
          title: Text(
            'Settings',
            style: TextStyle(fontSize: isTablet ? 24 : 20, color: Colors.white, fontWeight: FontWeight.bold),
          ),
          iconTheme: const IconThemeData(color: Colors.white),
        ),
        body: Container(
          child: isTablet && screenSize.width > 900
              ? _buildTabletLayout(context, isTablet)
              : _buildMobileLayout(context, isTablet),
        ),
      ),
    );
  }

  // Aapka original mobile layout function
  Widget _buildMobileLayout(BuildContext context, bool isTablet) {
    return SingleChildScrollView(
      padding: EdgeInsets.all(isTablet ? 32 : 24),
      child: Column(
        children: _buildSettingsWidgets(context, isTablet),
      ),
    );
  }

  // Aapka original tablet layout function
  Widget _buildTabletLayout(BuildContext context, bool isTablet) {
    final settingsWidgets = _buildSettingsWidgets(context, isTablet);
    final midPoint = (settingsWidgets.length / 2).ceil();
    
    return SingleChildScrollView(
      padding: const EdgeInsets.all(32),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(children: settingsWidgets.take(midPoint).toList()),
          ),
          const SizedBox(width: 32),
          Expanded(
            child: Column(children: settingsWidgets.skip(midPoint).toList()),
          ),
        ],
      ),
    );
  }

  // Aapka original settings widgets function, ab yeh "isPremium" state use karega
  List<Widget> _buildSettingsWidgets(BuildContext context, bool isTablet) {
    final textSize = isTablet ? 22.0 : 18.0;
    final spacing = isTablet ? 32.0 : 24.0;
    // Yeh local colors hain jo dark/light mode par depend karte hain
    final bgColor = isDarkMode ? Colors.black : Colors.white;
    final textColor = isDarkMode ? Colors.white : Colors.black;
    
    return [
      // Font size (Aapka original card)
      Card(
        color: _appSettings.cardColor.withOpacity(0.9),
        elevation: 8,
        shadowColor: _appSettings.primaryAccentColor.withValues(alpha: 0.3),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        child: Padding(
          padding: EdgeInsets.all(isTablet ? 20 : 16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Font Size:', style: TextStyle(fontSize: textSize, color: Colors.white, fontWeight: FontWeight.w600)),
              DropdownButton<double>(
                value: fontSize,
                dropdownColor: _appSettings.cardColor,
                items: const [
                  DropdownMenuItem(value: 18, child: Text('Small', style: TextStyle(color: Colors.white))),
                  DropdownMenuItem(value: 24, child: Text('Medium', style: TextStyle(color: Colors.white))),
                  DropdownMenuItem(value: 32, child: Text('Large', style: TextStyle(color: Colors.white))),
                ],
                onChanged: (v) => setState(() => fontSize = v!),
                icon: const Icon(Icons.arrow_drop_down, color: Colors.white),
                style: const TextStyle(color: Colors.white),
                underline: Container(),
              ),
            ],
          ),
        ),
      ),
      SizedBox(height: spacing),

      // Subtitle theme (Aapka original card)
      Card(
        color: _appSettings.cardColor.withOpacity(0.9),
        elevation: 8,
        shadowColor: _appSettings.primaryAccentColor.withValues(alpha: 0.3),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        child: SwitchListTile(
          title: Text('Dark Mode', style: TextStyle(color: Colors.white, fontSize: textSize, fontWeight: FontWeight.w600)),
          value: isDarkMode,
          onChanged: (v) => setState(() => isDarkMode = v),
          activeColor: _appSettings.secondaryAccentColor,
        ),
      ),
      SizedBox(height: spacing),

      // Language selection (Aapka original container)
      // Card mein convert kar diya taake UI consistent lage
      Card(
        color: _appSettings.cardColor.withOpacity(0.9),
        elevation: 8,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: isTablet ? 20 : 16, vertical: 5),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Language:', style: TextStyle(fontSize: textSize, color: Colors.white, fontWeight: FontWeight.w600)),
              DropdownButton<String>(
                value: selectedLanguage,
                dropdownColor: _appSettings.cardColor,
                items: [
                  const DropdownMenuItem(value: 'English', child: Text('English', style: TextStyle(color: Colors.white))),
                  const DropdownMenuItem(value: 'Urdu', child: Text('Urdu', style: TextStyle(color: Colors.white))),
                  if (isPremium) const DropdownMenuItem(value: 'Arabic', child: Text('Arabic', style: TextStyle(color: Colors.white))),
                  if (isPremium) const DropdownMenuItem(value: 'French', child: Text('French', style: TextStyle(color: Colors.white))),
                  if (isPremium) const DropdownMenuItem(value: 'Chinese', child: Text('Chinese', style: TextStyle(color: Colors.white))),
                ],
                onChanged: (v) => setState(() => selectedLanguage = v!),
                icon: const Icon(Icons.arrow_drop_down, color: Colors.white),
                underline: Container(),
              ),
            ],
          ),
        ),
      ),
      SizedBox(height: spacing),
      
      // YEH NAYA SWITCH HAI
      Card(
        color: _appSettings.cardColor.withOpacity(0.9),
        elevation: 8,
        shadowColor: _appSettings.primaryAccentColor.withValues(alpha: 0.3),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        child: SwitchListTile(
          title: Text('Premium Status (Testing)', style: TextStyle(color: Colors.white, fontSize: textSize, fontWeight: FontWeight.w600)),
          value: isPremium,
          onChanged: (bool value) => setState(() => isPremium = value),
          activeColor: Colors.amber,
          secondary: Icon(Icons.star, color: isPremium ? Colors.amber : Colors.grey, size: 30),
        ),
      ),
      SizedBox(height: spacing),

      // Premium features, ab 'isPremium' state variable se control honge
      if (isPremium) ...[
        // Subtitle position (Aapka original container, Card mein convert kar diya)
        Card(
          color: _appSettings.cardColor.withOpacity(0.9),
          elevation: 8,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: isTablet ? 20 : 16, vertical: 5),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Subtitle Position:', style: TextStyle(fontSize: textSize, color: Colors.white, fontWeight: FontWeight.w600)),
                DropdownButton<String>(
                  value: subtitlePosition,
                  dropdownColor: _appSettings.cardColor,
                  items: const [
                    DropdownMenuItem(value: 'Top', child: Text('Top', style: TextStyle(color: Colors.white))),
                    DropdownMenuItem(value: 'Center', child: Text('Center', style: TextStyle(color: Colors.white))),
                    DropdownMenuItem(value: 'Bottom', child: Text('Bottom', style: TextStyle(color: Colors.white))),
                  ],
                  onChanged: (v) => setState(() => subtitlePosition = v!),
                  icon: const Icon(Icons.arrow_drop_down, color: Colors.white),
                  underline: Container(),
                ),
              ],
            ),
          ),
        ),
        SizedBox(height: spacing),

        // Subtitle color (Aapka original widget)
        Card(
          color: _appSettings.cardColor.withOpacity(0.9),
          elevation: 8,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
          child: Padding(
            padding: EdgeInsets.all(isTablet ? 20 : 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Subtitle Color:', style: TextStyle(fontSize: textSize, color: Colors.white, fontWeight: FontWeight.w600)),
                SizedBox(height: isTablet ? 16 : 12),
                Wrap(
                  spacing: isTablet ? 15 : 10,
                  runSpacing: isTablet ? 15 : 10,
                  children: colors.map((color) => GestureDetector(
                    onTap: () => setState(() => subtitleColor = color),
                    child: Container(
                      width: isTablet ? 48 : 36, height: isTablet ? 48 : 36,
                      decoration: BoxDecoration(
                        color: color,
                        shape: BoxShape.circle,
                        border: Border.all(color: subtitleColor == color ? Colors.amber : Colors.grey, width: 3),
                      ),
                    ),
                  )).toList(),
                ),
              ],
            ),
          ),
        ),
        SizedBox(height: spacing),

        // User profile (Aapka original widget)
        Card(
          color: _appSettings.cardColor.withOpacity(0.9),
          elevation: 8,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
          child: Padding(
            padding: EdgeInsets.all(isTablet ? 20 : 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Profile Name:', style: TextStyle(fontSize: textSize, color: Colors.white, fontWeight: FontWeight.w600)),
                SizedBox(height: isTablet ? 12 : 8),
                TextField(
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    hintText: 'Enter your name',
                    hintStyle: const TextStyle(color: Colors.grey),
                    filled: true,
                    fillColor: Colors.grey[800],
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide.none),
                  ),
                  controller: _nameController,
                ),
              ],
            ),
          ),
        ),
        SizedBox(height: spacing),
      ],

      // Live preview (Aapka original widget)
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Preview:', style: TextStyle(fontSize: textSize, color: Colors.white)),
          SizedBox(height: isTablet ? 16 : 12),
          Container(
            width: double.infinity,
            padding: EdgeInsets.all(isTablet ? 24 : 18),
            decoration: BoxDecoration(
              color: isPremium ? subtitleColor : _appSettings.cardColor,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.grey.shade700),
            ),
            child: Text(
              'This is how your subtitles will look!',
              style: TextStyle(
                fontSize: fontSize,
                color: isPremium ? (subtitleColor.computeLuminance() > 0.5 ? Colors.black : Colors.white) : Colors.white,
              ),
              textAlign: isPremium ? (subtitlePosition == 'Top' ? TextAlign.left : subtitlePosition == 'Center' ? TextAlign.center : TextAlign.right) : TextAlign.center,
            ),
          ),
        ],
      ),
      SizedBox(height: spacing + 4),

      // Save Button
      ElevatedButton(
        style: ElevatedButton.styleFrom(
          minimumSize: Size(double.infinity, isTablet ? 56 : 48),
          backgroundColor: _appSettings.primaryAccentColor,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        ),
        child: Text('Save', style: TextStyle(fontSize: isTablet ? 20 : 18, color: Colors.white)),
        onPressed: () async {
          await _saveSettings();
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Settings saved successfully!'), backgroundColor: Colors.green),
            );
            Navigator.pop(context, true); // true wapas bhejain taake pichli screen refresh ho
          }
        },
      ),
    ];
  }
}

