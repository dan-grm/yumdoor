// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for German (`de`).
class AppLocalizationsDe extends AppLocalizations {
  AppLocalizationsDe([String locale = 'de']) : super(locale);

  @override
  String get appTitle => 'Yumdoor';

  @override
  String get loginTagline => 'Verbinde dich mit deinem Tandoor-Server.';

  @override
  String get loginServerLabel => 'Server-Adresse';

  @override
  String get loginServerRequired =>
      'Gib die Adresse deines Tandoor-Servers ein.';

  @override
  String get loginServerInvalid => 'Das ist keine gültige Adresse.';

  @override
  String get loginServerChecking => 'Server wird geprüft …';

  @override
  String loginServerFound(String version) {
    return 'Tandoor $version gefunden';
  }

  @override
  String loginServerUnsupported(String version) {
    return 'Tandoor $version wird nicht unterstützt. Yumdoor braucht Tandoor 2.7 oder eine neuere 2.x-Version.';
  }

  @override
  String get loginServerNotTandoor =>
      'Unter dieser Adresse läuft kein Tandoor 2.x.';

  @override
  String get loginServerUnreachable =>
      'Der Server ist nicht erreichbar. Prüf die Adresse und deine Verbindung.';

  @override
  String get loginServerError =>
      'Der Server hat einen Fehler gemeldet. Versuch es später noch einmal.';

  @override
  String loginServerOtherOrigin(String origin) {
    return 'Im Browser erreicht Yumdoor nur den Tandoor-Server unter $origin, weil Tandoor keine Anfragen von anderen Adressen zulässt. Für andere Server nutze die App für Android oder iOS.';
  }

  @override
  String get loginMethodLabel => 'Anmeldeart';

  @override
  String get loginMethodPassword => 'Passwort';

  @override
  String get loginMethodToken => 'API-Token';

  @override
  String get loginUsernameLabel => 'Benutzername';

  @override
  String get loginUsernameRequired => 'Gib deinen Benutzernamen ein.';

  @override
  String get loginPasswordLabel => 'Passwort';

  @override
  String get loginPasswordRequired => 'Gib dein Passwort ein.';

  @override
  String get loginShowPassword => 'Passwort anzeigen';

  @override
  String get loginHidePassword => 'Passwort verbergen';

  @override
  String get loginPasswordNote =>
      'Dein Passwort wird nur gegen ein Token getauscht und nicht gespeichert.';

  @override
  String get loginTokenLabel => 'API-Token';

  @override
  String get loginTokenRequired => 'Füge dein API-Token ein.';

  @override
  String get loginTokenNote =>
      'Ein Token erstellst du in Tandoor unter Einstellungen › API-Tokens. Beim Abmelden löscht Yumdoor es nicht.';

  @override
  String get loginSubmit => 'Anmelden';

  @override
  String get loginErrorCredentials =>
      'Benutzername oder Passwort stimmt nicht.';

  @override
  String get loginErrorToken =>
      'Der Server hat dieses Token nicht angenommen. Prüf, ob es vollständig ist und noch gilt.';

  @override
  String get loginErrorNotAllowed =>
      'Tandoor lässt dich so nicht herein. Melde dich einmal direkt in Tandoor an, um zu sehen, was fehlt, oder nutze hier ein API-Token.';

  @override
  String get loginErrorThrottled =>
      'Zu viele Anmeldeversuche. Warte fünf Minuten und versuch es dann noch einmal.';

  @override
  String get loginWhatIsTandoor => 'Was ist Tandoor?';

  @override
  String get loginWhatIsTandoorText =>
      'Tandoor ist eine freie Rezeptverwaltung, die du auf deinem eigenen Server betreibst. Yumdoor ist eine App für deinen Tandoor-Server und funktioniert nicht ohne ihn. Mehr dazu unter tandoor.dev.';

  @override
  String get logout => 'Abmelden';

  @override
  String get logoutPendingTitle => 'Abmelden?';

  @override
  String get logoutPendingBody =>
      'Was du offline auf der Einkaufsliste hinzugefügt oder abgehakt hast, ist noch nicht an Tandoor gesendet. Beim Abmelden geht es verloren.';

  @override
  String get logoutPendingConfirm => 'Trotzdem abmelden';

  @override
  String get logoutPendingKeep => 'Angemeldet bleiben';

  @override
  String get back => 'Zurück';

  @override
  String get retry => 'Nochmal versuchen';

  @override
  String get errorOffline =>
      'Der Server ist gerade nicht erreichbar. Prüf deine Verbindung.';

  @override
  String get errorUnauthorized =>
      'Deine Anmeldung gilt nicht mehr. Melde dich neu an.';

  @override
  String get errorThrottled =>
      'Zu viele Anfragen. Versuch es später noch einmal.';

  @override
  String get errorServer => 'Der Server hat einen Fehler gemeldet.';

  @override
  String get offlineBanner =>
      'Du bist offline. Du siehst geöffnete Rezepte und Bücher, Wochenplan und Einkaufsliste, wie sie zuletzt geladen wurden.';

  @override
  String get offlineWriteDisabled =>
      'Offline kannst du nichts ändern. Sobald du wieder verbunden bist, geht es weiter.';

  @override
  String offlineAsOf(String date, String time) {
    return 'Offline · Stand vom $date, $time';
  }

  @override
  String get recipeNotFound =>
      'Dieses Rezept gibt es nicht, oder du darfst es nicht sehen.';

