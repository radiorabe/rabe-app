/// Settings — Riverpod providers.
///
/// Manages user preferences for language, stream quality,
/// theme mode, font scale, and dyslexia-friendly font.
/// Persists choices via [shared_preferences].
library;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../domain/stream_quality.dart';

// ── Keys ─────────────────────────────────────

const _languageKey = 'rabe_language';
const _qualityKey = 'rabe_stream_quality';
const _themeModeKey = 'rabe_theme_mode';
const _fontScaleKey = 'rabe_font_scale';
const _dyslexiaFontKey = 'rabe_dyslexia_font';

// ── SharedPreferences provider ───────────────

/// Provides the [SharedPreferencesAsync] instance.
final sharedPreferencesProvider = Provider<SharedPreferencesAsync>((ref) {
  return SharedPreferencesAsync();
});

// ── Language ─────────────────────────────────

/// User's chosen locale override. `null` means follow system.
final languageProvider = AsyncNotifierProvider<LanguageNotifier, Locale?>(
  () => LanguageNotifier(),
);

class LanguageNotifier extends AsyncNotifier<Locale?> {
  @override
  Future<Locale?> build() async {
    final prefs = ref.read(sharedPreferencesProvider);
    final code = await prefs.getString(_languageKey);
    if (code == null) return null; // system default
    return Locale(code);
  }

  Future<void> setLocale(Locale? locale) async {
    final prefs = ref.read(sharedPreferencesProvider);
    if (locale == null) {
      await prefs.remove(_languageKey);
    } else {
      await prefs.setString(_languageKey, locale.languageCode);
    }
    state = AsyncData(locale);
  }
}

// ── Stream Quality ───────────────────────────

/// User's chosen stream quality.
final streamQualityProvider =
    AsyncNotifierProvider<StreamQualityNotifier, StreamQuality>(
      () => StreamQualityNotifier(),
    );

class StreamQualityNotifier extends AsyncNotifier<StreamQuality> {
  @override
  Future<StreamQuality> build() async {
    final prefs = ref.read(sharedPreferencesProvider);
    final index = await prefs.getInt(_qualityKey);
    if (index == null || index >= StreamQuality.values.length) {
      return StreamQuality.medium; // default
    }
    return StreamQuality.values[index];
  }

  Future<void> setQuality(StreamQuality quality) async {
    final prefs = ref.read(sharedPreferencesProvider);
    await prefs.setInt(_qualityKey, quality.index);
    state = AsyncData(quality);
  }
}

// ── Theme Mode ───────────────────────────────

/// User's chosen theme mode. Defaults to [ThemeMode.system].
final themeModeProvider = AsyncNotifierProvider<ThemeModeNotifier, ThemeMode>(
  () => ThemeModeNotifier(),
);

class ThemeModeNotifier extends AsyncNotifier<ThemeMode> {
  @override
  Future<ThemeMode> build() async {
    final prefs = ref.read(sharedPreferencesProvider);
    final index = await prefs.getInt(_themeModeKey);
    if (index == null || index >= ThemeMode.values.length) {
      return ThemeMode.system;
    }
    return ThemeMode.values[index];
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    final prefs = ref.read(sharedPreferencesProvider);
    await prefs.setInt(_themeModeKey, mode.index);
    state = AsyncData(mode);
  }
}

// ── Font Scale ───────────────────────────────

/// Font scale factor (0.85 – 1.4). Default is 1.0.
final fontScaleProvider = AsyncNotifierProvider<FontScaleNotifier, double>(
  () => FontScaleNotifier(),
);

class FontScaleNotifier extends AsyncNotifier<double> {
  @override
  Future<double> build() async {
    final prefs = ref.read(sharedPreferencesProvider);
    final value = await prefs.getDouble(_fontScaleKey);
    return value ?? 1.0;
  }

  Future<void> setScale(double scale) async {
    // Clamp to valid range.
    final clamped = scale.clamp(0.85, 1.4);
    final prefs = ref.read(sharedPreferencesProvider);
    await prefs.setDouble(_fontScaleKey, clamped);
    state = AsyncData(clamped);
  }
}

// ── Dyslexia-Friendly Font ───────────────────

/// Whether to use the OpenDyslexic font. Default is false.
final dyslexiaFontProvider = AsyncNotifierProvider<DyslexiaFontNotifier, bool>(
  () => DyslexiaFontNotifier(),
);

class DyslexiaFontNotifier extends AsyncNotifier<bool> {
  @override
  Future<bool> build() async {
    final prefs = ref.read(sharedPreferencesProvider);
    final value = await prefs.getBool(_dyslexiaFontKey);
    return value ?? false;
  }

  Future<void> setEnabled(bool enabled) async {
    final prefs = ref.read(sharedPreferencesProvider);
    await prefs.setBool(_dyslexiaFontKey, enabled);
    state = AsyncData(enabled);
  }
}
