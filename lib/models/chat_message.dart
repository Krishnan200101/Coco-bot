enum MessageRole { user, assistant, thinking }

class ChatMessage {
  final String content;
  final MessageRole role;
  final DateTime timestamp;
  final String? imagePath;

  const ChatMessage({
    required this.content,
    required this.role,
    required this.timestamp,
    this.imagePath,
  });
}
