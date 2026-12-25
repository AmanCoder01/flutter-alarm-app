import 'dart:convert';

import 'alarm_sound.dart';

class AlarmItem {
  const AlarmItem({
    required this.id,
    required this.hour,
    required this.minute,
    this.label = 'Alarm',
    this.isEnabled = true,
    this.repeatDays = const <int>{},
    this.soundId = 'classic_chime',
    this.vibrate = true,
  });

  /// Positive integer ID (< 100,000,000) so `id * 10 + weekday` fits 32-bit int.
  final int id;
  final int hour;
  final int minute;
  final String label;
  final bool isEnabled;

  /// Weekdays using Dart's [DateTime.monday] (1) .. [DateTime.sunday] (7).
  final Set<int> repeatDays;
  final String soundId;
  final bool vibrate;

  AlarmSound get sound => AlarmSound.byId(soundId);

  AlarmItem copyWith({
    int? id,
    int? hour,
    int? minute,
    String? label,
    bool? isEnabled,
    Set<int>? repeatDays,
    String? soundId,
    bool? vibrate,
  }) {
    return AlarmItem(
      id: id ?? this.id,
      hour: hour ?? this.hour,
      minute: minute ?? this.minute,
      label: label ?? this.label,
      isEnabled: isEnabled ?? this.isEnabled,
      repeatDays: repeatDays ?? this.repeatDays,
      soundId: soundId ?? this.soundId,
      vibrate: vibrate ?? this.vibrate,
    );
  }

  /// Computes the next local [DateTime] this alarm will fire after [now].
  DateTime nextTriggerDateTime(DateTime now) {
    final candidateToday = DateTime(now.year, now.month, now.day, hour, minute);

    if (repeatDays.isEmpty) {
      if (candidateToday.isAfter(now)) {
        return candidateToday;
      }
      return candidateToday.add(const Duration(days: 1));
    }

    for (var offset = 0; offset <= 7; offset++) {
      final day = candidateToday.add(Duration(days: offset));
      if (repeatDays.contains(day.weekday) && day.isAfter(now)) {
        return day;
      }
    }
    return candidateToday.add(const Duration(days: 7));
  }

  String formattedTime({bool use24Hour = false}) {
    final m = minute.toString().padLeft(2, '0');
    if (use24Hour) {
      final h = hour.toString().padLeft(2, '0');
      return '$h:$m';
    }
    final period = hour >= 12 ? 'PM' : 'AM';
    final h12 = hour % 12 == 0 ? 12 : hour % 12;
    return '$h12:$m $period';
  }

  String get repeatSummary {
    if (repeatDays.isEmpty) return 'Once';
    if (repeatDays.length == 7) return 'Every day';
    const weekdays = {1, 2, 3, 4, 5};
    const weekend = {6, 7};
    if (repeatDays.length == 5 && repeatDays.containsAll(weekdays)) {
      return 'Weekdays';
    }
    if (repeatDays.length == 2 && repeatDays.containsAll(weekend)) {
      return 'Weekends';
    }
    const names = {
      1: 'Mon',
      2: 'Tue',
      3: 'Wed',
      4: 'Thu',
      5: 'Fri',
      6: 'Sat',
      7: 'Sun',
    };
    final sorted = repeatDays.toList()..sort();
    return sorted.map((d) => names[d]!).join(', ');
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'hour': hour,
      'minute': minute,
      'label': label,
      'isEnabled': isEnabled,
      'repeatDays': repeatDays.toList()..sort(),
      'soundId': soundId,
      'vibrate': vibrate,
    };
  }

  factory AlarmItem.fromJson(Map<String, dynamic> json) {
    final rawDays = (json['repeatDays'] as List<dynamic>? ?? const [])
        .map((e) => (e as num).toInt())
        .where((d) => d >= 1 && d <= 7)
        .toSet();
    return AlarmItem(
      id: (json['id'] as num).toInt(),
      hour: (json['hour'] as num).toInt().clamp(0, 23),
      minute: (json['minute'] as num).toInt().clamp(0, 59),
      label: (json['label'] as String?) ?? 'Alarm',
      isEnabled: (json['isEnabled'] as bool?) ?? true,
      repeatDays: rawDays,
      soundId: (json['soundId'] as String?) ?? 'classic_chime',
      vibrate: (json['vibrate'] as bool?) ?? true,
    );
  }

  static String encodeList(List<AlarmItem> alarms) {
    return jsonEncode(alarms.map((a) => a.toJson()).toList());
  }

  static List<AlarmItem> decodeList(String raw) {
    if (raw.trim().isEmpty) return [];
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .map((e) => AlarmItem.fromJson(e as Map<String, dynamic>))
        .toList();
  }
}
