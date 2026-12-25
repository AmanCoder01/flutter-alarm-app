class AlarmSound {
  const AlarmSound({
    required this.id,
    required this.name,
    required this.description,
    required this.rawResourceName,
    required this.assetPath,
  });

  final String id;
  final String name;
  final String description;

  /// Android `res/raw` resource name without extension.
  final String rawResourceName;

  /// Relative path under `assets/` for `audioplayers` `AssetSource`.
  final String assetPath;

  static const List<AlarmSound> catalog = [
    AlarmSound(
      id: 'classic_chime',
      name: 'Classic Chime',
      description: 'Warm ascending chime arpeggio',
      rawResourceName: 'classic_chime',
      assetPath: 'sounds/classic_chime.wav',
    ),
    AlarmSound(
      id: 'gentle_dawn',
      name: 'Gentle Dawn',
      description: 'Soft morning harmonic tones',
      rawResourceName: 'gentle_dawn',
      assetPath: 'sounds/gentle_dawn.wav',
    ),
    AlarmSound(
      id: 'digital_beep',
      name: 'Digital Beep',
      description: 'Crisp classic alarm pulses',
      rawResourceName: 'digital_beep',
      assetPath: 'sounds/digital_beep.wav',
    ),
    AlarmSound(
      id: 'crystal_bell',
      name: 'Crystal Bell',
      description: 'Bright resonant bell chimes',
      rawResourceName: 'crystal_bell',
      assetPath: 'sounds/crystal_bell.wav',
    ),
  ];

  static AlarmSound byId(String id) {
    return catalog.firstWhere(
      (s) => s.id == id,
      orElse: () => catalog.first,
    );
  }
}
