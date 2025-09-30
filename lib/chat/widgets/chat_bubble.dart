import 'package:flutter/material.dart';
import 'package:habo/chat/models/chat_message.dart';
import 'package:intl/intl.dart';

class ChatBubble extends StatelessWidget {
  final ChatMessage message;

  const ChatBubble({
    Key? key,
    required this.message,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: message.isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: EdgeInsets.only(
          left: message.isUser ? 50.0 : 10.0,
          right: message.isUser ? 10.0 : 50.0,
          top: 8.0,
          bottom: 8.0,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 10.0),
        decoration: BoxDecoration(
          color: message.isUser 
              ? Theme.of(context).primaryColor 
              : Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(20.0),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 5,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              message.text,
              style: TextStyle(
                color: message.isUser 
                    ? Colors.white 
                    : Theme.of(context).textTheme.bodyLarge?.color,
                fontSize: 16.0,
              ),
            ),
            const SizedBox(height: 4.0),
            Text(
              DateFormat.jm().format(message.timestamp),
              style: TextStyle(
                color: message.isUser 
                    ? Colors.white.withOpacity(0.7) 
                    : Theme.of(context).textTheme.bodySmall?.color,
                fontSize: 12.0,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
