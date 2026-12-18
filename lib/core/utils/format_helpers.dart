/// Shared formatting helpers for dates, times, and durations.
///
/// Centralises common formatting logic used across multiple
/// feature screens to avoid duplication.
library;

/// Formats a [Duration] as `mm:ss` or `hh:mm:ss` when hours > 0.
///
/// Negative durations return `'0:00'`.
String formatDuration(Duration d) {
  if (d.inSeconds < 0) return '0:00';
  final hours = d.inHours;
  final minutes = d.inMinutes.remainder(60);
  final seconds = d.inSeconds.remainder(60);
  if (hours > 0) {
    return '${hours.toString().padLeft(2, '0')}'
        ':${minutes.toString().padLeft(2, '0')}'
        ':${seconds.toString().padLeft(2, '0')}';
  }
  return '${minutes.toString().padLeft(2, '0')}'
      ':${seconds.toString().padLeft(2, '0')}';
}

/// Formats a [DateTime] as `HH:mm` (24-hour, zero-padded).
String formatTime(DateTime dt) {
  return '${dt.hour.toString().padLeft(2, '0')}'
      ':${dt.minute.toString().padLeft(2, '0')}';
}

/// Formats a [DateTime] as `dd.MM.yyyy\nHH:mm` (local time,
/// with a newline separating date and time).
String formatDateTime(DateTime dt) {
  final local = dt.toLocal();
  final day = local.day.toString().padLeft(2, '0');
  final month = local.month.toString().padLeft(2, '0');
  final year = local.year.toString();
  final hour = local.hour.toString().padLeft(2, '0');
  final minute = local.minute.toString().padLeft(2, '0');
  return '$day.$month.$year\n$hour:$minute';
}
