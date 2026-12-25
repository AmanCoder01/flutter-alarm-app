import 'package:alarm_app/main.dart';
import 'package:alarm_app/models/alarm_item.dart';
import 'package:alarm_app/models/alarm_sound.dart';
import 'package:alarm_app/services/alarm_storage.dart';
import 'package:alarm_app/services/notification_service.dart';
import 'package:alarm_app/services/sound_preview_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FakeScheduler implements AlarmScheduler {
  final List<AlarmItem> scheduled = [];
  final List<int> cancelled = [];
  final List<AlarmSound> testedSounds = [];

  @override
  Future<void> init() async {}

  @override
  Future<bool> requestPermissions() async => true;

  @override
  Future<void> scheduleAlarm(AlarmItem alarm) async {
    scheduled.add(alarm);
  }

  @override
  Future<void> cancelAlarm(int alarmId) async {
    cancelled.add(alarmId);
  }

  @override
  Future<void> showTestNotification(AlarmSound sound) async {
    testedSounds.add(sound);
  }
}

class FakeSoundPreviewService implements SoundPreviewService {
  @override
  String? playingSoundId;

  @override
  Future<void> togglePreview(
    AlarmSound sound, {
    void Function()? onComplete,
  }) async {
    if (playingSoundId == sound.id) {
      playingSoundId = null;
    } else {
      playingSoundId = sound.id;
    }
  }

  @override
  Future<void> stop() async {
    playingSoundId = null;
  }

  @override
  Future<void> dispose() async {}
}

void main() {
  group('AlarmItem model', () {
    test('nextTriggerDateTime schedules today if still in future', () {
      final now = DateTime(2026, 12, 25, 7, 30);
      const alarm = AlarmItem(id: 1, hour: 8, minute: 0);
      expect(alarm.nextTriggerDateTime(now), DateTime(2026, 12, 25, 8, 0));
    });

    test('nextTriggerDateTime rolls to tomorrow if time already passed', () {
      final now = DateTime(2026, 12, 25, 9, 0);
      const alarm = AlarmItem(id: 1, hour: 8, minute: 0);
      expect(alarm.nextTriggerDateTime(now), DateTime(2026, 12, 26, 8, 0));
    });

    test('nextTriggerDateTime respects repeatDays', () {
      // 2026-12-25 is a Friday (weekday = 5).
      final now = DateTime(2026, 12, 25, 9, 0);
      const alarm = AlarmItem(
        id: 2,
        hour: 7,
        minute: 15,
        repeatDays: {DateTime.monday, DateTime.saturday},
      );
      expect(alarm.nextTriggerDateTime(now), DateTime(2026, 12, 26, 7, 15));
    });

    test('repeatSummary formats common presets', () {
      const once = AlarmItem(id: 1, hour: 7, minute: 0);
      const weekdays = AlarmItem(
        id: 2,
        hour: 7,
        minute: 0,
        repeatDays: {1, 2, 3, 4, 5},
      );
      const everyDay = AlarmItem(
        id: 3,
        hour: 7,
        minute: 0,
        repeatDays: {1, 2, 3, 4, 5, 6, 7},
      );
      expect(once.repeatSummary, 'Once');
      expect(weekdays.repeatSummary, 'Weekdays');
      expect(everyDay.repeatSummary, 'Every day');
    });

    test('JSON serialization round-trip preserves all fields', () {
      const original = [
        AlarmItem(
          id: 42,
          hour: 6,
          minute: 45,
          label: 'Morning Run',
          isEnabled: true,
          repeatDays: {1, 3, 5},
          soundId: 'crystal_bell',
          vibrate: false,
        ),
      ];
      final decoded = AlarmItem.decodeList(AlarmItem.encodeList(original));
      expect(decoded.length, 1);
      expect(decoded.first.id, 42);
      expect(decoded.first.hour, 6);
      expect(decoded.first.minute, 45);
      expect(decoded.first.label, 'Morning Run');
      expect(decoded.first.repeatDays, {1, 3, 5});
      expect(decoded.first.soundId, 'crystal_bell');
      expect(decoded.first.vibrate, false);
    });

    test('AlarmSound.byId falls back to first sound for unknown id', () {
      expect(AlarmSound.byId('unknown_id').id, AlarmSound.catalog.first.id);
      expect(AlarmSound.byId('digital_beep').name, 'Digital Beep');
    });
  });

  group('AlarmApp widget flow', () {
    testWidgets('add alarm, select sound, and schedule notification', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      final scheduler = FakeScheduler();
      final preview = FakeSoundPreviewService();

      await tester.pumpWidget(
        AlarmApp(
          storage: AlarmStorage(),
          scheduler: scheduler,
          previewService: preview,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('No alarms yet'), findsOneWidget);

      await tester.tap(find.text('Add Alarm'));
      await tester.pumpAndSettle();

      expect(find.text('New Alarm'), findsOneWidget);

      // Open sound picker
      await tester.tap(find.text('Alarm Sound'));
      await tester.pumpAndSettle();

      expect(find.text('Select Alarm Sound'), findsOneWidget);
      await tester.tap(find.text('Crystal Bell'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Use Selected Sound'));
      await tester.pumpAndSettle();

      expect(find.text('Crystal Bell'), findsOneWidget);

      // Test notification button
      await tester.tap(find.text('Test Notification & Sound'));
      await tester.pumpAndSettle();
      expect(scheduler.testedSounds.length, 1);
      expect(scheduler.testedSounds.first.id, 'crystal_bell');

      // Let SnackBar dismiss and ensure Save Alarm is visible
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Save Alarm'));
      await tester.pumpAndSettle();

      // Save alarm
      await tester.tap(find.text('Save Alarm'));
      await tester.pumpAndSettle();

      expect(scheduler.scheduled.length, 1);
      expect(scheduler.scheduled.first.soundId, 'crystal_bell');
      expect(find.text('No alarms yet'), findsNothing);
    });
  });
}
