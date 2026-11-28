import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'core/controller/cosmic_controller.dart';
import 'features/home/home_shell.dart';
import 'theme/cosmic_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  runApp(KaveCosmicApp(controller: CosmicController()));
}

class KaveCosmicApp extends StatelessWidget {
  const KaveCosmicApp({
    super.key,
    required this.controller,
    this.enableTelemetryPolling = true,
  });

  final CosmicController controller;
  final bool enableTelemetryPolling;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        return MaterialApp(
          title: 'Kave Cosmic',
          debugShowCheckedModeBanner: false,
          themeMode: controller.themeMode,
          theme: CosmicTheme.build(
            brightness: Brightness.light,
            accent: controller.accent,
          ),
          darkTheme: CosmicTheme.build(
            brightness: Brightness.dark,
            accent: controller.accent,
          ),
          home: HomeShell(
            controller: controller,
            enableTelemetryPolling: enableTelemetryPolling,
          ),
        );
      },
    );
  }
}
