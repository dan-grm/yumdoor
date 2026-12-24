import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/material.dart';

import 'page_transition.dart';
import 'tokens.g.dart';

/// The light app theme.
final lightTheme = themeFrom(YumdoorTokens.light, Brightness.light);

/// The dark app theme.
final darkTheme = themeFrom(YumdoorTokens.dark, Brightness.dark);

/// Material [ThemeData] built only from [tokens], so stock widgets match the
/// design. The tokens are attached as a [ThemeExtension] for `context.tokens`.
ThemeData themeFrom(YumdoorTokens tokens, Brightness brightness) {
  final t = tokens;
  final colorScheme = ColorScheme(
    brightness: brightness,
    primary: t.sage,
    onPrimary: t.onSage,
    primaryContainer: t.sageSoft,
    onPrimaryContainer: t.ink,
    secondary: t.sage,
    onSecondary: t.onSage,
    secondaryContainer: t.sageSoft,
    onSecondaryContainer: t.ink,
    tertiary: t.butter,
    onTertiary: t.onButter,
    tertiaryContainer: t.butter,
    onTertiaryContainer: t.onButter,
    error: t.danger,
    onError: t.onDanger,
    surface: t.surface,
    onSurface: t.ink,
    onSurfaceVariant: t.inkMuted,
    surfaceContainerLowest: t.surface,
    surfaceContainerLow: t.surface,
    surfaceContainer: t.surface,
    surfaceContainerHigh: t.surfaceSunken,
    surfaceContainerHighest: t.surfaceSunken,
    outline: t.controlBorder,
    outlineVariant: t.line,
    inverseSurface: t.ink,
    onInverseSurface: t.onInk,
    inversePrimary: t.sageSoft,
    // Borders, not shadows: no Material 3 elevation tint.
    surfaceTint: Colors.transparent,
  );
  final textTheme = TextTheme(
    headlineMedium: t.titleL,
    headlineSmall: t.titleM,
    titleLarge: t.titleM,
    titleMedium: t.titleS,
    titleSmall: t.label,
    bodyLarge: t.bodyL,
    bodyMedium: t.body,
    bodySmall: t.caption,
    labelLarge: t.label,
    labelMedium: t.caption,
    labelSmall: t.overline,
  ).apply(bodyColor: t.ink, displayColor: t.ink);
  // The main navigation (mockup 10): muted tabs, the active one in sage on
  // a sage-soft pill with a bold ink label.
  final navLabel = t.caption.copyWith(color: t.inkMuted);
  final navLabelSelected = t.caption.copyWith(
    color: t.ink,
    fontWeight: t.label.fontWeight,
  );

  return ThemeData(
    brightness: brightness,
    colorScheme: colorScheme,
    scaffoldBackgroundColor: t.bg,
    canvasColor: t.bg,
    dividerColor: t.line,
    focusColor: t.focus,
    fontFamily: t.body.fontFamily,
    textTheme: textTheme,
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        // Slides from the edge, and back with a swipe.
        TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
        TargetPlatform.android: FadeSlidePageTransitionsBuilder(),
        TargetPlatform.windows: FadeSlidePageTransitionsBuilder(),
        TargetPlatform.linux: FadeSlidePageTransitionsBuilder(),
      },
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: t.surface,
      elevation: 0,
      indicatorColor: t.sageSoft,
      indicatorShape: const StadiumBorder(),
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          color: states.contains(WidgetState.selected) ? t.sage : t.inkMuted,
        ),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) =>
            states.contains(WidgetState.selected) ? navLabelSelected : navLabel,
      ),
    ),
    navigationRailTheme: NavigationRailThemeData(
      backgroundColor: t.surface,
      elevation: 0,
      indicatorColor: t.sageSoft,
      indicatorShape: const StadiumBorder(),
      labelType: NavigationRailLabelType.all,
      selectedIconTheme: IconThemeData(color: t.sage),
      unselectedIconTheme: IconThemeData(color: t.inkMuted),
      selectedLabelTextStyle: navLabelSelected,
      unselectedLabelTextStyle: navLabel,
    ),
    extensions: [t],
  );
}
