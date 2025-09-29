// conversation_model.dart
class Conversation {
  final int? id;
  final String text;
  final String? translatedText;
  final String language;
  final DateTime timestamp;

  Conversation({
    this.id,
    required this.text,
    this.translatedText,
    required this.language,
    required this.timestamp,
  });

  // Convert a Conversation object into a Map for database insertion
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'text': text,
      'translated_text': translatedText,
      'language': language,
      'timestamp': timestamp.millisecondsSinceEpoch,
    };
  }

  // Convert a Map into a Conversation object
  factory Conversation.fromMap(Map<String, dynamic> map) {
    return Conversation(
      id: map['id'],
      text: map['text'] as String,
      translatedText: map['translated_text'] as String?,
      language: map['language'] as String,
      timestamp: DateTime.fromMillisecondsSinceEpoch(map['timestamp'] as int),
    );
  }
}