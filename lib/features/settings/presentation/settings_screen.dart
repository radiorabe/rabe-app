/// Settings — Screen.
///
/// Settings page for language, stream quality, appearance (theme mode),
/// and accessibility (font size, dyslexia font).
/// Uses the RaBe design system — no default Material look.
library;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/design_system/components/rabe_card.dart';
import '../../../core/design_system/components/rabe_drawer.dart';
import '../../../core/design_system/tokens.dart';
import '../../../core/utils/l10n_extension.dart';
import '../../../l10n/app_localizations.dart';
import '../domain/stream_quality.dart';
import 'settings_providers.dart';

/// User-facing settings screen.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      drawer: const RabeDrawer(currentRoute: RabeRoute.settings),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Header ─────────────────────
            _SettingsHeader(l10n: l10n, scheme: scheme),

            // ── Content ────────────────────
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(RabeSpacing.lg),
                children: [
                  // ── Appearance ─────────────────
                  _SectionTitle(label: l10n.appearance),
                  const SizedBox(height: RabeSpacing.sm),
                  _ThemeModeSelector(ref: ref, l10n: l10n, scheme: scheme),

                  const SizedBox(height: RabeSpacing.xl),

                  // ── Accessibility ──────────────
                  _SectionTitle(label: l10n.accessibility),
                  const SizedBox(height: RabeSpacing.sm),
                  _FontSizeSlider(ref: ref, l10n: l10n, scheme: scheme),
                  const SizedBox(height: RabeSpacing.md),
                  _DyslexiaFontToggle(ref: ref, l10n: l10n, scheme: scheme),

                  const SizedBox(height: RabeSpacing.xl),

                  // ── Language ─────────────────────
                  _SectionTitle(label: l10n.language),
                  const SizedBox(height: RabeSpacing.sm),
                  _LanguageSelector(ref: ref, l10n: l10n, scheme: scheme),

                  const SizedBox(height: RabeSpacing.xl),

                  // ── Stream Quality ───────────────
                  _SectionTitle(label: l10n.streamQuality),
                  const SizedBox(height: RabeSpacing.sm),
                  _QualitySelector(ref: ref, l10n: l10n, scheme: scheme),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ──────────────────────────────────────────────
// HEADER
// ──────────────────────────────────────────────

class _SettingsHeader extends StatelessWidget {
  const _SettingsHeader({required this.l10n, required this.scheme});

  final AppLocalizations l10n;
  final ColorScheme scheme;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(
        left: RabeSpacing.sm,
        right: RabeSpacing.lg,
        top: RabeSpacing.md,
        bottom: RabeSpacing.xs,
      ),
      child: Row(
        children: [
          // Hamburger menu — opens the navigation drawer.
          Semantics(
            button: true,
            label: l10n.openNavigation,
            child: IconButton(
              icon: const Icon(Icons.menu),
              tooltip: l10n.openNavigation,
              onPressed: () => Scaffold.of(context).openDrawer(),
            ),
          ),

          const SizedBox(width: RabeSpacing.xs),

          // Screen title — editorial, bold.
          Text(
            l10n.settings,
            style: RabeTypography.title.copyWith(color: scheme.onSurface),
          ),
        ],
      ),
    );
  }
}

// ──────────────────────────────────────────────
// SECTION TITLE
// ──────────────────────────────────────────────

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: RabeTypography.title.copyWith(
        color: Theme.of(context).colorScheme.onSurface,
      ),
    );
  }
}

// ──────────────────────────────────────────────
// THEME MODE SELECTOR
// ──────────────────────────────────────────────

class _ThemeModeSelector extends StatelessWidget {
  const _ThemeModeSelector({
    required this.ref,
    required this.l10n,
    required this.scheme,
  });

  final WidgetRef ref;
  final AppLocalizations l10n;
  final ColorScheme scheme;

