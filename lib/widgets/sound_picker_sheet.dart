import 'package:material_ui/material_ui.dart';

import '../models/alarm_sound.dart';
import '../services/sound_preview_service.dart';

class SoundPickerSheet extends StatefulWidget {
  const SoundPickerSheet({
    super.key,
    required this.selectedSoundId,
    required this.previewService,
  });

  final String selectedSoundId;
  final SoundPreviewService previewService;

  @override
  State<SoundPickerSheet> createState() => _SoundPickerSheetState();
}

class _SoundPickerSheetState extends State<SoundPickerSheet> {
  late String _selectedId;

  @override
  void initState() {
    super.initState();
    _selectedId = widget.selectedSoundId;
  }

  @override
  void dispose() {
    widget.previewService.stop();
    super.dispose();
  }

  Future<void> _togglePreview(AlarmSound sound) async {
    await widget.previewService.togglePreview(
      sound,
      onComplete: () {
        if (mounted) setState(() {});
      },
    );
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: theme.colorScheme.outlineVariant,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Text(
              'Select Alarm Sound',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 12),
            ...AlarmSound.catalog.map((sound) {
              final isSelected = sound.id == _selectedId;
              final isPlaying =
                  widget.previewService.playingSoundId == sound.id;
              return Card(
                elevation: 0,
                color: isSelected
                    ? theme.colorScheme.primaryContainer.withValues(alpha: 0.5)
                    : theme.colorScheme.surfaceContainerHighest
                        .withValues(alpha: 0.4),
                margin: const EdgeInsets.symmetric(vertical: 4),
                child: ListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  leading: IconButton(
                    tooltip: isPlaying ? 'Stop preview' : 'Preview sound',
                    icon: Icon(
                      isPlaying
                          ? Icons.stop_circle_rounded
                          : Icons.play_circle_fill_rounded,
                      color: theme.colorScheme.primary,
                      size: 30,
                    ),
                    onPressed: () => _togglePreview(sound),
                  ),
                  title: Text(
                    sound.name,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(sound.description),
                  trailing: Icon(
                    isSelected
                        ? Icons.radio_button_checked
                        : Icons.radio_button_unchecked,
                    color: isSelected
                        ? theme.colorScheme.primary
                        : theme.colorScheme.outline,
                  ),
                  onTap: () {
                    setState(() => _selectedId = sound.id);
                    _togglePreview(sound);
                  },
                ),
              );
            }),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(_selectedId),
              child: const Text('Use Selected Sound'),
            ),
          ],
        ),
      ),
    );
  }
}
