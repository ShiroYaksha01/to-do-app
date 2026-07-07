import 'dart:convert';

enum RecurrenceFrequency {
  daily,
  weekly,
  monthly,
  custom,
}

class Recurrence {
  final RecurrenceFrequency frequency;
  final int interval; // e.g. 1 for "every day", 2 for "every 2 days"
  final List<DateTime> skippedDates; // List of occurrence dates skipped by the user

  const Recurrence({
    required this.frequency,
    this.interval = 1,
    this.skippedDates = const [],
  });

  factory Recurrence.fromMap(Map<String, dynamic> map) {
    final skippedList = (map['skippedDates'] as List<dynamic>?)
            ?.map((e) => DateTime.parse(e as String))
            .toList() ??
        [];
    return Recurrence(
      frequency: RecurrenceFrequency.values.firstWhere(
        (e) => e.name == map['frequency'],
        orElse: () => RecurrenceFrequency.daily,
      ),
      interval: map['interval'] as int? ?? 1,
      skippedDates: skippedList,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'frequency': frequency.name,
      'interval': interval,
      'skippedDates': skippedDates.map((e) => e.toIso8601String()).toList(),
    };
  }

  String toJson() => json.encode(toMap());

  factory Recurrence.fromJson(String jsonStr) {
    return Recurrence.fromMap(json.decode(jsonStr) as Map<String, dynamic>);
  }

  Recurrence copyWith({
    RecurrenceFrequency? frequency,
    int? interval,
    List<DateTime>? skippedDates,
  }) {
    return Recurrence(
      frequency: frequency ?? this.frequency,
      interval: interval ?? this.interval,
      skippedDates: skippedDates ?? this.skippedDates,
    );
  }

  /// Calculates the next due date based on the current due date and recurrence pattern.
  DateTime getNextDueDate(DateTime currentDueDate) {
    DateTime next = currentDueDate;
    do {
      switch (frequency) {
        case RecurrenceFrequency.daily:
          next = next.add(Duration(days: interval));
          break;
        case RecurrenceFrequency.weekly:
          next = next.add(Duration(days: 7 * interval));
          break;
        case RecurrenceFrequency.monthly:
          // Estimate monthly or add months accurately
          int newMonth = next.month + interval;
          int newYear = next.year;
          while (newMonth > 12) {
            newMonth -= 12;
            newYear += 1;
          }
          // Handle months with fewer days
          int lastDayOfNewMonth = DateTime(newYear, newMonth + 1, 0).day;
          int targetDay = next.day > lastDayOfNewMonth ? lastDayOfNewMonth : next.day;
          next = DateTime(
            newYear,
            newMonth,
            targetDay,
            next.hour,
            next.minute,
            next.second,
            next.millisecond,
            next.microsecond,
          );
          break;
        case RecurrenceFrequency.custom:
          next = next.add(Duration(days: interval));
          break;
      }
    } while (_isDateSkipped(next));

    return next;
  }

  bool _isDateSkipped(DateTime date) {
    return skippedDates.any((d) =>
        d.year == date.year && d.month == date.month && d.day == date.day);
  }
}
