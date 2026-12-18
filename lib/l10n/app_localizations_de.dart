// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for German (`de`).
class AppLocalizationsDe extends AppLocalizations {
  AppLocalizationsDe([String locale = 'de']) : super(locale);

  @override
  String get appTitle => 'RaBe Radio';

  @override
  String get liveLabel => 'LIVE';

  @override
  String get nowPlaying => 'Jetzt läuft';

  @override
  String get liveOnRabe => 'Live auf RaBe';

  @override
  String get play => 'Abspielen';

  @override
  String get pause => 'Pause';

  @override
  String get playPauseToggle => 'Live-Radio abspielen oder pausieren';

  @override
  String get coverArtDescription => 'Coverbild des aktuellen Titels';

  @override
  String get coverArtPlaceholder => 'RaBe Radio Platzhalterbild';

  @override
  String get settings => 'Einstellungen';

  @override
  String get language => 'Sprache';

  @override
  String get streamQuality => 'Streamqualität';

  @override
  String get qualityLow => 'Standard (128 kbps)';

  @override
  String get qualityMedium => 'Hoch (192 kbps)';

  @override
  String get qualityHigh => 'Beste (320 kbps)';

  @override
  String get systemDefault => 'Systemstandard';

  @override
  String get english => 'English';

  @override
  String get german => 'Deutsch';

  @override
  String get connectionError =>
      'Verbindung nicht möglich. Bitte Netzwerk prüfen.';

  @override
  String get retry => 'Erneut versuchen';

  @override
  String get unknownArtist => 'Unbekannter Künstler';

  @override
  String get unknownShow => 'Unbekannte Sendung';

  @override
  String get program => 'Programm';

  @override
  String get today => 'Heute';

  @override
  String get tomorrow => 'Morgen';

  @override
  String get onAirNow => 'Jetzt auf Sendung';

  @override
  String get noProgramData => 'Keine Programmdaten verfügbar';

  @override
  String get monday => 'Montag';

  @override
  String get tuesday => 'Dienstag';

  @override
  String get wednesday => 'Mittwoch';

  @override
  String get thursday => 'Donnerstag';

  @override
  String get friday => 'Freitag';

  @override
  String get saturday => 'Samstag';

  @override
  String get sunday => 'Sonntag';

  @override
  String get liveDjLabel => 'LIVE';

  @override
  String get masterDjLabel => 'LIVE';

  @override
  String get scheduledPlayLabel => 'ON AIR';

  @override
  String get openNavigation => 'Navigation öffnen';

  @override
  String get currentShow => 'Aktuelle Sendung';

  @override
  String get archive => 'Archiv';

  @override
  String get archiveLabel => 'ARCHIV';

  @override
  String get archiveSelectDate => 'Datum wählen';

  @override
  String get archivePreviousDay => 'Vorheriger Tag';

  @override
  String get archiveNextDay => 'Nächster Tag';

  @override
  String get archiveYesterday => 'Gestern';

  @override
  String get archiveNoBroadcasts => 'Keine Sendungen für dieses Datum gefunden';

  @override
  String get archiveAudioAvailable => 'Audio verfügbar';

  @override
  String get archiveNoAudio => 'Kein Audio für diese Sendung verfügbar';

  @override
  String get archiveAudioError => 'Audiodateien konnten nicht geladen werden';

  @override
  String get archivePlay => 'Sendung abspielen';

  @override
  String get archivePlayingFrom => 'Wiedergabe aus dem Archiv';

  @override
  String get archiveBackToLive => 'Zurück zum Live-Radio';

  @override
  String get archiveSeekBar => 'Wiedergabeposition';

  @override
  String get archivePeople => 'Mitwirkende';

  @override
  String get archiveShowDetails => 'Über diese Sendung';

  @override
  String get archivePlaylist => 'Playlist';

  @override
  String get archiveNoTracks => 'Keine Titelliste für diese Sendung verfügbar';

  @override
  String get archiveJumpToTrack => 'Zum Titel springen';

  @override
  String archiveTrackNumber(int number) {
    return 'Titel $number';
  }

  @override
  String get archiveShowPage => 'Sendungsseite';

  @override
  String get archiveGoBack => 'Zurück';

  @override
  String archiveBroadcastDate(String date) {
    return 'Sendung vom $date';
  }

  @override
  String archiveNowPlayingTrack(String title, String artist) {
    return 'Spielt jetzt: $title von $artist';
  }

  @override
  String get archiveTracksError => 'Titelliste konnte nicht geladen werden';

  @override
  String get viewArchiveShow => 'Sendungsdetails anzeigen';

  @override
  String get miniPlayerTapToExpand => 'Tippen, um den Player zu öffnen';

  @override
  String get trackHistoryTitle => 'Zuletzt gespielt';

  @override
  String get trackHistoryClose => 'Verlauf schliessen';

  @override
  String get trackHistoryEmpty => 'Keine zuletzt gespielten Titel';

  @override
  String get trackHistoryError => 'Titelverlauf konnte nicht geladen werden';

  @override
  String get trackHistoryNowPlaying => 'Wird gerade gespielt';

  @override
  String get castToDevice => 'Auf Lautsprecher abspielen';

  @override
  String get castDisconnect => 'Trennen';