  @override
  String servings(num count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString Portionen',
      one: '1 Portion',
    );
    return '$_temp0';
  }

  @override
  String servingsCustom(num count, String unit) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString $unit';
  }

  @override
  String get servingsDecrease => 'Weniger Portionen';

  @override
  String get servingsIncrease => 'Mehr Portionen';

  @override
  String recipeMinutes(int minutes) {
    final intl.NumberFormat minutesNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String minutesString = minutesNumberFormat.format(minutes);

    return '$minutesString Min';
  }

  @override
  String recipeWorkingTime(int minutes) {
    final intl.NumberFormat minutesNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String minutesString = minutesNumberFormat.format(minutes);

    return '$minutesString Min Arbeit';
  }

  @override
  String recipeWaitingTime(int minutes) {
    final intl.NumberFormat minutesNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String minutesString = minutesNumberFormat.format(minutes);

    return '$minutesString Min Warten';
  }

  @override
  String recipeRating(String rating) {
    return '$rating von 5 Sternen';
  }

  @override
  String recipeLastCooked(String date) {
    return 'zuletzt am $date';
  }

  @override
  String get recipePlan => 'Planen';

  @override
  String get recipeShop => 'Einkaufen';

  @override
  String get recipeEdit => 'Bearbeiten';

  @override
  String recipeShopAdded(int needed) {
    final intl.NumberFormat neededNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String neededString = neededNumberFormat.format(needed);

    String _temp0 = intl.Intl.pluralLogic(
      needed,
      locale: localeName,
      other: '$neededString Artikel',
      one: '1 Artikel',
    );
    return '$_temp0 zur Einkaufsliste hinzugefügt';
  }

  @override
  String get recipeShopNoIngredients =>
      'Das Rezept hat keine Zutaten für die Einkaufsliste.';

  @override
  String get shoppingSheetTitle => 'Zur Einkaufsliste';

  @override
  String shoppingSheetServings(String servings) {
    return 'Für $servings';
  }

  @override
  String get shoppingSheetSelectAll => 'Alle auswählen';

  @override
  String get shoppingSheetSelectNone => 'Alle abwählen';

  @override
  String get shoppingSheetAdding => 'Wird hinzugefügt';

  @override
  String shoppingSheetAdd(int count) {
    return 'Hinzufügen ($count)';
  }

  @override
  String get recipeShopOpen => 'Zur Liste';

  @override
  String recipeShopFailed(String reason) {
    return 'Nicht auf die Liste gekommen. $reason';
  }

  @override
  String get recipeIngredients => 'Zutaten';

  @override
  String recipeScaledFrom(String servings) {
    return 'Rezept ist für $servings, Mengen umgerechnet';
  }

  @override
  String get recipeNoIngredients => 'Dieses Rezept hat keine Zutaten.';

  @override
  String recipeStepTitle(int number) {
    return 'Schritt $number';
  }

  @override
  String get cookingClose => 'Kochmodus beenden';

  @override
  String cookingStepOf(int current, int total) {
    return 'Schritt $current von $total';
  }

  @override
  String cookingStepProgress(int current, int total) {
    return '$current / $total';
  }

  @override
  String cookingLastStep(int number) {
    return 'Schritt $number · Letzter';
  }

  @override
  String cookingForServings(String servings) {
    return 'für $servings';
  }

  @override
  String cookingPrevious(int number) {
    return 'Zurück zu Schritt $number';
  }

  @override
  String cookingNext(int number) {
    return 'Weiter zu Schritt $number';
  }

  @override
  String get cookingDone => 'Fertig gekocht';

  @override
  String get cookingNoSteps => 'Dieses Rezept hat keine Schritte.';

  @override
  String get cookingScreenOn => 'Bildschirm bleibt an';

  @override
  String get cookingScreenOff => 'Bildschirm anlassen';

  @override
  String get cookingScreenUnavailable => 'Bildschirm kann nicht anbleiben';

  @override
  String get cookingWakeLockTapHint =>
      'Der Bildschirm kann ausgehen. Tippe einmal, damit er anbleibt.';

  @override
  String get cookingWakeLockHint =>
      'Dein Gerät kann den Bildschirm hier nicht anlassen. Stell die automatische Sperre zum Kochen länger ein.';

  @override
  String recipeStartCooking(String servings) {
    return 'Kochen starten · $servings';
  }

  @override
  String get searchTitle => 'Suchen';

  @override
  String get searchFieldLabel => 'Rezepte durchsuchen';

  @override
  String get searchFieldHint => 'Rezept, Zutat oder Stichwort';

  @override
  String get searchClear => 'Suchtext löschen';

  @override
  String get searchAddFood => 'Zutat';

  @override
  String get searchAddKeyword => 'Stichwort';

  @override
  String searchFoodFilter(String food) {
    return 'enthält $food';
  }

  @override
  String searchMatchKeyword(String keyword) {
    return 'Stichwort: $keyword';
  }

  @override
  String searchMatchOr(String first, String last) {
    return '$first oder $last';
  }

  @override
  String searchMatchList(String first, String next) {
    return '$first, $next';
  }

  @override
  String get searchMatchMore => 'weitere';

  @override
  String searchMatchJoin(String first, String second) {
    return '$first · $second';
  }

  @override
  String get searchFilterLoading => '…';

  @override
  String get searchFilterUnknown => 'Unbekannter Filter';

  @override
  String searchRemoveFilter(String filter) {
    return '$filter entfernen';
  }

  @override
  String searchResultCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString Rezepte',
      one: '1 Rezept',
    );
    return '$_temp0';
  }

  @override
  String get searchEmpty => 'Keine Rezepte gefunden';

  @override
  String get searchEmptyHint =>
      'Probier weniger Filter oder einen anderen Suchtext.';

  @override
  String get searchEmptyServer =>
      'Auf deinem Tandoor-Server gibt es noch keine Rezepte.';

  @override
  String get searchOfflineResults =>
      'Offline: Gesucht wird nur in Rezepten, die du schon geöffnet hast.';

  @override
  String get searchOfflineEmpty => 'Keins der gespeicherten Rezepte passt.';

  @override
  String get searchLoadMoreFailed =>
      'Weitere Rezepte konnten nicht geladen werden.';

  @override
  String get pickerFoodTitle => 'Zutat hinzufügen';

  @override
  String get pickerKeywordTitle => 'Stichwort hinzufügen';

  @override
  String get pickerFoodHint => 'Zutat suchen';

  @override
  String get pickerKeywordHint => 'Stichwort suchen';

  @override
  String get pickerFoodNote => 'Untergeordnete Zutaten zählen mit.';

  @override
  String get pickerDone => 'Fertig';

  @override
  String get pickerEmpty => 'Nichts gefunden';

  @override
  String get markdownLinkTitle => 'Link öffnen?';

  @override
  String markdownLinkText(String host) {
    return 'Der Link führt zu $host und öffnet sich in einem neuen Tab.';
  }

  @override
  String get markdownLinkOpen => 'Öffnen';

  @override
  String ingredientTickOff(String name) {
    return '$name abhaken';
  }

  @override
  String get cookingIngredientsOfStep => 'Dieser Schritt';

  @override
  String get cookingIngredientsAll => 'Alle';

  @override
  String get cookingNoStepIngredients =>
      'Für diesen Schritt brauchst du keine Zutaten.';

  @override
  String get recipeMethod => 'Zubereitung';

  @override
  String timerStart(String time) {
    return 'Timer starten · $time';
  }

  @override
  String ingredientHighlight(String ingredient) {
    return '$ingredient, Menge anzeigen';
  }

  @override
  String timerHighlight(String duration) {
    return '$duration, Timer starten';
  }

  @override
  String get timerFinished => 'fertig';

  @override
  String timerChipRunning(String label, String time) {
    return '$label, noch $time';
  }

  @override
  String timerChipPaused(String label, String time) {
    return '$label, angehalten bei $time';
  }

  @override
  String timerChipFinished(String label) {
    return '$label ist fertig';
  }

  @override
  String get timerAdd => 'Timer stellen';

  @override
  String get timerManualLabel => 'Timer';

  @override
  String get timerNew => 'Neuer Timer';

  @override
  String timerMinutes(int count) {
    return '$count Min';
  }

  @override
  String get timerLess => 'Eine Minute weniger';

  @override
  String get timerMore => 'Eine Minute mehr';

  @override
  String get timerStartManual => 'Starten';

  @override
  String get timerPause => 'Anhalten';

  @override
  String get timerResume => 'Fortsetzen';

  @override
  String get timerAddMinute => '+1 Min';

  @override
  String get timerDelete => 'Timer löschen';

  @override
  String get timerTurnOff => 'Ausschalten';

  @override
  String get timerSoundTest => 'Ton testen';

  @override
  String get timerSoundBlocked =>
      'Gerade ist kein Ton zu hören. Tippe auf den Bildschirm, um ihn einzuschalten.';

  @override
  String get timerSoundUnsupported =>
      'Dieses Gerät kann hier keinen Ton abspielen.';

  @override
  String get timerBackgroundHint =>
      'Timer melden sich nur, solange Yumdoor geöffnet ist.';

  @override
  String get searchQuick => 'Schnell';

  @override
  String get searchQuickLabel => 'Schnelle Rezepte, höchstens 30 Minuten';

  @override
  String get searchQuickEmpty => 'Keine schnellen Rezepte gefunden';

  @override
  String get searchQuickEmptyHint =>
      'Es zählen nur Rezepte mit Zeitangabe, zusammen höchstens 30 Minuten.';

  @override
  String get searchQuickRemove => 'Filter „Schnell“ entfernen';

  @override
  String get dietVegan => 'Vegan';

  @override
  String get dietVegetarian => 'Vegetarisch';

  @override
  String get dietNeither => 'Nein';

  @override
  String get searchVeganLabel => 'Nur vegane Rezepte';

  @override
  String get searchVegetarianLabel => 'Nur vegetarische Rezepte, auch vegane';

  @override
  String searchDietUnclear(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count Rezepte sind unklar, weil nicht alle Zutaten eingeordnet sind.',
      one: '1 Rezept ist unklar, weil nicht alle Zutaten eingeordnet sind.',
    );
    return '$_temp0';
  }

  @override
  String get searchDietClassify => 'Einordnen';

  @override
  String get searchDietEmptyHint =>
      'Ein Rezept zählt erst, wenn alle seine Zutaten eingeordnet sind.';

  @override
  String get searchDietNotSaved =>
      'Suchen mit „Vegan“ oder „Vegetarisch“ lassen sich nicht speichern.';

  @override
  String get searchDietOffline =>
      'Offline zählt, was beim letzten Öffnen eingeordnet war.';

  @override
  String get searchAddRating => 'Bewertung';

  @override
  String get searchAddLastCooked => 'Zuletzt gekocht';

  @override
  String get searchAddTimesCooked => 'Gekocht';

  @override
  String get searchRatingTitle => 'Nach Bewertung filtern';

  @override
  String get searchLastCookedTitle => 'Nach letztem Kochen filtern';

  @override
  String get searchTimesTitle => 'Nach Kochhäufigkeit filtern';

  @override
  String get searchHistoryHint => 'Zählt nur deine eigenen Kochprotokolle.';

  @override
  String searchRatingOption(int stars) {
    String _temp0 = intl.Intl.pluralLogic(
      stars,
      locale: localeName,
      other: 'ab $stars Sternen',
      one: 'ab 1 Stern',
    );
    return '$_temp0';
  }

  @override
  String searchRatingFilter(int stars) {
    String _temp0 = intl.Intl.pluralLogic(
      stars,
      locale: localeName,
      other: 'ab $stars Sternen',
      one: 'ab 1 Stern',
    );
    return 'Von dir bewertet: $_temp0';
  }

  @override
  String get searchLastCookedWeeks => 'Nicht seit 2 Wochen';

  @override
  String get searchLastCookedMonth => 'Nicht seit 1 Monat';

  @override
  String get searchLastCookedMonths => 'Nicht seit 3 Monaten';

  @override
  String searchLastCookedFilter(String date) {
    return 'Von dir zuletzt gekocht bis $date';
  }

  @override
  String get searchTimesNever => 'Nie gekocht';

  @override
  String get searchTimesOften => 'Oft gekocht (mind. 5-mal)';

  @override
  String get searchTimesNeverFilter => 'Von dir nie gekocht';

  @override
  String searchTimesMinFilter(int count) {
    return 'Von dir mind. $count-mal gekocht';
  }

  @override
  String get searchOfflineTimesNote =>
      'Offline lässt sich nicht zählen, wie oft du ein Rezept gekocht hast. Gezeigt werden alle schon gekochten.';

  @override
  String get searchOfflineMostCookedNote =>
      'Offline lässt sich nicht nach „am häufigsten gekocht“ sortieren. Zuletzt geöffnete Rezepte stehen oben.';

  @override
  String get cookLogTitle => 'Guten Appetit!';

  @override
  String cookLogSubtitle(String recipe, String servings) {
    return '$recipe · $servings';
  }

  @override
  String get cookLogClose => 'Schließen, ohne zu speichern';

  @override
  String get cookLogRatingQuestion => 'Wie war\'s?';

  @override
  String cookLogRatingStar(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Sterne',
      one: '1 Stern',
    );
    return '$_temp0';
  }

  @override
  String get cookLogComment => 'Kommentar (optional)';

  @override
  String get cookLogVisibility => 'Für alle in diesem Tandoor-Space sichtbar';

  @override
  String get cookLogSave => 'Speichern';

  @override
  String get cookLogSkip => 'Überspringen';

  @override
  String get cookLogSaved => 'Im Kochprotokoll gespeichert';

  @override
  String cookLogFailed(String reason) {
    return 'Nicht gespeichert. $reason';
  }

  @override
  String get recipeCooked => 'Als gekocht markieren';

  @override
  String get searchAddCookable => 'Kochbar';

  @override
  String get searchCookableTitle => 'Nach Vorrat filtern';

  @override
  String get searchCookableHint =>
      'Zählt, was jemand in deinem Haushalt vorrätig hat, und Ersatzzutaten.';

  @override
  String get searchCookableNow => 'Jetzt kochbar';

  @override
  String get searchCookableOneMissing => 'Höchstens 1 Zutat fehlt';

  @override
  String get searchAddBook => 'Buch';

  @override
  String get searchBookTitle => 'Nach Kochbuch filtern';

  @override
  String get searchBookHint =>
      'Mehrere Bücher: Rezepte aus einem davon. Ein Buch mit gespeicherter Suche zählt nur die fest hinzugefügten Rezepte.';

  @override
  String get searchBookEmpty => 'Du hast noch keine Kochbücher.';

  @override
  String searchBookFilter(String book) {
    return 'Buch: $book';
  }

  @override
  String get searchAddCreator => 'Erstellt von';

  @override
  String get searchCreatorTitle => 'Nach Ersteller filtern';

  @override
  String searchCreatorFilter(String name) {
    return 'Erstellt von $name';
  }

  @override
  String get searchOfflineCookableNote =>
      'Offline zählt der Vorrat vom letzten Öffnen eines Rezepts, ohne Ersatzzutaten.';

  @override
  String get searchOfflineBookNote =>
      'Offline ist nicht bekannt, welche Rezepte in einem Buch stehen.';

  @override
  String get searchBookAllChosen => 'Alle deine Bücher sind schon ausgewählt.';

  @override
  String searchSortButton(String sort) {
    String _temp0 = intl.Intl.selectLogic(sort, {
      'relevance': 'passend',
      'name': 'nach Name',
      'lastCooked': 'zuletzt gekocht',
      'mostCooked': 'am häufigsten gekocht',
      'rating': 'nach Bewertung',
      'newest': 'neueste zuerst',
      'recentlyViewed': 'zuletzt angesehen',
      'random': 'zufällig',
      'other': 'passend',
    });
    return 'Sortiert: $_temp0';
  }

  @override
  String get searchSortTitle => 'Sortieren';

  @override
  String get searchSortHint =>
      'Zuletzt gekocht, Am häufigsten gekocht, Bewertung und Zuletzt angesehen zählen nur deine eigenen Kochprotokolle und Aufrufe.';

  @override
  String searchSortOption(String sort) {
    String _temp0 = intl.Intl.selectLogic(sort, {
      'relevance': 'Passend zur Suche',
      'name': 'Name (A–Z)',
      'lastCooked': 'Zuletzt gekocht',
      'mostCooked': 'Am häufigsten gekocht',
      'rating': 'Beste Bewertung',
      'newest': 'Neueste zuerst',
      'recentlyViewed': 'Zuletzt angesehen',
      'random': 'Zufällig',
      'other': 'Passend zur Suche',
    });
    return '$_temp0';
  }

  @override
  String get searchSavedSave => 'Suche speichern';

  @override
  String get searchSavedSaveHint =>
      'Text und Filter werden unter diesem Namen in Tandoor gespeichert.';

  @override
  String get searchSavedName => 'Name';

  @override
  String get searchSavedNameEmpty => 'Gib einen Namen ein.';

  @override
  String get searchSavedConfirm => 'Speichern';

  @override
  String searchSavedSaved(String name) {
    return '„$name“ gespeichert';
  }

  @override
  String searchSavedFailed(String reason) {
    return 'Das hat nicht geklappt. $reason';
  }

  @override
  String get searchSavedManage => 'Verwalten';

  @override
  String get searchSavedManageTitle => 'Gespeicherte Suchen';

  @override
  String get searchSavedManageHint =>
      'Umbenennen und löschen kannst du deine eigenen; geteilte nur verwenden.';

  @override
  String get searchSavedNew => 'Neue Suche';

  @override
  String get searchSavedTerm => 'Suchbegriff (optional)';

  @override
  String get searchSavedNoCriterion =>
      'Gib einen Suchbegriff ein oder wähle einen Filter.';

  @override
  String get searchSavedDropped =>
      'Ein Teil deiner Suche fehlt hier, weil Tandoor ihn nicht speichern kann, zum Beispiel „Schnell“, „Vegan“ und „Vegetarisch“.';

  @override
  String searchSavedPreview(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Rezepte ansehen',
      one: '1 Rezept ansehen',
      zero: 'Keine Rezepte gefunden',
    );
    return '$_temp0';
  }

  @override
  String get searchSavedCounting => 'Rezepte werden gezählt …';

  @override
  String get searchSavedCountFailed => 'Rezepte konnten nicht gezählt werden';

  @override
  String get searchSavedPreviewTitle => 'Gefundene Rezepte';

  @override
  String get searchSavedNone => 'Du hast noch keine Suche gespeichert.';

  @override
  String get searchSavedShared => 'Mit dir geteilt';

  @override
  String get searchSavedRenameTitle => 'Suche umbenennen';

  @override
  String searchSavedRenameLabel(String name) {
    return '$name umbenennen';
  }

  @override
  String searchSavedDeleteLabel(String name) {
    return '$name löschen';
  }

  @override
  String searchSavedDeleteTitle(String name) {
    return '„$name“ löschen?';
  }

  @override
  String get searchSavedDeleteText =>
      'Die Suche wird auch in Tandoor gelöscht, für alle, mit denen sie geteilt ist. Ein Kochbuch mit dieser Suche zeigt danach nur noch seine fest hinzugefügten Rezepte. Rezepte bleiben erhalten.';

  @override
  String get searchSavedDelete => 'Löschen';

  @override
  String searchSavedFilter(String name) {
    return 'Gespeichert: $name';
  }

  @override
  String get searchOfflineSavedNote =>
      'Offline lässt sich diese gespeicherte Suche nicht anwenden.';

  @override
  String get searchSavedNameTaken =>
      'Eine gespeicherte Suche mit diesem Namen gibt es schon.';

  @override
  String get searchSavedNameConflict =>
      'Nicht gespeichert. In Tandoor gibt es den Namen vielleicht schon – versuch einen anderen.';

  @override
  String searchPickTitle(String day) {
    return 'Rezept für $day';
  }

  @override
  String get addRecipe => 'Rezept hinzufügen';

  @override
  String get newRecipeCreate => 'Neu erstellen';

  @override
  String get newRecipeImportUrl => 'Aus URL importieren';

  @override
  String get newRecipeImport => 'Aus JSON-LD importieren';

  @override
  String get importTitle => 'Rezept importieren';

  @override
  String get importIntro =>
      'Füge das JSON-LD eines Rezepts ein (schema.org „Recipe“). Danach kannst du alles prüfen und ändern, gespeichert wird erst im Editor. Ein Foto wird nicht übernommen.';

  @override
  String get importUrlTitle => 'Aus URL importieren';

  @override
  String get importUrlIntro =>
      'Füge die Adresse der Rezeptseite ein. Danach kannst du alles prüfen und ändern, gespeichert wird erst im Editor.';

  @override
  String get importUrlLabel => 'URL';

  @override
  String get importUrlHint => 'https://…';

  @override
  String get importUrlClear => 'URL löschen';

  @override
  String get importUrlLoading => 'Tandoor liest die Seite …';

  @override
  String get importUrlInvalid =>
      'Das ist keine Webadresse. Sie beginnt mit http:// oder https://.';

  @override
  String get importUrlUnsupported =>
      'YouTube-Links und geteilte Tandoor-Rezepte kann Yumdoor nicht importieren.';

  @override
  String get importUrlUnreachable =>
      'Tandoor konnte die Seite nicht laden. Prüfe die Adresse. Manche Seiten lassen das Auslesen auch nicht zu.';

  @override
  String get importUrlNoRecipe =>
      'Auf dieser Seite wurde kein Rezept gefunden.';

  @override
  String get importUrlServerError =>
      'Tandoor konnte die Seite nicht verarbeiten. Vielleicht antwortet sie zu langsam.';

  @override
  String get importDuplicateTitle => 'Rezept schon vorhanden';

  @override
  String importDuplicateBody(String name) {
    return '„$name“ gibt es bereits.';
  }

  @override
  String get importDuplicateOpen => 'Vorhandenes öffnen';

  @override
  String get importDuplicateAnyway => 'Trotzdem importieren';

  @override
  String reviewCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Angaben bitte prüfen',
      one: '1 Angabe bitte prüfen',
    );
    return '$_temp0';
  }

  @override
  String get reviewNoIngredients => 'Keine Zutaten gefunden.';

  @override
  String get reviewNoInstructions => 'Keine Zubereitung gefunden.';

  @override
  String get reviewDone => 'Als geprüft markieren';

  @override
  String get reviewNoFood => 'Zutat nicht erkannt';

  @override
  String get reviewAmount => 'Menge prüfen';

  @override
  String get reviewNewFood => 'Neue Zutat, wird beim Speichern angelegt';

  @override
  String get reviewNewUnit => 'Neue Einheit, wird beim Speichern angelegt';

  @override
  String get editorImageImported => 'Wird beim Speichern geladen';

  @override
  String get importFieldLabel => 'JSON-LD';

  @override
  String get importFieldHint => 'Hier einfügen';

  @override
  String get importAction => 'Importieren';

  @override
  String get importing => 'Importiert …';

  @override
  String get importInvalidJson =>
      'Das ist kein gültiges JSON. Kopiere den ganzen Text, von der ersten bis zur letzten Klammer.';

  @override
  String get importNoRecipe =>
      'In diesem JSON steckt kein Rezept (schema.org „Recipe“).';

  @override
  String importFailed(String reason) {
    return 'Nicht importiert. $reason';
  }

  @override
  String get importReplaceTitle => 'Entwurf ersetzen?';

  @override
  String get importReplaceBody =>
      'Du hast noch einen ungespeicherten Entwurf für ein neues Rezept. Der Import ersetzt ihn.';

  @override
  String get importReplace => 'Ersetzen';

  @override
  String get editorCancel => 'Abbrechen';

  @override
  String get editorSave => 'Speichern';

  @override
  String get editorSaving => 'Wird gespeichert …';

  @override
  String get editorTitleEdit => 'Bearbeiten';

  @override
  String get editorTitleNew => 'Neues Rezept';

  @override
  String get editorTabGeneral => 'Allgemein';

  @override
  String get editorTabIngredients => 'Zutaten';

  @override
  String get editorTabSteps => 'Schritte';

  @override
  String get editorTabIngredientsSteps => 'Zutaten & Schritte';

  @override
  String get editorShortcuts =>
      'Tastenkürzel: Strg/Cmd+S speichert, Esc bricht ab, Alt+1 bis Alt+3 wechseln den Tab, Alt+Pfeil hoch/runter verschiebt einen Schritt, Enter fügt eine Zutat hinzu.';

  @override
  String get stepsEmpty => 'Noch keine Schritte. Füge unten den ersten hinzu.';

  @override
  String get stepAdd => 'Schritt hinzufügen';

  @override
  String get stepEmptyPreview => 'Noch kein Text';

  @override
  String stepExpand(int number) {
    return 'Schritt $number aufklappen';
  }

  @override
  String stepCollapse(int number) {
    return 'Schritt $number zuklappen';
  }

  @override
  String stepDragHandle(int number) {
    return 'Schritt $number verschieben';
  }

  @override
  String stepActions(int number) {
    return 'Aktionen für Schritt $number';
  }

  @override
  String get stepMoveUp => 'Nach oben';

  @override
  String get stepMoveDown => 'Nach unten';

  @override
  String get stepDelete => 'Schritt löschen';

  @override
  String stepDeleteTitle(int number) {
    return 'Schritt $number löschen?';
  }

  @override
  String stepDeleteBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Der Text und die $count Zutaten dieses Schritts werden gelöscht.',
      one: 'Der Text und die Zutat dieses Schritts werden gelöscht.',
      zero: 'Der Text dieses Schritts wird gelöscht.',
    );
    return '$_temp0';
  }

  @override
  String get stepInstruction => 'Anleitung';

  @override
  String get stepName => 'Überschrift (optional)';

  @override
  String get stepIngredients => 'Zutaten in diesem Schritt';

  @override
  String get stepAddIngredient => 'Zutat';

  @override
  String stepAddIngredientTooltip(int number) {
    return 'Zutat zu Schritt $number hinzufügen';
  }

  @override
  String stepRemoveIngredient(String name) {
    return '$name aus diesem Schritt entfernen';
  }

  @override
  String stepMoveIngredient(String name) {
    return '$name in einen anderen Schritt verschieben';
  }

  @override
  String stepMoveIngredientTo(int number) {
    return 'Nach Schritt $number';
  }

  @override
  String get stepDuration => 'Dauer';

  @override
  String get stepDurationUnit => 'Min';

  @override
  String get stepDurationHelp => 'wird als Timer angeboten';

  @override
  String stepTemplateWarning(int number) {
    return 'Der Text von Schritt $number verweist auf Zutaten nach ihrer Position (ingredients[0]). Prüfe, ob er noch passt.';
  }

  @override
  String get editorName => 'Name';

  @override
  String get editorDescription => 'Beschreibung';

  @override
  String get formattingHelp => 'Hilfe zur Formatierung';

  @override
  String get formattingHelpTitle => 'Text hervorheben';

  @override
  String get formattingHelpIntro => 'Setze Sternchen um ein Wort:';

  @override
  String get formattingHelpWord => 'Wort';

  @override
  String get formattingHelpBecomes => 'wird';

  @override
  String get formattingHelpBold => 'fett';

  @override
  String get formattingHelpItalic => 'kursiv';

  @override
  String get editorServings => 'Portionen';

  @override
  String get editorServingsText => 'Bezeichnung';

  @override
  String get editorServingsTextHint => 'z. B. Stück';

  @override
  String get editorWorkingTime => 'Arbeitszeit (Min.)';

  @override
  String get editorWaitingTime => 'Wartezeit (Min.)';

  @override
  String get editorKeywords => 'Stichwörter';

  @override
  String get editorAddKeyword => 'Stichwort';

  @override
  String get editorAddKeywordTooltip => 'Stichwort hinzufügen';

  @override
  String editorRemoveKeyword(String keyword) {
    return '$keyword entfernen';
  }

  @override
  String get editorSource => 'Quelle';

  @override
  String get editorSourceHint => 'https://…';

  @override
  String get editorNameMissing => 'Gib dem Rezept einen Namen.';

  @override
  String editorTooLong(int max) {
    return 'Höchstens $max Zeichen.';
  }

  @override
  String get editorServingsTooSmall => 'Mindestens 1.';

  @override
  String get editorProblems => 'Bitte prüf die markierten Felder.';

  @override
  String editorSaveFailed(String reason) {
    return 'Nicht gespeichert. $reason';
  }

  @override
  String get editorForbidden =>
      'Nicht gespeichert: Du darfst dieses Rezept nicht ändern. Deine Änderungen sind noch da.';

  @override
  String get editorRecipeGone => 'Dieses Rezept gibt es nicht mehr.';

  @override
  String get editorSaved => 'Rezept gespeichert';

  @override
  String get editorDiscardTitle => 'Änderungen verwerfen?';

  @override
  String get editorDiscardBody =>
      'Deine Änderungen an diesem Rezept sind noch nicht gespeichert.';

  @override
  String get editorDiscardKeepEditing => 'Weiter bearbeiten';

  @override
  String get editorDiscard => 'Verwerfen';

  @override
  String get editorDraftTitle => 'Ungespeicherter Entwurf';

  @override
  String editorDraftBody(String date, String time) {
    return 'Du hast hier am $date um $time Änderungen gemacht, die nicht gespeichert sind.';
  }

  @override
  String get editorDraftStale =>
      'Das Rezept wurde danach auf dem Server geändert. Speicherst du den Entwurf, überschreibt er diese Änderungen.';

  @override
  String get editorDraftRestore => 'Entwurf wiederherstellen';

  @override
  String get editorDraftDiscard => 'Verwerfen';

  @override
  String get keywordPickerTitle => 'Stichwort hinzufügen';

  @override
  String get keywordPickerHint => 'Stichwort suchen oder anlegen';

  @override
  String get foodPickerTitle => 'Zutat wählen';

  @override
  String get foodPickerHint => 'Zutat suchen oder anlegen';

  @override
  String get unitPickerTitle => 'Einheit wählen';

  @override
  String get foodPickerSearchHint => 'Zutat suchen';

  @override
  String get unitPickerSearchHint => 'Einheit suchen';

  @override
  String get unitPickerHint => 'Einheit suchen oder anlegen';

  @override
  String ingredientsBaseServings(String servings) {
    return 'Mengen für $servings (Grundrezept)';
  }

  @override
  String get ingredientsEmpty =>
      'Noch keine Zutaten. Gib unten eine Zeile ein, z. B. „200 g Karotten“.';

  @override
  String get ingredientEntryLabel => 'Zutat hinzufügen';

  @override
  String get ingredientEntryHint => 'z. B. 200 g Karotten, geschält';

  @override
  String get ingredientEntryAdd => 'Hinzufügen';

  @override
  String ingredientEntryAdded(String ingredient) {
    return '$ingredient hinzugefügt';
  }

  @override
  String ingredientEntryUnparsed(String line) {
    return '„$line“ nicht erkannt und als Notiz übernommen. Tipp die Zeile an, um eine Zutat zu wählen.';
  }

  @override
  String ingredientEntryFailed(String reason) {
    return 'Nicht hinzugefügt. $reason';
  }

  @override
  String get ingredientEntryNoFood =>
      'Hier fehlt die Zutat, z. B. „200 g Mehl“.';

  @override
  String ingredientEntryLineFailed(String line, String reason) {
    return '„$line“ nicht hinzugefügt. $reason';
  }

  @override
  String ingredientEntryRetry(String line) {
    return '„$line“ erneut versuchen';
  }

  @override
  String ingredientEntryDiscard(String line) {
    return '„$line“ verwerfen';
  }

  @override
  String get ingredientEntryDone => 'Fertig';

  @override
  String get ingredientAddHeader => 'Abschnitt hinzufügen';

  @override
  String get ingredientHeaderTitle => 'Abschnitt';

  @override
  String get ingredientHeaderLabel => 'Überschrift';

  @override
  String get ingredientHeaderHint => 'z. B. Für den Teig';

  @override
  String get ingredientEditTitle => 'Zutat bearbeiten';

  @override
  String get ingredientAmount => 'Menge';

  @override
  String get ingredientAmountInvalid => 'Eine Zahl wie 1,5 oder ½.';

  @override
  String get ingredientUnit => 'Einheit';

  @override
  String get ingredientNoUnit => 'Keine';

  @override
  String get ingredientRemoveUnit => 'Einheit entfernen';

  @override
  String get ingredientFood => 'Zutat';

  @override
  String get ingredientNote => 'Notiz';

  @override
  String get ingredientNoAmount => 'Ohne Menge';

  @override
  String get ingredientApply => 'Übernehmen';

  @override
  String ingredientActions(String name) {
    return 'Aktionen für $name';
  }

  @override
  String get ingredientEdit => 'Bearbeiten';

  @override
  String get ingredientMoveUp => 'Nach oben';

  @override
  String get ingredientMoveDown => 'Nach unten';

  @override
  String get ingredientDelete => 'Löschen';

  @override
  String get ingredientUnnamed => 'Ohne Zutat';

  @override
  String pickerCreate(String name) {
    return '„$name“ anlegen';
  }

  @override
  String pickerCreateFailed(String reason) {
    return 'Nicht angelegt. $reason';
  }

  @override
  String get editorImage => 'Bilder';

  @override
  String get pictureTitle => 'Titelbild';

  @override
  String get pictureAdd => 'Bild hinzufügen';

  @override
  String get picturesPick => 'Bilder auswählen';

  @override
  String get pictureMakeTitle => 'Als Titelbild verwenden';

  @override
  String get pictureLeft => 'Nach links';

  @override
  String get pictureRight => 'Nach rechts';

  @override
  String get pictureRemove => 'Bild entfernen';

  @override
  String get pictureRemoved => 'Bild entfernt';

  @override
  String get pictureUndo => 'Rückgängig';

  @override
  String picturePosition(int number, int count) {
    return 'Bild $number von $count';
  }

  @override
  String pictureNotSaved(int number, String reason) {
    return 'Bild $number: $reason';
  }

  @override
  String get picturesPending =>
      'Änderungen an den Bildern gelten erst nach dem Speichern.';

  @override
  String get pictureReading => 'Bild wird vorbereitet';

  @override
  String get picturesIncomplete =>
      'Rezept gespeichert, aber nicht alle Änderungen an den Bildern.';

  @override
  String get pictureOpen => 'Bild vergrößern';

  @override
  String get pictureClose => 'Schließen';

  @override
  String get picturePrevious => 'Vorheriges Bild';

  @override
  String get pictureNext => 'Nächstes Bild';

  @override
  String get editorImageTakePhoto => 'Foto aufnehmen';

  @override
  String get editorImagePick => 'Bild auswählen';

  @override
  String get editorImageDrop => 'Du kannst Bilder auch hierher ziehen.';

  @override
  String get editorImageDropRelease => 'Loslassen, um die Bilder hinzuzufügen';

  @override
  String get editorImageNotAnImage =>
      'Das ist kein Bild. Es gehen JPEG, PNG, WebP und GIF.';

  @override
  String editorImageTooLarge(int megabytes) {
    return 'Das Bild ist größer als $megabytes MB.';
  }

  @override
  String get editorImageUnreadable => 'Die Datei ließ sich nicht lesen.';

  @override
  String get editorImageServerTooLarge =>
      'Der Server nimmt so große Bilder nicht an.';

  @override
  String get editorImageInterrupted =>
      'Die Verbindung brach beim Hochladen ab. Vielleicht ist das Bild zu groß für den Server.';

  @override
  String get editorDelete => 'Rezept löschen';

  @override
  String get editorDeleteTitle => 'Rezept löschen?';

  @override
  String editorDeleteBody(String name) {
    return '„$name“ wird endgültig gelöscht. Dazu gehören auch die Einträge im Kochprotokoll, im Essensplan, in Büchern und in Einkaufslisten. Das lässt sich nicht rückgängig machen.';
  }

  @override
  String get editorDeleteKeep => 'Behalten';

  @override
  String get editorDeleteConfirm => 'Endgültig löschen';

  @override
  String get editorDeleted => 'Rezept gelöscht';

  @override
  String editorDeleteFailed(String reason) {
    return 'Nicht gelöscht. $reason';
  }

  @override
  String get editorDeleteForbidden =>
      'Nicht gelöscht: Du darfst dieses Rezept nicht löschen.';

  @override
  String get editorDeleteInUse =>
      'Nicht gelöscht: Vielleicht wird das Rezept in einem anderen Rezept als Schritt verwendet. Dann lässt Tandoor das Löschen nicht zu.';

  @override
  String get navSearch => 'Suchen';

  @override
  String get navPlan => 'Planer';

  @override
  String get navShopping => 'Einkauf';

  @override
  String get navPlanTitle => 'Wochenplan';

  @override
  String get navShoppingTitle => 'Einkaufsliste';

  @override
  String get navBooks => 'Bücher';

  @override
  String get navBooksTitle => 'Kochbücher';

  @override
  String booksSummary(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString Bücher',
      one: '1 Buch',
    );
    return '$_temp0';
  }

  @override
  String booksSummaryShared(int count, int shared) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);
    final intl.NumberFormat sharedNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String sharedString = sharedNumberFormat.format(shared);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString Bücher',
      one: '1 Buch',
    );
    return '$_temp0 · $sharedString mit dir geteilt';
  }

  @override
  String get bookOwn => 'von dir';

  @override
  String bookSharedBy(String name) {
    return 'geteilt von $name';
  }

  @override
  String get bookSharedMark => 'geteilt';

  @override
  String get bookDynamicMark => 'Dynamisches Buch';

  @override
  String bookRecipeCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString Rezepte',
      one: '1 Rezept',
    );
    return '$_temp0';
  }

  @override
  String get booksEmptyTitle => 'Noch keine Kochbücher';

  @override
  String get booksEmptyHint =>
      'Mit \"Neues Buch\" legst du dein erstes Kochbuch an.';

  @override
  String get bookEmptyTitle => 'Noch keine Rezepte in diesem Buch';

  @override
  String get bookEmptyHint =>
      'Rezepte, die zu diesem Buch hinzugefügt werden, erscheinen hier.';

  @override
  String get bookAddRecipe => 'Rezept hinzufügen';

  @override
  String get bookAddHint => 'Rezept suchen…';

  @override
  String bookRemovedFrom(String book) {
    return 'Aus $book entfernt';
  }

  @override
  String bookRemovedStillFound(String book) {
    return 'Aus $book entfernt, gehört über die gespeicherte Suche aber weiter dazu';
  }

  @override
  String get bookAddDynamic => 'Über die gespeicherte Suche im Buch';

  @override
  String get bookSearchLabel => 'Im Buch suchen';

  @override
  String get bookSearchHint => 'Im Buch suchen…';

  @override
  String bookSearchCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Treffer',
      one: '1 Treffer',
    );
    return '$_temp0';
  }

  @override
  String get bookSearchReset => 'Zurücksetzen';

  @override
  String get bookSearchEmpty => 'Nichts Passendes in diesem Buch';

  @override
  String get webLoading => 'Deine Lieblingsrezepte werden geladen …';

  @override
  String get webLoadingSlow => 'Das Laden dauert länger als sonst.';

  @override
  String get webLoadingFailed =>
      'Yumdoor konnte nicht geladen werden. Prüfe deine Verbindung und versuch es nochmal.';

  @override
  String bookDetails(String count, String owner) {
    return '$count • $owner';
  }

  @override
  String get bookNotFound => 'Dieses Buch gibt es nicht.';

  @override
  String get navHome => 'Start';

  @override
  String get homeGreetingMorning => 'Guten Morgen';

  @override
  String get homeGreetingDay => 'Guten Tag';

  @override
  String get homeGreetingEvening => 'Guten Abend';

  @override
  String homeDate(String weekday, String date) {
    return '$weekday, $date';
  }

  @override
  String homeToday(String meal) {
    return 'Heute · $meal';
  }

  @override
  String get homeAllAtHome => 'alle Zutaten zu Hause';

  @override
  String homeMissing(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Zutaten fehlen',
      one: '1 Zutat fehlt',
    );
    return '$_temp0';
  }

  @override
  String get homeViewRecipe => 'Rezept ansehen';

  @override
  String get homeStartCooking => 'Kochen starten';

  @override
  String get homeAlsoToday => 'Außerdem heute';

  @override
  String get homeNothingPlanned => 'Für heute ist nichts geplant.';

  @override
  String get planWeekPrevious => 'Vorherige Woche';

  @override
  String get planWeekNext => 'Nächste Woche';

  @override
  String get planThisWeek => 'Diese Woche';

  @override
  String get planBackToThisWeek => 'Zu dieser Woche';

  @override
  String get planAddRecipe => 'Rezept planen';

  @override
  String get planEmptyWeek => 'In dieser Woche ist noch nichts geplant.';

  @override
  String planRange(String from, String to) {
    return '$from – $to';
  }

  @override
  String planMealLine(String meal, String servings) {
    return '$meal · $servings Port.';
  }

  @override
  String planDayLabel(String weekday, String date) {
    return '$weekday, $date';
  }

  @override
  String planToday(String day) {
    return 'Heute, $day';
  }

  @override
  String get planSharedWithHousehold => 'Geteilt mit deinem Haushalt';

  @override
  String get planFilterAll => 'Alle';

  @override
  String get planFilterMine => 'Nur meine';

  @override
  String planPlannedBy(String name) {
    return 'Geplant von $name';
  }

  @override
  String get planPlannedByOther => 'Von jemand anderem geplant';

  @override
  String get planSheetTitle => 'Einplanen';

  @override
  String get planSheetDay => 'Tag';

  @override
  String get planSheetMealType => 'Mahlzeit';

  @override
  String get planSheetServings => 'Portionen';

  @override
  String planSheetDayHasPlans(String day) {
    return '$day, schon etwas geplant';
  }

  @override
  String get planSheetAddMissing => 'Fehlendes auf die Einkaufsliste';

  @override
  String planSheetMissing(int missing, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      missing,
      locale: localeName,
      other: '$missing von $total Zutaten kommen auf die Liste',
      one: '1 von $total Zutaten kommt auf die Liste',
    );
    return '$_temp0';
  }

  @override
  String get planSheetNothingMissing =>
      'Alle Zutaten habt ihr normalerweise zuhause.';

  @override
  String get planSheetNoIngredients =>
      'Das Rezept hat keine Zutaten für die Einkaufsliste.';

  @override
  String get planSheetIngredientsFailed =>
      'Die Zutaten konnten nicht geladen werden.';

  @override
  String get planSheetMealTypeHint => 'z. B. Dessert';

  @override
  String get mealBreakfast => 'Frühstück';

  @override
  String get mealLunch => 'Mittag';

  @override
  String get mealDinner => 'Abend';

  @override
  String get mealSnack => 'Snack';

  @override
  String get mealTypeNew => 'Neu';

  @override
  String get mealTypeNewTooltip => 'Neue Mahlzeit hinzufügen';

  @override
  String get mealTypeNewTitle => 'Neue Mahlzeit';

  @override
  String get mealTypeNewName => 'Name';

  @override
  String get mealTypeNewAdd => 'Hinzufügen';

  @override
  String get mealTypeNewEmpty => 'Gib einen Namen ein.';

  @override
  String get mealTypeNewExists => 'Diese Mahlzeit gibt es schon.';

  @override
  String planSheetMealTypeCreateFailed(String reason) {
    return 'Die Mahlzeit wurde nicht angelegt. $reason';
  }

  @override
  String planSheetSubmit(String day) {
    return 'Für $day einplanen';
  }

  @override
  String get planSheetSubmitToday => 'Für heute einplanen';

  @override
  String planSheetSaveFailed(String reason) {
    return 'Nicht eingeplant. $reason';
  }

  @override
  String planSaved(String day) {
    return 'Für $day eingeplant.';
  }

  @override
  String planSavedWithShopping(String day) {
    return 'Für $day eingeplant, Fehlendes steht auf der Einkaufsliste.';
  }

  @override
  String planSavedShoppingFailed(String day, String reason) {
    return 'Für $day eingeplant, aber nicht auf die Einkaufsliste gesetzt. $reason';
  }

  @override
  String get planSavedOpen => 'Zum Plan';

  @override
  String planMealMenu(String name) {
    return 'Optionen für $name';
  }

  @override
  String get planEdit => 'Bearbeiten';

  @override
  String get planMove => 'Verschieben';

  @override
  String get planDelete => 'Löschen';

  @override
  String get planDropHere => 'Hier ablegen';

  @override
  String planMoved(String day) {
    return 'Auf $day verschoben.';
  }

  @override
  String planMoveFailed(String reason) {
    return 'Nicht verschoben. $reason';
  }

  @override
  String get planMoveTitle => 'Mahlzeit verschieben';

  @override
  String planMoveSubmit(String day) {
    return 'Auf $day verschieben';
  }

  @override
  String get planEditTitle => 'Mahlzeit bearbeiten';

  @override
  String get planEditSave => 'Speichern';

  @override
  String get planEditShoppingNote =>
      'Steht auf der Einkaufsliste. Änderst du die Portionen, passen sich die Mengen dort an.';

  @override
  String get planEditSaved => 'Gespeichert.';

  @override
  String planEditFailed(String reason) {
    return 'Nicht gespeichert. $reason';
  }

  @override
  String get planDeleteTitle => 'Mahlzeit löschen?';

  @override
  String planDeleteBody(String name) {
    return '„$name“ wird für alle im Haushalt aus dem Plan gelöscht.';
  }

  @override
  String planDeleteBodyShopping(String name) {
    return '„$name“ wird für alle im Haushalt aus dem Plan gelöscht, und seine Zutaten verschwinden von der Einkaufsliste.';
  }

  @override
  String get planDeleteKeep => 'Behalten';

  @override
  String get planDeleted => 'Aus dem Plan gelöscht.';

  @override
  String planDeleteFailed(String reason) {
    return 'Nicht gelöscht. $reason';
  }

  @override
  String planServingsCustom(String servings, String unit) {
    return '$servings $unit';
  }

  @override
  String get planWeekShoppingTitle => 'Einkauf für die Woche';

  @override
  String planWeekShoppingCount(int needed, int onHand) {
    final intl.NumberFormat neededNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String neededString = neededNumberFormat.format(needed);
    final intl.NumberFormat onHandNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String onHandString = onHandNumberFormat.format(onHand);

    String _temp0 = intl.Intl.pluralLogic(
      needed,
      locale: localeName,
      other: '$neededString Zutaten',
      one: '1 Zutat',
    );
    return '$_temp0 · $onHandString normalerweise zuhause';
  }

  @override
  String get planWeekShoppingCounting => 'Zutaten werden gezählt …';

  @override
  String get planWeekShoppingCountFailed =>
      'Die Zutaten konnten nicht gezählt werden.';

  @override
  String get planWeekShoppingDone =>
      'Alles für diese Woche steht schon auf der Liste.';

  @override
  String get planWeekShoppingAdd => 'Alles auf die Liste';

  @override
  String get planWeekShoppingOpen => 'Zur Liste';

  @override
  String planWeekShoppingProgress(int done, int total) {
    return 'Mahlzeit $done von $total …';
  }

  @override
  String planWeekShoppingFailed(String meals) {
    return 'Nicht auf die Liste gekommen: $meals. Die anderen stehen drauf.';
  }

  @override
  String shoppingShared(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Geteilt mit deinem Haushalt · $countString offen';
  }

  @override
  String shoppingSupermarket(String name) {
    return 'Supermarkt: $name';
  }

  @override
  String get shoppingSupermarketNone => 'Supermarkt wählen';

  @override
  String get shoppingSupermarketTitle => 'Supermarkt';

  @override
  String get shoppingSupermarketHint =>
      'Die Abteilungen kommen in der Reihenfolge dieses Ladens. Gilt nur auf diesem Gerät.';

  @override
  String get shoppingSupermarketByName => 'Keiner (Abteilungen nach Name)';

  @override
  String get shoppingUncategorized => 'Sonstiges';

  @override
  String shoppingAddedBy(String names) {
    return 'von $names hinzugefügt';
  }

  @override
  String get shoppingAddedByMe => 'dir';

  @override
  String shoppingNamesAnd(String first, String last) {
    return '$first und $last';
  }

  @override
  String shoppingAmountMore(String amount) {
    return '$amount +';
  }

  @override
  String get shoppingUnsent => 'Noch nicht gesendet';

  @override
  String get shoppingUnsentHint =>
      'Dieser Artikel ist noch nicht in Tandoor. Er wird gesendet, sobald du wieder verbunden bist.';

  @override
  String shoppingKept(String name) {
    return '$name ist notiert und wird gesendet, sobald du wieder verbunden bist.';
  }

  @override
  String shoppingUnsentGone(String name) {
    return '$name ist inzwischen gesendet. Du findest es in der Liste.';
  }

  @override
  String shoppingUnsentRefused(String reason) {
    return 'Nicht gesendet. $reason';
  }

  @override
  String get shoppingUnsentUnparsed =>
      'Das habe ich nicht verstanden. Versuch es mit Menge und Artikel, etwa „2 Zitronen“.';

  @override
  String get shoppingOfflineDisabled =>
      'Offline kannst du Artikel nur hinzufügen und abhaken. Alles andere geht wieder, sobald du verbunden bist.';

  @override
  String shoppingDone(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Erledigt · $countString';
  }

  @override
  String get shoppingEmpty => 'Die Einkaufsliste ist leer.';

  @override
  String get shoppingEmptyHint =>
      'Zutaten kommen vom Rezept oder aus dem Wochenplan auf die Liste.';

  @override
  String get shoppingAllDone => 'Alles erledigt.';

  @override
  String shoppingChecked(String name) {
    return '$name abgehakt';
  }

  @override
  String shoppingUnchecked(String name) {
    return '$name wieder auf der Liste';
  }

  @override
  String get shoppingUndo => 'Rückgängig';

  @override
  String get shoppingSyncing => 'wird synchronisiert';

  @override
  String shoppingPending(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Änderungen noch nicht gesendet',
      one: '1 Änderung noch nicht gesendet',
    );
    return '$_temp0';
  }

  @override
  String shoppingCheckFailed(String name, String reason) {
    return '$name nicht abgehakt. $reason';
  }

  @override
  String shoppingUncheckFailed(String name, String reason) {
    return '$name nicht wieder auf die Liste gesetzt. $reason';
  }

  @override
  String shoppingRefreshFailed(String reason) {
    return 'Nicht aktualisiert. $reason';
  }

  @override
  String shoppingTruncated(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Tandoor schickt höchstens $countString Einträge. Die neuesten fehlen hier vielleicht.';
  }

  @override
  String get shoppingAddLabel => 'Artikel hinzufügen';

  @override
  String get shoppingAddButton => 'Hinzufügen';

  @override
  String get shoppingAddHint => 'z. B. 500 g Mehl, Nr. 405';

  @override
  String shoppingAdded(String name) {
    return '$name auf die Liste gesetzt';
  }

  @override
  String shoppingAddFailed(String name, String reason) {
    return '„$name“ nicht hinzugefügt. $reason';
  }

  @override
  String shoppingAddUnparsed(String text) {
    return '„$text“ habe ich nicht verstanden. Versuch es mit Menge und Artikel, etwa „2 Zitronen“.';
  }

  @override
  String shoppingActions(String name) {
    return 'Mehr zu $name';
  }

  @override
  String get shoppingShowSources => 'Herkunft der Artikel';

  @override
  String get staplesTitle => 'Normalerweise zuhause';

  @override
  String get staplesInfoLabel => 'Erklärung';

  @override
  String get staplesInfo =>
      'Diese Dinge habt ihr normalerweise zuhause. Bei Rezepten werden sie nicht automatisch eingekauft.';

  @override
  String get staplesSearch => 'Suchen oder hinzufügen';

  @override
  String get staplesAddHeading => 'Hinzufügen';

  @override
  String staplesCreate(String name) {
    return '„$name“ neu anlegen';
  }

  @override
  String staplesAdd(String name) {
    return '$name zu „Normalerweise zuhause“ hinzufügen';
  }

  @override
  String staplesRemove(String name) {
    return '$name aus „Normalerweise zuhause“ entfernen';
  }

  @override
  String staplesBuy(String name) {
    return '$name auf die Einkaufsliste setzen';
  }

  @override
  String staplesOnList(String name) {
    return '$name steht schon auf der Einkaufsliste';
  }

  @override
  String get staplesAdded => 'Zu „Normalerweise zuhause“ hinzugefügt';

  @override
  String staplesRemoved(String name) {
    return '$name aus „Normalerweise zuhause“ entfernt';
  }

  @override
  String staplesFailed(String name, String reason) {
    return '„$name“ nicht geändert. $reason';
  }

  @override
  String get staplesEmpty =>
      'Hier steht noch nichts. Was davon habt ihr normalerweise zuhause?';

  @override
  String get staplesBasics => 'Salz, Pfeffer, Öl, Mehl, Zucker';

  @override
  String staplesAddSelected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Lebensmittel hinzufügen',
      one: '1 Lebensmittel hinzufügen',
      zero: 'Hinzufügen',
    );
    return '$_temp0';
  }

  @override
  String get staplesNoneFound => 'Nichts gefunden.';

  @override
  String get shoppingDelete => 'Löschen';

  @override
  String get shoppingEdit => 'Artikel bearbeiten';

  @override
  String get shoppingEditName => 'Artikel';

  @override
  String get shoppingItemPickerTitle => 'Artikel wählen';

  @override
  String get shoppingItemPickerHint => 'Artikel suchen oder benennen';

  @override
  String shoppingItemPickerUse(String name) {
    return '„$name“ verwenden';
  }

  @override
  String get shoppingEditAdd => 'Hinzufügen';

  @override
  String shoppingEditAddFailed(String reason) {
    return 'Nicht hinzugefügt. $reason';
  }

  @override
  String get shoppingEditInfo =>
      'Änderungen gelten für den ganzen Haushalt. Die Kategorie gehört zum Artikel: Sie gilt für alle in diesem Tandoor-Space, auf jeder Liste und auch künftig. Neue Artikel werden in Tandoor als Zutat angelegt. Rezepte bleiben unverändert.';

  @override
  String shoppingNoteTooLong(int max) {
    return 'Die Notiz darf höchstens $max Zeichen haben.';
  }

  @override
  String shoppingNameTooLong(int max) {
    return 'Der Artikel darf höchstens $max Zeichen haben.';
  }

  @override
  String shoppingAddNoteTooLong(String text, int max) {
    return '„$text“ nicht hinzugefügt: Die Notiz nach dem Komma darf höchstens $max Zeichen haben.';
  }

  @override
  String shoppingEditFailed(String reason) {
    return 'Nicht gespeichert. $reason';
  }

  @override
  String get shoppingEditDiscardBody =>
      'Deine Änderungen an diesem Artikel sind noch nicht gespeichert.';

  @override
  String shoppingEdited(String name) {
    return '$name geändert';
  }

  @override
  String shoppingEditNothing(String name) {
    return '$name ist unverändert: In Tandoor steht es schon so.';
  }

  @override
  String shoppingEditChecked(String name) {
    return '$name wurde inzwischen ab- oder wieder angehakt und nicht geändert.';
  }

  @override
  String get shoppingCategoryLabel => 'Kategorie';

  @override
  String get sheetInfo => 'Hinweis';

  @override
  String get shoppingCategoryNameLabel => 'Name';

  @override
  String get shoppingCategoryNameEmpty => 'Gib einen Namen ein.';

  @override
  String shoppingCategoryNameTooLong(int max) {
    return 'Höchstens $max Zeichen.';
  }

  @override
  String get shoppingNotFood => 'Kein Lebensmittel';

  @override
  String shoppingNotFoodInRecipes(String name) {
    return '„$name“ steht in Rezepten und bleibt deshalb ein Lebensmittel.';
  }

  @override
  String shoppingNotFoodDone(String name) {
    return '$name ist jetzt ein Einkaufsartikel und erscheint nicht mehr bei den Zutaten';
  }

  @override
  String shoppingNotFoodFailed(String name, String reason) {
    return '$name bleibt ein Lebensmittel. $reason';
  }

  @override
  String shoppingCategoryTitle(String name) {
    return 'Kategorie für $name';
  }

  @override
  String get shoppingCategoryHint =>
      'Gilt für dieses Lebensmittel für alle in diesem Tandoor-Space, auf jeder Liste und auch künftig.';

  @override
  String get shoppingCategoryNone => 'Keine Kategorie';

  @override
  String get shoppingCategoryNew => 'Neue Kategorie …';

  @override
  String get shoppingCategoryNewTitle => 'Neue Kategorie';

  @override
  String shoppingCategoryNewHint(String name) {
    return 'Gibt es in Tandoor schon eine Kategorie mit diesem Namen, kommt $name dorthin, sonst wird sie angelegt.';
  }

  @override
  String get shoppingCategoryCreate => 'Anlegen';

  @override
  String get shoppingItemsGroupName => 'Einkaufsartikel';

  @override
  String get shoppingItemsGroupNameTaken => 'Einkaufsartikel (Yumdoor)';

  @override
  String get shoppingItemsGroupDescription =>
      'Dinge auf der Einkaufsliste, die keine Lebensmittel sind. Yumdoor zeigt sie nicht bei den Zutaten. Bitte diese Beschreibung nicht ändern.';

  @override
  String shoppingDeleted(String name) {
    return '$name gelöscht';
  }

  @override
  String shoppingDeleteFailed(String name, String reason) {
    return '$name nicht gelöscht. $reason';
  }

  @override
  String shoppingRestoreFailed(String name, String reason) {
    return '$name nicht zurückgeholt. $reason';
  }

  @override
  String get cropTitle => 'Zuschneiden';

  @override
  String get cropHint =>
      'Verschieb und vergrößere das Bild, bis der Ausschnitt passt.';

  @override
  String get cropZoom => 'Vergrößerung';

  @override
  String get cropImage => 'Bildausschnitt';

  @override
  String get cropApply => 'Übernehmen';

  @override
  String get profileTitle => 'Profil';

  @override
  String get profileChange => 'Foto ändern';

  @override
  String get profileRemove => 'Foto entfernen';

  @override
  String get profileNote =>
      'Alle in eurem Tandoor-Space sehen dein Foto, zum Beispiel neben deinen Kommentaren.';

  @override
  String get profileGuest =>
      'Als Gast in diesem Tandoor-Space kannst du kein Foto hinterlegen.';

  @override
  String profileNotSaved(String reason) {
    return 'Nicht gespeichert. $reason';
  }

  @override
  String get uploadRefused =>
      'Der Server nimmt das Foto nicht an. Vielleicht sind Uploads abgeschaltet oder der Speicher ist voll.';

  @override
  String get settingsTitle => 'Einstellungen';

  @override
  String get settingsAccount => 'Konto';

  @override
  String get settingsName => 'Name';

  @override
  String get settingsUsername => 'Benutzername';

  @override
  String get settingsServer => 'Server';

  @override
  String get settingsTandoorVersion => 'Tandoor-Version';

  @override
  String get settingsUnavailable => 'nicht verfügbar';

  @override
  String get settingsAppearance => 'Darstellung';

  @override
  String get settingsTheme => 'Design';

  @override
  String get settingsThemeLight => 'Hell';

  @override
  String get settingsThemeDark => 'Dunkel';

  @override
  String get settingsSystem => 'System';

  @override
  String get settingsLanguage => 'Sprache';

  @override
  String get settingsAbout => 'Über Yumdoor';

  @override
  String get settingsVersion => 'Version';

  @override
  String get settingsLicense => 'Lizenz';

  @override
  String get settingsSource => 'Quellcode';

  @override
  String get settingsAuthTitle => 'Authentication';

  @override
  String get settingsAuthBody =>
      'Yumdoor speichert nur ein Zugriffstoken, nie dein Passwort. In der App liegt es im sicheren Speicher des Geräts. Im Browser gibt es keinen sicheren Speicher: Der Token liegt im lokalen Speicher der Seite, verschlüsselt, aber der Schlüssel liegt daneben. Da Yumdoor im Browser dieselbe Adresse wie Tandoor nutzt, könnte eine Sicherheitslücke in Tandoors eigener Oberfläche den Token lesen, so wie sie schon jetzt in deinem Namen handeln könnte. Dieses Risiko nehmen wir in Kauf.';

  @override
  String get settingsLanguageGerman => 'Deutsch';

  @override
  String get settingsLanguageEnglish => 'English';

  @override
  String get keywordPickerSearchHint => 'Stichwort suchen';

  @override
  String get dietTitle => 'Zutaten einordnen';

  @override
  String get dietBody =>
      'Damit die Suche vegane und vegetarische Rezepte findet. Gilt für alle in eurem Tandoor. Vorschläge zählen erst, wenn du sie übernimmst.';

  @override
  String dietOpenCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count noch offen',
      zero: 'Alles eingeordnet',
    );
    return '$_temp0';
  }

  @override
  String get dietShowOpen => 'Noch offen';

  @override
  String get dietShowAll => 'Alle';

  @override
  String dietSuggestion(String diet) {
    return 'Vorschlag: $diet';
  }

  @override
  String get dietNoSuggestion => 'Kein Vorschlag';

  @override
  String get dietApplyGroup => 'Alle übernehmen';

  @override
  String dietGroup(String name, int count) {
    return '$name · $count';
  }

  @override
  String get dietGroupNeither => 'Weder noch';

  @override
  String dietApplying(int done, int total) {
    return '$done von $total übernommen';
  }

  @override
  String get dietFailed => 'Das konnte nicht gespeichert werden.';

  @override
  String get dietSearchLabel => 'Zutaten durchsuchen';

  @override
  String get dietSearchHint => 'Zutat suchen';

  @override
  String get dietNoneOpen => 'Alle Zutaten eurer Rezepte sind eingeordnet.';

  @override
  String get dietNoneFound => 'Keine Zutat gefunden';

  @override
  String get dietGuest => 'Als Gast kannst du Zutaten nicht einordnen.';

  @override
  String get dietNoFoods => 'Eure Rezepte haben noch keine Zutaten.';

  @override
  String get seasonTitle => 'Saison';

  @override
  String get seasonBody =>
      'Rezepte mit mindestens einem Stichwort oder einer Zutat des Monats erscheinen als Vorschlag. Die Auswahl gilt nur für dich, auf allen deinen Geräten.';

  @override
  String get seasonKeywords => 'Stichwörter';

  @override
  String get seasonFoods => 'Zutaten';

  @override
  String get seasonAddKeyword => 'Stichwort';

  @override
  String get seasonAddFood => 'Zutat';

  @override
  String seasonAddKeywordTo(String month) {
    return 'Stichwort für $month hinzufügen';
  }

  @override
  String seasonAddFoodTo(String month) {
    return 'Zutat für $month hinzufügen';
  }

  @override
  String seasonRemove(String name, String month) {
    return '$name aus $month entfernen';
  }

  @override
  String seasonCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Einträge',
      one: '1 Eintrag',
      zero: 'Keine Einträge',
    );
    return '$_temp0';
  }

  @override
  String get seasonReset => 'Auf Vorschlag zurücksetzen';

  @override
  String seasonResetTitle(String month) {
    return '$month zurücksetzen?';
  }

  @override
  String get seasonResetBody =>
      'Was du hinzugefügt hast, verschwindet, und Entferntes kommt zurück.';

  @override
  String get seasonResetCancel => 'Abbrechen';

  @override
  String get seasonResetConfirm => 'Zurücksetzen';

  @override
  String seasonSaveFailed(String reason) {
    return 'Nicht gespeichert: $reason';
  }

  @override
  String get homeSearch => 'Rezepte suchen';

  @override
  String get homeBooks => 'Eure Bücher';

  @override
  String get homeBooksAll => 'Alle ansehen';

  @override
  String get homeBooksEmpty =>
      'Noch keine Kochbücher. Sammelt eure Rezepte in einem Buch.';

  @override
  String get homeBooksFailed => 'Bücher konnten nicht geladen werden.';

  @override
  String get homeSuggestions => 'Vorschläge für dich';

  @override
  String seasonalTitle(String month) {
    return 'Saisonal im $month';
  }

  @override
  String get seasonalEmpty => 'Keins deiner Rezepte hat gerade Saison.';

  @override
  String get seasonalFailed =>
      'Saisonale Rezepte konnten nicht geladen werden.';

  @override
  String get homeSuggestionsMore => 'Mehr';

  @override
  String get homeSuggestionsOffline =>
      'Vorschläge brauchen eine Verbindung zum Server.';

  @override
  String get homeSuggestionsFailed =>
      'Vorschläge konnten nicht geladen werden.';

  @override
  String get suggestionsOther => 'Andere Vorschläge';

  @override
  String get suggestionsTitle => 'Vorschläge';

  @override
  String get suggestionsEmpty => 'Heute gibt es keine Vorschläge.';

  @override
  String suggestionActions(String name) {
    return 'Aktionen für $name';
  }

  @override
  String get suggestionSkipToday => 'Heute nicht';

  @override
  String get suggestionBlock => 'Nicht mehr vorschlagen';

  @override
  String suggestionSkipped(String name) {
    return '$name heute ausgeblendet.';
  }

  @override
  String suggestionBlocked(String name) {
    return '$name wird nicht mehr vorgeschlagen.';
  }

  @override
  String get suggestionHideFailed => 'Das ließ sich gerade nicht speichern.';

  @override
  String get suggestionUndo => 'Rückgängig';

  @override
  String get settingsHidden => 'Ausgeblendete Vorschläge';

  @override
  String get settingsHiddenBody =>
      'Diese Rezepte schlagen wir dir nicht mehr vor. Das merkt sich nur dieses Gerät.';

  @override
  String get settingsHiddenEmpty => 'Du hast kein Rezept ausgeblendet.';

  @override
  String settingsHiddenShow(String name) {
    return '$name wieder vorschlagen';
  }

  @override
  String settingsHiddenUnnamed(String id) {
    return 'Rezept $id';
  }

  @override
  String get settingsHiddenReset => 'Alles zurücksetzen';

  @override
  String get settingsHiddenResetTitle => 'Vorschläge zurücksetzen?';

  @override
  String get settingsHiddenResetBody =>
      'Ausgeblendete Rezepte, übersprungene Vorschläge und Pausen sind dann vergessen.';

  @override
  String get settingsHiddenResetConfirm => 'Zurücksetzen';

  @override
  String get settingsHiddenResetCancel => 'Abbrechen';

  @override
  String reasonHighlyRated(String rating) {
    return '$rating ★';
  }

  @override
  String reasonNotCookedDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Tage nicht gekocht',
      one: '1 Tag nicht gekocht',
    );
    return '$_temp0';
  }

  @override
  String reasonNotCookedWeeks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Wochen nicht gekocht',
      one: '1 Woche nicht gekocht',
    );
    return '$_temp0';
  }

  @override
  String reasonNotCookedMonths(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Monate nicht gekocht',
      one: '1 Monat nicht gekocht',
    );
    return '$_temp0';
  }

  @override
  String reasonInSeason(String month) {
    return 'Passt zum $month';
  }

  @override
  String reasonCookedByDays(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'vor $count Tagen',
      one: 'gestern',
      zero: 'heute',
    );
    return '$name hat das $_temp0 gekocht';
  }

  @override
  String reasonCookedByWeeks(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'vor $count Wochen',
      one: 'letzte Woche',
    );
    return '$name hat das $_temp0 gekocht';
  }

  @override
  String reasonSimilarTo(String recipe) {
    return 'Weil dir „$recipe“ geschmeckt hat';
  }

  @override
  String get reasonNeverCooked => 'Noch nie gekocht';

  @override
  String reasonNewlyAdded(String date) {
    return 'Neu seit $date';
  }

  @override
  String get homeActivity => 'Was andere kochen';

  @override
  String get homeActivitySubtitle => 'alle auf diesem Server';

  @override
  String get homeActivityEmpty => 'Zuletzt hat sonst niemand gekocht.';

  @override
  String get homeActivityOffline =>
      'Was andere kochen, braucht eine Verbindung zum Server.';

  @override
  String get homeActivityFailed => 'Das konnte nicht geladen werden.';

  @override
  String homeActivityCooked(String name, String recipe) {
    return '$name hat $recipe gekocht';
  }

  @override
  String get homeActivityUnknownUser => 'Jemand';

  @override
  String get homeActivityJustNow => 'gerade eben';

  @override
  String homeActivityMinutesAgo(int count) {
    return 'vor $count Min.';
  }

  @override
  String homeActivityHoursAgo(int count) {
    return 'vor $count Std.';
  }

  @override
  String homeActivityDaysAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'vor $count Tagen',
      one: 'gestern',
    );
    return '$_temp0';
  }

  @override
  String homeActivityWeeksAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'vor $count Wochen',
      one: 'vor 1 Woche',
    );
    return '$_temp0';
  }

  @override
  String homeActivityMonthsAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'vor $count Monaten',
      one: 'vor 1 Monat',
    );
    return '$_temp0';
  }

  @override
  String get recipeBookAdd => 'Zu Buch hinzufügen';

  @override
  String recipeInBooks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'In $count Büchern',
      one: 'In 1 Buch',
    );
    return '$_temp0';
  }

  @override
  String get recipeBooksTitle => 'In Büchern';

  @override
  String recipeBooksOwner(String name) {
    return 'von $name';
  }

  @override
  String get bookSheetTitle => 'Zu Buch hinzufügen';

  @override
  String get bookSheetEmpty =>
      'Du hast noch keine Bücher. Lege eins mit \"Neues Buch\" an.';

  @override
  String get bookSheetNew => 'Neues Buch';

  @override
  String get bookSheetNameLabel => 'Name des Buchs';

  @override
  String get bookSheetCreate => 'Anlegen und hinzufügen';

  @override
  String bookSheetOwnerOnly(String name) {
    return 'Nur $name kann die Rezepte in diesem Buch ändern.';
  }

  @override
  String bookSheetCreated(String book) {
    return 'Buch \"$book\" angelegt, Rezept hinzugefügt';
  }

  @override
  String bookChangeFailed(String reason) {
    return 'Das Buch konnte nicht geändert werden: $reason';
  }

  @override
  String bookRecipeMenu(String name) {
    return 'Menü für $name';
  }

  @override
  String get bookRemoveRecipe => 'Aus Buch entfernen';

  @override
  String get bookRecipeNotStored => 'Nicht offline gespeichert';

  @override
  String get bookRecipeNotStoredHint =>
      'Dieses Rezept ist nicht offline gespeichert. Sobald du wieder verbunden bist, kannst du es öffnen.';

  @override
  String get bookRemoveDynamicOnly =>
      'Nur über die gespeicherte Suche im Buch, kann nicht entfernt werden';

  @override
  String bookRemoveOwnerOnly(String name) {
    return 'Nur $name kann Rezepte aus diesem Buch entfernen';
  }

  @override
  String bookRemoveAddedByOwner(String name) {
    return 'Nur $name kann dieses Rezept entfernen';
  }

  @override
  String bookRecipeRemoved(String recipe) {
    return '\"$recipe\" aus dem Buch entfernt';
  }

  @override
  String get bookUndo => 'Rückgängig';

  @override
  String get bookEditorNewTitle => 'Neues Buch';

  @override
  String get bookEditorEditTitle => 'Buch bearbeiten';

  @override
  String get bookEditorNameRequired => 'Gib dem Buch einen Namen.';

  @override
  String get bookEditorDescriptionLabel => 'Beschreibung (optional)';

  @override
  String get bookEditorSharedTitle => 'Teilen mit';

  @override
  String bookEditorSharedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Personen',
      one: '1 Person',
      zero: 'Niemand',
    );
    return '$_temp0';
  }

  @override
  String get bookEditorSharedHelp =>
      'Ausgewählte Personen können das Buch ansehen. Rezepte hinzufügen können sie nur, wenn du das im Buch erlaubst.';

  @override
  String get bookEditorSharedEmpty =>
      'Außer dir gibt es hier niemanden, mit dem du teilen kannst.';

  @override
  String get bookEditorOpenTitle => 'Andere dürfen Rezepte hinzufügen';

  @override
  String get bookEditorOpenHelp =>
      'Alle, die das Buch sehen, können dann Rezepte hinzufügen und wieder entfernen. In Tandoor selbst bekommen diese Rezepte ein Stichwort.';

  @override
  String get bookEditorOpenNotDynamic =>
      'Geht nicht zusammen mit einer gespeicherten Suche.';

  @override
  String get bookEditorDynamicTitle => 'Dynamisch';

  @override
  String get bookEditorDynamicHelp =>
      'Mit einer gespeicherten Suche enthält das Buch zusätzlich alle Rezepte, die diese Suche findet.';

  @override
  String get bookEditorDynamicNone => 'Keine Suche';

  @override
  String get bookEditorNoSearch => 'Keine gespeicherte Suche';

  @override
  String get bookEditorNoSearches => 'Du hast noch keine gespeicherten Suchen.';

  @override
  String get bookEditorDiscardBody =>
      'Deine Änderungen an diesem Buch sind noch nicht gespeichert.';

  @override
  String bookEditorFailed(String reason) {
    return 'Das Buch konnte nicht gespeichert werden: $reason';
  }

  @override
  String bookEditorCreated(String name) {
    return 'Buch \"$name\" angelegt';
  }

  @override
  String bookEditorSaved(String name) {
    return 'Buch \"$name\" gespeichert';
  }

  @override
  String get bookEdit => 'Bearbeiten';

  @override
  String get bookDelete => 'Buch löschen';

  @override
  String get bookDeleteTitle => 'Buch löschen?';

  @override
  String bookDeleteBody(String name) {
    return '\"$name\" wird gelöscht, auch bei allen, mit denen es geteilt ist. Die Rezepte selbst und die gespeicherte Suche bleiben erhalten.';
  }

  @override
  String get bookDeleteKeep => 'Behalten';

  @override
  String get bookDeleteConfirm => 'Buch löschen';

  @override
  String bookDeleted(String name) {
    return 'Buch \"$name\" gelöscht';
  }

  @override
  String bookDeleteFailed(String reason) {
    return 'Das Buch konnte nicht gelöscht werden: $reason';
  }

  @override
  String get feedTitle => 'Newsfeed';

  @override
  String get feedShowAll => 'Alle anzeigen';

  @override
  String get feedEmpty => 'Auf diesem Server wurde noch nichts gekocht.';

  @override
  String get feedYou => 'Du';

  @override
  String feedCookedOwn(String recipe) {
    return 'Du hast $recipe gekocht';
  }

  @override
  String get feedCommentMore => 'Mehr';

  @override
  String get feedCommentLess => 'Weniger';

  @override
  String get feedLoadMoreFailed =>
      'Weitere Einträge konnten nicht geladen werden.';

  @override
  String get cookHistoryTitle => 'Gekocht';

  @override
  String cookHistoryCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count× gekocht',
      one: '1× gekocht',
    );
    return '$_temp0';
  }

  @override
  String cookHistoryCountAverage(int count, String average) {
    return '$count× gekocht · Ø $average';
  }

  @override
  String get recipeCookedAgain => 'Nochmal gekocht';

  @override
  String get cookLogAgainTitle => 'Heute schon eingetragen';

  @override
  String get cookLogAgainBody => 'Noch einmal hinzufügen?';

  @override
  String get cookLogAgainConfirm => 'Hinzufügen';

  @override
  String get cookLogUndo => 'Rückgängig';

  @override
  String get cookLogUndone => 'Eintrag wieder entfernt';

  @override
  String get recipeShowCookHistory => 'Zu „Gekocht“ springen';

  @override
  String get cookHistoryNone => 'Noch nie gekocht';

  @override
  String get cookHistoryOffline =>
      'Der Kochverlauf braucht eine Verbindung zum Server.';

  @override
  String get cookHistoryFailed =>
      'Der Kochverlauf konnte nicht geladen werden.';

  @override
  String get cookLogEditTitle => 'Eintrag bearbeiten';

  @override
  String get cookLogCancel => 'Abbrechen';

  @override
  String get cookLogEditSaved => 'Änderungen gespeichert';

  @override
  String get cookLogServings => 'Portionen';

  @override
  String get cookLogServingsLess => 'Eine Portion weniger';

  @override
  String get cookLogServingsMore => 'Eine Portion mehr';

  @override
  String get cookLogDate => 'Gekocht am';

  @override
  String get cookLogEditGone => 'Diesen Eintrag gibt es nicht mehr.';

  @override
  String get cookLogEditForbidden =>
      'Du kannst nur deine eigenen Einträge bearbeiten.';

  @override
  String get cookLogMenu => 'Eintrag-Optionen';

  @override
  String get cookLogMenuEdit => 'Bearbeiten';

  @override
  String get cookLogMenuDelete => 'Löschen';

  @override
  String get cookLogDeleteTitle => 'Eintrag löschen?';

  @override
  String get cookLogDeleteBody =>
      'Der Eintrag verschwindet für alle in diesem Tandoor-Space.';

  @override
  String get cookLogDeleteKeep => 'Behalten';

  @override
  String get cookLogDeleteConfirm => 'Löschen';

  @override
  String get cookLogDeleted => 'Eintrag gelöscht';

  @override
  String cookLogDeleteFailed(String reason) {
    return 'Nicht gelöscht. $reason';
  }
}
