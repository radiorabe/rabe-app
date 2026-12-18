/// RaBe App — Entry point.
///
/// Initializes:
/// 1. Flutter bindings
/// 2. Audio service (background playback handler)
/// 3. Riverpod provider scope with audio handler override
/// 4. The RaBe app widget
library;

import 'package:audio_service/audio_service.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio_media_kit/just_audio_media_kit.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'app/app.dart';
import 'features/player/data/rabe_audio_handler.dart';
import 'features/player/presentation/player_providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize media_kit for Linux desktop audio playback.
  if (defaultTargetPlatform == TargetPlatform.linux) {
    // Stream title shown by the OS mixer (the app name itself is set in
    // linux/runner/main.cc).
    JustAudioMediaKit.title = 'RaBe Radio';
    JustAudioMediaKit.ensureInitialized();

    // Initialize sqflite FFI for Linux desktop (no native sqflite plugin).
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  }

  // Initialize the audio service for background playback
  // and lock screen / notification controls.
  final audioHandler = await AudioService.init<RabeAudioHandler>(
    builder: RabeAudioHandler.new,
    config: const AudioServiceConfig(
      androidNotificationChannelId: 'ch.rabe.app.audio',
      androidNotificationChannelName: 'RaBe Radio',
      androidNotificationOngoing: true,
      androidStopForegroundOnPause: true,
      androidNotificationIcon: 'drawable/ic_notification',
    ),
  );

  runApp(
    ProviderScope(
      overrides: [
        // Inject the initialized audio handler.
        audioHandlerProvider.overrideWithValue(audioHandler),
      ],
      child: const RabeApp(),
    ),
  );
}
