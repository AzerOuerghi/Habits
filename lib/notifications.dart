import 'dart:io';

import 'package:awesome_notifications/awesome_notifications.dart';
import 'package:flutter/material.dart';
import 'package:habo/constants.dart';
import 'package:habo/generated/l10n.dart';
import 'package:habo/chat/services/notification_llm_service.dart';
import 'package:habo/habits/habit.dart';

bool platformSupportsNotifications() => Platform.isAndroid || Platform.isIOS;

void initializeNotifications() {
  AwesomeNotifications().initialize(
    'resource://raw/res_app_icon',
    [
      NotificationChannel(
          channelKey: 'app_notifications_habo',
          channelName: 'App notifications',
          channelDescription:
              'Notification channel for application notifications',
          defaultColor: HaboColors.primary,
          importance: NotificationImportance.Max,
          criticalAlerts: true),
      NotificationChannel(
          channelKey: 'habit_notifications_habo',
          channelName: 'Habit notifications',
          channelDescription: 'Notification channel for habit notifications',
          defaultColor: HaboColors.primary,
          importance: NotificationImportance.Max,
          criticalAlerts: true)
    ],
  );
}

void resetAppNotificationIfMissing(TimeOfDay timeOfDay) async {
  AwesomeNotifications().listScheduledNotifications().then((notifications) {
    for (var not in notifications) {
      if (not.content?.id == 0) {
        return;
      }
    }
    setAppNotification(timeOfDay);
  });
}

void setAppNotification(TimeOfDay timeOfDay) async {
  _setupDailyNotification(0, timeOfDay, 'Habo',
      S.current.doNotForgetToCheckYourHabits, 'app_notifications_habo');
}

void setHabitNotification(
    int id, TimeOfDay timeOfDay, String title, String desc) {
  _setupDailyNotification(
      id, timeOfDay, title, desc, 'habit_notifications_habo');
}

void disableHabitNotification(int id) {
  if (platformSupportsNotifications()) {
    AwesomeNotifications().cancel(id);
  }
}

void disableAppNotification() {
  AwesomeNotifications().cancel(0);
}

Future<void> _setupDailyNotification(int id, TimeOfDay timeOfDay, String title,
    String desc, String channel) async {
  if (platformSupportsNotifications()) {
    String localTimeZone =
        await AwesomeNotifications().getLocalTimeZoneIdentifier();
    await AwesomeNotifications().createNotification(
      content: NotificationContent(
        id: id,
        channelKey: channel,
        title: title,
        body: desc,
        wakeUpScreen: true,
        criticalAlert: true,
        category: NotificationCategory.Reminder,
      ),
      schedule: NotificationCalendar(
          hour: timeOfDay.hour,
          minute: timeOfDay.minute,
          second: 0,
          millisecond: 0,
          repeats: true,
          preciseAlarm: true,
          timeZone: localTimeZone),
    );
  }
}

Future<void> rescheduleNotificationForTomorrow(int originalId) async {
  if (platformSupportsNotifications()) {
    try {
      // Get all scheduled notifications
      final notifications = await AwesomeNotifications().listScheduledNotifications();
      
      // Find the notification with the matching ID
      NotificationModel? existingNotification;
      for (var notification in notifications) {
        if (notification.content?.id == originalId) {
          existingNotification = notification;
          break;
        }
      }
      
      if (existingNotification != null && existingNotification.content != null) {
        final content = existingNotification.content!;
        final schedule = existingNotification.schedule;
        
        if (schedule is NotificationCalendar) {
          final tomorrow = DateTime.now().add(const Duration(days: 1));
          
          await AwesomeNotifications().createNotification(
            content: NotificationContent(
              id: originalId,
              channelKey: content.channelKey ?? 'habit_notifications_habo',
              title: content.title ?? 'Habo',
              body: content.body ?? '',
              wakeUpScreen: content.wakeUpScreen ?? true,
              criticalAlert: content.criticalAlert ?? true,
              category: content.category ?? NotificationCategory.Reminder,
            ),
            schedule: NotificationCalendar(
              year: tomorrow.year,
              month: tomorrow.month,
              day: tomorrow.day,
              hour: schedule.hour ?? 0,
              minute: schedule.minute ?? 0,
              second: 0,
              millisecond: 0,
              repeats: true,
              preciseAlarm: true,
              timeZone: await AwesomeNotifications().getLocalTimeZoneIdentifier(),
            ),
          );
        }
      }
    } catch (e) {
      debugPrint('Error rescheduling notification: $e');
    }
  }
}


Future<void> rescheduleNotificationForToday(int originalId) async {
  if (platformSupportsNotifications()) {
    try {
      // Get all scheduled notifications
      final notifications = await AwesomeNotifications().listScheduledNotifications();
      
      // Find the notification with the matching ID
      NotificationModel? existingNotification;
      for (var notification in notifications) {
        if (notification.content?.id == originalId) {
          existingNotification = notification;
          break;
        }
      }
      
      if (existingNotification != null && existingNotification.content != null) {
        final content = existingNotification.content!;
        final schedule = existingNotification.schedule;
        
        if (schedule is NotificationCalendar) {          
          await AwesomeNotifications().createNotification(
            content: NotificationContent(
              id: originalId,
              channelKey: content.channelKey ?? 'habit_notifications_habo',
              title: content.title ?? 'Habo',
              body: content.body ?? '',
              wakeUpScreen: content.wakeUpScreen ?? true,
              criticalAlert: content.criticalAlert ?? true,
              category: content.category ?? NotificationCategory.Reminder,
            ),
            schedule: NotificationCalendar(
              hour: schedule.hour ?? 0,
              minute: schedule.minute ?? 0,
              second: 0,
              millisecond: 0,
              repeats: true,
              preciseAlarm: true,
              timeZone: await AwesomeNotifications().getLocalTimeZoneIdentifier(),
            ),
          );
        }
      }
    } catch (e) {
      debugPrint('Error rescheduling notification: $e');
    }
  }
}

Future<void> scheduleHabitNotification(Habit habit) async {
  final notificationLLM = NotificationLLMService();
  
  try {
    final content = await notificationLLM.generateNotificationContent(habit.toJson());
    
    await AwesomeNotifications().createNotification(
      content: NotificationContent(
        id: habit.habitData.id ?? 0,
        channelKey: 'habit_channel',
        title: habit.habitData.title,
        body: content,
        notificationLayout: NotificationLayout.Default,
      ),
      schedule: NotificationCalendar(
        hour: habit.habitData.notTime.hour,
        minute: habit.habitData.notTime.minute,
        repeats: true,
      ),
    );
  } catch (e) {
    debugPrint('Error generating notification content: $e');
    // Fall back to default notification
    _setupDailyNotification(
      habit.habitData.id ?? 0,
      TimeOfDay.fromDateTime(DateTime.now()),
      habit.habitData.title,
      'Default habit notification body',
      'habit_notifications_habo',
    );
  }
}

Future<void> sendTestNotification(Habit habit) async {
  if (!platformSupportsNotifications()) return;
  
  final notificationLLM = NotificationLLMService();
  try {
    final content = await notificationLLM.generateNotificationContent(
      habit.toJson(),
      useAllHabits: true  // This will now use all habits context
    );
    
    await AwesomeNotifications().createNotification(
      content: NotificationContent(
        id: 999,
        channelKey: 'habit_notifications_habo',
        title: 'Habit Check-in',  // Changed to be more general
        body: content,
        wakeUpScreen: true,
        criticalAlert: true,
      
      ),
    );
  } catch (e) {
    debugPrint('Error sending test notification: $e');
  }
}