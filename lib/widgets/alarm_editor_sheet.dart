import 'package:material_ui/material_ui.dart';

import '../models/alarm_item.dart';
import '../models/alarm_sound.dart';
import '../services/notification_service.dart';
import '../services/sound_preview_service.dart';
import 'sound_picker_sheet.dart';

class AlarmEditorSheet extends StatefulWidget {
  const AlarmEditorSheet({
    super.key,
    this.existingAlarm,
    required this.previewService,
    required this.scheduler,
  });

  final AlarmItem? existingAlarm;
  final SoundPreviewService previewService;
  final AlarmScheduler scheduler;

  @override
  State<AlarmEditorSheet> createState() => _AlarmEditorSheetState();
}

class _AlarmEditorSheetState extends State<AlarmEditorSheet> {
  late TimeOfDay _time;
  late TextEditingController _labelController;
  late Set<int> _repeatDays;
  late String _soundId;
  late bool _vibrate;

  static const _dayLabels = [
    (1, 'M'),
    (2, 'T'),
    (3, 'W'),
    (4, 'T'),
    (5, 'F'),
    (6, 'S'),
    (7, 'S'),
  ];

  @override
  void initState() {
    super.initState();
    final existing = widget.existingAlarm;
    if (existing != null) {
      _time = TimeOfDay(hour: existing.hour, minute: existing.minute);
      _labelController = TextEditingController(text: existing.label);
      _repeatDays = Set<int>.from(existing.repeatDays);
      _soundId = existing.soundId;
      _vibrate = existing.vibrate;
    } else {
      final now = TimeOfDay.now();
      _time = now;
      _labelController = TextEditingController(text: 'Alarm');
      _repeatDays = <int>{};
      _soundId = AlarmSound.catalog.first.id;
      _vibrate = true;
    }
  }

  @override
  void dispose() {
    _labelController.dispose();
    super.dispose();
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _time,
    );
    if (picked != null) {
      setState(() => _time = picked);
    }
  }

  Future<void> _pickSound() async {
    final result = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (_) => SoundPickerSheet(
        selectedSoundId: _soundId,
        previewService: widget.previewService,
      ),
    );
    if (result != null && mounted) {
      setState(() => _soundId = result);
    }
  }

  void _save() {
    final id = widget.existingAlarm?.id ??
        (DateTime.now().millisecondsSinceEpoch % 90000000) + 1000;
    final alarm = AlarmItem(
      id: id,
      hour: _time.hour,
      minute: _time.minute,
      label: _labelController.text.trim().isEmpty
          ? 'Alarm'
          : _labelController.text.trim(),
      isEnabled: true,
      repeatDays: _repeatDays,
      soundId: _soundId,
      vibrate: _vibrate,
    );
    Navigator.of(context).pop(alarm);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final selectedSound = AlarmSound.byId(_soundId);
    final previewAlarm = AlarmItem(
      id: 0,
      hour: _time.hour,
      minute: _time.minute,
    );

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          16,
          20,
          MediaQuery.of(context).viewInsets.bottom + 20,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    widget.existingAlarm == null ? 'New Alarm' : 'Edit Alarm',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              InkWell(
                onTap: _pickTime,
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 20),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primaryContainer
                        .withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    children: [
                      Text(
                        previewAlarm.formattedTime(),
                        style: theme.textTheme.displayMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: theme.colorScheme.primary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Tap to change time',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _labelController,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Label',
                  prefixIcon: Icon(Icons.label_outline),
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Repeat',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: _dayLabels.map((entry) {
                  final day = entry.$1;
                  final letter = entry.$2;
                  final selected = _repeatDays.contains(day);
                  return FilterChip(
                    label: Text(letter),
                    selected: selected,
                    showCheckmark: false,
                    onSelected: (value) {
                      setState(() {
                        if (value) {
                          _repeatDays.add(day);
                        } else {
                          _repeatDays.remove(day);
                        }
                      });
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 12),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.music_note_rounded),
                title: const Text('Alarm Sound'),
                subtitle: Text(selectedSound.name),
                trailing: const Icon(Icons.chevron_right),
                onTap: _pickSound,
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                secondary: const Icon(Icons.vibration),
                title: const Text('Vibrate'),
                value: _vibrate,
                onChanged: (v) => setState(() => _vibrate = v),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () async {
                  await widget.scheduler.showTestNotification(selectedSound);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          'Sent test notification with ${selectedSound.name}',
                        ),
                      ),
                    );
                  }
                },
                icon: const Icon(Icons.notifications_active_outlined),
                label: const Text('Test Notification & Sound'),
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: _save,
                child: const Text('Save Alarm'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
