/// RaBe App — Root widget with localization and theming.
///
/// Sets up:
/// - Riverpod for state management
/// - Localization (DE / EN / FR, system-default override)
/// - Light + dark theme aligned with rabe.ch
/// - Accessibility: font scaling, dyslexia font, theme mode
/// - Queer mode 🏳️‍🌈 — rainbow theme when certain shows are live
/// - App shell with mini player as home
library;

import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/design_system/rainbow_theme.dart';
import '../core/design_system/theme.dart';
import '../features/queer_mode/presentation/queer_mode_providers.dart';
import '../features/queer_mode/presentation/rainbow_glow_overlay.dart';
import '../features/settings/presentation/settings_providers.dart';
import 'app_shell.dart';

/// The root widget of the RaBe radio app.
class RabeApp extends ConsumerWidget {
  const RabeApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Watch user's language override (null = system default).
    final localeOverride = ref.watch(languageProvider).value;

    // Watch accessibility / appearance settings.
    final themeMode = ref.watch(themeModeProvider).value ?? ThemeMode.system;
    final fontScale = ref.watch(fontScaleProvider).value ?? 1.0;
    final useDyslexiaFont = ref.watch(dyslexiaFontProvider).value ?? false;

    // 🏳️‍🌈 Easter egg: rainbow theme when certain shows are live.
    final isQueerMode = ref.watch(queerModeActiveProvider);

    return MaterialApp(
      debugShowCheckedModeBanner: false,

      // ── Title ────────────────────────────
      title: 'RaBe Radio',

      // ── Theme — switches to rainbow in queer mode ──
      theme: isQueerMode
          ? RainbowTheme.light(useDyslexiaFont: useDyslexiaFont)
          : RabeTheme.light(useDyslexiaFont: useDyslexiaFont),
      darkTheme: isQueerMode
          ? RainbowTheme.dark(useDyslexiaFont: useDyslexiaFont)
          : RabeTheme.dark(useDyslexiaFont: useDyslexiaFont),
      themeMode: themeMode,

      // ── Font scaling + rainbow glow overlay ──
      // Applied via MediaQuery so ALL text scales, including
      // direct RabeTypography usage in widgets.
      builder: (context, child) {
        return MediaQuery(
          // Compose with the system font size instead of replacing it.
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(
              MediaQuery.textScalerOf(context).scale(fontScale),
            ),
          ),
          // 🏳️‍🌈 Rainbow glow on every tap when queer mode is active.
          child: RainbowGlowOverlay(active: isQueerMode, child: child!),
        );
      },

      // ── Localization ─────────────────────
      locale: localeOverride,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,

      // ── Home — App shell with mini player ─
      home: const AppShell(),
    );
  }
}
