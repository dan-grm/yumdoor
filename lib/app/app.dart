import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../design/theme.dart';
import '../design/tokens.g.dart';
import '../features/common/offline_banner.dart';
import '../features/cooking/cooking_providers.dart';
import '../l10n/l10n.dart';
import 'locale.dart';
import 'page_background_sync.dart';
import 'router.dart';
import 'safe_area_sync.dart';
import 'theme_mode.dart';

/// Root widget: wires the router, themes and localization into
/// [MaterialApp.router].
class YumdoorApp extends ConsumerWidget {
  const YumdoorApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Timers saved before a reload keep alerting.
    ref.watch(restoredTimersProvider);
    final themeMode = ref.watch(themeModeSettingProvider);
    final dark = switch (themeMode) {
      ThemeMode.system =>
        MediaQuery.platformBrightnessOf(context) == Brightness.dark,
      ThemeMode.light => false,
      ThemeMode.dark => true,
    };
    final background = (dark ? YumdoorTokens.dark : YumdoorTokens.light).bg;
    return MaterialApp.router(
      onGenerateTitle: (context) => context.l10n.appTitle,
      theme: lightTheme,
      darkTheme: darkTheme,
      themeMode: themeMode,
      locale: ref.watch(localeOverrideProvider),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      localeListResolutionCallback: (deviceLocales, _) =>
          resolveLocale(deviceLocales),
      routerConfig: ref.watch(routerProvider),
      builder: (context, child) => PageBackgroundSync(
        color: background,
        child: SafeAreaSync(child: OfflineBanner(child: child!)),
      ),
    );
  }
}
