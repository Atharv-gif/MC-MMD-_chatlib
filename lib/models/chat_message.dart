enum ChatMessageRole { user, ai }

class ChatMessage {
  final String text;
  final ChatMessageRole role;
  final DateTime timestamp;

  ChatMessage({
    required this.text,
    required this.role,
    DateTime? timestamp,
  }) : timestamp = timestamp ?? DateTime.now();

  // For saving/loading from JSON (e.g., SharedPreferences)
  Map<String, dynamic> toJson() => {
        'text': text,
        'role': role.name, // Save enum as string name
        'timestamp': timestamp.toIso8601String(),
      };

  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    return ChatMessage(
      text: json['text'] as String,
      role: ChatMessageRole.values.firstWhere((e) => e.name == json['role']), // Convert string back to enum
      timestamp: DateTime.parse(json['timestamp'] as String),
    );
  }
} 