  @override
  Widget build(BuildContext context) {
    final currentMode = ref.watch(themeModeProvider).value ?? ThemeMode.system;

    final options = <(ThemeMode, String, IconData)>[
      (ThemeMode.system, l10n.themeModeSystem, Icons.brightness_auto_outlined),
      (ThemeMode.light, l10n.themeModeLight, Icons.light_mode_outlined),
      (ThemeMode.dark, l10n.themeModeDark, Icons.dark_mode_outlined),
    ];

    return RabeCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.themeMode,
            style: RabeTypography.subtitle.copyWith(color: scheme.onSurface),
          ),
          const SizedBox(height: RabeSpacing.sm),
          for (final (mode, label, icon) in options)
            _SettingsRadioTile(
              label: label,
              icon: icon,
              selected: currentMode == mode,
              onTap: () =>
                  ref.read(themeModeProvider.notifier).setThemeMode(mode),
            ),
        ],
      ),
    );
  }
}

// ──────────────────────────────────────────────
// FONT SIZE SLIDER
// ──────────────────────────────────────────────

class _FontSizeSlider extends StatelessWidget {
  const _FontSizeSlider({
    required this.ref,
    required this.l10n,
    required this.scheme,
  });

  final WidgetRef ref;
  final AppLocalizations l10n;
  final ColorScheme scheme;

