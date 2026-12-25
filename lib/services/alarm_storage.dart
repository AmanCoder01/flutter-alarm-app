import 'package:shared_preferences/shared_preferences.dart';

import '../models/alarm_item.dart';

class AlarmStorage {
  static const String _alarmsKey = 'saved_alarms_v1';

  Future<List<AlarmItem>> loadAlarms() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_alarmsKey);
    if (raw == null || raw.isEmpty) {
      return [];
    }
    return AlarmItem.decodeList(raw);
  }

  Future<void> saveAlarms(List<AlarmItem> alarms) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_alarmsKey, AlarmItem.encodeList(alarms));
  }
}
