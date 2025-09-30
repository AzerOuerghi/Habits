import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:habo/navigation/navigation.dart';
import 'package:habo/chat/models/chat_message.dart';
import 'package:habo/chat/widgets/chat_bubble.dart';
import 'package:habo/chat/services/llm_service.dart';
import 'package:habo/services/service_locator.dart';

class ChatScreen extends StatefulWidget {
  static MaterialPage page() {
    return MaterialPage(
      name: Routes.chatPath,
      key: ValueKey(Routes.chatPath),
      child: const ChatScreen(),
    );
  }

  const ChatScreen({Key? key}) : super(key: key);

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final List<ChatMessage> _messages = [];
  final LLMService _llmService = LLMService();
  late final _backupService = ServiceLocator.instance.backupService;
  bool _isTyping = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _handleSubmitted() async {
    final messageText = _messageController.text.trim();
    if (messageText.isEmpty) return;

    final userMessage = ChatMessage(
      text: messageText,
      isUser: true,
    );

    setState(() {
      _messages.insert(0, userMessage);
      _messageController.clear();
      _isTyping = true;
      _errorMessage = null;
    });

    try {
      // Get habits data as JSON
      final habitsJson = await _backupService.getHabitsAsJson();
      // Pass both message and habits data to LLM
      final response = await _llmService.generateResponse(messageText, habitsJson);

      if (!mounted) return;

      setState(() {
        _isTyping = false;
        _messages.insert(
          0,
          ChatMessage(
            text: response,
            isUser: false,
          ),
        );
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isTyping = false;
        _errorMessage = 'Failed to get response. Please try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Chat with Future You',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Provider.of<AppStateManager>(context, listen: false)
              .goChat(false),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            if (_errorMessage != null)
              Container(
                padding: const EdgeInsets.all(8.0),
                margin: const EdgeInsets.all(8.0),
                decoration: BoxDecoration(
                  color: Colors.red[100],
                  borderRadius: BorderRadius.circular(8.0),
                ),
                child: Text(
                  _errorMessage!,
                  style: const TextStyle(color: Color.fromRGBO(183, 28, 28, 1)),
                ),
              ),
            Expanded(
              child: ListView.builder(
                reverse: true,
                controller: _scrollController,
                padding: const EdgeInsets.symmetric(horizontal: 8.0),
                itemCount: _messages.length + (_isTyping ? 1 : 0),
                itemBuilder: (context, index) {
                  if (_isTyping && index == 0) {
                    return _buildTypingIndicator();
                  }
                  final adjustedIndex = _isTyping ? index - 1 : index;
                  return ChatBubble(message: _messages[adjustedIndex]);
                },
              ),
            ),
            _buildMessageInput(),
          ],
        ),
      ),
    );
  }

  Widget _buildTypingIndicator() {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.start,
        children: [
          Container(
            margin: const EdgeInsets.only(left: 10.0),
            padding: const EdgeInsets.all(12.0),
            decoration: BoxDecoration(
              color: Theme.of(context).cardColor,
              borderRadius: BorderRadius.circular(20.0),
            ),
            child: Row(
              children: List.generate(3, (index) {
                return Container(
                  margin: const EdgeInsets.symmetric(horizontal: 2.0),
                  height: 8.0,
                  width: 8.0,
                  decoration: BoxDecoration(
                    color: Theme.of(context).textTheme.bodySmall?.color,
                    shape: BoxShape.circle,
                  ),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMessageInput() {
    return Container(
      padding: const EdgeInsets.all(8.0),
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            offset: const Offset(0, -2),
            blurRadius: 5.0,
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _messageController,
              decoration: InputDecoration(
                hintText: 'Type a message...',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(25.0),
                  borderSide: BorderSide.none,
                ),
                filled: true,
                fillColor: Theme.of(context).cardColor,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 20.0,
                  vertical: 10.0,
                ),
              ),
              textCapitalization: TextCapitalization.sentences,
              onSubmitted: (_) => _handleSubmitted(),
            ),
          ),
          const SizedBox(width: 8.0),
          MaterialButton(
            onPressed: _handleSubmitted,
            minWidth: 0,
            padding: const EdgeInsets.all(10.0),
            shape: const CircleBorder(),
            color: Theme.of(context).primaryColor,
            child: const Icon(
              Icons.send,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}
  
              