  @override
  String get castSearching => 'Lautsprecher werden gesucht…';

  @override
  String get castConnected => 'Verbunden';

  @override
  String get castNoDevices => 'Keine Lautsprecher im Netzwerk gefunden';

  @override
  String get castRefresh => 'Erneut suchen';

  @override
  String castCastingTo(String deviceName) {
    return 'Wiedergabe auf $deviceName';
  }

  @override
  String get castVolume => 'Lautsprecher-Lautstärke';

  @override
  String castGroupMembers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Lautsprecher',
      one: '1 Lautsprecher',
    );
    return '$_temp0';
  }

  @override
  String get castVolumeDown => 'Lautstärke verringern';

  @override
  String get castVolumeUp => 'Lautstärke erhöhen';

  @override
  String get castAdoptTitle => 'RaBe läuft in der Nähe';

  @override
  String get castAdoptMessage =>
      'Ein Lautsprecher in deinem Netzwerk spielt bereits RaBe. Möchtest du die Steuerung übernehmen?';

  @override
  String get castAdoptMessageMultiple =>
      'Mehrere Lautsprecher in deinem Netzwerk spielen RaBe. Welchen möchtest du steuern?';

  @override
  String get castAdoptTakeControl => 'Übernehmen';

  @override
  String get castAdoptDismiss => 'Nicht jetzt';

  @override
  String get castAdoptPlayingRabe => 'Spielt RaBe';

  @override
  String get castAdoptPlayingRabeArchive => 'Spielt RaBe Archiv';

  @override
  String get french => 'Français';

  @override
  String get appearance => 'Darstellung';

  @override
  String get themeMode => 'Design';

  @override
  String get themeModeSystem => 'Systemstandard';

  @override
  String get themeModeLight => 'Hell';

  @override
  String get themeModeDark => 'Dunkel';

  @override
  String get accessibility => 'Barrierefreiheit';

  @override
  String get fontSize => 'Schriftgrösse';

  @override
  String get fontSizeSmall => 'Klein';

  @override
  String get fontSizeDefault => 'Standard';

  @override
  String get fontSizeLarge => 'Gross';

  @override
  String get fontSizeExtraLarge => 'Sehr gross';

  @override
  String get dyslexiaFont => 'Legasthenie-freundliche Schrift';

  @override
  String get dyslexiaFontDescription =>
      'Verwendet OpenDyslexic, eine Schriftart für bessere Lesbarkeit bei Legasthenie';

  @override
  String fontSizeValue(int percent) {
    return '$percent %';
  }

  @override
  String get selected => 'Ausgewählt';

  @override
  String get visitRabeCh => 'rabe.ch besuchen';

  @override
  String get playlists => 'Playlists';

  @override
  String get playlistsEmpty => 'Noch keine Playlists';

  @override
  String get playlistsEmptyHint =>
      'Speichere Titel, die dir während dem Klangbecken gefallen, in eigenen Playlists.';

  @override
  String get playlistsError => 'Playlists konnten nicht geladen werden';

  @override
  String get playlistCreate => 'Neue Playlist';

  @override
  String get playlistNameHint => 'Name der Playlist';

  @override
  String get playlistNameRequired => 'Bitte einen Namen eingeben';

  @override
  String get playlistRename => 'Umbenennen';

  @override
  String get playlistDelete => 'Löschen';

  @override
  String playlistDeleteConfirm(String name) {
    return '\"$name\" löschen? Dies kann nicht rückgängig gemacht werden.';
  }

  @override
  String get playlistSave => 'Speichern';

  @override
  String get playlistCancel => 'Abbrechen';

  @override
  String get playlistEmpty => 'Diese Playlist ist leer';

  @override
  String get playlistEmptyHint =>
      'Tippe auf das Herz im Player, um Titel hinzuzufügen, während das Klangbecken läuft.';

  @override
  String playlistTrackCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Titel',
      one: '1 Titel',
      zero: 'Keine Titel',
    );
    return '$_temp0';
  }

  @override
  String get playlistRemoveTrack => 'Titel entfernen';

  @override
  String get playlistAddTo => 'Zu Playlist hinzufügen';

  @override
  String get playlistAddToPlaylist => 'Zu Playlist hinzufügen';

  @override
  String get playlistCreateAndAdd => 'Neue Playlist erstellen';

  @override
  String playlistTrackAdded(String name) {
    return 'Zu \"$name\" hinzugefügt';
  }

  @override
  String playlistTrackFrom(String showName) {
    return 'Aus $showName';
  }

  @override
  String playlistTrackAddedOn(String date) {
    return 'Hinzugefügt $date';
  }

  @override
  String get playlistColumnTitle => 'Titel';

  @override
  String get playlistColumnArtist => 'Künstler';

  @override
  String get playlistColumnShow => 'Sendung';

  @override
  String get playlistColumnAdded => 'Hinzugefügt';

  @override
  String get history => 'Verlauf';

  @override
  String get historyEmpty => 'Keine Titel im Verlauf';

  @override
  String get historyError => 'Titelverlauf konnte nicht geladen werden';

  @override
  String get historyRefresh => 'Aktualisieren';

  @override
  String get historyAddToPlaylist => 'Zu Playlist hinzufügen';
}
