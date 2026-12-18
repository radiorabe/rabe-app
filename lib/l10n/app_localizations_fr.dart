// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class AppLocalizationsFr extends AppLocalizations {
  AppLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get appTitle => 'RaBe Radio';

  @override
  String get liveLabel => 'LIVE';

  @override
  String get nowPlaying => 'En cours';

  @override
  String get liveOnRabe => 'En direct sur RaBe';

  @override
  String get play => 'Lecture';

  @override
  String get pause => 'Pause';

  @override
  String get playPauseToggle => 'Lire ou mettre en pause la radio en direct';

  @override
  String get coverArtDescription => 'Pochette du titre en cours';

  @override
  String get coverArtPlaceholder => 'Image de remplacement RaBe Radio';

  @override
  String get settings => 'Paramètres';

  @override
  String get language => 'Langue';

  @override
  String get streamQuality => 'Qualité du flux';

  @override
  String get qualityLow => 'Standard (128 kbps)';

  @override
  String get qualityMedium => 'Haute (192 kbps)';

  @override
  String get qualityHigh => 'Meilleure (320 kbps)';

  @override
  String get systemDefault => 'Par défaut du système';

  @override
  String get english => 'English';

  @override
  String get german => 'Deutsch';

  @override
  String get connectionError => 'Connexion impossible. Vérifiez votre réseau.';

  @override
  String get retry => 'Réessayer';

  @override
  String get unknownArtist => 'Artiste inconnu';

  @override
  String get unknownShow => 'Émission inconnue';

  @override
  String get program => 'Programme';

  @override
  String get today => 'Aujourd\'hui';

  @override
  String get tomorrow => 'Demain';

  @override
  String get onAirNow => 'En direct';

  @override
  String get noProgramData => 'Aucune donnée de programme disponible';

  @override
  String get monday => 'Lundi';

  @override
  String get tuesday => 'Mardi';

  @override
  String get wednesday => 'Mercredi';

  @override
  String get thursday => 'Jeudi';

  @override
  String get friday => 'Vendredi';

  @override
  String get saturday => 'Samedi';

  @override
  String get sunday => 'Dimanche';

  @override
  String get liveDjLabel => 'LIVE';

  @override
  String get masterDjLabel => 'LIVE';

  @override
  String get scheduledPlayLabel => 'ON AIR';

  @override
  String get openNavigation => 'Ouvrir la navigation';

  @override
  String get currentShow => 'Émission en cours';

  @override
  String get archive => 'Archives';

  @override
  String get archiveLabel => 'ARCHIVES';

  @override
  String get archiveSelectDate => 'Choisir une date';

  @override
  String get archivePreviousDay => 'Jour précédent';

  @override
  String get archiveNextDay => 'Jour suivant';

  @override
  String get archiveYesterday => 'Hier';

  @override
  String get archiveNoBroadcasts => 'Aucune émission trouvée pour cette date';

  @override
  String get archiveAudioAvailable => 'Audio disponible';

  @override
  String get archiveNoAudio => 'Audio non disponible pour cette émission';

  @override
  String get archiveAudioError => 'Impossible de charger les fichiers audio';

  @override
  String get archivePlay => 'Écouter l\'émission';

  @override
  String get archivePlayingFrom => 'Lecture depuis les archives';

  @override
  String get archiveBackToLive => 'Retour à la radio en direct';

  @override
  String get archiveSeekBar => 'Position de lecture';

  @override
  String get archivePeople => 'Participants';

  @override
  String get archiveShowDetails => 'À propos de cette émission';

  @override
  String get archivePlaylist => 'Playlist';

  @override
  String get archiveNoTracks =>
      'Aucune liste de titres disponible pour cette émission';

  @override
  String get archiveJumpToTrack => 'Aller au titre';

  @override
  String archiveTrackNumber(int number) {
    return 'Titre $number';
  }

  @override
  String get archiveShowPage => 'Page de l\'émission';

  @override
  String get archiveGoBack => 'Retour';

  @override
  String archiveBroadcastDate(String date) {
    return 'Émission du $date';
  }

  @override
  String archiveNowPlayingTrack(String title, String artist) {
    return 'En cours : $title par $artist';
  }

  @override
  String get archiveTracksError => 'Impossible de charger la liste des titres';

  @override
  String get viewArchiveShow => 'Voir les détails de l\'émission';

  @override
  String get miniPlayerTapToExpand => 'Appuyez pour ouvrir le lecteur';

  @override
  String get trackHistoryTitle => 'Titres récents';

  @override
  String get trackHistoryClose => 'Fermer l\'historique';

  @override
  String get trackHistoryEmpty => 'Aucun titre récemment diffusé';

  @override
  String get trackHistoryError =>
      'Impossible de charger l\'historique des titres';

  @override
  String get trackHistoryNowPlaying => 'En cours de lecture';

  @override
  String get castToDevice => 'Diffuser sur enceinte';

  @override
  String get castDisconnect => 'Déconnecter';

  @override
  String get castSearching => 'Recherche d\'enceintes…';

  @override
  String get castConnected => 'Connecté';

  @override
  String get castNoDevices => 'Aucune enceinte trouvée sur votre réseau';

  @override
  String get castRefresh => 'Rechercher à nouveau';

  @override
  String castCastingTo(String deviceName) {
    return 'Diffusion sur $deviceName';
  }

  @override
  String get castVolume => 'Volume de l\'enceinte';

  @override
  String castGroupMembers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count enceintes',
      one: '1 enceinte',
    );
    return '$_temp0';
  }

  @override
  String get castVolumeDown => 'Baisser le volume';

  @override
  String get castVolumeUp => 'Augmenter le volume';

  @override
  String get castAdoptTitle => 'RaBe est diffusé à proximité';

  @override
  String get castAdoptMessage =>
      'Une enceinte de votre réseau diffuse déjà RaBe. Voulez-vous en prendre le contrôle ?';

  @override
  String get castAdoptMessageMultiple =>
      'Plusieurs enceintes de votre réseau diffusent RaBe. Laquelle souhaitez-vous contrôler ?';

  @override
  String get castAdoptTakeControl => 'Prendre le contrôle';

  @override
  String get castAdoptDismiss => 'Pas maintenant';

  @override
  String get castAdoptPlayingRabe => 'Diffuse RaBe';

  @override
  String get castAdoptPlayingRabeArchive => 'Diffuse les archives RaBe';

  @override
  String get french => 'Français';

  @override
  String get appearance => 'Apparence';

  @override
  String get themeMode => 'Thème';

  @override
  String get themeModeSystem => 'Par défaut du système';

  @override
  String get themeModeLight => 'Clair';

  @override
  String get themeModeDark => 'Sombre';

  @override
  String get accessibility => 'Accessibilité';

  @override
  String get fontSize => 'Taille de police';

  @override
  String get fontSizeSmall => 'Petite';

  @override
  String get fontSizeDefault => 'Par défaut';

  @override
  String get fontSizeLarge => 'Grande';

  @override
  String get fontSizeExtraLarge => 'Très grande';

  @override
  String get dyslexiaFont => 'Police adaptée à la dyslexie';

  @override
  String get dyslexiaFontDescription =>
      'Utilise OpenDyslexic, une police conçue pour améliorer la lisibilité pour les personnes dyslexiques';

  @override
  String fontSizeValue(int percent) {
    return '$percent %';
  }

  @override
  String get selected => 'Sélectionné';

  @override
  String get visitRabeCh => 'Visiter rabe.ch';

  @override
  String get playlists => 'Playlists';

  @override
  String get playlistsEmpty => 'Aucune playlist';

  @override
  String get playlistsEmptyHint =>
      'Enregistrez les titres que vous aimez pendant le Klangbecken dans vos propres playlists.';

  @override
  String get playlistsError => 'Impossible de charger les playlists';

  @override
  String get playlistCreate => 'Nouvelle playlist';

  @override
  String get playlistNameHint => 'Nom de la playlist';

  @override
  String get playlistNameRequired => 'Veuillez entrer un nom';

  @override
  String get playlistRename => 'Renommer';

  @override
  String get playlistDelete => 'Supprimer';

  @override
  String playlistDeleteConfirm(String name) {
    return 'Supprimer \"$name\" ? Cette action est irréversible.';
  }

  @override
  String get playlistSave => 'Enregistrer';

  @override
  String get playlistCancel => 'Annuler';

  @override
  String get playlistEmpty => 'Cette playlist est vide';

  @override
  String get playlistEmptyHint =>
      'Appuyez sur le cœur dans le lecteur pour ajouter des titres pendant le Klangbecken.';

  @override
  String playlistTrackCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count titres',
      one: '1 titre',
      zero: 'Aucun titre',
    );
    return '$_temp0';
  }

  @override
  String get playlistRemoveTrack => 'Supprimer le titre';

  @override
  String get playlistAddTo => 'Ajouter à une playlist';

  @override
  String get playlistAddToPlaylist => 'Ajouter à une playlist';

  @override
  String get playlistCreateAndAdd => 'Créer une nouvelle playlist';

  @override
  String playlistTrackAdded(String name) {
    return 'Ajouté à \"$name\"';
  }

  @override
  String playlistTrackFrom(String showName) {
    return 'De $showName';
  }

  @override
  String playlistTrackAddedOn(String date) {
    return 'Ajouté le $date';
  }

  @override
  String get playlistColumnTitle => 'Titre';

  @override
  String get playlistColumnArtist => 'Artiste';

  @override
  String get playlistColumnShow => 'Émission';

  @override
  String get playlistColumnAdded => 'Ajouté';

  @override
  String get history => 'Historique';

  @override
  String get historyEmpty => 'Aucun titre dans l\'historique';

  @override
  String get historyError => 'Impossible de charger l\'historique des titres';

  @override
  String get historyRefresh => 'Actualiser';

  @override
  String get historyAddToPlaylist => 'Ajouter à une playlist';
}
