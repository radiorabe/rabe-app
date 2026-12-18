// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'RaBe Radio';

  @override
  String get liveLabel => 'LIVE';

  @override
  String get nowPlaying => 'Now Playing';

  @override
  String get liveOnRabe => 'Live on RaBe';

  @override
  String get play => 'Play';

  @override
  String get pause => 'Pause';

  @override
  String get playPauseToggle => 'Play or pause live radio';

  @override
  String get coverArtDescription => 'Cover art for the currently playing track';

  @override
  String get coverArtPlaceholder => 'RaBe Radio placeholder image';

  @override
  String get settings => 'Settings';

  @override
  String get language => 'Language';

  @override
  String get streamQuality => 'Stream Quality';

  @override
  String get qualityLow => 'Standard (128 kbps)';

  @override
  String get qualityMedium => 'High (192 kbps)';

  @override
  String get qualityHigh => 'Best (320 kbps)';

  @override
  String get systemDefault => 'System default';

  @override
  String get english => 'English';

  @override
  String get german => 'Deutsch';

  @override
  String get connectionError => 'Unable to connect. Please check your network.';

  @override
  String get retry => 'Retry';

  @override
  String get unknownArtist => 'Unknown artist';

  @override
  String get unknownShow => 'Unknown show';

  @override
  String get program => 'Program';

  @override
  String get today => 'Today';

  @override
  String get tomorrow => 'Tomorrow';

  @override
  String get onAirNow => 'On air now';

  @override
  String get noProgramData => 'No program data available';

  @override
  String get monday => 'Monday';

  @override
  String get tuesday => 'Tuesday';

  @override
  String get wednesday => 'Wednesday';

  @override
  String get thursday => 'Thursday';

  @override
  String get friday => 'Friday';

  @override
  String get saturday => 'Saturday';

  @override
  String get sunday => 'Sunday';

  @override
  String get liveDjLabel => 'LIVE';

  @override
  String get masterDjLabel => 'LIVE';

  @override
  String get scheduledPlayLabel => 'ON AIR';

  @override
  String get openNavigation => 'Open navigation';

  @override
  String get currentShow => 'Current show';

  @override
  String get archive => 'Archive';

  @override
  String get archiveLabel => 'ARCHIVE';

  @override
  String get archiveSelectDate => 'Select date';

  @override
  String get archivePreviousDay => 'Previous day';

  @override
  String get archiveNextDay => 'Next day';

  @override
  String get archiveYesterday => 'Yesterday';

  @override
  String get archiveNoBroadcasts => 'No broadcasts found for this date';

  @override
  String get archiveAudioAvailable => 'Audio available';

  @override
  String get archiveNoAudio => 'Audio not available for this broadcast';

  @override
  String get archiveAudioError => 'Could not load audio files';

  @override
  String get archivePlay => 'Play broadcast';

  @override
  String get archivePlayingFrom => 'Playing from archive';

  @override
  String get archiveBackToLive => 'Back to live radio';

  @override
  String get archiveSeekBar => 'Playback position';

  @override
  String get archivePeople => 'People';

  @override
  String get archiveShowDetails => 'About this show';

  @override
  String get archivePlaylist => 'Playlist';

  @override
  String get archiveNoTracks => 'No track list available for this broadcast';

  @override
  String get archiveJumpToTrack => 'Jump to track';

  @override
  String archiveTrackNumber(int number) {
    return 'Track $number';
  }

  @override
  String get archiveShowPage => 'Show page';

  @override
  String get archiveGoBack => 'Go back';

  @override
  String archiveBroadcastDate(String date) {
    return 'Broadcast from $date';
  }

  @override
  String archiveNowPlayingTrack(String title, String artist) {
    return 'Now playing: $title by $artist';
  }

  @override
  String get archiveTracksError => 'Could not load track list';

  @override
  String get viewArchiveShow => 'View show details';

  @override
  String get miniPlayerTapToExpand => 'Tap to open player';

  @override
  String get trackHistoryTitle => 'Recently Played';

  @override
  String get trackHistoryClose => 'Close history';

  @override
  String get trackHistoryEmpty => 'No recently played tracks';

  @override
  String get trackHistoryError => 'Could not load track history';

  @override
  String get trackHistoryNowPlaying => 'Currently playing';

  @override
  String get castToDevice => 'Cast to speaker';

  @override
  String get castDisconnect => 'Disconnect';

  @override
  String get castSearching => 'Searching for speakers…';

  @override
  String get castConnected => 'Connected';

  @override
  String get castNoDevices => 'No speakers found on your network';

  @override
  String get castRefresh => 'Search again';

  @override
  String castCastingTo(String deviceName) {
    return 'Casting to $deviceName';
  }

  @override
  String get castVolume => 'Speaker volume';

  @override
  String castGroupMembers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count speakers',
      one: '1 speaker',
    );
    return '$_temp0';
  }

  @override
  String get castVolumeDown => 'Decrease volume';

  @override
  String get castVolumeUp => 'Increase volume';

  @override
  String get castAdoptTitle => 'RaBe is playing nearby';

  @override
  String get castAdoptMessage =>
      'A speaker on your network is already streaming RaBe. Do you want to take control?';

  @override
  String get castAdoptMessageMultiple =>
      'Multiple speakers on your network are playing RaBe. Which one would you like to control?';

  @override
  String get castAdoptTakeControl => 'Take control';

  @override
  String get castAdoptDismiss => 'Not now';

  @override
  String get castAdoptPlayingRabe => 'Playing RaBe';

  @override
  String get castAdoptPlayingRabeArchive => 'Playing RaBe Archive';

  @override
  String get french => 'Français';

  @override
  String get appearance => 'Appearance';

  @override
  String get themeMode => 'Theme';

  @override
  String get themeModeSystem => 'System default';

  @override
  String get themeModeLight => 'Light';

  @override
  String get themeModeDark => 'Dark';

  @override
  String get accessibility => 'Accessibility';

  @override
  String get fontSize => 'Font size';

  @override
  String get fontSizeSmall => 'Small';

  @override
  String get fontSizeDefault => 'Default';

  @override
  String get fontSizeLarge => 'Large';

  @override
  String get fontSizeExtraLarge => 'Extra large';

  @override
  String get dyslexiaFont => 'Dyslexia-friendly font';

  @override
  String get dyslexiaFontDescription =>
      'Uses OpenDyslexic, a typeface designed to improve readability for people with dyslexia';

  @override
  String fontSizeValue(int percent) {
    return '$percent%';
  }

  @override
  String get selected => 'Selected';

  @override
  String get visitRabeCh => 'Visit rabe.ch';

  @override
  String get playlists => 'Playlists';

  @override
  String get playlistsEmpty => 'No playlists yet';

  @override
  String get playlistsEmptyHint =>
      'Save tracks you like during Klangbecken to your own playlists.';

  @override
  String get playlistsError => 'Could not load playlists';

  @override
  String get playlistCreate => 'New playlist';

  @override
  String get playlistNameHint => 'Playlist name';

  @override
  String get playlistNameRequired => 'Please enter a name';

  @override
  String get playlistRename => 'Rename';

  @override
  String get playlistDelete => 'Delete';

  @override
  String playlistDeleteConfirm(String name) {
    return 'Delete \"$name\"? This cannot be undone.';
  }

  @override
  String get playlistSave => 'Save';

  @override
  String get playlistCancel => 'Cancel';

  @override
  String get playlistEmpty => 'This playlist is empty';

  @override
  String get playlistEmptyHint =>
      'Tap the heart button on the player to add tracks while Klangbecken is running.';

  @override
  String playlistTrackCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tracks',
      one: '1 track',
      zero: 'No tracks',
    );
    return '$_temp0';
  }

  @override
  String get playlistRemoveTrack => 'Remove track';

  @override
  String get playlistAddTo => 'Add to playlist';

  @override
  String get playlistAddToPlaylist => 'Add to playlist';

  @override
  String get playlistCreateAndAdd => 'Create new playlist';

  @override
  String playlistTrackAdded(String name) {
    return 'Added to \"$name\"';
  }

  @override
  String playlistTrackFrom(String showName) {
    return 'From $showName';
  }

  @override
  String playlistTrackAddedOn(String date) {
    return 'Added $date';
  }

  @override
  String get playlistColumnTitle => 'Title';

  @override
  String get playlistColumnArtist => 'Artist';

  @override
  String get playlistColumnShow => 'Show';

  @override
  String get playlistColumnAdded => 'Added';

  @override
  String get history => 'History';

  @override
  String get historyEmpty => 'No tracks in history';

  @override
  String get historyError => 'Could not load track history';

  @override
  String get historyRefresh => 'Refresh';

  @override
  String get historyAddToPlaylist => 'Add to playlist';
}
