import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/theme.dart';
import 'providers/app_providers.dart';
import 'ui/screens/connect_screen.dart';
import 'ui/screens/workspace_screen.dart';

class ATeamApp extends ConsumerWidget {
  const ATeamApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(appSettingsProvider);
    final activeProfile =
        ref.watch(serverStoreProvider.select((s) => s.activeProfile));

    return MaterialApp(
      title: 'ATeam',
      debugShowCheckedModeBanner: false,
      theme: ATeamTheme.light(),
      darkTheme: ATeamTheme.dark(),
      themeMode: settings.themeMode,
      home: activeProfile == null
          ? const ConnectScreen()
          : const WorkspaceScreen(),
    );
  }
}