  @override
  Widget build(BuildContext context) {
    final currentScale = ref.watch(fontScaleProvider).value ?? 1.0;
    final percent = (currentScale * 100).round();

    // Named ticks for accessibility.
    String scaleLabel(double value) {
      if (value <= 0.85) return l10n.fontSizeSmall;
      if (value <= 1.05) return l10n.fontSizeDefault;
      if (value <= 1.25) return l10n.fontSizeLarge;
      return l10n.fontSizeExtraLarge;
    }

    return RabeCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                l10n.fontSize,
                style: RabeTypography.subtitle.copyWith(
                  color: scheme.onSurface,
                ),
              ),
              Text(
                l10n.fontSizeValue(percent),
                style: RabeTypography.label.copyWith(color: RabeColors.accent),
              ),
            ],
          ),
          const SizedBox(height: RabeSpacing.sm),
          // Label row: Small ── Default ── Large ── XL
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'A',
                style: RabeTypography.label.copyWith(
                  fontSize: 12,
                  color: scheme.onSurface.withValues(alpha: 0.5),
                ),
              ),
              Text(
                'A',
                style: RabeTypography.label.copyWith(
                  fontSize: 20,
                  color: scheme.onSurface.withValues(alpha: 0.5),
                ),
              ),
            ],
          ),
          Semantics(
            slider: true,
            label: l10n.fontSize,
            value: scaleLabel(currentScale),
            child: Slider(
              value: currentScale,
              min: 0.85,
              max: 1.4,
              divisions: 11,
              activeColor: RabeColors.accent,
              inactiveColor: scheme.onSurface.withValues(alpha: 0.12),
              onChanged: (value) {
                ref.read(fontScaleProvider.notifier).setScale(value);
              },
            ),
          ),
          // Preview text so user can see the effect.
          Center(
            child: Padding(
              padding: const EdgeInsets.only(top: RabeSpacing.xs),
              child: Text(
                'Aa Bb Cc 123',
                style: RabeTypography.body.copyWith(color: scheme.onSurface),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ──────────────────────────────────────────────
// DYSLEXIA FONT TOGGLE
// ──────────────────────────────────────────────

class _DyslexiaFontToggle extends StatelessWidget {
  const _DyslexiaFontToggle({
    required this.ref,
    required this.l10n,
    required this.scheme,
  });

  final WidgetRef ref;
  final AppLocalizations l10n;
  final ColorScheme scheme;

  @override
  Widget build(BuildContext context) {
    final isEnabled = ref.watch(dyslexiaFontProvider).value ?? false;

    return RabeCard(
      child: Semantics(
        toggled: isEnabled,
        label: l10n.dyslexiaFont,
        hint: l10n.dyslexiaFontDescription,
        child: InkWell(
          borderRadius: RabeRadius.cardRadius,
          onTap: () {
            ref.read(dyslexiaFontProvider.notifier).setEnabled(!isEnabled);
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: RabeSpacing.sm),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.dyslexiaFont,
                        style: RabeTypography.subtitle.copyWith(
                          color: scheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: RabeSpacing.xs),
                      Text(
                        l10n.dyslexiaFontDescription,
                        style: RabeTypography.body.copyWith(
                          color: scheme.subtitleColor,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: RabeSpacing.md),
                Switch.adaptive(
                  value: isEnabled,
                  activeTrackColor: RabeColors.accent,
                  onChanged: (value) {
                    ref.read(dyslexiaFontProvider.notifier).setEnabled(value);
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ──────────────────────────────────────────────
// LANGUAGE SELECTOR
// ──────────────────────────────────────────────

class _LanguageSelector extends StatelessWidget {
  const _LanguageSelector({
    required this.ref,
    required this.l10n,
    required this.scheme,
  });

  final WidgetRef ref;
  final AppLocalizations l10n;
  final ColorScheme scheme;

  @override
  Widget build(BuildContext context) {
    final currentLocale = ref.watch(languageProvider).value;

    final options = <(Locale?, String)>[
      (null, l10n.systemDefault),
      (const Locale('en'), l10n.english),
      (const Locale('de'), l10n.german),
      (const Locale('fr'), l10n.french),
    ];

    return RabeCard(
      child: Column(
        children: [
          for (final (locale, label) in options)
            _SettingsRadioTile(
              label: label,
              selected: currentLocale == locale,
              onTap: () =>
                  ref.read(languageProvider.notifier).setLocale(locale),
            ),
        ],
      ),
    );
  }
}

// ──────────────────────────────────────────────
// QUALITY SELECTOR
// ──────────────────────────────────────────────

class _QualitySelector extends StatelessWidget {
  const _QualitySelector({
    required this.ref,
    required this.l10n,
    required this.scheme,
  });

  final WidgetRef ref;
  final AppLocalizations l10n;
  final ColorScheme scheme;

  @override
  Widget build(BuildContext context) {
    final currentQuality =
        ref.watch(streamQualityProvider).value ?? StreamQuality.medium;

    final options = <(StreamQuality, String)>[
      (StreamQuality.low, l10n.qualityLow),
      (StreamQuality.medium, l10n.qualityMedium),
      (StreamQuality.high, l10n.qualityHigh),
    ];

    return RabeCard(
      child: Column(
        children: [
          for (final (quality, label) in options)
            _SettingsRadioTile(
              label: label,
              selected: currentQuality == quality,
              onTap: () =>
                  ref.read(streamQualityProvider.notifier).setQuality(quality),
            ),
        ],
      ),
    );
  }
}

// ──────────────────────────────────────────────
// SHARED RADIO TILE
// ──────────────────────────────────────────────

/// Custom radio-style tile — avoids default Material radio appearance
/// to match the rabe.ch editorial look.
class _SettingsRadioTile extends StatelessWidget {
  const _SettingsRadioTile({
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final l10n = context.l10n;

    return Semantics(
      selected: selected,
      button: true,
      label: label,
      child: InkWell(
        onTap: onTap,
        borderRadius: RabeRadius.cardRadius,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            vertical: RabeSpacing.md,
            horizontal: RabeSpacing.sm,
          ),
          child: Row(
            children: [
              if (icon != null) ...[
                Icon(
                  icon,
                  size: 20,
                  color: selected ? RabeColors.accent : scheme.subtitleColor,
                ),
                const SizedBox(width: RabeSpacing.sm),
              ],
              Expanded(
                child: Text(
                  label,
                  style: RabeTypography.body.copyWith(
                    color: scheme.onSurface,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
                  ),
                ),
              ),
              if (selected)
                Icon(
                  Icons.check_rounded,
                  color: RabeColors.accent,
                  size: 20,
                  semanticLabel: l10n.selected,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
