import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:speech_to_text/speech_to_text.dart';
import '../models/chat_message.dart';
import '../services/api_service.dart';
import '../services/classifier_service.dart';
import '../services/localization_service.dart';

class ChatScreen extends StatefulWidget {
  final String? initialDisease;

  const ChatScreen({super.key, this.initialDisease});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen>
    with SingleTickerProviderStateMixin {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final SpeechToText _speech = SpeechToText();
  final ImagePicker _picker = ImagePicker();
  final List<ChatMessage> _messages = [];

  bool _isLoading = false;
  bool _isListening = false;
  bool _speechAvailable = false;
  String _currentDisease = '';
  String _voiceText = '';
  File? _selectedChatImage;
  String? _selectedChatImageLabel;

  @override
  void initState() {
    super.initState();
    _currentDisease = widget.initialDisease ?? '';
    _initSpeech();
    _addWelcomeMessage();
    LocalizationService.languageNotifier.addListener(_onLanguageChanged);
  }

  void _onLanguageChanged() {
    if (!mounted) return;
    setState(() {
      // Update quick questions and replace initial assistant greeting if present
      if (_messages.isNotEmpty && _messages.first.role == MessageRole.assistant) {
        _messages[0] = ChatMessage(
          content: _currentDisease.isNotEmpty
              ? '${Strings.chatDetectedPrefix} **${Strings.diseaseName(_currentDisease)}**.\n\n${Strings.chatDetectedHelpText}'
              : Strings.chatGreeting,
          role: MessageRole.assistant,
          timestamp: DateTime.now(),
        );
      }
    });
  }

  void _addWelcomeMessage() {
    final greeting = _currentDisease.isNotEmpty
        ? '${Strings.chatDetectedPrefix} **${Strings.diseaseName(_currentDisease)}**.\n\n${Strings.chatDetectedHelpText}'
        : Strings.chatGreeting;

    _messages.add(ChatMessage(
      content: greeting,
      role: MessageRole.assistant,
      timestamp: DateTime.now(),
    ));
  }

  Future<void> _initSpeech() async {
    try {
      _speechAvailable = await _speech.initialize(
        onError: (_) => setState(() => _isListening = false),
      );
    } catch (_) {
      _speechAvailable = false;
    }
    if (mounted) setState(() {});
  }

  Future<void> _toggleListening() async {
    if (!_speechAvailable) {
      _showSnack('Microphone not available on this device');
      return;
    }

    if (_isListening) {
      await _speech.stop();
      setState(() => _isListening = false);
      if (_voiceText.isNotEmpty) {
        _controller.text = _voiceText;
        _voiceText = '';
      }
    } else {
      setState(() {
        _isListening = true;
        _voiceText = '';
      });
      await _speech.listen(
        onResult: (result) {
          setState(() {
            _voiceText = result.recognizedWords;
            if (result.finalResult) {
              _controller.text = _voiceText;
              _isListening = false;
            }
          });
        },
        listenMode: ListenMode.confirmation,
        cancelOnError: true,
      );
    }
  }

  Future<void> _sendMessage([String? override]) async {
    final text = override ?? _controller.text.trim();
    if ((text.isEmpty && _selectedChatImage == null) || _isLoading) return;

    final imagePath = _selectedChatImage?.path;
    _controller.clear();
    setState(() {
      _messages.add(ChatMessage(
        content: text,
        role: MessageRole.user,
        timestamp: DateTime.now(),
        imagePath: imagePath,
      ));
      _selectedChatImage = null;
      _selectedChatImageLabel = null;
      _isLoading = true;
    });
    _scrollToBottom();

    try {
        final history = _messages
          .where((m) => m.role != MessageRole.thinking)
          .map((m) => {
            'role': m.role == MessageRole.user ? 'user' : 'model',
            'content': m.content + (m.imagePath != null ? ' [image attached]' : ''),
            })
          .toList();

      final response = await ApiService.chat(
        message: text,
        diseaseContext: _selectedChatImageLabel != null ? _selectedChatImageLabel : _currentDisease,
        chatHistory: history,
        language: LocalizationService.currentLanguage.code,
      );

      if (mounted) {
        setState(() {
          _messages.add(ChatMessage(
            content: response,
            role: MessageRole.assistant,
            timestamp: DateTime.now(),
          ));
          _isLoading = false;
          if (_selectedChatImage != null) {
            _selectedChatImage = null;
            _selectedChatImageLabel = null;
          }
        });
        _scrollToBottom();
      }
    } catch (e) {
      final err = e.toString();
      final userVisible = err.replaceAll('Exception: ', '');
      if (mounted) {
        setState(() {
          _messages.add(ChatMessage(
            content: 'Error: $userVisible\n\nIf this persists, ensure the backend server is running and reachable from your device.',
            role: MessageRole.assistant,
            timestamp: DateTime.now(),
          ));
          _isLoading = false;
        });
        _scrollToBottom();
      }
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _pickChatImage() async {
    // kept for compatibility but prefer _showImageSourceOptions
    await _showImageSourceOptions();
  }

  Future<void> _showImageSourceOptions() async {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1A2E1B),
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.camera_alt_rounded, color: Color(0xFF69F0AE)),
                title: Text(Strings.takePhoto, style: GoogleFonts.outfit(color: Colors.white)),
                onTap: () {
                  Navigator.pop(context);
                  _pickChatImageFromSource(ImageSource.camera);
                },
              ),
              ListTile(
                leading: const Icon(Icons.photo_rounded, color: Color(0xFF69F0AE)),
                title: Text('Choose from gallery', style: GoogleFonts.outfit(color: Colors.white)),
                onTap: () {
                  Navigator.pop(context);
                  _pickChatImageFromSource(ImageSource.gallery);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pickChatImageFromSource(ImageSource source) async {
    try {
      final picked = await _picker.pickImage(
        source: source,
        imageQuality: 80,
        maxWidth: 1024,
        maxHeight: 1024,
      );
      if (picked == null) return;

      final file = File(picked.path);
      setState(() {
        _selectedChatImage = file;
        _selectedChatImageLabel = null;
      });

      try {
        final result = await ClassifierService.instance.classify(file);
        setState(() {
          _selectedChatImageLabel = result.disease;
          _currentDisease = result.disease;
        });
        _showSnack('Photo selected and leaf classified as ${Strings.diseaseName(result.disease)}');
      } catch (e) {
        setState(() {
          _selectedChatImageLabel = 'Attached leaf photo';
        });
        _showSnack('Photo attached. You can send a question along with it.');
      }
    } catch (e) {
      _showSnack('Unable to pick photo: $e');
    }
  }

  void _showSnack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, style: GoogleFonts.outfit()),
        backgroundColor: const Color(0xFF1A2E1B),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  List<String> get _quickQuestions {
    if (_currentDisease.isNotEmpty) {
      return [
        'What treatment should I use for ${Strings.diseaseName(_currentDisease)} disease?',
        'How can I prevent ${Strings.diseaseName(_currentDisease)} from spreading?',
        'Which pesticide is best for ${Strings.diseaseName(_currentDisease)}?',
        'Should I harvest my coconut palms now?',
        'What is the recovery time for ${Strings.diseaseName(_currentDisease)}?',
      ];
    }

    return const [
      'What treatment should I use for Black Weevil disease?',
      'How do I prevent Red Weevil disease?',
      'What are the early signs of White Fly?',
      'How can I keep coconut palms healthy?',
      'What should I do next?',
    ];
  }

  @override
  void dispose() {
    LocalizationService.languageNotifier.removeListener(_onLanguageChanged);
    _controller.dispose();
    _scrollController.dispose();
    _speech.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F1F10),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1A2E1B),
        title: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF4CAF50), Color(0xFF1B5E20)],
                ),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.smart_toy_rounded, color: Colors.white, size: 20),
            ),
            const SizedBox(width: 10),
            Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  Strings.chatTitle,
                  maxLines: 2,
                  softWrap: true,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.outfit(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _currentDisease.isNotEmpty ? _currentDisease : 'AI Agricultural Assistant',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.outfit(
                    fontSize: 11,
                    color: const Color(0xFF81C784),
                  ),
                ),
              ],
            ),
          ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_sweep_rounded, color: Color(0xFF81C784)),
            onPressed: () {
              setState(() {
                _messages.clear();
                _addWelcomeMessage();
              });
            },
            tooltip: Strings.clearHistory,
          ),
        ],
      ),
      body: Column(
        children: [
          // Quick question chips
          if (_messages.length <= 2)
            _buildQuickQuestions().animate().fadeIn(delay: 300.ms),

          // Messages
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              itemCount: _messages.length + (_isLoading ? 1 : 0),
              itemBuilder: (_, i) {
                if (i == _messages.length) {
                  return _TypingIndicator();
                }
                return _MessageBubble(
                  message: _messages[i],
                  key: ValueKey(_messages[i].timestamp),
                );
              },
            ),
          ),

          // Voice text preview
          if (_isListening && _voiceText.isNotEmpty)
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFF1A2E1B),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFF4CAF50).withOpacity(0.4)),
              ),
              child: Text(
                _voiceText,
                style: GoogleFonts.outfit(
                  color: const Color(0xFF81C784),
                  fontSize: 13,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ),

          if (_selectedChatImage != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Stack(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    child: Image.file(
                      _selectedChatImage!,
                      width: double.infinity,
                      height: 160,
                      fit: BoxFit.cover,
                    ),
                  ),
                  Positioned(
                    right: 10,
                    top: 10,
                    child: GestureDetector(
                      onTap: () => setState(() {
                        _selectedChatImage = null;
                        _selectedChatImageLabel = null;
                      }),
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.black.withOpacity(0.6),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.close_rounded, color: Colors.white, size: 18),
                      ),
                    ),
                  ),
                  if (_selectedChatImageLabel != null)
                    Positioned(
                      left: 12,
                      bottom: 12,
                      right: 12,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: Colors.black.withOpacity(0.65),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text(
                          'Image attached: ${Strings.diseaseName(_selectedChatImageLabel!)}.',
                          style: GoogleFonts.outfit(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),

          // Input bar
          _buildInputBar(),
        ],
      ),
    );
  }

  Widget _buildQuickQuestions() {
    return SizedBox(
      height: 44,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        itemCount: _quickQuestions.length,
        itemBuilder: (_, i) => GestureDetector(
          onTap: () => _sendMessage(_quickQuestions[i]),
          child: Container(
            margin: const EdgeInsets.only(right: 8),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0xFF1A2E1B),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFF4CAF50).withOpacity(0.4)),
            ),
            child: Text(
              _quickQuestions[i],
              style: GoogleFonts.outfit(
                fontSize: 12,
                color: const Color(0xFF81C784),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildInputBar() {
    return Container(
      padding: EdgeInsets.only(
        left: 12,
        right: 12,
        top: 10,
        bottom: MediaQuery.of(context).viewInsets.bottom + 16,
      ),
      decoration: BoxDecoration(
        color: const Color(0xFF1A2E1B),
        border: Border(
          top: BorderSide(color: const Color(0xFF4CAF50).withOpacity(0.15)),
        ),
      ),
      child: Row(
        children: [
          // Voice button
          GestureDetector(
            onTap: _toggleListening,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: _isListening
                    ? const Color(0xFFB71C1C).withOpacity(0.3)
                    : const Color(0xFF2E7D32).withOpacity(0.3),
                shape: BoxShape.circle,
                border: Border.all(
                  color: _isListening ? const Color(0xFFEF5350) : const Color(0xFF4CAF50).withOpacity(0.4),
                ),
              ),
              child: Icon(
                _isListening ? Icons.mic_rounded : Icons.mic_none_rounded,
                color: _isListening ? const Color(0xFFEF5350) : const Color(0xFF69F0AE),
                size: 22,
              ),
            ).animate(
              onPlay: _isListening ? (c) => c.repeat(reverse: true) : null,
            ).scaleXY(
              begin: 1.0,
              end: _isListening ? 1.1 : 1.0,
              duration: 600.ms,
            ),
          ),

          const SizedBox(width: 8),

          // Camera button
          GestureDetector(
            onTap: _pickChatImage,
            child: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: const Color(0xFF1A2E1B),
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFF4CAF50).withOpacity(0.4)),
              ),
              child: const Icon(Icons.camera_alt_rounded, color: Color(0xFF69F0AE), size: 20),
            ),
          ),

          const SizedBox(width: 8),

          // Text field
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: const Color(0xFF0F1F10),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: const Color(0xFF4CAF50).withOpacity(0.2)),
              ),
              child: TextField(
                controller: _controller,
                style: GoogleFonts.outfit(color: Colors.white, fontSize: 14),
                maxLines: 4,
                minLines: 1,
                decoration: InputDecoration(
                  hintText: Strings.typeMessage,
                  hintStyle: GoogleFonts.outfit(
                    color: Colors.white30,
                    fontSize: 14,
                  ),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                ),
                onSubmitted: (_) => _sendMessage(),
              ),
            ),
          ),

          const SizedBox(width: 10),

          // Send button
          GestureDetector(
            onTap: _isLoading ? null : () => _sendMessage(),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: _isLoading
                      ? [Colors.grey.shade700, Colors.grey.shade800]
                      : [const Color(0xFF4CAF50), const Color(0xFF1B5E20)],
                ),
                shape: BoxShape.circle,
                boxShadow: _isLoading
                    ? []
                    : [
                        BoxShadow(
                          color: const Color(0xFF4CAF50).withOpacity(0.4),
                          blurRadius: 10,
                        ),
                      ],
              ),
              child: const Icon(Icons.send_rounded, color: Colors.white, size: 20),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Message Bubble ───────────────────────────────────────────────────────────
