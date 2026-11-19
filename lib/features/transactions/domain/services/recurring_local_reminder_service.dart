import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:injectable/injectable.dart';
import 'package:ispend/features/transactions/domain/entities/transaction_entity.dart';
import 'package:ispend/features/transactions/domain/repositories/transaction_repository.dart';
import 'package:ispend/features/transactions/domain/services/recurring_reminder_planner.dart';
import 'package:ispend/features/transactions/domain/services/recurring_transaction_materializer.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

/// Schedules OS local notifications for upcoming recurring bills.
@LazySingleton()
class RecurringLocalReminderService {
  RecurringLocalReminderService(this._repository);

  final TransactionRepository _repository;
  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;

  Future<void> ensureInitialized() async {
    if (_initialized) return;
    if (kIsWeb) return;

    tz_data.initializeTimeZones();
    try {
      final info = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(info.identifier));
    } catch (_) {
      // Keep package default when platform TZ lookup fails.
    }

    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const ios = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: false,
      requestSoundPermission: true,
    );
    await _plugin.initialize(
      settings: const InitializationSettings(android: android, iOS: ios),
    );

    if (!kIsWeb && Platform.isAndroid) {
      await _plugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.requestNotificationsPermission();
    }

    _initialized = true;
  }

  /// Cancels prior recurring reminders and schedules the next 7-day window.
  Future<void> rescheduleAll({DateTime? nowLocal}) async {
    try {
      await ensureInitialized();
      if (!_initialized) return;

      final loaded = await _repository.getTransactions();
      final all = loaded.dataOrNull;
      if (all == null) return;

      final now = nowLocal ?? DateTime.now();
      final upcoming = upcomingRecurringBills(
        transactions: all,
        nowLocal: now,
        withinDays: 7,
      );

      for (final tx in all) {
        if (tx.isRecurring && tx.recurringOfId == null) {
          await _plugin.cancel(
            id: RecurringReminderPlanner.notificationIdFor(tx.id),
          );
        }
      }

      for (final bill in upcoming) {
        await _scheduleOne(bill.template, bill.nextOccurredAt, now);
      }
    } catch (e, st) {
      debugPrint('Recurring reminders skipped: $e\n$st');
    }
  }

  Future<void> _scheduleOne(
    TransactionEntity template,
    DateTime nextOccurredAt,
    DateTime nowLocal,
  ) async {
    final when = RecurringReminderPlanner.reminderAtLocal(
      nextOccurrenceLocal: nextOccurredAt.toLocal(),
      nowLocal: nowLocal,
    );
    if (when == null) return;

    final id = RecurringReminderPlanner.notificationIdFor(template.id);
    final amount = template.amount.format(
      currencyCode: template.amount.currencyCode,
    );
    final tzWhen = tz.TZDateTime.from(when, tz.local);

    await _plugin.zonedSchedule(
      id: id,
      title: 'Upcoming: ${template.title}',
      body: '$amount is due today',
      scheduledDate: tzWhen,
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          'acoro_recurring',
          'Recurring bills',
          channelDescription: 'Reminders for repeating transactions',
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
        ),
        iOS: DarwinNotificationDetails(),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    );
  }
}
