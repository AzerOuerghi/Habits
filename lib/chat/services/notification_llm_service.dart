import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:habo/services/service_locator.dart';

class NotificationLLMService {
  static const String _baseUrl = 'https://openrouter.ai/api/v1/chat/completions';
  static const String _apiKey = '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';

  String _formatHabitData(Map<String, dynamic> rawData) {
    final habits = rawData['habits'] as List;
    StringBuffer summary = StringBuffer();
    summary.writeln("Today's habit progress:");

    final today = DateTime.now();
    final todayStr = "${today.year}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}";
    print ("todayStr: $todayStr");

    for (var habit in habits) {
      final title = habit['title'] as String;
      final events = habit['events'] as Map<String, dynamic>;
      
      // Check today's status
      String todayStatus = "Not checked yet";
      String? note;
      
      events.forEach((dateStr, eventData) {
        if (dateStr.startsWith(todayStr)) {
          final status = eventData[0] as String;
          switch (status) {
            case 'DayType.check':
              todayStatus = "Completed";
              break;
            case 'DayType.fail':
              todayStatus = "Failed";
              break;
            case 'DayType.skip':
              todayStatus = "Skipped";
              break;
          }
          if (eventData.length > 1 && eventData[1] != "") {
            note = eventData[1] as String;
          }
        }
      });

      summary.writeln("\n$title:");
      summary.writeln("- Today's status: $todayStatus");
      if (note != null) {
        summary.writeln("- Note: $note");
      }
    }
    return summary.toString();
  }

  Future<String> generateNotificationContent(Map<String, dynamic> habitData, {bool useAllHabits = false}) async {
    try {
      String habitContext;
      if (useAllHabits) {
        // Get all habits data
        final backupService = ServiceLocator.instance.backupService;
        final allHabitsJson = await backupService.getHabitsAsJson();
        final allHabitsData = jsonDecode(allHabitsJson);
        habitContext = _formatHabitData(allHabitsData);
        print ("Using all habits context:\n$habitContext");
      } else {
        habitContext = _formatHabitData({'habits': [habitData]});
      }

      final response = await http.post(
        Uri.parse(_baseUrl),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $_apiKey',
        },
        body: jsonEncode({
          'model': 'tngtech/deepseek-r1t2-chimera:free',
          'messages': [
            {
              'role': 'system',
              'content': '''Generate a motivational notification (max 100 chars) that:
1. Uses "we" instead of "you"
2. Focuses on TODAY's habit progress only
3. References specific habits that need attention today
4. Is encouraging but authentic
5. Uses mild swear words only when appropriate for emphasis
6. Keeps a casual, friend-like tone''',
            },
            {
              'role': 'user',
              'content': habitContext,
            },
          ],
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['choices'][0]['message']['content'];
      } else {
        throw Exception('Failed to generate notification: ${response.statusCode}');
      }
    } catch (e) {
      return 'Time to check in on our habits!'; // Fallback message
    }
  }
}
