import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/i18n.dart';
import 'core/theme.dart';
import 'providers/app_providers.dart';
import 'ui/screens/connect_screen.dart';
import 'ui/screens/workspace_screen.dart';

class ArborApp extends ConsumerWidget {
  const ArborApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(appSettingsProvider);
    final activeProfile =
        ref.watch(serverStoreProvider.select((s) => s.activeProfile));

    final locale = settings.lang == AppLang.zh
        ? const Locale('zh', 'CN')
        : const Locale('en', 'US');

    return MaterialApp(
      title: 'Arbor',
      debugShowCheckedModeBanner: false,
      theme: ArborTheme.light(),
      darkTheme: ArborTheme.dark(),
      themeMode: settings.themeMode,
      locale: locale,
      supportedLocales: const [Locale('zh', 'CN'), Locale('en', 'US')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      builder: (context, child) {
        if (child == null) return const SizedBox.shrink();
        if (!ArborFonts.snapTextMetrics) return child;
        final mediaQuery = MediaQuery.of(context);
        return MediaQuery(
          data: mediaQuery.copyWith(
            textScaler: ArborPixelSnappedTextScaler(
              mediaQuery.textScaler,
              mediaQuery.devicePixelRatio,
            ),
          ),
          child: child,
        );
      },
      home: activeProfile == null
          ? const ConnectScreen()
          : const WorkspaceScreen(),
    );
  }
}
