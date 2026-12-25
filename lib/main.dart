import 'package:material_ui/material_ui.dart';

import 'screens/home_screen.dart';
import 'services/alarm_storage.dart';
import 'services/notification_service.dart';
import 'services/sound_preview_service.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    AlarmApp(
      storage: AlarmStorage(),
      scheduler: NotificationService(),
      previewService: SoundPreviewService(),
    ),
  );
}

class AlarmApp extends StatelessWidget {
  const AlarmApp({
    super.key,
    required this.storage,
    required this.scheduler,
    required this.previewService,
  });

  final AlarmStorage storage;
  final AlarmScheduler scheduler;
  final SoundPreviewService previewService;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Alarm App',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorSchemeSeed: Colors.indigo,
        useMaterial3: true,
        brightness: Brightness.light,
      ),
      darkTheme: ThemeData(
        colorSchemeSeed: Colors.indigo,
        useMaterial3: true,
        brightness: Brightness.dark,
      ),
      themeMode: ThemeMode.system,
      home: HomeScreen(
        storage: storage,
        scheduler: scheduler,
        previewService: previewService,
      ),
    );
  }
}
