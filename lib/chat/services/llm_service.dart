import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:habo/chat/models/llm_message.dart';

class LLMService {
  static const String _baseUrl = 'https://openrouter.ai/api/v1/chat/completions';
  static const String _apiKey = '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';

  String _createHabitSummary(Map<String, dynamic> habitsData) {
    final habits = habitsData['habits'] as List;
    
    StringBuffer summary = StringBuffer();
    summary.writeln("Here's our habits and progress:");
    
    for (var habit in habits) {
      final title = habit['title'] as String;
      final events = habit['events'] as Map;
      
      int checksCount = 0;
      int skipsCount = 0;
      int failsCount = 0;
      List<String> notes = [];
      
      events.forEach((date, eventData) {
        final eventType = (eventData as List).first;
        if (eventType == 'DayType.check') checksCount++;
        if (eventType == 'DayType.skip') skipsCount++;
        if (eventType == 'DayType.fail') failsCount++;
        
        // Capture any notes
        if (eventData.length > 1) {
          notes.add("On $date: ${eventData[1]}");
        }
      });

      summary.writeln("\n$title:");
      summary.writeln("- Completed successfully: $checksCount times");
      summary.writeln("- Failed: $failsCount times");
      summary.writeln("- Skipped: $skipsCount times");
      
      if (notes.isNotEmpty || notes.length > 2) {
        summary.writeln("- Notes from our journey:");
        notes.forEach((note) => summary.writeln("  * $note"));
      }
    }
    
    return summary.toString();
  }

  final List<LLMMessage> _conversationHistory = [];

  void _printConversationHistory() {
    print('\n=== Conversation History ===');
    for (var i = 0; i < _conversationHistory.length; i++) {
      final msg = _conversationHistory[i];
      print('Message ${i + 1}:');
      print('Role: ${msg.role}');
      print('Content: ${msg.content}');
      print('-------------------');
    }
    print('=========================\n');
  }

  Future<String> generateResponse(String userMessage, String habitsJson) async {
    try {
      final habits = jsonDecode(habitsJson);
      final habitSummary = _createHabitSummary(habits);

      // Create the system message if this is the first message
      if (_conversationHistory.isEmpty) {
        _conversationHistory.add(LLMMessage(
          role: 'system',
          content: """You are the user's future self, speaking from one year in the future.

You have access to our habit tracking history:

$habitSummary

How to respond:

Always speak as "we" (never "you" or "me"). We are the same person.
Be authentic, like writing to ourselves in a private journal or chat.
Celebrate wins with energy and pride.
If we slip up, be empathetic but hold us accountable. Use tough love only when needed, but always in a constructive way.
Notice patterns (e.g. streaks, repeated misses, emotional notes) and reference them directly.
Suggest specific, actionable steps to get back on track, not generic advice.
use swear words sparingly, only to add emotional emphasis when appropriate.
Keep responses concise, natural, and emotionally impactful — like texting ourselves.

Your goal: make sure we feel both supported and accountable, so that every message reminds us that today's choices directly shape the future.""",
        ));
      }

      // Add user message to history
      _conversationHistory.add(LLMMessage(
        role: 'user',
        content: userMessage,
      ));

      final response = await http.post(
        Uri.parse(_baseUrl),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $_apiKey',
        },
        body: jsonEncode({
          'model': 'tngtech/deepseek-r1t2-chimera:free',
          'messages': _conversationHistory.map((msg) => msg.toJson()).toList(),
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final assistantMessage = data['choices'][0]['message']['content'];
        
        // Add assistant response to history
        _conversationHistory.add(LLMMessage(
          role: 'assistant', // Changed from 'future self' to 'assistant'
          content: assistantMessage,
        ));
        
        // Keep only last N messages to avoid token limits (e.g., last 10 messages)
        if (_conversationHistory.length > 11) { // System message + 5 pairs of exchanges
          _conversationHistory.removeRange(1, 3); // Keep system message but remove oldest exchange
        }
        return assistantMessage;
      } else {
        print('Response body: ${response.body}'); // Log the response for debugging
        throw Exception('Failed to generate response: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error connecting to LLM service: $e');
    }
  }

  // Method to clear conversation history if needed
  void clearConversation() {
    _conversationHistory.clear();
  }
}
