import 'package:material_ui/material_ui.dart';

import '../models/alarm_item.dart';
import '../services/alarm_storage.dart';
import '../services/notification_service.dart';
import '../services/sound_preview_service.dart';
import '../widgets/alarm_editor_sheet.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.storage,
    required this.scheduler,
    required this.previewService,
  });

  final AlarmStorage storage;
  final AlarmScheduler scheduler;
  final SoundPreviewService previewService;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<AlarmItem> _alarms = [];
  bool _loading = true;
  bool _use24Hour = false;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    await widget.scheduler.init();
    await widget.scheduler.requestPermissions();
    final loaded = await widget.storage.loadAlarms();
    loaded.sort(_compareAlarms);
    if (!mounted) return;
    setState(() {
      _alarms = loaded;
      _loading = false;
    });
  }

  int _compareAlarms(AlarmItem a, AlarmItem b) {
    final aMins = a.hour * 60 + a.minute;
    final bMins = b.hour * 60 + b.minute;
    return aMins.compareTo(bMins);
  }

  Future<void> _persistAndSync() async {
    _alarms.sort(_compareAlarms);
    await widget.storage.saveAlarms(_alarms);
  }

  Future<void> _openEditor({AlarmItem? existing}) async {
    final result = await showModalBottomSheet<AlarmItem>(
      context: context,
      isScrollControlled: true,
      builder: (_) => AlarmEditorSheet(
        existingAlarm: existing,
        previewService: widget.previewService,
        scheduler: widget.scheduler,
      ),
    );
    if (result == null) return;

    setState(() {
      final index = _alarms.indexWhere((a) => a.id == result.id);
      if (index >= 0) {
        _alarms[index] = result;
      } else {
        _alarms.add(result);
      }
    });
    await _persistAndSync();
    await widget.scheduler.scheduleAlarm(result);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Alarm set for ${result.formattedTime(use24Hour: _use24Hour)}',
          ),
        ),
      );
    }
  }

  Future<void> _toggleAlarm(AlarmItem alarm, bool enabled) async {
    final updated = alarm.copyWith(isEnabled: enabled);
    setState(() {
      final index = _alarms.indexWhere((a) => a.id == alarm.id);
      if (index >= 0) _alarms[index] = updated;
    });
    await _persistAndSync();
    if (enabled) {
      await widget.scheduler.scheduleAlarm(updated);
    } else {
      await widget.scheduler.cancelAlarm(updated.id);
    }
  }

  Future<void> _deleteAlarm(AlarmItem alarm) async {
    setState(() {
      _alarms.removeWhere((a) => a.id == alarm.id);
    });
    await _persistAndSync();
    await widget.scheduler.cancelAlarm(alarm.id);
  }

  String _nextAlarmBanner() {
    final enabled = _alarms.where((a) => a.isEnabled).toList();
    if (enabled.isEmpty) {
      return 'No active alarms';
    }
    final now = DateTime.now();
    DateTime? earliest;
    for (final alarm in enabled) {
      final next = alarm.nextTriggerDateTime(now);
      if (earliest == null || next.isBefore(earliest)) {
        earliest = next;
      }
    }
    if (earliest == null) return 'No active alarms';
    final diff = earliest.difference(now);
    final hours = diff.inHours;
    final mins = diff.inMinutes % 60;
    if (hours > 0) {
      return 'Next alarm in ${hours}h ${mins}m';
    }
    if (mins > 0) {
      return 'Next alarm in ${mins}m';
    }
    return 'Next alarm in less than a minute';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Alarms'),
        actions: [
          IconButton(
            tooltip: _use24Hour ? 'Switch to 12-hour' : 'Switch to 24-hour',
            icon: const Icon(Icons.schedule),
            onPressed: () => setState(() => _use24Hour = !_use24Hour),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primaryContainer
                        .withValues(alpha: 0.45),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.alarm_on_rounded,
                        color: theme.colorScheme.primary,
                      ),
                      const SizedBox(width: 12),
                      Text(
                        _nextAlarmBanner(),
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: _alarms.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.alarm_off_rounded,
                                size: 64,
                                color: theme.colorScheme.outline,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                'No alarms yet',
                                style: theme.textTheme.titleMedium,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Tap + to add an alarm with custom sound',
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 88),
                          itemCount: _alarms.length,
                          itemBuilder: (context, index) {
                            final alarm = _alarms[index];
                            return Dismissible(
                              key: ValueKey(alarm.id),
                              direction: DismissDirection.endToStart,
                              background: Container(
                                alignment: Alignment.centerRight,
                                padding: const EdgeInsets.only(right: 20),
                                margin: const EdgeInsets.symmetric(vertical: 6),
                                decoration: BoxDecoration(
                                  color: theme.colorScheme.errorContainer,
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: Icon(
                                  Icons.delete_outline,
                                  color: theme.colorScheme.onErrorContainer,
                                ),
                              ),
                              onDismissed: (_) => _deleteAlarm(alarm),
                              child: Card(
                                margin: const EdgeInsets.symmetric(vertical: 6),
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(12),
                                  onTap: () => _openEditor(existing: alarm),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 14,
                                    ),
                                    child: Row(
                                      children: [
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                alarm.formattedTime(
                                                  use24Hour: _use24Hour,
                                                ),
                                                style: theme
                                                    .textTheme.headlineMedium
                                                    ?.copyWith(
                                                  fontWeight: FontWeight.bold,
                                                  color: alarm.isEnabled
                                                      ? theme
                                                          .colorScheme.onSurface
                                                      : theme
                                                          .colorScheme.outline,
                                                ),
                                              ),
                                              const SizedBox(height: 4),
                                              Text(
                                                '${alarm.label} • ${alarm.repeatSummary}',
                                                style:
                                                    theme.textTheme.bodyMedium,
                                              ),
                                              const SizedBox(height: 4),
                                              Row(
                                                children: [
                                                  Icon(
                                                    Icons.music_note_rounded,
                                                    size: 14,
                                                    color: theme
                                                        .colorScheme.primary,
                                                  ),
                                                  const SizedBox(width: 4),
                                                  Text(
                                                    alarm.sound.name,
                                                    style: theme
                                                        .textTheme.bodySmall
                                                        ?.copyWith(
                                                      color: theme
                                                          .colorScheme.primary,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ],
                                          ),
                                        ),
                                        Switch(
                                          value: alarm.isEnabled,
                                          onChanged: (val) =>
                                              _toggleAlarm(alarm, val),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openEditor(),
        icon: const Icon(Icons.add_alarm),
        label: const Text('Add Alarm'),
      ),
    );
  }
}