class _MessageBubble extends StatelessWidget {
  final ChatMessage message;

  const _MessageBubble({required this.message, super.key});

  bool get isUser => message.role == MessageRole.user;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.80,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          gradient: isUser
              ? const LinearGradient(
                  colors: [Color(0xFF2E7D32), Color(0xFF1B5E20)],
                )
              : null,
          color: isUser ? null : const Color(0xFF1A2E1B),
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(18),
            topRight: const Radius.circular(18),
            bottomLeft: Radius.circular(isUser ? 18 : 4),
            bottomRight: Radius.circular(isUser ? 4 : 18),
          ),
          border: isUser
              ? null
              : Border.all(color: const Color(0xFF4CAF50).withOpacity(0.15)),
          boxShadow: [
            BoxShadow(
              color: (isUser ? const Color(0xFF4CAF50) : Colors.black)
                  .withOpacity(0.15),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (message.imagePath != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.file(
                            File(message.imagePath!),
                            width: MediaQuery.of(context).size.width * 0.65,
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
                    _buildMarkdownText(message.content),
                  ],
                ),
      ),
    ).animate().fadeIn(duration: 300.ms).slideY(begin: 0.1, duration: 300.ms);
  }

  /// Simple markdown-style rendering (bold, bullets)
  Widget _buildMarkdownText(String text) {
    final lines = text.split('\n');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: lines.map((line) {
        if (line.startsWith('**') && line.endsWith('**')) {
          final content = line.replaceAll('**', '');
          return Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Text(
              content,
              style: GoogleFonts.outfit(
                fontWeight: FontWeight.w700,
                color: isUser ? Colors.white : const Color(0xFFE8F5E9),
                fontSize: 14,
              ),
            ),
          );
        }
        if (line.startsWith('• ') || line.startsWith('- ')) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 3, left: 4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('• ',
                    style: GoogleFonts.outfit(
                      color: isUser ? Colors.white70 : const Color(0xFF69F0AE),
                      fontSize: 13,
                    )),
                Expanded(
                  child: Text(
                    line.substring(2),
                    style: GoogleFonts.outfit(
                      color: isUser ? Colors.white.withOpacity(0.9) : const Color(0xFFB9F6CA),
                      fontSize: 13,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          );
        }
        return Text(
          line,
          style: GoogleFonts.outfit(
            color: isUser ? Colors.white.withOpacity(0.95) : const Color(0xFFE8F5E9),
            fontSize: 13,
            height: 1.5,
          ),
        );
      }).toList(),
    );
  }
}

// ─── Typing Indicator ─────────────────────────────────────────────────────────
class _TypingIndicator extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: const Color(0xFF1A2E1B),
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(18),
            topRight: Radius.circular(18),
            bottomRight: Radius.circular(18),
            bottomLeft: Radius.circular(4),
          ),
          border: Border.all(color: const Color(0xFF4CAF50).withOpacity(0.15)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(3, (i) {
            return Container(
              margin: const EdgeInsets.symmetric(horizontal: 3),
              width: 8,
              height: 8,
              decoration: const BoxDecoration(
                color: Color(0xFF4CAF50),
                shape: BoxShape.circle,
              ),
            )
                .animate(
                  delay: Duration(milliseconds: i * 200),
                  onPlay: (c) => c.repeat(reverse: true),
                )
                .scaleXY(begin: 0.5, end: 1.0, duration: 400.ms);
          }),
        ),
      ),
    ).animate().fadeIn();
  }
}
