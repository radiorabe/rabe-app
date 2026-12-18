import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_de.dart';
import 'app_localizations_en.dart';
import 'app_localizations_fr.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('de'),
    Locale('en'),
    Locale('fr'),
  ];

  /// The application title shown in the app bar and system.
  ///
  /// In en, this message translates to:
  /// **'RaBe Radio'**
  String get appTitle;

  /// Badge label indicating live broadcast.
  ///
  /// In en, this message translates to:
  /// **'LIVE'**
  String get liveLabel;

  /// Header above the currently playing track or show.
  ///
  /// In en, this message translates to:
  /// **'Now Playing'**
  String get nowPlaying;

  /// Fallback text when no metadata is available.
  ///
  /// In en, this message translates to:
  /// **'Live on RaBe'**
  String get liveOnRabe;

  /// Accessible label for the play button.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get play;

  /// Accessible label for the pause button.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get pause;

  /// Semantic label for the play/pause toggle.
  ///
  /// In en, this message translates to:
  /// **'Play or pause live radio'**
  String get playPauseToggle;

  /// Accessible description for cover art image.
  ///
  /// In en, this message translates to:
  /// **'Cover art for the currently playing track'**
  String get coverArtDescription;

  /// Accessible description when no cover art is available.
  ///
  /// In en, this message translates to:
  /// **'RaBe Radio placeholder image'**
  String get coverArtPlaceholder;

  /// Title of the settings screen.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// Label for the language setting.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// Label for the stream quality setting.
  ///
  /// In en, this message translates to:
  /// **'Stream Quality'**
  String get streamQuality;

  /// Label for low quality stream.
  ///
  /// In en, this message translates to:
  /// **'Standard (128 kbps)'**
  String get qualityLow;

  /// Label for medium quality stream.
  ///
  /// In en, this message translates to:
  /// **'High (192 kbps)'**
  String get qualityMedium;

  /// Label for high quality stream.
  ///
  /// In en, this message translates to:
  /// **'Best (320 kbps)'**
  String get qualityHigh;

  /// Option to follow the system language.
  ///
  /// In en, this message translates to:
  /// **'System default'**
  String get systemDefault;

  /// English language option.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get english;

  /// German language option.
  ///
  /// In en, this message translates to:
  /// **'Deutsch'**
  String get german;

  /// Error message when the stream cannot be reached.
  ///
  /// In en, this message translates to:
  /// **'Unable to connect. Please check your network.'**
  String get connectionError;

  /// Label for the retry button.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// Fallback when artist metadata is unavailable.
  ///
  /// In en, this message translates to:
  /// **'Unknown artist'**
  String get unknownArtist;

  /// Fallback when show metadata is unavailable.
  ///
  /// In en, this message translates to:
  /// **'Unknown show'**
  String get unknownShow;

  /// Title for the program schedule screen.
  ///
  /// In en, this message translates to:
  /// **'Program'**
  String get program;

  /// Label for today's date in the program schedule.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get today;

  /// Label for tomorrow's date in the program schedule.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow'**
  String get tomorrow;

  /// Accessibility label for the currently airing show.
  ///
  /// In en, this message translates to:
  /// **'On air now'**
  String get onAirNow;

  /// Shown when the schedule is empty.
  ///
  /// In en, this message translates to:
  /// **'No program data available'**
  String get noProgramData;

  /// Day of the week.
  ///
  /// In en, this message translates to:
  /// **'Monday'**
  String get monday;

  /// Day of the week.
  ///
  /// In en, this message translates to:
  /// **'Tuesday'**
  String get tuesday;

  /// Day of the week.
  ///
  /// In en, this message translates to:
  /// **'Wednesday'**
  String get wednesday;

  /// Day of the week.
  ///
  /// In en, this message translates to:
  /// **'Thursday'**
  String get thursday;

  /// Day of the week.
  ///
  /// In en, this message translates to:
  /// **'Friday'**
  String get friday;

  /// Day of the week.
  ///
  /// In en, this message translates to:
  /// **'Saturday'**
  String get saturday;

  /// Day of the week.
  ///
  /// In en, this message translates to:
  /// **'Sunday'**
  String get sunday;

  /// Badge label when a live DJ is broadcasting.
  ///
  /// In en, this message translates to:
  /// **'LIVE'**
  String get liveDjLabel;

  /// Badge label when a master DJ or external source is connected.
  ///
  /// In en, this message translates to:
  /// **'LIVE'**
  String get masterDjLabel;

  /// Badge label for automated/scheduled playout.
  ///
  /// In en, this message translates to:
  /// **'ON AIR'**
  String get scheduledPlayLabel;

  /// Accessible label for the drawer menu button.
  ///
  /// In en, this message translates to:
  /// **'Open navigation'**
  String get openNavigation;

  /// Label for the currently playing show name.
  ///
  /// In en, this message translates to:
  /// **'Current show'**
  String get currentShow;

  /// Title for the archive browsing screen.
  ///
  /// In en, this message translates to:
  /// **'Archive'**
  String get archive;

  /// Badge label shown on the player when playing archive content.
  ///
  /// In en, this message translates to:
  /// **'ARCHIVE'**
  String get archiveLabel;

  /// Accessible label for the date picker in the archive.
  ///
  /// In en, this message translates to:
  /// **'Select date'**
  String get archiveSelectDate;

  /// Accessible label for the previous day button.
  ///
  /// In en, this message translates to:
  /// **'Previous day'**
  String get archivePreviousDay;

  /// Accessible label for the next day button.
  ///
  /// In en, this message translates to:
  /// **'Next day'**
  String get archiveNextDay;

  /// Label for yesterday's date.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get archiveYesterday;

  /// Shown when there are no broadcasts for the selected date.
  ///
  /// In en, this message translates to:
  /// **'No broadcasts found for this date'**
  String get archiveNoBroadcasts;

  /// Badge indicating audio can be played for this broadcast.
  ///
  /// In en, this message translates to:
  /// **'Audio available'**
  String get archiveAudioAvailable;

  /// Shown when a broadcast has no audio files.
  ///
  /// In en, this message translates to:
  /// **'Audio not available for this broadcast'**
  String get archiveNoAudio;

  /// Error when fetching audio files fails.
  ///
  /// In en, this message translates to:
  /// **'Could not load audio files'**
  String get archiveAudioError;

  /// Button label to start playing an archived broadcast.
  ///
  /// In en, this message translates to:
  /// **'Play broadcast'**
  String get archivePlay;

  /// Snackbar prefix when archive playback starts.
  ///
  /// In en, this message translates to:
  /// **'Playing from archive'**
  String get archivePlayingFrom;

  /// Button to switch from archive back to live stream.
  ///
  /// In en, this message translates to:
  /// **'Back to live radio'**
  String get archiveBackToLive;

  /// Accessible label for the seek bar slider.
  ///
  /// In en, this message translates to:
  /// **'Playback position'**
  String get archiveSeekBar;

  /// Label for the people field in broadcast details.
  ///
  /// In en, this message translates to:
  /// **'People'**
  String get archivePeople;

  /// Section header for the show description on the detail page.
  ///
  /// In en, this message translates to:
  /// **'About this show'**
  String get archiveShowDetails;

  /// Section header for the track list.
  ///
  /// In en, this message translates to:
  /// **'Playlist'**
  String get archivePlaylist;

  /// Shown when a broadcast has no tracks.
  ///
  /// In en, this message translates to:
  /// **'No track list available for this broadcast'**
  String get archiveNoTracks;

  /// Accessible label for the button to seek to a track position.
  ///
  /// In en, this message translates to:
  /// **'Jump to track'**
  String get archiveJumpToTrack;

  /// Accessible label with track number.
  ///
  /// In en, this message translates to:
  /// **'Track {number}'**
  String archiveTrackNumber(int number);

  /// Accessible label for navigating to a show detail page.
  ///
  /// In en, this message translates to:
  /// **'Show page'**
  String get archiveShowPage;

  /// Accessible label for the back button.
  ///
  /// In en, this message translates to:
  /// **'Go back'**
  String get archiveGoBack;

  /// Date label for a broadcast.
  ///
  /// In en, this message translates to:
  /// **'Broadcast from {date}'**
  String archiveBroadcastDate(String date);

  /// Accessibility announcement when jumping to a track.
  ///
  /// In en, this message translates to:
  /// **'Now playing: {title} by {artist}'**
  String archiveNowPlayingTrack(String title, String artist);

  /// Error when fetching tracks fails.
  ///
  /// In en, this message translates to:
  /// **'Could not load track list'**
  String get archiveTracksError;

  /// Button to navigate from the player to the archive broadcast detail screen.
  ///
  /// In en, this message translates to:
  /// **'View show details'**
  String get viewArchiveShow;

  /// Accessibility hint for the mini player bar.
  ///
  /// In en, this message translates to:
  /// **'Tap to open player'**
  String get miniPlayerTapToExpand;

  /// Title for the track history popup showing last played songs.
  ///
  /// In en, this message translates to:
  /// **'Recently Played'**
  String get trackHistoryTitle;

  /// Accessible label for the close button on the track history sheet.
  ///
  /// In en, this message translates to:
  /// **'Close history'**
  String get trackHistoryClose;

  /// Shown when the track history list is empty.
  ///
  /// In en, this message translates to:
  /// **'No recently played tracks'**
  String get trackHistoryEmpty;

  /// Error message when fetching track history fails.
  ///
  /// In en, this message translates to:
  /// **'Could not load track history'**
  String get trackHistoryError;

  /// Accessible label for the most recent track in the history (likely still playing).
  ///
  /// In en, this message translates to:
  /// **'Currently playing'**
  String get trackHistoryNowPlaying;

  /// Title for the cast device picker and accessible label for the cast button.
  ///
  /// In en, this message translates to:
  /// **'Cast to speaker'**
  String get castToDevice;

  /// Button label to stop casting and disconnect from the speaker.
  ///
  /// In en, this message translates to:
  /// **'Disconnect'**
  String get castDisconnect;

  /// Shown while scanning the network for UPnP media renderers.
  ///
  /// In en, this message translates to:
  /// **'Searching for speakers…'**
  String get castSearching;

  /// Label shown when actively casting to a speaker.
  ///
  /// In en, this message translates to:
  /// **'Connected'**
  String get castConnected;

  /// Shown when no UPnP devices are discovered.
  ///
  /// In en, this message translates to:
  /// **'No speakers found on your network'**
  String get castNoDevices;

  /// Accessible label for the button to re-scan for speakers.
  ///
  /// In en, this message translates to:
  /// **'Search again'**
  String get castRefresh;

  /// Status text showing which device we are casting to.
  ///
  /// In en, this message translates to:
  /// **'Casting to {deviceName}'**
  String castCastingTo(String deviceName);

  /// Accessible label for the cast volume slider.
  ///
  /// In en, this message translates to:
  /// **'Speaker volume'**
  String get castVolume;

  /// Subtitle showing how many speakers are in a Sonos group.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 speaker} other{{count} speakers}}'**
  String castGroupMembers(int count);

  /// Accessible label for the volume down button when casting.
  ///
  /// In en, this message translates to:
  /// **'Decrease volume'**
  String get castVolumeDown;

  /// Accessible label for the volume up button when casting.
  ///
  /// In en, this message translates to:
  /// **'Increase volume'**
  String get castVolumeUp;

  /// Title for the dialog shown when a speaker is detected already streaming RaBe.
  ///
  /// In en, this message translates to:
  /// **'RaBe is playing nearby'**
  String get castAdoptTitle;

  /// Body text when a single device is found streaming RaBe.
  ///
  /// In en, this message translates to:
  /// **'A speaker on your network is already streaming RaBe. Do you want to take control?'**
  String get castAdoptMessage;

  /// Body text when multiple devices are found streaming RaBe.
  ///
  /// In en, this message translates to:
  /// **'Multiple speakers on your network are playing RaBe. Which one would you like to control?'**
  String get castAdoptMessageMultiple;

  /// Button label to adopt the detected speaker.
  ///
  /// In en, this message translates to:
  /// **'Take control'**
  String get castAdoptTakeControl;

  /// Button label to dismiss the adopt dialog.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get castAdoptDismiss;

  /// Subtitle shown under a device name to indicate it is streaming RaBe.
  ///
  /// In en, this message translates to:
  /// **'Playing RaBe'**
  String get castAdoptPlayingRabe;

  /// Subtitle shown under a device name to indicate it is streaming RaBe archive content.
  ///
  /// In en, this message translates to:
  /// **'Playing RaBe Archive'**
  String get castAdoptPlayingRabeArchive;

  /// French language option.
  ///
  /// In en, this message translates to:
  /// **'Français'**
  String get french;

  /// Section title for visual appearance settings.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get appearance;

  /// Label for the light/dark theme setting.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get themeMode;

  /// Follow system light/dark mode.
  ///
  /// In en, this message translates to:
  /// **'System default'**
  String get themeModeSystem;

  /// Light theme option.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeModeLight;

  /// Dark theme option.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeModeDark;

  /// Section title for accessibility settings.
  ///
  /// In en, this message translates to:
  /// **'Accessibility'**
  String get accessibility;

  /// Label for the font size setting.
  ///
  /// In en, this message translates to:
  /// **'Font size'**
  String get fontSize;

  /// Label for small font size.
  ///
  /// In en, this message translates to:
  /// **'Small'**
  String get fontSizeSmall;

  /// Label for default font size.
  ///
  /// In en, this message translates to:
  /// **'Default'**
  String get fontSizeDefault;

  /// Label for large font size.
  ///
  /// In en, this message translates to:
  /// **'Large'**
  String get fontSizeLarge;

  /// Label for extra large font size.
  ///
  /// In en, this message translates to:
  /// **'Extra large'**
  String get fontSizeExtraLarge;

  /// Toggle label for the OpenDyslexic font.
  ///
  /// In en, this message translates to:
  /// **'Dyslexia-friendly font'**
  String get dyslexiaFont;

  /// Description text for the dyslexia font toggle.
  ///
  /// In en, this message translates to:
  /// **'Uses OpenDyslexic, a typeface designed to improve readability for people with dyslexia'**
  String get dyslexiaFontDescription;

  /// Accessible value for the font size slider.
  ///
  /// In en, this message translates to:
  /// **'{percent}%'**
  String fontSizeValue(int percent);

  /// Accessible label indicating an item is selected.
  ///
  /// In en, this message translates to:
  /// **'Selected'**
  String get selected;

  /// Accessible label for the rabe.ch link in the drawer.
  ///
  /// In en, this message translates to:
  /// **'Visit rabe.ch'**
  String get visitRabeCh;

  /// Title for the playlists screen in the drawer and app bar.
  ///
  /// In en, this message translates to:
  /// **'Playlists'**
  String get playlists;

  /// Shown when the user has no playlists.
  ///
  /// In en, this message translates to:
  /// **'No playlists yet'**
  String get playlistsEmpty;

  /// Hint text below the empty playlists message.
  ///
  /// In en, this message translates to:
  /// **'Save tracks you like during Klangbecken to your own playlists.'**
  String get playlistsEmptyHint;

  /// Error message when loading playlists fails.
  ///
  /// In en, this message translates to:
  /// **'Could not load playlists'**
  String get playlistsError;

  /// Button or dialog title to create a new playlist.
  ///
  /// In en, this message translates to:
  /// **'New playlist'**
  String get playlistCreate;

  /// Hint text for the playlist name input field.
  ///
  /// In en, this message translates to:
  /// **'Playlist name'**
  String get playlistNameHint;

  /// Validation error when playlist name is empty.
  ///
  /// In en, this message translates to:
  /// **'Please enter a name'**
  String get playlistNameRequired;

  /// Menu option to rename a playlist.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get playlistRename;

  /// Menu option to delete a playlist.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get playlistDelete;

  /// Confirmation message before deleting a playlist.
  ///
  /// In en, this message translates to:
  /// **'Delete \"{name}\"? This cannot be undone.'**
  String playlistDeleteConfirm(String name);

  /// Button label to save changes.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get playlistSave;

  /// Button label to cancel an action.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get playlistCancel;

  /// Shown when a playlist has no tracks.
  ///
  /// In en, this message translates to:
  /// **'This playlist is empty'**
  String get playlistEmpty;

  /// Hint text below the empty playlist message.
  ///
  /// In en, this message translates to:
  /// **'Tap the heart button on the player to add tracks while Klangbecken is running.'**
  String get playlistEmptyHint;

  /// Track count label for a playlist.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No tracks} =1{1 track} other{{count} tracks}}'**
  String playlistTrackCount(int count);

  /// Accessible label for removing a track from a playlist.
  ///
  /// In en, this message translates to:
  /// **'Remove track'**
  String get playlistRemoveTrack;

  /// Title of the add-to-playlist bottom sheet.
  ///
  /// In en, this message translates to:
  /// **'Add to playlist'**
  String get playlistAddTo;

  /// Button label on the player to add current track to a playlist.
  ///
  /// In en, this message translates to:
  /// **'Add to playlist'**
  String get playlistAddToPlaylist;

  /// Option in the add-to-playlist sheet to create a new playlist and add the track.
  ///
  /// In en, this message translates to:
  /// **'Create new playlist'**
  String get playlistCreateAndAdd;

  /// Snackbar message after a track is added to a playlist.
  ///
  /// In en, this message translates to:
  /// **'Added to \"{name}\"'**
  String playlistTrackAdded(String name);

  /// Label showing which show the track was saved from.
  ///
  /// In en, this message translates to:
  /// **'From {showName}'**
  String playlistTrackFrom(String showName);

  /// Label showing when the track was added to the playlist.
  ///
  /// In en, this message translates to:
  /// **'Added {date}'**
  String playlistTrackAddedOn(String date);

  /// Column header for track title in playlist table view.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get playlistColumnTitle;

  /// Column header for artist in playlist table view.
  ///
  /// In en, this message translates to:
  /// **'Artist'**
  String get playlistColumnArtist;

  /// Column header for show name in playlist table view.
  ///
  /// In en, this message translates to:
  /// **'Show'**
  String get playlistColumnShow;

  /// Column header for added date in playlist table view.
  ///
  /// In en, this message translates to:
  /// **'Added'**
  String get playlistColumnAdded;

  /// Title for the track history browser screen.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get history;

  /// Shown when the track history is empty.
  ///
  /// In en, this message translates to:
  /// **'No tracks in history'**
  String get historyEmpty;

  /// Error message when fetching track history fails.
  ///
  /// In en, this message translates to:
  /// **'Could not load track history'**
  String get historyError;

  /// Accessible label for the refresh button on the history screen.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get historyRefresh;

  /// Accessible label for adding a history track to a playlist.
  ///
  /// In en, this message translates to:
  /// **'Add to playlist'**
  String get historyAddToPlaylist;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['de', 'en', 'fr'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'de':
      return AppLocalizationsDe();
    case 'en':
      return AppLocalizationsEn();
    case 'fr':
      return AppLocalizationsFr();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
