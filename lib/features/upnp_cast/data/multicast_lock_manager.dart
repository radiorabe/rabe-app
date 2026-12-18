/// UPnP Cast — Multicast lock manager.
///
/// On Android, the Wi-Fi driver drops multicast packets by default
/// to conserve battery. SSDP discovery requires multicast UDP, so
/// we must acquire a [WifiManager.MulticastLock] via a platform
/// channel before scanning, and release it afterward.
///
/// On iOS/Linux/other platforms, this is a no-op — multicast works
/// without special locks.
library;

import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Manages the Android Wi-Fi multicast lock for SSDP discovery.
///
/// Usage:
/// ```dart
/// await MulticastLockManager.acquire();
/// try {
///   // ... perform SSDP discovery ...
/// } finally {
///   await MulticastLockManager.release();
/// }
/// ```
abstract final class MulticastLockManager {
  static const _channel = MethodChannel('ch.rabe.rabe_app/multicast');

  /// Acquires the Wi-Fi multicast lock (Android only).
  ///
  /// No-op on non-Android platforms.
  static Future<void> acquire() async {
    if (!Platform.isAndroid) return;
    try {
      await _channel.invokeMethod<bool>('acquireMulticastLock');
    } on PlatformException catch (e) {
      debugPrint('MulticastLockManager: Failed to acquire lock: $e');
    }
  }

  /// Releases the Wi-Fi multicast lock (Android only).
  ///
  /// No-op on non-Android platforms.
  static Future<void> release() async {
    if (!Platform.isAndroid) return;
    try {
      await _channel.invokeMethod<bool>('releaseMulticastLock');
    } on PlatformException catch (e) {
      debugPrint('MulticastLockManager: Failed to release lock: $e');
    }
  }
}
