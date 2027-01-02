import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_de.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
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
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('de'),
    Locale('en'),
  ];

  /// Product name, shown as the browser tab title and on the start screen.
  ///
  /// In de, this message translates to:
  /// **'Yumdoor'**
  String get appTitle;

  /// Subtitle under the app name on the login screen.
  ///
  /// In de, this message translates to:
  /// **'Verbinde dich mit deinem Tandoor-Server.'**
  String get loginTagline;

  /// Label of the server URL field on the login screen.
  ///
  /// In de, this message translates to:
  /// **'Server-Adresse'**
  String get loginServerLabel;

  /// Validation message when the server URL field is empty.
  ///
  /// In de, this message translates to:
  /// **'Gib die Adresse deines Tandoor-Servers ein.'**
  String get loginServerRequired;

  /// Shown under the server URL field when the text can't be a URL.
  ///
  /// In de, this message translates to:
  /// **'Das ist keine gültige Adresse.'**
  String get loginServerInvalid;

  /// Shown under the server URL field while the version check runs.
  ///
  /// In de, this message translates to:
  /// **'Server wird geprüft …'**
  String get loginServerChecking;

  /// Shown under the server URL field when a supported Tandoor answered.
  ///
  /// In de, this message translates to:
  /// **'Tandoor {version} gefunden'**
  String loginServerFound(String version);

  /// Shown when the server runs a Tandoor version other than 2.x.
  ///
  /// In de, this message translates to:
  /// **'Tandoor {version} wird nicht unterstützt. Yumdoor braucht Tandoor 2.7 oder eine neuere 2.x-Version.'**
  String loginServerUnsupported(String version);

  /// Shown when something answered at the URL, but not Tandoor.
  ///
  /// In de, this message translates to:
  /// **'Unter dieser Adresse läuft kein Tandoor 2.x.'**
  String get loginServerNotTandoor;

  /// Shown when the server URL can't be reached, or login fails for lack of a connection.
  ///
  /// In de, this message translates to:
  /// **'Der Server ist nicht erreichbar. Prüf die Adresse und deine Verbindung.'**
  String get loginServerUnreachable;

  /// Shown when the server answers the version check or login with an unexpected error.
  ///
  /// In de, this message translates to:
  /// **'Der Server hat einen Fehler gemeldet. Versuch es später noch einmal.'**
  String get loginServerError;

  /// Shown in the web build when the entered server is on a different origin than the app.
  ///
  /// In de, this message translates to:
  /// **'Im Browser erreicht Yumdoor nur den Tandoor-Server unter {origin}, weil Tandoor keine Anfragen von anderen Adressen zulässt. Für andere Server nutze die App für Android oder iOS.'**
  String loginServerOtherOrigin(String origin);

  /// Accessible label of the password / API token switch.
  ///
  /// In de, this message translates to:
  /// **'Anmeldeart'**
  String get loginMethodLabel;

  /// Tab for logging in with username and password.
  ///
  /// In de, this message translates to:
  /// **'Passwort'**
  String get loginMethodPassword;

  /// Tab for logging in with a pasted API token.
  ///
  /// In de, this message translates to:
  /// **'API-Token'**
  String get loginMethodToken;

  /// Label of the username field.
  ///
  /// In de, this message translates to:
  /// **'Benutzername'**
  String get loginUsernameLabel;

  /// Validation message when the username field is empty.
  ///
  /// In de, this message translates to:
  /// **'Gib deinen Benutzernamen ein.'**
  String get loginUsernameRequired;

  /// Label of the password field.
  ///
  /// In de, this message translates to:
  /// **'Passwort'**
  String get loginPasswordLabel;

  /// Validation message when the password field is empty.
  ///
  /// In de, this message translates to:
  /// **'Gib dein Passwort ein.'**
  String get loginPasswordRequired;

  /// Accessible label of the button that reveals the password.
  ///
  /// In de, this message translates to:
  /// **'Passwort anzeigen'**
  String get loginShowPassword;

  /// Accessible label of the button that hides the password again.
  ///
  /// In de, this message translates to:
  /// **'Passwort verbergen'**
  String get loginHidePassword;

  /// Reassurance under the password field.
  ///
  /// In de, this message translates to:
  /// **'Dein Passwort wird nur gegen ein Token getauscht und nicht gespeichert.'**
  String get loginPasswordNote;

  /// Label of the API token field.
  ///
  /// In de, this message translates to:
  /// **'API-Token'**
  String get loginTokenLabel;

  /// Validation message when the token field is empty.
  ///
  /// In de, this message translates to:
  /// **'Füge dein API-Token ein.'**
  String get loginTokenRequired;

  /// Hint under the API token field.
  ///
  /// In de, this message translates to:
  /// **'Ein Token erstellst du in Tandoor unter Einstellungen › API-Tokens. Beim Abmelden löscht Yumdoor es nicht.'**
  String get loginTokenNote;

  /// Main button of the login screen.
  ///
  /// In de, this message translates to:
  /// **'Anmelden'**
  String get loginSubmit;

  /// Login error for a wrong username or password.
  ///
  /// In de, this message translates to:
  /// **'Benutzername oder Passwort stimmt nicht.'**
  String get loginErrorCredentials;

  /// Login error when the server rejects a pasted API token.
  ///
  /// In de, this message translates to:
  /// **'Der Server hat dieses Token nicht angenommen. Prüf, ob es vollständig ist und noch gilt.'**
  String get loginErrorToken;

  /// Password login refused although the credentials may be right, e.g. the email address isn't confirmed or only single sign-on is allowed.
  ///
  /// In de, this message translates to:
  /// **'Tandoor lässt dich so nicht herein. Melde dich einmal direkt in Tandoor an, um zu sehen, was fehlt, oder nutze hier ein API-Token.'**
  String get loginErrorNotAllowed;

  /// Login error when Tandoor's limit for password logins is reached: 5 a minute per IP address, 5 wrong ones in 5 minutes per account.
  ///
  /// In de, this message translates to:
  /// **'Zu viele Anmeldeversuche. Warte fünf Minuten und versuch es dann noch einmal.'**
  String get loginErrorThrottled;

  /// Link at the bottom of the login screen that explains Tandoor.
  ///
  /// In de, this message translates to:
  /// **'Was ist Tandoor?'**
  String get loginWhatIsTandoor;

  /// Explanation in the dialog opened from 'What is Tandoor?'.
  ///
  /// In de, this message translates to:
  /// **'Tandoor ist eine freie Rezeptverwaltung, die du auf deinem eigenen Server betreibst. Yumdoor ist eine App für deinen Tandoor-Server und funktioniert nicht ohne ihn. Mehr dazu unter tandoor.dev.'**
  String get loginWhatIsTandoorText;

  /// Action that ends the session.
  ///
  /// In de, this message translates to:
  /// **'Abmelden'**
  String get logout;

  /// Title of the dialog before logging out while shopping check-offs are not sent yet.
  ///
  /// In de, this message translates to:
  /// **'Abmelden?'**
  String get logoutPendingTitle;

  /// Body of the dialog before logging out while shopping check-offs (or uncheckings) made offline are not sent yet.
  ///
  /// In de, this message translates to:
  /// **'Was du offline auf der Einkaufsliste hinzugefügt oder abgehakt hast, ist noch nicht an Tandoor gesendet. Beim Abmelden geht es verloren.'**
  String get logoutPendingBody;

  /// Dialog action: log out and drop the unsent check-offs.
  ///
  /// In de, this message translates to:
  /// **'Trotzdem abmelden'**
  String get logoutPendingConfirm;

  /// Dialog action: don't log out.
  ///
  /// In de, this message translates to:
  /// **'Angemeldet bleiben'**
  String get logoutPendingKeep;

  /// Accessible label of the round back button in top bars.
  ///
  /// In de, this message translates to:
  /// **'Zurück'**
  String get back;

  /// Button under an error message that repeats the failed request.
  ///
  /// In de, this message translates to:
  /// **'Nochmal versuchen'**
  String get retry;

  /// Error message when the Tandoor server cannot be reached.
  ///
  /// In de, this message translates to:
  /// **'Der Server ist gerade nicht erreichbar. Prüf deine Verbindung.'**
  String get errorOffline;

  /// Error message when the token is invalid or lacks permission.
  ///
  /// In de, this message translates to:
  /// **'Deine Anmeldung gilt nicht mehr. Melde dich neu an.'**
  String get errorUnauthorized;

  /// Error message when the server rate-limits requests (HTTP 429).
  ///
  /// In de, this message translates to:
  /// **'Zu viele Anfragen. Versuch es später noch einmal.'**
  String get errorThrottled;

  /// Error message for unexpected server errors.
  ///
  /// In de, this message translates to:
  /// **'Der Server hat einen Fehler gemeldet.'**
  String get errorServer;

  /// Banner at the top of every screen while the server can't be reached.
  ///
  /// In de, this message translates to:
  /// **'Du bist offline. Du siehst geöffnete Rezepte und Bücher, Wochenplan und Einkaufsliste, wie sie zuletzt geladen wurden.'**
  String get offlineBanner;

  /// Tooltip and caption explaining why actions that change data are disabled while offline.
  ///
  /// In de, this message translates to:
  /// **'Offline kannst du nichts ändern. Sobald du wieder verbunden bist, geht es weiter.'**
  String get offlineWriteDisabled;

  /// Above the week plan or the shopping list when it comes from the offline cache: when it was last loaded from the server.
  ///
  /// In de, this message translates to:
  /// **'Offline · Stand vom {date}, {time}'**
  String offlineAsOf(String date, String time);

  /// Error message when a recipe does not exist or is not visible to the user.
  ///
  /// In de, this message translates to:
  /// **'Dieses Rezept gibt es nicht, oder du darfst es nicht sehen.'**
  String get recipeNotFound;

  /// Number of servings, used when the recipe does not name its own serving unit.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Portion} other{{count} Portionen}}'**
  String servings(num count);

  /// Number of servings with the recipe's own serving unit, e.g. '12 Stück'.
  ///
  /// In de, this message translates to:
  /// **'{count} {unit}'**
  String servingsCustom(num count, String unit);

  /// Accessible label of the minus button in the servings picker.
  ///
  /// In de, this message translates to:
  /// **'Weniger Portionen'**
  String get servingsDecrease;

  /// Accessible label of the plus button in the servings picker.
  ///
  /// In de, this message translates to:
  /// **'Mehr Portionen'**
  String get servingsIncrease;

  /// Total time of a recipe in the meta line under its title.
  ///
  /// In de, this message translates to:
  /// **'{minutes} Min'**
  String recipeMinutes(int minutes);

  /// Working time of a recipe under its title.
  ///
  /// In de, this message translates to:
  /// **'{minutes} Min Arbeit'**
  String recipeWorkingTime(int minutes);

  /// Waiting time of a recipe (baking, resting) under its title.
  ///
  /// In de, this message translates to:
  /// **'{minutes} Min Warten'**
  String recipeWaitingTime(int minutes);

  /// Screen reader text for the user's own average rating; shown as the number and a star icon.
  ///
  /// In de, this message translates to:
  /// **'{rating} von 5 Sternen'**
  String recipeRating(String rating);

  /// When the user last cooked the recipe, in the meta line.
  ///
  /// In de, this message translates to:
  /// **'zuletzt am {date}'**
  String recipeLastCooked(String date);

  /// Button on the recipe screen: add the recipe to the meal plan.
  ///
  /// In de, this message translates to:
  /// **'Planen'**
  String get recipePlan;

  /// Button on the recipe screen: put the ingredients on the shopping list.
  ///
  /// In de, this message translates to:
  /// **'Einkaufen'**
  String get recipeShop;

  /// Button on the recipe screen: edit the recipe.
  ///
  /// In de, this message translates to:
  /// **'Bearbeiten'**
  String get recipeEdit;

  /// Snackbar after the recipe's ingredients were put on the shopping list; none of them was on hand.
  ///
  /// In de, this message translates to:
  /// **'{needed, plural, =1{1 Artikel} other{{needed} Artikel}} zur Einkaufsliste hinzugefügt'**
  String recipeShopAdded(int needed);

  /// Snackbar when the recipe has no ingredients to put on the shopping list.
  ///
  /// In de, this message translates to:
  /// **'Das Rezept hat keine Zutaten für die Einkaufsliste.'**
  String get recipeShopNoIngredients;

  /// Title of the sheet that chooses which ingredients of a recipe go on the shopping list.
  ///
  /// In de, this message translates to:
  /// **'Zur Einkaufsliste'**
  String get shoppingSheetTitle;

  /// How many servings the amounts in the sheet are for.
  ///
  /// In de, this message translates to:
  /// **'Für {servings}'**
  String shoppingSheetServings(String servings);

  /// Selects every ingredient.
  ///
  /// In de, this message translates to:
  /// **'Alle auswählen'**
  String get shoppingSheetSelectAll;

  /// Unselects every ingredient.
  ///
  /// In de, this message translates to:
  /// **'Alle abwählen'**
  String get shoppingSheetSelectNone;

  /// Accessible label of the spinner on the button while the ingredients are added.
  ///
  /// In de, this message translates to:
  /// **'Wird hinzugefügt'**
  String get shoppingSheetAdding;

  /// Button that puts the selected ingredients on the list.
  ///
  /// In de, this message translates to:
  /// **'Hinzufügen ({count})'**
  String shoppingSheetAdd(int count);

  /// Action of the snackbar after shopping from the recipe: open the shopping list.
  ///
  /// In de, this message translates to:
  /// **'Zur Liste'**
  String get recipeShopOpen;

  /// Snackbar when putting the recipe on the shopping list failed.
  ///
  /// In de, this message translates to:
  /// **'Nicht auf die Liste gekommen. {reason}'**
  String recipeShopFailed(String reason);

  /// Heading of the ingredient list.
  ///
  /// In de, this message translates to:
  /// **'Zutaten'**
  String get recipeIngredients;

  /// Shown under the servings picker when the chosen servings differ from the recipe's.
  ///
  /// In de, this message translates to:
  /// **'Rezept ist für {servings}, Mengen umgerechnet'**
  String recipeScaledFrom(String servings);

  /// Empty state of the ingredient list.
  ///
  /// In de, this message translates to:
  /// **'Dieses Rezept hat keine Zutaten.'**
  String get recipeNoIngredients;

  /// Title of a step without its own name, e.g. above its ingredients.
  ///
  /// In de, this message translates to:
  /// **'Schritt {number}'**
  String recipeStepTitle(int number);

  /// Accessible label of the close button in cooking mode.
  ///
  /// In de, this message translates to:
  /// **'Kochmodus beenden'**
  String get cookingClose;

  /// Top bar of cooking mode: the current step.
  ///
  /// In de, this message translates to:
  /// **'Schritt {current} von {total}'**
  String cookingStepOf(int current, int total);

  /// Compact step progress next to the bar that replaces the step dots from 9 steps on.
  ///
  /// In de, this message translates to:
  /// **'{current} / {total}'**
  String cookingStepProgress(int current, int total);

  /// Small label above the text of the last step.
  ///
  /// In de, this message translates to:
  /// **'Schritt {number} · Letzter'**
  String cookingLastStep(int number);

  /// Read-only servings next to the step's ingredients, e.g. 'für 4 Portionen'.
  ///
  /// In de, this message translates to:
  /// **'für {servings}'**
  String cookingForServings(String servings);

  /// Accessible label of the round back button in cooking mode.
  ///
  /// In de, this message translates to:
  /// **'Zurück zu Schritt {number}'**
  String cookingPrevious(int number);

  /// Main navigation button in cooking mode.
  ///
  /// In de, this message translates to:
  /// **'Weiter zu Schritt {number}'**
  String cookingNext(int number);

  /// Button on the last step; opens the screen to rate the recipe and log it as cooked.
  ///
  /// In de, this message translates to:
  /// **'Fertig gekocht'**
  String get cookingDone;

  /// Cooking mode for a recipe without steps.
  ///
  /// In de, this message translates to:
  /// **'Dieses Rezept hat keine Schritte.'**
  String get cookingNoSteps;

  /// Label of the wake lock toggle while the screen is kept on.
  ///
  /// In de, this message translates to:
  /// **'Bildschirm bleibt an'**
  String get cookingScreenOn;

  /// Label of the wake lock toggle while the screen may turn off.
  ///
  /// In de, this message translates to:
  /// **'Bildschirm anlassen'**
  String get cookingScreenOff;

  /// Label of the disabled wake lock toggle when the device can't keep the screen on.
  ///
  /// In de, this message translates to:
  /// **'Bildschirm kann nicht anbleiben'**
  String get cookingScreenUnavailable;

  /// Shown in cooking mode while the browser wants a tap before it keeps the screen on.
  ///
  /// In de, this message translates to:
  /// **'Der Bildschirm kann ausgehen. Tippe einmal, damit er anbleibt.'**
  String get cookingWakeLockTapHint;

  /// Shown in cooking mode for as long as the device can't keep the screen on.
  ///
  /// In de, this message translates to:
  /// **'Dein Gerät kann den Bildschirm hier nicht anlassen. Stell die automatische Sperre zum Kochen länger ein.'**
  String get cookingWakeLockHint;

  /// Main button on the recipe screen; opens cooking mode with the chosen servings.
  ///
  /// In de, this message translates to:
  /// **'Kochen starten · {servings}'**
  String recipeStartCooking(String servings);

  /// Heading of the search screen.
  ///
  /// In de, this message translates to:
  /// **'Suchen'**
  String get searchTitle;

  /// Accessible label of the search text field.
  ///
  /// In de, this message translates to:
  /// **'Rezepte durchsuchen'**
  String get searchFieldLabel;

  /// Placeholder of the search text field. The text matches recipe names, ingredients and keywords.
  ///
  /// In de, this message translates to:
  /// **'Rezept, Zutat oder Stichwort'**
  String get searchFieldHint;

  /// Button in the search field that empties it.
  ///
  /// In de, this message translates to:
  /// **'Suchtext löschen'**
  String get searchClear;

  /// Dashed chip that opens the ingredient picker; shown with a plus icon.
  ///
  /// In de, this message translates to:
  /// **'Zutat'**
  String get searchAddFood;

  /// Dashed chip that opens the keyword picker; shown with a plus icon.
  ///
  /// In de, this message translates to:
  /// **'Stichwort'**
  String get searchAddKeyword;

  /// Label of an ingredient filter chip, and the pill on a result that echoes it. The food in its plural form if it has one.
  ///
  /// In de, this message translates to:
  /// **'enthält {food}'**
  String searchFoodFilter(String food);

  /// Pill on a search result that matched the search text by one of its keywords. Several keywords are separated by commas.
  ///
  /// In de, this message translates to:
  /// **'Stichwort: {keyword}'**
  String searchMatchKeyword(String keyword);

  /// The last two names of a list of alternatives on a result's pill: the recipe contains at least one of these foods.
  ///
  /// In de, this message translates to:
  /// **'{first} oder {last}'**
  String searchMatchOr(String first, String last);

  /// Joins names in a list on a result's pill.
  ///
  /// In de, this message translates to:
  /// **'{first}, {next}'**
  String searchMatchList(String first, String next);

  /// Ends a shortened list of names on a result's pill: "Karotten, Möhren, Rüben oder weitere".
  ///
  /// In de, this message translates to:
  /// **'weitere'**
  String get searchMatchMore;

  /// Joins the reasons a result matched on its pill.
  ///
  /// In de, this message translates to:
  /// **'{first} · {second}'**
  String searchMatchJoin(String first, String second);

  /// Label of a filter chip while its name loads, after opening a search link.
  ///
  /// In de, this message translates to:
  /// **'…'**
  String get searchFilterLoading;

  /// Label of a filter chip whose food or keyword no longer exists.
  ///
  /// In de, this message translates to:
  /// **'Unbekannter Filter'**
  String get searchFilterUnknown;

  /// Accessible label of a selected filter chip; tapping it removes the filter.
  ///
  /// In de, this message translates to:
  /// **'{filter} entfernen'**
  String searchRemoveFilter(String filter);

  /// Number of search results above the list.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Rezept} other{{count} Rezepte}}'**
  String searchResultCount(int count);

  /// Empty state of the search results.
  ///
  /// In de, this message translates to:
  /// **'Keine Rezepte gefunden'**
  String get searchEmpty;

  /// Below the empty state when the search has text or filters.
  ///
  /// In de, this message translates to:
  /// **'Probier weniger Filter oder einen anderen Suchtext.'**
  String get searchEmptyHint;

  /// Empty state when an unfiltered search finds nothing.
  ///
  /// In de, this message translates to:
  /// **'Auf deinem Tandoor-Server gibt es noch keine Rezepte.'**
  String get searchEmptyServer;

  /// Note above search results that come from the offline cache.
  ///
  /// In de, this message translates to:
  /// **'Offline: Gesucht wird nur in Rezepten, die du schon geöffnet hast.'**
  String get searchOfflineResults;

  /// Empty state when an offline search finds no cached recipe.
  ///
  /// In de, this message translates to:
  /// **'Keins der gespeicherten Rezepte passt.'**
  String get searchOfflineEmpty;

  /// At the end of the results when the next page failed; a retry button follows.
  ///
  /// In de, this message translates to:
  /// **'Weitere Rezepte konnten nicht geladen werden.'**
  String get searchLoadMoreFailed;

  /// Title of the ingredient picker sheet, and the accessible label of the chip that opens it.
  ///
  /// In de, this message translates to:
  /// **'Zutat hinzufügen'**
  String get pickerFoodTitle;

  /// Title of the keyword picker sheet, and the accessible label of the chip that opens it.
  ///
  /// In de, this message translates to:
  /// **'Stichwort hinzufügen'**
  String get pickerKeywordTitle;

  /// Placeholder of the text field in the ingredient picker.
  ///
  /// In de, this message translates to:
  /// **'Zutat suchen'**
  String get pickerFoodHint;

  /// Placeholder of the text field in the keyword picker.
  ///
  /// In de, this message translates to:
  /// **'Stichwort suchen'**
  String get pickerKeywordHint;

  /// Note in the ingredient picker: picking a food also finds recipes with its child foods in the food tree.
  ///
  /// In de, this message translates to:
  /// **'Untergeordnete Zutaten zählen mit.'**
  String get pickerFoodNote;

  /// Closes the sheet that picks ingredients or keywords to filter by.
  ///
  /// In de, this message translates to:
  /// **'Fertig'**
  String get pickerDone;

  /// Empty state of the ingredient, keyword and creator pickers.
  ///
  /// In de, this message translates to:
  /// **'Nichts gefunden'**
  String get pickerEmpty;

  /// Title of the dialog shown before a link from a recipe opens.
  ///
  /// In de, this message translates to:
  /// **'Link öffnen?'**
  String get markdownLinkTitle;

  /// Body of the link dialog: where a link from recipe text leads.
  ///
  /// In de, this message translates to:
  /// **'Der Link führt zu {host} und öffnet sich in einem neuen Tab.'**
  String markdownLinkText(String host);

  /// Button in the link dialog that opens the link.
  ///
  /// In de, this message translates to:
  /// **'Öffnen'**
  String get markdownLinkOpen;

  /// Screen-reader label of an ingredient row in cooking mode; tapping ticks the ingredient off or back on.
  ///
  /// In de, this message translates to:
  /// **'{name} abhaken'**
  String ingredientTickOff(String name);

  /// Chip in wide cooking mode: show only the current step's ingredients.
  ///
  /// In de, this message translates to:
  /// **'Dieser Schritt'**
  String get cookingIngredientsOfStep;

  /// Chip in wide cooking mode: show the ingredients of every step.
  ///
  /// In de, this message translates to:
  /// **'Alle'**
  String get cookingIngredientsAll;

  /// Wide cooking mode, when the current step has no ingredients.
  ///
  /// In de, this message translates to:
  /// **'Für diesen Schritt brauchst du keine Zutaten.'**
  String get cookingNoStepIngredients;

  /// Title of the steps column on the recipe screen on tablets and in landscape.
  ///
  /// In de, this message translates to:
  /// **'Zubereitung'**
  String get recipeMethod;

  /// Button below a step with an explicit time, or a duration in its text: starts a timer of that length.
  ///
  /// In de, this message translates to:
  /// **'Timer starten · {time}'**
  String timerStart(String time);

  /// Screen-reader label of an ingredient highlighted in step text; tapping it shows how much of it the step needs.
  ///
  /// In de, this message translates to:
  /// **'{ingredient}, Menge anzeigen'**
  String ingredientHighlight(String ingredient);

  /// Screen-reader label of a duration highlighted in step text; tapping it starts a timer.
  ///
  /// In de, this message translates to:
  /// **'{duration}, Timer starten'**
  String timerHighlight(String duration);

  /// On a finished timer chip, after its label: "Rösten fertig".
  ///
  /// In de, this message translates to:
  /// **'fertig'**
  String get timerFinished;

  /// Screen-reader label of a running timer chip.
  ///
  /// In de, this message translates to:
  /// **'{label}, noch {time}'**
  String timerChipRunning(String label, String time);

  /// Screen-reader label of a paused timer chip.
  ///
  /// In de, this message translates to:
  /// **'{label}, angehalten bei {time}'**
  String timerChipPaused(String label, String time);

  /// Screen-reader label of a finished timer chip, and the notification title.
  ///
  /// In de, this message translates to:
  /// **'{label} ist fertig'**
  String timerChipFinished(String label);

  /// Tooltip of the button in cooking mode that sets a new timer by hand.
  ///
  /// In de, this message translates to:
  /// **'Timer stellen'**
  String get timerAdd;

  /// Name of a timer set by hand.
  ///
  /// In de, this message translates to:
  /// **'Timer'**
  String get timerManualLabel;

  /// Title of the sheet that sets a timer by hand.
  ///
  /// In de, this message translates to:
  /// **'Neuer Timer'**
  String get timerNew;

  /// Length of a new timer in the sheet.
  ///
  /// In de, this message translates to:
  /// **'{count} Min'**
  String timerMinutes(int count);

  /// Tooltip: shortens the new timer by a minute.
  ///
  /// In de, this message translates to:
  /// **'Eine Minute weniger'**
  String get timerLess;

  /// Tooltip: lengthens the new timer by a minute.
  ///
  /// In de, this message translates to:
  /// **'Eine Minute mehr'**
  String get timerMore;

  /// Button in the sheet that starts the new timer.
  ///
  /// In de, this message translates to:
  /// **'Starten'**
  String get timerStartManual;

  /// Button in the timer sheet that pauses a running timer.
  ///
  /// In de, this message translates to:
  /// **'Anhalten'**
  String get timerPause;

  /// Button in the timer sheet that resumes a paused timer.
  ///
  /// In de, this message translates to:
  /// **'Fortsetzen'**
  String get timerResume;

  /// Button in the timer sheet that adds a minute.
  ///
  /// In de, this message translates to:
  /// **'+1 Min'**
  String get timerAddMinute;

  /// Button in the timer sheet that cancels a timer.
  ///
  /// In de, this message translates to:
  /// **'Timer löschen'**
  String get timerDelete;

  /// Button in the timer sheet that turns off a finished timer.
  ///
  /// In de, this message translates to:
  /// **'Ausschalten'**
  String get timerTurnOff;

  /// Button in the timer sheets: plays the sound of a finished timer once.
  ///
  /// In de, this message translates to:
  /// **'Ton testen'**
  String get timerSoundTest;

  /// Below a finished timer or the sound test: the browser blocks the sound until the user taps.
  ///
  /// In de, this message translates to:
  /// **'Gerade ist kein Ton zu hören. Tippe auf den Bildschirm, um ihn einzuschalten.'**
  String get timerSoundBlocked;

  /// Like timerSoundBlocked, but the device has no way to play sounds.
  ///
  /// In de, this message translates to:
  /// **'Dieses Gerät kann hier keinen Ton abspielen.'**
  String get timerSoundUnsupported;

  /// Shown once when a timer starts on a device that can't alert in the background (phones).
  ///
  /// In de, this message translates to:
  /// **'Timer melden sich nur, solange Yumdoor geöffnet ist.'**
  String get timerBackgroundHint;

  /// Chip that shows only recipes that take at most 30 minutes, working and waiting time together. Keep it short.
  ///
  /// In de, this message translates to:
  /// **'Schnell'**
  String get searchQuick;

  /// Accessible label and tooltip of the searchQuick chip.
  ///
  /// In de, this message translates to:
  /// **'Schnelle Rezepte, höchstens 30 Minuten'**
  String get searchQuickLabel;

  /// Shown when a search with the searchQuick chip finds nothing.
  ///
  /// In de, this message translates to:
  /// **'Keine schnellen Rezepte gefunden'**
  String get searchQuickEmpty;

  /// Below searchQuickEmpty.
  ///
  /// In de, this message translates to:
  /// **'Es zählen nur Rezepte mit Zeitangabe, zusammen höchstens 30 Minuten.'**
  String get searchQuickEmptyHint;

  /// Button below searchQuickEmpty.
  ///
  /// In de, this message translates to:
  /// **'Filter „Schnell“ entfernen'**
  String get searchQuickRemove;

  /// A diet: chip in the search, on the recipe page and for an ingredient.
  ///
  /// In de, this message translates to:
  /// **'Vegan'**
  String get dietVegan;

  /// A diet, like dietVegan.
  ///
  /// In de, this message translates to:
  /// **'Vegetarisch'**
  String get dietVegetarian;

  /// Chip for an ingredient that is neither vegan nor vegetarian.
  ///
  /// In de, this message translates to:
  /// **'Nein'**
  String get dietNeither;

  /// Accessible label and tooltip of the vegan chip in the search.
  ///
  /// In de, this message translates to:
  /// **'Nur vegane Rezepte'**
  String get searchVeganLabel;

  /// Accessible label and tooltip of the vegetarian chip in the search.
  ///
  /// In de, this message translates to:
  /// **'Nur vegetarische Rezepte, auch vegane'**
  String get searchVegetarianLabel;

  /// Above the results of a search for vegan or vegetarian recipes: how many were left out as it is not known.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Rezept ist unklar, weil nicht alle Zutaten eingeordnet sind.} other{{count} Rezepte sind unklar, weil nicht alle Zutaten eingeordnet sind.}}'**
  String searchDietUnclear(int count);

  /// Button below searchDietUnclear, opens the page to classify ingredients.
  ///
  /// In de, this message translates to:
  /// **'Einordnen'**
  String get searchDietClassify;

  /// Below searchEmpty when searching for vegan or vegetarian recipes.
  ///
  /// In de, this message translates to:
  /// **'Ein Rezept zählt erst, wenn alle seine Zutaten eingeordnet sind.'**
  String get searchDietEmptyHint;

  /// Below the filter chips, in place of the button that saves the search.
  ///
  /// In de, this message translates to:
  /// **'Suchen mit „Vegan“ oder „Vegetarisch“ lassen sich nicht speichern.'**
  String get searchDietNotSaved;

  /// Note above offline results of a search for vegan or vegetarian recipes.
  ///
  /// In de, this message translates to:
  /// **'Offline zählt, was beim letzten Öffnen eingeordnet war.'**
  String get searchDietOffline;

  /// Dashed chip that opens the rating filter.
  ///
  /// In de, this message translates to:
  /// **'Bewertung'**
  String get searchAddRating;

  /// Dashed chip that opens the last-cooked filter.
  ///
  /// In de, this message translates to:
  /// **'Zuletzt gekocht'**
  String get searchAddLastCooked;

  /// Dashed chip that opens the times-cooked filter.
  ///
  /// In de, this message translates to:
  /// **'Gekocht'**
  String get searchAddTimesCooked;

  /// Title and accessible label of the rating filter.
  ///
  /// In de, this message translates to:
  /// **'Nach Bewertung filtern'**
  String get searchRatingTitle;

  /// Title and accessible label of the last-cooked filter.
  ///
  /// In de, this message translates to:
  /// **'Nach letztem Kochen filtern'**
  String get searchLastCookedTitle;

  /// Title and accessible label of the times-cooked filter.
  ///
  /// In de, this message translates to:
  /// **'Nach Kochhäufigkeit filtern'**
  String get searchTimesTitle;

  /// Under the title of the rating, last-cooked and times-cooked filter sheets: Tandoor counts only the user's own cook logs.
  ///
  /// In de, this message translates to:
  /// **'Zählt nur deine eigenen Kochprotokolle.'**
  String get searchHistoryHint;

  /// Choice in the rating filter sheet. The minimum rating.
  ///
  /// In de, this message translates to:
  /// **'{stars, plural, =1{ab 1 Stern} other{ab {stars} Sternen}}'**
  String searchRatingOption(int stars);

  /// Label of the selected rating filter chip.
  ///
  /// In de, this message translates to:
  /// **'Von dir bewertet: {stars, plural, =1{ab 1 Stern} other{ab {stars} Sternen}}'**
  String searchRatingFilter(int stars);

  /// Choice in the last-cooked filter: last cooked at least two weeks ago.
  ///
  /// In de, this message translates to:
  /// **'Nicht seit 2 Wochen'**
  String get searchLastCookedWeeks;

  /// Choice in the last-cooked filter: last cooked at least a month ago.
  ///
  /// In de, this message translates to:
  /// **'Nicht seit 1 Monat'**
  String get searchLastCookedMonth;

  /// Choice in the last-cooked filter: last cooked at least three months ago.
  ///
  /// In de, this message translates to:
  /// **'Nicht seit 3 Monaten'**
  String get searchLastCookedMonths;

  /// Label of the selected last-cooked filter chip.
  ///
  /// In de, this message translates to:
  /// **'Von dir zuletzt gekocht bis {date}'**
  String searchLastCookedFilter(String date);

  /// Choice in the times-cooked filter: the user never cooked the recipe.
  ///
  /// In de, this message translates to:
  /// **'Nie gekocht'**
  String get searchTimesNever;

  /// Choice in the times-cooked filter.
  ///
  /// In de, this message translates to:
  /// **'Oft gekocht (mind. 5-mal)'**
  String get searchTimesOften;

  /// Label of the selected never-cooked filter chip.
  ///
  /// In de, this message translates to:
  /// **'Von dir nie gekocht'**
  String get searchTimesNeverFilter;

  /// Label of the selected times-cooked filter chip.
  ///
  /// In de, this message translates to:
  /// **'Von dir mind. {count}-mal gekocht'**
  String searchTimesMinFilter(int count);

  /// Shown above offline results when the times-cooked filter asks for several times.
  ///
  /// In de, this message translates to:
  /// **'Offline lässt sich nicht zählen, wie oft du ein Rezept gekocht hast. Gezeigt werden alle schon gekochten.'**
  String get searchOfflineTimesNote;

  /// Shown above offline results when they should be sorted by how often they were cooked.
  ///
  /// In de, this message translates to:
  /// **'Offline lässt sich nicht nach „am häufigsten gekocht“ sortieren. Zuletzt geöffnete Rezepte stehen oben.'**
  String get searchOfflineMostCookedNote;

  /// Heading of the screen after cooking, where the user rates the recipe.
  ///
  /// In de, this message translates to:
  /// **'Guten Appetit!'**
  String get cookLogTitle;

  /// Below the heading: the recipe name and the cooked servings, e.g. "Ofenkarotten mit Feta · 4 Portionen".
  ///
  /// In de, this message translates to:
  /// **'{recipe} · {servings}'**
  String cookLogSubtitle(String recipe, String servings);

  /// Tooltip of the close button on the cook log screen.
  ///
  /// In de, this message translates to:
  /// **'Schließen, ohne zu speichern'**
  String get cookLogClose;

  /// Card title above the rating stars.
  ///
  /// In de, this message translates to:
  /// **'Wie war\'s?'**
  String get cookLogRatingQuestion;

  /// Screen-reader label of one rating star button.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Stern} other{{count} Sterne}}'**
  String cookLogRatingStar(int count);

  /// Label of the comment field.
  ///
  /// In de, this message translates to:
  /// **'Kommentar (optional)'**
  String get cookLogComment;

  /// Note below the card: every member of the space can read cook log entries.
  ///
  /// In de, this message translates to:
  /// **'Für alle in diesem Tandoor-Space sichtbar'**
  String get cookLogVisibility;

  /// Saves the rating and comment to the cook log.
  ///
  /// In de, this message translates to:
  /// **'Speichern'**
  String get cookLogSave;

  /// Returns to the recipe without saving.
  ///
  /// In de, this message translates to:
  /// **'Überspringen'**
  String get cookLogSkip;

  /// Snackbar after saving a cook log entry.
  ///
  /// In de, this message translates to:
  /// **'Im Kochprotokoll gespeichert'**
  String get cookLogSaved;

  /// Shown when saving the cook log entry failed; the reason is one of the error messages.
  ///
  /// In de, this message translates to:
  /// **'Nicht gespeichert. {reason}'**
  String cookLogFailed(String reason);

  /// Button on the recipe screen that opens the cook log screen to rate the recipe.
  ///
  /// In de, this message translates to:
  /// **'Als gekocht markieren'**
  String get recipeCooked;

  /// Add chip for the filter on what is on hand at home.
  ///
  /// In de, this message translates to:
  /// **'Kochbar'**
  String get searchAddCookable;

  /// Title of the cookable filter sheet; also the accessible label of its add chip.
  ///
  /// In de, this message translates to:
  /// **'Nach Vorrat filtern'**
  String get searchCookableTitle;

  /// Under the title of the cookable filter sheet.
  ///
  /// In de, this message translates to:
  /// **'Zählt, was jemand in deinem Haushalt vorrätig hat, und Ersatzzutaten.'**
  String get searchCookableHint;

  /// Choice in the cookable filter sheet and label of its selected chip: every ingredient is on hand.
  ///
  /// In de, this message translates to:
  /// **'Jetzt kochbar'**
  String get searchCookableNow;

  /// Choice in the cookable filter sheet and label of its selected chip.
  ///
  /// In de, this message translates to:
  /// **'Höchstens 1 Zutat fehlt'**
  String get searchCookableOneMissing;

  /// Add chip for the cookbook filter.
  ///
  /// In de, this message translates to:
  /// **'Buch'**
  String get searchAddBook;

  /// Title of the cookbook filter sheet; also the accessible label of its add chip.
  ///
  /// In de, this message translates to:
  /// **'Nach Kochbuch filtern'**
  String get searchBookTitle;

  /// Under the title of the cookbook filter sheet.
  ///
  /// In de, this message translates to:
  /// **'Mehrere Bücher: Rezepte aus einem davon. Ein Buch mit gespeicherter Suche zählt nur die fest hinzugefügten Rezepte.'**
  String get searchBookHint;

  /// Cookbook filter sheet when the user has no books.
  ///
  /// In de, this message translates to:
  /// **'Du hast noch keine Kochbücher.'**
  String get searchBookEmpty;

  /// Label of a selected cookbook filter chip.
  ///
  /// In de, this message translates to:
  /// **'Buch: {book}'**
  String searchBookFilter(String book);

  /// Add chip for the filter on who created a recipe.
  ///
  /// In de, this message translates to:
  /// **'Erstellt von'**
  String get searchAddCreator;

  /// Title of the created-by filter sheet; also the accessible label of its add chip.
  ///
  /// In de, this message translates to:
  /// **'Nach Ersteller filtern'**
  String get searchCreatorTitle;

  /// Label of the selected created-by filter chip.
  ///
  /// In de, this message translates to:
  /// **'Erstellt von {name}'**
  String searchCreatorFilter(String name);

  /// Shown above offline results when the cookable filter is set.
  ///
  /// In de, this message translates to:
  /// **'Offline zählt der Vorrat vom letzten Öffnen eines Rezepts, ohne Ersatzzutaten.'**
  String get searchOfflineCookableNote;

  /// Shown with offline results when the cookbook filter is set.
  ///
  /// In de, this message translates to:
  /// **'Offline ist nicht bekannt, welche Rezepte in einem Buch stehen.'**
  String get searchOfflineBookNote;

  /// Cookbook filter sheet when every book is already a filter.
  ///
  /// In de, this message translates to:
  /// **'Alle deine Bücher sind schon ausgewählt.'**
  String get searchBookAllChosen;

  /// Button next to the result count that opens the sort sheet; shows the current order (mockup 03-suche: 'Sortiert: passend').
  ///
  /// In de, this message translates to:
  /// **'Sortiert: {sort, select, relevance{passend} name{nach Name} lastCooked{zuletzt gekocht} mostCooked{am häufigsten gekocht} rating{nach Bewertung} newest{neueste zuerst} recentlyViewed{zuletzt angesehen} random{zufällig} other{passend}}'**
  String searchSortButton(String sort);

  /// Title of the sort sheet.
  ///
  /// In de, this message translates to:
  /// **'Sortieren'**
  String get searchSortTitle;

  /// Under the title of the sort sheet: Tandoor sorts by the user's own cook logs and views.
  ///
  /// In de, this message translates to:
  /// **'Zuletzt gekocht, Am häufigsten gekocht, Bewertung und Zuletzt angesehen zählen nur deine eigenen Kochprotokolle und Aufrufe.'**
  String get searchSortHint;

  /// A choice in the sort sheet.
  ///
  /// In de, this message translates to:
  /// **'{sort, select, relevance{Passend zur Suche} name{Name (A–Z)} lastCooked{Zuletzt gekocht} mostCooked{Am häufigsten gekocht} rating{Beste Bewertung} newest{Neueste zuerst} recentlyViewed{Zuletzt angesehen} random{Zufällig} other{Passend zur Suche}}'**
  String searchSortOption(String sort);

  /// Chip after the saved searches that saves the current search; also the title of its dialog.
  ///
  /// In de, this message translates to:
  /// **'Suche speichern'**
  String get searchSavedSave;

  /// Explanation in the save-search dialog.
  ///
  /// In de, this message translates to:
  /// **'Text und Filter werden unter diesem Namen in Tandoor gespeichert.'**
  String get searchSavedSaveHint;

  /// Label of the name field when saving or renaming a search.
  ///
  /// In de, this message translates to:
  /// **'Name'**
  String get searchSavedName;

  /// Error under an empty name field.
  ///
  /// In de, this message translates to:
  /// **'Gib einen Namen ein.'**
  String get searchSavedNameEmpty;

  /// Confirm button of the save-search and rename dialogs.
  ///
  /// In de, this message translates to:
  /// **'Speichern'**
  String get searchSavedConfirm;

  /// Message after a search was saved.
  ///
  /// In de, this message translates to:
  /// **'„{name}“ gespeichert'**
  String searchSavedSaved(String name);

  /// Message when saving, renaming or deleting a saved search failed; reason is an error message.
  ///
  /// In de, this message translates to:
  /// **'Das hat nicht geklappt. {reason}'**
  String searchSavedFailed(String reason);

  /// Button at the end of the saved searches that opens the list to rename and delete them.
  ///
  /// In de, this message translates to:
  /// **'Verwalten'**
  String get searchSavedManage;

  /// Title of the sheet that lists the saved searches.
  ///
  /// In de, this message translates to:
  /// **'Gespeicherte Suchen'**
  String get searchSavedManageTitle;

  /// Explanation under the title of the saved searches sheet.
  ///
  /// In de, this message translates to:
  /// **'Umbenennen und löschen kannst du deine eigenen; geteilte nur verwenden.'**
  String get searchSavedManageHint;

  /// Button and page title for making a new saved search.
  ///
  /// In de, this message translates to:
  /// **'Neue Suche'**
  String get searchSavedNew;

  /// Label of the text field in the form for a new saved search.
  ///
  /// In de, this message translates to:
  /// **'Suchbegriff (optional)'**
  String get searchSavedTerm;

  /// Error in the form for a new saved search that has neither text nor filters.
  ///
  /// In de, this message translates to:
  /// **'Gib einen Suchbegriff ein oder wähle einen Filter.'**
  String get searchSavedNoCriterion;

  /// Shown in the form for a new saved search when filters of the current search were left out.
  ///
  /// In de, this message translates to:
  /// **'Ein Teil deiner Suche fehlt hier, weil Tandoor ihn nicht speichern kann, zum Beispiel „Schnell“, „Vegan“ und „Vegetarisch“.'**
  String get searchSavedDropped;

  /// How many recipes the new saved search finds; opens them.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =0{Keine Rezepte gefunden} =1{1 Rezept ansehen} other{{count} Rezepte ansehen}}'**
  String searchSavedPreview(int count);

  /// Shown while the recipes a new saved search finds are counted.
  ///
  /// In de, this message translates to:
  /// **'Rezepte werden gezählt …'**
  String get searchSavedCounting;

  /// Shown when counting the recipes of a new saved search failed.
  ///
  /// In de, this message translates to:
  /// **'Rezepte konnten nicht gezählt werden'**
  String get searchSavedCountFailed;

  /// Title of the page with the recipes a new saved search finds.
  ///
  /// In de, this message translates to:
  /// **'Gefundene Rezepte'**
  String get searchSavedPreviewTitle;

  /// Saved searches sheet without any.
  ///
  /// In de, this message translates to:
  /// **'Du hast noch keine Suche gespeichert.'**
  String get searchSavedNone;

  /// Under a saved search someone else created.
  ///
  /// In de, this message translates to:
  /// **'Mit dir geteilt'**
  String get searchSavedShared;

  /// Title of the rename dialog.
  ///
  /// In de, this message translates to:
  /// **'Suche umbenennen'**
  String get searchSavedRenameTitle;

  /// Accessible label of the rename button of a saved search.
  ///
  /// In de, this message translates to:
  /// **'{name} umbenennen'**
  String searchSavedRenameLabel(String name);

  /// Accessible label of the delete button of a saved search.
  ///
  /// In de, this message translates to:
  /// **'{name} löschen'**
  String searchSavedDeleteLabel(String name);

  /// Title of the dialog that confirms deleting a saved search.
  ///
  /// In de, this message translates to:
  /// **'„{name}“ löschen?'**
  String searchSavedDeleteTitle(String name);

  /// Text of the dialog that confirms deleting a saved search.
  ///
  /// In de, this message translates to:
  /// **'Die Suche wird auch in Tandoor gelöscht, für alle, mit denen sie geteilt ist. Ein Kochbuch mit dieser Suche zeigt danach nur noch seine fest hinzugefügten Rezepte. Rezepte bleiben erhalten.'**
  String get searchSavedDeleteText;

  /// Confirm button of the delete dialog.
  ///
  /// In de, this message translates to:
  /// **'Löschen'**
  String get searchSavedDelete;

  /// Label of the filter chip of a saved search that the other chips can't show.
  ///
  /// In de, this message translates to:
  /// **'Gespeichert: {name}'**
  String searchSavedFilter(String name);

  /// Shown with offline results when a saved search the chips can't show is applied.
  ///
  /// In de, this message translates to:
  /// **'Offline lässt sich diese gespeicherte Suche nicht anwenden.'**
  String get searchOfflineSavedNote;

  /// Error under the name field when another saved search the user can see has that name.
  ///
  /// In de, this message translates to:
  /// **'Eine gespeicherte Suche mit diesem Namen gibt es schon.'**
  String get searchSavedNameTaken;

  /// Message when Tandoor refused a saved search's name, most likely because a saved search in the space (perhaps one the user can't see) has it.
  ///
  /// In de, this message translates to:
  /// **'Nicht gespeichert. In Tandoor gibt es den Namen vielleicht schon – versuch einen anderen.'**
  String get searchSavedNameConflict;

  /// Heading of the search when it picks a recipe for a day of the planner.
  ///
  /// In de, this message translates to:
  /// **'Rezept für {day}'**
  String searchPickTitle(String day);

  /// Button on the start and search screens that asks how to add a recipe, and the title of that sheet.
  ///
  /// In de, this message translates to:
  /// **'Rezept hinzufügen'**
  String get addRecipe;

  /// Choice when adding a recipe: write it in the editor.
  ///
  /// In de, this message translates to:
  /// **'Neu erstellen'**
  String get newRecipeCreate;

  /// Option when adding a recipe: read it from a web page.
  ///
  /// In de, this message translates to:
  /// **'Aus URL importieren'**
  String get newRecipeImportUrl;

  /// Choice when adding a recipe: paste its JSON-LD (schema.org Recipe).
  ///
  /// In de, this message translates to:
  /// **'Aus JSON-LD importieren'**
  String get newRecipeImport;

  /// Title of the screen that imports a recipe from JSON-LD.
  ///
  /// In de, this message translates to:
  /// **'Rezept importieren'**
  String get importTitle;

  /// Explains the import screen.
  ///
  /// In de, this message translates to:
  /// **'Füge das JSON-LD eines Rezepts ein (schema.org „Recipe“). Danach kannst du alles prüfen und ändern, gespeichert wird erst im Editor. Ein Foto wird nicht übernommen.'**
  String get importIntro;

  /// Title of the screen that imports a recipe from a web page.
  ///
  /// In de, this message translates to:
  /// **'Aus URL importieren'**
  String get importUrlTitle;

  /// Text on the screen that imports a recipe from a web page.
  ///
  /// In de, this message translates to:
  /// **'Füge die Adresse der Rezeptseite ein. Danach kannst du alles prüfen und ändern, gespeichert wird erst im Editor.'**
  String get importUrlIntro;

  /// Label of the field for the address of a recipe page.
  ///
  /// In de, this message translates to:
  /// **'URL'**
  String get importUrlLabel;

  /// Example in the empty field for the address of a recipe page.
  ///
  /// In de, this message translates to:
  /// **'https://…'**
  String get importUrlHint;

  /// Button that empties the field for the address of a recipe page.
  ///
  /// In de, this message translates to:
  /// **'URL löschen'**
  String get importUrlClear;

  /// Shown while the server reads a recipe page.
  ///
  /// In de, this message translates to:
  /// **'Tandoor liest die Seite …'**
  String get importUrlLoading;

  /// Error at the field for the address of a recipe page.
  ///
  /// In de, this message translates to:
  /// **'Das ist keine Webadresse. Sie beginnt mit http:// oder https://.'**
  String get importUrlInvalid;

  /// Error at the field for the address of a recipe page.
  ///
  /// In de, this message translates to:
  /// **'YouTube-Links und geteilte Tandoor-Rezepte kann Yumdoor nicht importieren.'**
  String get importUrlUnsupported;

  /// Error when importing a recipe from a web page.
  ///
  /// In de, this message translates to:
  /// **'Tandoor konnte die Seite nicht laden. Prüfe die Adresse. Manche Seiten lassen das Auslesen auch nicht zu.'**
  String get importUrlUnreachable;

  /// Error when importing a recipe from a web page.
  ///
  /// In de, this message translates to:
  /// **'Auf dieser Seite wurde kein Rezept gefunden.'**
  String get importUrlNoRecipe;

  /// Error when importing a recipe from a web page.
  ///
  /// In de, this message translates to:
  /// **'Tandoor konnte die Seite nicht verarbeiten. Vielleicht antwortet sie zu langsam.'**
  String get importUrlServerError;

  /// Title of the dialog shown when an imported recipe seems to exist already.
  ///
  /// In de, this message translates to:
  /// **'Rezept schon vorhanden'**
  String get importDuplicateTitle;

  /// Text of the dialog shown when an imported recipe seems to exist already.
  ///
  /// In de, this message translates to:
  /// **'„{name}“ gibt es bereits.'**
  String importDuplicateBody(String name);

  /// Opens the recipe that already exists instead of importing it again.
  ///
  /// In de, this message translates to:
  /// **'Vorhandenes öffnen'**
  String get importDuplicateOpen;

  /// Imports a recipe although it seems to exist already.
  ///
  /// In de, this message translates to:
  /// **'Trotzdem importieren'**
  String get importDuplicateAnyway;

  /// Notice in the editor after an import: how many values are missing or uncertain.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Angabe bitte prüfen} other{{count} Angaben bitte prüfen}}'**
  String reviewCount(int count);

  /// Notice in the editor after an import.
  ///
  /// In de, this message translates to:
  /// **'Keine Zutaten gefunden.'**
  String get reviewNoIngredients;

  /// Notice in the editor after an import.
  ///
  /// In de, this message translates to:
  /// **'Keine Zubereitung gefunden.'**
  String get reviewNoInstructions;

  /// Button that hides the notice about values to check after an import.
  ///
  /// In de, this message translates to:
  /// **'Als geprüft markieren'**
  String get reviewDone;

  /// Hint at an imported ingredient.
  ///
  /// In de, this message translates to:
  /// **'Zutat nicht erkannt'**
  String get reviewNoFood;

  /// Hint at an imported ingredient.
  ///
  /// In de, this message translates to:
  /// **'Menge prüfen'**
  String get reviewAmount;

  /// Hint at an imported ingredient the server doesn't have yet.
  ///
  /// In de, this message translates to:
  /// **'Neue Zutat, wird beim Speichern angelegt'**
  String get reviewNewFood;

  /// Hint at an imported ingredient whose unit the server doesn't have yet.
  ///
  /// In de, this message translates to:
  /// **'Neue Einheit, wird beim Speichern angelegt'**
  String get reviewNewUnit;

  /// Shown in place of the photo of a recipe imported from a web page.
  ///
  /// In de, this message translates to:
  /// **'Wird beim Speichern geladen'**
  String get editorImageImported;

  /// Label of the field for the pasted JSON-LD.
  ///
  /// In de, this message translates to:
  /// **'JSON-LD'**
  String get importFieldLabel;

  /// Hint in the field for the pasted JSON-LD.
  ///
  /// In de, this message translates to:
  /// **'Hier einfügen'**
  String get importFieldHint;

  /// Button that reads the pasted JSON-LD and opens the editor with it.
  ///
  /// In de, this message translates to:
  /// **'Importieren'**
  String get importAction;

  /// The import button while importing.
  ///
  /// In de, this message translates to:
  /// **'Importiert …'**
  String get importing;

  /// Error on the import screen when the text is no JSON.
  ///
  /// In de, this message translates to:
  /// **'Das ist kein gültiges JSON. Kopiere den ganzen Text, von der ersten bis zur letzten Klammer.'**
  String get importInvalidJson;

  /// Error on the import screen when the JSON has no recipe.
  ///
  /// In de, this message translates to:
  /// **'In diesem JSON steckt kein Rezept (schema.org „Recipe“).'**
  String get importNoRecipe;

  /// Error on the import screen when a request failed; reason is an error message.
  ///
  /// In de, this message translates to:
  /// **'Nicht importiert. {reason}'**
  String importFailed(String reason);

  /// Title of the question whether an import replaces the unsaved draft of another new recipe.
  ///
  /// In de, this message translates to:
  /// **'Entwurf ersetzen?'**
  String get importReplaceTitle;

  /// Body of that question.
  ///
  /// In de, this message translates to:
  /// **'Du hast noch einen ungespeicherten Entwurf für ein neues Rezept. Der Import ersetzt ihn.'**
  String get importReplaceBody;

  /// Confirms that the import replaces the draft.
  ///
  /// In de, this message translates to:
  /// **'Ersetzen'**
  String get importReplace;

  /// Leaves the recipe editor without saving.
  ///
  /// In de, this message translates to:
  /// **'Abbrechen'**
  String get editorCancel;

  /// Saves the recipe in the editor.
  ///
  /// In de, this message translates to:
  /// **'Speichern'**
  String get editorSave;

  /// Accessible label of the save button while saving.
  ///
  /// In de, this message translates to:
  /// **'Wird gespeichert …'**
  String get editorSaving;

  /// Title of the editor for an existing recipe; the recipe name is shown above it.
  ///
  /// In de, this message translates to:
  /// **'Bearbeiten'**
  String get editorTitleEdit;

  /// Title of the editor for a new recipe.
  ///
  /// In de, this message translates to:
  /// **'Neues Rezept'**
  String get editorTitleNew;

  /// Editor tab with the recipe's name, description, servings, times, keywords and source.
  ///
  /// In de, this message translates to:
  /// **'Allgemein'**
  String get editorTabGeneral;

  /// Editor tab for the ingredients.
  ///
  /// In de, this message translates to:
  /// **'Zutaten'**
  String get editorTabIngredients;

  /// Editor tab for the steps.
  ///
  /// In de, this message translates to:
  /// **'Schritte'**
  String get editorTabSteps;

  /// Editor tab for ingredients and steps together, on wide windows.
  ///
  /// In de, this message translates to:
  /// **'Zutaten & Schritte'**
  String get editorTabIngredientsSteps;

  /// Tooltip listing the editor's keyboard shortcuts.
  ///
  /// In de, this message translates to:
  /// **'Tastenkürzel: Strg/Cmd+S speichert, Esc bricht ab, Alt+1 bis Alt+3 wechseln den Tab, Alt+Pfeil hoch/runter verschiebt einen Schritt, Enter fügt eine Zutat hinzu.'**
  String get editorShortcuts;

  /// Empty state of the editor's step list.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Schritte. Füge unten den ersten hinzu.'**
  String get stepsEmpty;

  /// Adds an empty step at the end.
  ///
  /// In de, this message translates to:
  /// **'Schritt hinzufügen'**
  String get stepAdd;

  /// Preview of a collapsed step without instruction.
  ///
  /// In de, this message translates to:
  /// **'Noch kein Text'**
  String get stepEmptyPreview;

  /// Screen-reader label of a collapsed step card.
  ///
  /// In de, this message translates to:
  /// **'Schritt {number} aufklappen'**
  String stepExpand(int number);

  /// Screen-reader label of the header of an expanded step card.
  ///
  /// In de, this message translates to:
  /// **'Schritt {number} zuklappen'**
  String stepCollapse(int number);

  /// Tooltip and screen-reader label of the drag handle of a step.
  ///
  /// In de, this message translates to:
  /// **'Schritt {number} verschieben'**
  String stepDragHandle(int number);

  /// Tooltip of the menu button of a step.
  ///
  /// In de, this message translates to:
  /// **'Aktionen für Schritt {number}'**
  String stepActions(int number);

  /// Menu item: move the step one place up.
  ///
  /// In de, this message translates to:
  /// **'Nach oben'**
  String get stepMoveUp;

  /// Menu item: move the step one place down.
  ///
  /// In de, this message translates to:
  /// **'Nach unten'**
  String get stepMoveDown;

  /// Menu item and tooltip: delete the step.
  ///
  /// In de, this message translates to:
  /// **'Schritt löschen'**
  String get stepDelete;

  /// Title of the confirmation before a step with text or ingredients is deleted.
  ///
  /// In de, this message translates to:
  /// **'Schritt {number} löschen?'**
  String stepDeleteTitle(int number);

  /// Body of the confirmation before a step is deleted: its ingredients go with it. Count is the number of ingredients, which may be 0.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =0{Der Text dieses Schritts wird gelöscht.} =1{Der Text und die Zutat dieses Schritts werden gelöscht.} other{Der Text und die {count} Zutaten dieses Schritts werden gelöscht.}}'**
  String stepDeleteBody(int count);

  /// Label of the instruction field of a step.
  ///
  /// In de, this message translates to:
  /// **'Anleitung'**
  String get stepInstruction;

  /// Label of the optional heading of a step, which the recipe page groups the ingredients by.
  ///
  /// In de, this message translates to:
  /// **'Überschrift (optional)'**
  String get stepName;

  /// Label above the ingredient chips of a step.
  ///
  /// In de, this message translates to:
  /// **'Zutaten in diesem Schritt'**
  String get stepIngredients;

  /// Label of the dashed chip that adds an ingredient to a step; shown with a plus icon.
  ///
  /// In de, this message translates to:
  /// **'Zutat'**
  String get stepAddIngredient;

  /// Accessible name of the chip that adds an ingredient to a step.
  ///
  /// In de, this message translates to:
  /// **'Zutat zu Schritt {number} hinzufügen'**
  String stepAddIngredientTooltip(int number);

  /// Tooltip of the x on an ingredient chip.
  ///
  /// In de, this message translates to:
  /// **'{name} aus diesem Schritt entfernen'**
  String stepRemoveIngredient(String name);

  /// Tooltip of an ingredient chip, which opens a menu of steps to move it to.
  ///
  /// In de, this message translates to:
  /// **'{name} in einen anderen Schritt verschieben'**
  String stepMoveIngredient(String name);

  /// Menu item: move the ingredient to the step.
  ///
  /// In de, this message translates to:
  /// **'Nach Schritt {number}'**
  String stepMoveIngredientTo(int number);

  /// Label of the duration field of a step.
  ///
  /// In de, this message translates to:
  /// **'Dauer'**
  String get stepDuration;

  /// Unit after the duration field of a step: minutes.
  ///
  /// In de, this message translates to:
  /// **'Min'**
  String get stepDurationUnit;

  /// Note next to the duration field: cooking mode offers it as a timer.
  ///
  /// In de, this message translates to:
  /// **'wird als Timer angeboten'**
  String get stepDurationHelp;

  /// Snackbar after the ingredients of a step were reordered or one was removed, when its text refers to them by position.
  ///
  /// In de, this message translates to:
  /// **'Der Text von Schritt {number} verweist auf Zutaten nach ihrer Position (ingredients[0]). Prüfe, ob er noch passt.'**
  String stepTemplateWarning(int number);

  /// Label of the recipe name field.
  ///
  /// In de, this message translates to:
  /// **'Name'**
  String get editorName;

  /// Label of the description field.
  ///
  /// In de, this message translates to:
  /// **'Beschreibung'**
  String get editorDescription;

  /// Accessible name of the (i) button next to a text field that shows or hides how to emphasize words.
  ///
  /// In de, this message translates to:
  /// **'Hilfe zur Formatierung'**
  String get formattingHelp;

  /// Title of the explanation of how to emphasize words.
  ///
  /// In de, this message translates to:
  /// **'Text hervorheben'**
  String get formattingHelpTitle;

  /// Introduces the two examples of formattingHelpExample.
  ///
  /// In de, this message translates to:
  /// **'Setze Sternchen um ein Wort:'**
  String get formattingHelpIntro;

  /// The example word, shown between asterisks.
  ///
  /// In de, this message translates to:
  /// **'Wort'**
  String get formattingHelpWord;

  /// Between what is typed and how it looks: "**Wort** wird fett".
  ///
  /// In de, this message translates to:
  /// **'wird'**
  String get formattingHelpBecomes;

  /// The word "bold", shown in bold.
  ///
  /// In de, this message translates to:
  /// **'fett'**
  String get formattingHelpBold;

  /// The word "italic", shown in italics.
  ///
  /// In de, this message translates to:
  /// **'kursiv'**
  String get formattingHelpItalic;

  /// Label of the servings field (a number).
  ///
  /// In de, this message translates to:
  /// **'Portionen'**
  String get editorServings;

  /// Label of the field for what a serving is called.
  ///
  /// In de, this message translates to:
  /// **'Bezeichnung'**
  String get editorServingsText;

  /// Hint in the servings text field.
  ///
  /// In de, this message translates to:
  /// **'z. B. Stück'**
  String get editorServingsTextHint;

  /// Label of the working time field, in minutes.
  ///
  /// In de, this message translates to:
  /// **'Arbeitszeit (Min.)'**
  String get editorWorkingTime;

  /// Label of the waiting time field, in minutes.
  ///
  /// In de, this message translates to:
  /// **'Wartezeit (Min.)'**
  String get editorWaitingTime;

  /// Label of the keyword chips.
  ///
  /// In de, this message translates to:
  /// **'Stichwörter'**
  String get editorKeywords;

  /// Dashed chip that adds a keyword.
  ///
  /// In de, this message translates to:
  /// **'Stichwort'**
  String get editorAddKeyword;

  /// Accessible label of the chip that adds a keyword.
  ///
  /// In de, this message translates to:
  /// **'Stichwort hinzufügen'**
  String get editorAddKeywordTooltip;

  /// Accessible label of a keyword chip; tapping it removes the keyword.
  ///
  /// In de, this message translates to:
  /// **'{keyword} entfernen'**
  String editorRemoveKeyword(String keyword);

  /// Label of the source URL field.
  ///
  /// In de, this message translates to:
  /// **'Quelle'**
  String get editorSource;

  /// Hint in the source field.
  ///
  /// In de, this message translates to:
  /// **'https://…'**
  String get editorSourceHint;

  /// Error at the name field when it is empty.
  ///
  /// In de, this message translates to:
  /// **'Gib dem Rezept einen Namen.'**
  String get editorNameMissing;

  /// Error at a text field that is longer than Tandoor stores.
  ///
  /// In de, this message translates to:
  /// **'Höchstens {max} Zeichen.'**
  String editorTooLong(int max);

  /// Error at the servings field when it is empty or 0.
  ///
  /// In de, this message translates to:
  /// **'Mindestens 1.'**
  String get editorServingsTooSmall;

  /// Shown above the form when the draft has problems after trying to save.
  ///
  /// In de, this message translates to:
  /// **'Bitte prüf die markierten Felder.'**
  String get editorProblems;

  /// Shown when saving failed; the reason is one of the error messages. The edits stay.
  ///
  /// In de, this message translates to:
  /// **'Nicht gespeichert. {reason}'**
  String editorSaveFailed(String reason);

  /// Shown when Tandoor refused the save (403), e.g. for a guest. The edits stay on screen.
  ///
  /// In de, this message translates to:
  /// **'Nicht gespeichert: Du darfst dieses Rezept nicht ändern. Deine Änderungen sind noch da.'**
  String get editorForbidden;

  /// Shown when the recipe to edit doesn't exist (anymore) or can't be seen.
  ///
  /// In de, this message translates to:
  /// **'Dieses Rezept gibt es nicht mehr.'**
  String get editorRecipeGone;

  /// Snackbar after the recipe was saved.
  ///
  /// In de, this message translates to:
  /// **'Rezept gespeichert'**
  String get editorSaved;

  /// Title of the dialog when leaving the editor with unsaved changes.
  ///
  /// In de, this message translates to:
  /// **'Änderungen verwerfen?'**
  String get editorDiscardTitle;

  /// Body of the dialog when leaving the editor with unsaved changes.
  ///
  /// In de, this message translates to:
  /// **'Deine Änderungen an diesem Rezept sind noch nicht gespeichert.'**
  String get editorDiscardBody;

  /// Button: stay in the editor instead of leaving.
  ///
  /// In de, this message translates to:
  /// **'Weiter bearbeiten'**
  String get editorDiscardKeepEditing;

  /// Button: leave the editor and throw the unsaved changes away.
  ///
  /// In de, this message translates to:
  /// **'Verwerfen'**
  String get editorDiscard;

  /// Title of the dialog offering a draft kept on the device from an earlier visit to the editor.
  ///
  /// In de, this message translates to:
  /// **'Ungespeicherter Entwurf'**
  String get editorDraftTitle;

  /// Body of the draft dialog: when the draft was kept.
  ///
  /// In de, this message translates to:
  /// **'Du hast hier am {date} um {time} Änderungen gemacht, die nicht gespeichert sind.'**
  String editorDraftBody(String date, String time);

  /// Added to the draft dialog when the recipe on the server is newer than the draft.
  ///
  /// In de, this message translates to:
  /// **'Das Rezept wurde danach auf dem Server geändert. Speicherst du den Entwurf, überschreibt er diese Änderungen.'**
  String get editorDraftStale;

  /// Button of the draft dialog: continue with the draft.
  ///
  /// In de, this message translates to:
  /// **'Entwurf wiederherstellen'**
  String get editorDraftRestore;

  /// Button of the draft dialog: delete the draft and edit the recipe as saved.
  ///
  /// In de, this message translates to:
  /// **'Verwerfen'**
  String get editorDraftDiscard;

  /// Title of the sheet that adds a keyword to the recipe.
  ///
  /// In de, this message translates to:
  /// **'Stichwort hinzufügen'**
  String get keywordPickerTitle;

  /// Hint and accessible name of the keyword search field.
  ///
  /// In de, this message translates to:
  /// **'Stichwort suchen oder anlegen'**
  String get keywordPickerHint;

  /// Title of the sheet that picks the food of an ingredient; also the placeholder of an ingredient without food.
  ///
  /// In de, this message translates to:
  /// **'Zutat wählen'**
  String get foodPickerTitle;

  /// Hint and accessible name of the food search field.
  ///
  /// In de, this message translates to:
  /// **'Zutat suchen oder anlegen'**
  String get foodPickerHint;

  /// Title of the sheet that picks the unit of an ingredient.
  ///
  /// In de, this message translates to:
  /// **'Einheit wählen'**
  String get unitPickerTitle;

  /// Hint of the food picker when foods can't be created.
  ///
  /// In de, this message translates to:
  /// **'Zutat suchen'**
  String get foodPickerSearchHint;

  /// Hint of the unit picker where no new unit can be created.
  ///
  /// In de, this message translates to:
  /// **'Einheit suchen'**
  String get unitPickerSearchHint;

  /// Hint and accessible name of the unit search field.
  ///
  /// In de, this message translates to:
  /// **'Einheit suchen oder anlegen'**
  String get unitPickerHint;

  /// Above the ingredients in the editor: amounts are for the recipe's base servings.
  ///
  /// In de, this message translates to:
  /// **'Mengen für {servings} (Grundrezept)'**
  String ingredientsBaseServings(String servings);

  /// Empty state of the editor's ingredient list.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Zutaten. Gib unten eine Zeile ein, z. B. „200 g Karotten“.'**
  String get ingredientsEmpty;

  /// Accessible name of the ingredient entry field and title of the sheet that adds ingredients to a step.
  ///
  /// In de, this message translates to:
  /// **'Zutat hinzufügen'**
  String get ingredientEntryLabel;

  /// Hint of the ingredient entry field.
  ///
  /// In de, this message translates to:
  /// **'z. B. 200 g Karotten, geschält'**
  String get ingredientEntryHint;

  /// Tooltip of the button that adds the typed ingredient line.
  ///
  /// In de, this message translates to:
  /// **'Hinzufügen'**
  String get ingredientEntryAdd;

  /// Shown after a line was added.
  ///
  /// In de, this message translates to:
  /// **'{ingredient} hinzugefügt'**
  String ingredientEntryAdded(String ingredient);

  /// Shown when the ingredient parser could not split a line.
  ///
  /// In de, this message translates to:
  /// **'„{line}“ nicht erkannt und als Notiz übernommen. Tipp die Zeile an, um eine Zutat zu wählen.'**
  String ingredientEntryUnparsed(String line);

  /// Shown when parsing an ingredient line failed.
  ///
  /// In de, this message translates to:
  /// **'Nicht hinzugefügt. {reason}'**
  String ingredientEntryFailed(String reason);

  /// Shown when only an amount was typed as an ingredient line.
  ///
  /// In de, this message translates to:
  /// **'Hier fehlt die Zutat, z. B. „200 g Mehl“.'**
  String get ingredientEntryNoFood;

  /// Shown when adding an ingredient line failed and the next one is already typed.
  ///
  /// In de, this message translates to:
  /// **'„{line}“ nicht hinzugefügt. {reason}'**
  String ingredientEntryLineFailed(String line, String reason);

  /// Tooltip of the button that tries to add a failed ingredient line again.
  ///
  /// In de, this message translates to:
  /// **'„{line}“ erneut versuchen'**
  String ingredientEntryRetry(String line);

  /// Tooltip of the button that gives up a failed ingredient line.
  ///
  /// In de, this message translates to:
  /// **'„{line}“ verwerfen'**
  String ingredientEntryDiscard(String line);

  /// Closes the sheet that adds ingredients to a step.
  ///
  /// In de, this message translates to:
  /// **'Fertig'**
  String get ingredientEntryDone;

  /// Adds a section header (such as 'Für den Teig') to the ingredients.
  ///
  /// In de, this message translates to:
  /// **'Abschnitt hinzufügen'**
  String get ingredientAddHeader;

  /// Title of the sheet that adds or edits a section header.
  ///
  /// In de, this message translates to:
  /// **'Abschnitt'**
  String get ingredientHeaderTitle;

  /// Label of the section header text field.
  ///
  /// In de, this message translates to:
  /// **'Überschrift'**
  String get ingredientHeaderLabel;

  /// Hint of the section header text field.
  ///
  /// In de, this message translates to:
  /// **'z. B. Für den Teig'**
  String get ingredientHeaderHint;

  /// Title of the sheet that edits an ingredient.
  ///
  /// In de, this message translates to:
  /// **'Zutat bearbeiten'**
  String get ingredientEditTitle;

  /// Label of the amount field.
  ///
  /// In de, this message translates to:
  /// **'Menge'**
  String get ingredientAmount;

  /// Error of an amount field that holds no number.
  ///
  /// In de, this message translates to:
  /// **'Eine Zahl wie 1,5 oder ½.'**
  String get ingredientAmountInvalid;

  /// Label of the unit field.
  ///
  /// In de, this message translates to:
  /// **'Einheit'**
  String get ingredientUnit;

  /// Unit field of an ingredient without unit.
  ///
  /// In de, this message translates to:
  /// **'Keine'**
  String get ingredientNoUnit;

  /// Tooltip of the button that removes the unit.
  ///
  /// In de, this message translates to:
  /// **'Einheit entfernen'**
  String get ingredientRemoveUnit;

  /// Label of the food field.
  ///
  /// In de, this message translates to:
  /// **'Zutat'**
  String get ingredientFood;

  /// Label of the note field.
  ///
  /// In de, this message translates to:
  /// **'Notiz'**
  String get ingredientNote;

  /// Switch for an ingredient without amount, such as 'Salz nach Geschmack'.
  ///
  /// In de, this message translates to:
  /// **'Ohne Menge'**
  String get ingredientNoAmount;

  /// Applies the changes of the ingredient or section sheet to the recipe draft.
  ///
  /// In de, this message translates to:
  /// **'Übernehmen'**
  String get ingredientApply;

  /// Tooltip of the menu button of an ingredient row.
  ///
  /// In de, this message translates to:
  /// **'Aktionen für {name}'**
  String ingredientActions(String name);

  /// Menu item: edit the ingredient.
  ///
  /// In de, this message translates to:
  /// **'Bearbeiten'**
  String get ingredientEdit;

  /// Menu item: move the ingredient one place up.
  ///
  /// In de, this message translates to:
  /// **'Nach oben'**
  String get ingredientMoveUp;

  /// Menu item: move the ingredient one place down.
  ///
  /// In de, this message translates to:
  /// **'Nach unten'**
  String get ingredientMoveDown;

  /// Menu item: delete the ingredient.
  ///
  /// In de, this message translates to:
  /// **'Löschen'**
  String get ingredientDelete;

  /// Name of an ingredient row without food and note.
  ///
  /// In de, this message translates to:
  /// **'Ohne Zutat'**
  String get ingredientUnnamed;

  /// Creates a new keyword, food or unit with the typed name.
  ///
  /// In de, this message translates to:
  /// **'„{name}“ anlegen'**
  String pickerCreate(String name);

  /// Shown when creating a keyword, food or unit failed.
  ///
  /// In de, this message translates to:
  /// **'Nicht angelegt. {reason}'**
  String pickerCreateFailed(String reason);

  /// Heading of the recipe photo area in the Allgemein tab.
  ///
  /// In de, this message translates to:
  /// **'Bilder'**
  String get editorImage;

  /// Badge on the first picture of a recipe.
  ///
  /// In de, this message translates to:
  /// **'Titelbild'**
  String get pictureTitle;

  /// Tooltip of the "+" at the end of the recipe pictures.
  ///
  /// In de, this message translates to:
  /// **'Bild hinzufügen'**
  String get pictureAdd;

  /// Opens the photo library to choose one or more pictures.
  ///
  /// In de, this message translates to:
  /// **'Bilder auswählen'**
  String get picturesPick;

  /// Menu entry of a recipe picture.
  ///
  /// In de, this message translates to:
  /// **'Als Titelbild verwenden'**
  String get pictureMakeTitle;

  /// Menu entry that moves a recipe picture one place to the front.
  ///
  /// In de, this message translates to:
  /// **'Nach links'**
  String get pictureLeft;

  /// Menu entry that moves a recipe picture one place to the back.
  ///
  /// In de, this message translates to:
  /// **'Nach rechts'**
  String get pictureRight;

  /// Menu entry of a recipe picture.
  ///
  /// In de, this message translates to:
  /// **'Bild entfernen'**
  String get pictureRemove;

  /// Snackbar after removing a recipe picture, with undo.
  ///
  /// In de, this message translates to:
  /// **'Bild entfernt'**
  String get pictureRemoved;

  /// Brings the removed recipe picture back.
  ///
  /// In de, this message translates to:
  /// **'Rückgängig'**
  String get pictureUndo;

  /// Which of several pictures is shown.
  ///
  /// In de, this message translates to:
  /// **'Bild {number} von {count}'**
  String picturePosition(int number, int count);

  /// Why a recipe picture could not be saved.
  ///
  /// In de, this message translates to:
  /// **'Bild {number}: {reason}'**
  String pictureNotSaved(int number, String reason);

  /// Below changed recipe pictures.
  ///
  /// In de, this message translates to:
  /// **'Änderungen an den Bildern gelten erst nach dem Speichern.'**
  String get picturesPending;

  /// Progress of reading a chosen picture.
  ///
  /// In de, this message translates to:
  /// **'Bild wird vorbereitet'**
  String get pictureReading;

  /// Shown in the editor when some pictures could not be saved.
  ///
  /// In de, this message translates to:
  /// **'Rezept gespeichert, aber nicht alle Änderungen an den Bildern.'**
  String get picturesIncomplete;

  /// Accessible name of the recipe picture, which opens on the full screen.
  ///
  /// In de, this message translates to:
  /// **'Bild vergrößern'**
  String get pictureOpen;

  /// Closes the full-screen picture.
  ///
  /// In de, this message translates to:
  /// **'Schließen'**
  String get pictureClose;

  /// Button in the full-screen picture view.
  ///
  /// In de, this message translates to:
  /// **'Vorheriges Bild'**
  String get picturePrevious;

  /// Button in the full-screen picture view.
  ///
  /// In de, this message translates to:
  /// **'Nächstes Bild'**
  String get pictureNext;

  /// Button that opens the camera to take the recipe photo (phones and tablets).
  ///
  /// In de, this message translates to:
  /// **'Foto aufnehmen'**
  String get editorImageTakePhoto;

  /// Button that opens a file picker for the recipe photo.
  ///
  /// In de, this message translates to:
  /// **'Bild auswählen'**
  String get editorImagePick;

  /// Shown in the empty photo area on devices with a mouse: an image file can be dropped onto the window.
  ///
  /// In de, this message translates to:
  /// **'Du kannst Bilder auch hierher ziehen.'**
  String get editorImageDrop;

  /// Shown in the photo area while an image file is dragged over the window.
  ///
  /// In de, this message translates to:
  /// **'Loslassen, um die Bilder hinzuzufügen'**
  String get editorImageDropRelease;

  /// Shown when the chosen or dropped file is not a supported image.
  ///
  /// In de, this message translates to:
  /// **'Das ist kein Bild. Es gehen JPEG, PNG, WebP und GIF.'**
  String get editorImageNotAnImage;

  /// Shown when the chosen or dropped image is larger than the limit.
  ///
  /// In de, this message translates to:
  /// **'Das Bild ist größer als {megabytes} MB.'**
  String editorImageTooLarge(int megabytes);

  /// Shown when the chosen or dropped file could not be read (moved, folder, access revoked).
  ///
  /// In de, this message translates to:
  /// **'Die Datei ließ sich nicht lesen.'**
  String get editorImageUnreadable;

  /// Reason when the server (or a proxy before it) refused the photo as too large (HTTP 413).
  ///
  /// In de, this message translates to:
  /// **'Der Server nimmt so große Bilder nicht an.'**
  String get editorImageServerTooLarge;

  /// Reason when the photo upload failed without an answer from the server, right after the recipe itself was saved (a proxy refusing the size often resets the connection).
  ///
  /// In de, this message translates to:
  /// **'Die Verbindung brach beim Hochladen ab. Vielleicht ist das Bild zu groß für den Server.'**
  String get editorImageInterrupted;

  /// Danger button at the end of the editor's General tab, for an existing recipe.
  ///
  /// In de, this message translates to:
  /// **'Rezept löschen'**
  String get editorDelete;

  /// Title of the confirmation dialog.
  ///
  /// In de, this message translates to:
  /// **'Rezept löschen?'**
  String get editorDeleteTitle;

  /// Body of the delete confirmation; {name} is the recipe name.
  ///
  /// In de, this message translates to:
  /// **'„{name}“ wird endgültig gelöscht. Dazu gehören auch die Einträge im Kochprotokoll, im Essensplan, in Büchern und in Einkaufslisten. Das lässt sich nicht rückgängig machen.'**
  String editorDeleteBody(String name);

  /// Dialog button that cancels deleting the recipe.
  ///
  /// In de, this message translates to:
  /// **'Behalten'**
  String get editorDeleteKeep;

  /// Dialog button that deletes the recipe.
  ///
  /// In de, this message translates to:
  /// **'Endgültig löschen'**
  String get editorDeleteConfirm;

  /// Snackbar after the recipe was deleted.
  ///
  /// In de, this message translates to:
  /// **'Rezept gelöscht'**
  String get editorDeleted;

  /// Snackbar when deleting failed; {reason} is a sentence.
  ///
  /// In de, this message translates to:
  /// **'Nicht gelöscht. {reason}'**
  String editorDeleteFailed(String reason);

  /// Snackbar when the server refused deleting (403).
  ///
  /// In de, this message translates to:
  /// **'Nicht gelöscht: Du darfst dieses Rezept nicht löschen.'**
  String get editorDeleteForbidden;

  /// Snackbar when the server errors on deleting; the usual cause is a recipe used as a step of another one.
  ///
  /// In de, this message translates to:
  /// **'Nicht gelöscht: Vielleicht wird das Rezept in einem anderen Rezept als Schritt verwendet. Dann lässt Tandoor das Löschen nicht zu.'**
  String get editorDeleteInUse;

  /// Main navigation tab for recipe search (bottom bar or side rail).
  ///
  /// In de, this message translates to:
  /// **'Suchen'**
  String get navSearch;

  /// Main navigation tab for the week planner.
  ///
  /// In de, this message translates to:
  /// **'Planer'**
  String get navPlan;

  /// Main navigation tab for the shopping list.
  ///
  /// In de, this message translates to:
  /// **'Einkauf'**
  String get navShopping;

  /// Heading of the week planner tab.
  ///
  /// In de, this message translates to:
  /// **'Wochenplan'**
  String get navPlanTitle;

  /// Heading of the shopping list tab.
  ///
  /// In de, this message translates to:
  /// **'Einkaufsliste'**
  String get navShoppingTitle;

  /// Main navigation tab for the recipe books.
  ///
  /// In de, this message translates to:
  /// **'Bücher'**
  String get navBooks;

  /// Heading of the recipe books tab.
  ///
  /// In de, this message translates to:
  /// **'Kochbücher'**
  String get navBooksTitle;

  /// Under the books heading: how many books there are.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Buch} other{{count} Bücher}}'**
  String booksSummary(int count);

  /// Under the books heading: how many books there are, and how many of them others shared with the user.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Buch} other{{count} Bücher}} · {shared} mit dir geteilt'**
  String booksSummaryShared(int count, int shared);

  /// Under a book's name: the user created it.
  ///
  /// In de, this message translates to:
  /// **'von dir'**
  String get bookOwn;

  /// Under a book's name: who shared it with the user.
  ///
  /// In de, this message translates to:
  /// **'geteilt von {name}'**
  String bookSharedBy(String name);

  /// Accessibility label of the mark on a book that someone shared with the user.
  ///
  /// In de, this message translates to:
  /// **'geteilt'**
  String get bookSharedMark;

  /// Accessibility label of the mark on a book that also holds the recipes a saved search finds.
  ///
  /// In de, this message translates to:
  /// **'Dynamisches Buch'**
  String get bookDynamicMark;

  /// Accessibility label of the number of recipes on a book's tile.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Rezept} other{{count} Rezepte}}'**
  String bookRecipeCount(int count);

  /// Heading of the books tab when the user has no books and none were shared with them.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Kochbücher'**
  String get booksEmptyTitle;

  /// Hint under the empty books heading. "Neues Buch" is the name of the button that creates a book.
  ///
  /// In de, this message translates to:
  /// **'Mit \"Neues Buch\" legst du dein erstes Kochbuch an.'**
  String get booksEmptyHint;

  /// Heading of a book screen when the book holds no recipes.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Rezepte in diesem Buch'**
  String get bookEmptyTitle;

  /// Hint under the empty book heading.
  ///
  /// In de, this message translates to:
  /// **'Rezepte, die zu diesem Buch hinzugefügt werden, erscheinen hier.'**
  String get bookEmptyHint;

  /// Button on a book that opens the sheet to add recipes to it, and that sheet's title.
  ///
  /// In de, this message translates to:
  /// **'Rezept hinzufügen'**
  String get bookAddRecipe;

  /// Hint in the search field of the sheet that adds recipes to a book.
  ///
  /// In de, this message translates to:
  /// **'Rezept suchen…'**
  String get bookAddHint;

  /// Said in the sheet that adds recipes to a book after one was removed.
  ///
  /// In de, this message translates to:
  /// **'Aus {book} entfernt'**
  String bookRemovedFrom(String book);

  /// Like bookRemovedFrom, for a recipe the saved search of the book finds, too.
  ///
  /// In de, this message translates to:
  /// **'Aus {book} entfernt, gehört über die gespeicherte Suche aber weiter dazu'**
  String bookRemovedStillFound(String book);

  /// Accessible state of a recipe in the sheet that adds recipes to a book: only the saved search of the book finds it.
  ///
  /// In de, this message translates to:
  /// **'Über die gespeicherte Suche im Buch'**
  String get bookAddDynamic;

  /// Accessible label of the search field on a book.
  ///
  /// In de, this message translates to:
  /// **'Im Buch suchen'**
  String get bookSearchLabel;

  /// Hint in the search field on a book.
  ///
  /// In de, this message translates to:
  /// **'Im Buch suchen…'**
  String get bookSearchHint;

  /// How many recipes of the book match the search and filters.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Treffer} other{{count} Treffer}}'**
  String bookSearchCount(int count);

  /// Button that clears the search text and filters on a book.
  ///
  /// In de, this message translates to:
  /// **'Zurücksetzen'**
  String get bookSearchReset;

  /// Title when no recipe of the book matches the search and filters.
  ///
  /// In de, this message translates to:
  /// **'Nichts Passendes in diesem Buch'**
  String get bookSearchEmpty;

  /// Shown by web/loading.js, which has its own copy, while the web app loads: under the progress bar.
  ///
  /// In de, this message translates to:
  /// **'Deine Lieblingsrezepte werden geladen …'**
  String get webLoading;

  /// Shown by web/loading.js, which has its own copy, while the web app loads: when nothing has arrived for a while, above a retry button.
  ///
  /// In de, this message translates to:
  /// **'Das Laden dauert länger als sonst.'**
  String get webLoadingSlow;

  /// Shown by web/loading.js, which has its own copy, while the web app loads: when a file failed, above a retry button.
  ///
  /// In de, this message translates to:
  /// **'Yumdoor konnte nicht geladen werden. Prüfe deine Verbindung und versuch es nochmal.'**
  String get webLoadingFailed;

  /// Under the name of a book: how many recipes it has and who it is from.
  ///
  /// In de, this message translates to:
  /// **'{count} • {owner}'**
  String bookDetails(String count, String owner);

  /// Shown when the book that was opened does not exist or is not shared with the user.
  ///
  /// In de, this message translates to:
  /// **'Dieses Buch gibt es nicht.'**
  String get bookNotFound;

  /// Main navigation tab for the start screen (today's plan).
  ///
  /// In de, this message translates to:
  /// **'Start'**
  String get navHome;

  /// Heading of the start screen in the morning (5 to 11 o'clock).
  ///
  /// In de, this message translates to:
  /// **'Guten Morgen'**
  String get homeGreetingMorning;

  /// Heading of the start screen during the day (11 to 18 o'clock).
  ///
  /// In de, this message translates to:
  /// **'Guten Tag'**
  String get homeGreetingDay;

  /// Heading of the start screen in the evening and at night.
  ///
  /// In de, this message translates to:
  /// **'Guten Abend'**
  String get homeGreetingEvening;

  /// Today's date under the greeting on the start screen, e.g. 'Sonntag, 18. Oktober'.
  ///
  /// In de, this message translates to:
  /// **'{weekday}, {date}'**
  String homeDate(String weekday, String date);

  /// Label of the card with today's next meal on the start screen, with its meal type, e.g. 'Heute · Abendessen'.
  ///
  /// In de, this message translates to:
  /// **'Heute · {meal}'**
  String homeToday(String meal);

  /// After the duration of today's meal (e.g. '40 Min · alle Zutaten zu Hause'): no ingredient needs to be bought.
  ///
  /// In de, this message translates to:
  /// **'alle Zutaten zu Hause'**
  String get homeAllAtHome;

  /// After the duration of today's meal (e.g. '40 Min · 2 Zutaten fehlen'): how many ingredients are not on hand.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Zutat fehlt} other{{count} Zutaten fehlen}}'**
  String homeMissing(int count);

  /// Button on today's meal that opens the recipe with the planned servings.
  ///
  /// In de, this message translates to:
  /// **'Rezept ansehen'**
  String get homeViewRecipe;

  /// Button on today's meal that opens cooking mode with the planned servings.
  ///
  /// In de, this message translates to:
  /// **'Kochen starten'**
  String get homeStartCooking;

  /// Heading above today's other meals on the start screen.
  ///
  /// In de, this message translates to:
  /// **'Außerdem heute'**
  String get homeAlsoToday;

  /// Start screen when no meal is planned for today.
  ///
  /// In de, this message translates to:
  /// **'Für heute ist nichts geplant.'**
  String get homeNothingPlanned;

  /// Accessible label of the button that shows the week before.
  ///
  /// In de, this message translates to:
  /// **'Vorherige Woche'**
  String get planWeekPrevious;

  /// Accessible label of the button that shows the week after.
  ///
  /// In de, this message translates to:
  /// **'Nächste Woche'**
  String get planWeekNext;

  /// Under the date range of the planner while it shows the current week.
  ///
  /// In de, this message translates to:
  /// **'Diese Woche'**
  String get planThisWeek;

  /// Button under the date range that returns the planner to the current week.
  ///
  /// In de, this message translates to:
  /// **'Zu dieser Woche'**
  String get planBackToThisWeek;

  /// Button on a day of the planner that has no meals yet, and the label of the add button on days that have; opens the search to pick a recipe for that day.
  ///
  /// In de, this message translates to:
  /// **'Rezept planen'**
  String get planAddRecipe;

  /// Shown above the days of the planner when the week has no meals.
  ///
  /// In de, this message translates to:
  /// **'In dieser Woche ist noch nichts geplant.'**
  String get planEmptyWeek;

  /// Date range of the week shown in the planner, e.g. '19. Okt. – 25. Okt.'.
  ///
  /// In de, this message translates to:
  /// **'{from} – {to}'**
  String planRange(String from, String to);

  /// Meal type and servings of a planned meal, e.g. 'Abendessen · 4 Port.'.
  ///
  /// In de, this message translates to:
  /// **'{meal} · {servings} Port.'**
  String planMealLine(String meal, String servings);

  /// Accessible label of a day in the planner, e.g. 'Montag, 19. Okt.'.
  ///
  /// In de, this message translates to:
  /// **'{weekday}, {date}'**
  String planDayLabel(String weekday, String date);

  /// Accessible label of today in the planner.
  ///
  /// In de, this message translates to:
  /// **'Heute, {day}'**
  String planToday(String day);

  /// Under the planner title: plans are visible to the whole household.
  ///
  /// In de, this message translates to:
  /// **'Geteilt mit deinem Haushalt'**
  String get planSharedWithHousehold;

  /// Planner filter chip: show the meals of the whole household.
  ///
  /// In de, this message translates to:
  /// **'Alle'**
  String get planFilterAll;

  /// Planner filter chip: show only the meals the user planned.
  ///
  /// In de, this message translates to:
  /// **'Nur meine'**
  String get planFilterMine;

  /// On a planned meal that another household member planned.
  ///
  /// In de, this message translates to:
  /// **'Geplant von {name}'**
  String planPlannedBy(String name);

  /// On a planned meal of another household member whose name is unknown.
  ///
  /// In de, this message translates to:
  /// **'Von jemand anderem geplant'**
  String get planPlannedByOther;

  /// Title of the sheet that plans a recipe for a day and meal.
  ///
  /// In de, this message translates to:
  /// **'Einplanen'**
  String get planSheetTitle;

  /// Section label in the plan sheet above the days of the week.
  ///
  /// In de, this message translates to:
  /// **'Tag'**
  String get planSheetDay;

  /// Section label in the plan sheet above the meal types (breakfast, dinner, ...).
  ///
  /// In de, this message translates to:
  /// **'Mahlzeit'**
  String get planSheetMealType;

  /// Label of the servings picker in the plan sheet.
  ///
  /// In de, this message translates to:
  /// **'Portionen'**
  String get planSheetServings;

  /// Screen reader label of a day in the plan sheet that already has planned meals.
  ///
  /// In de, this message translates to:
  /// **'{day}, schon etwas geplant'**
  String planSheetDayHasPlans(String day);

  /// Switch in the plan sheet: put the ingredients that aren't on hand on the shopping list.
  ///
  /// In de, this message translates to:
  /// **'Fehlendes auf die Einkaufsliste'**
  String get planSheetAddMissing;

  /// Under the shopping switch in the plan sheet: how many ingredients aren't on hand.
  ///
  /// In de, this message translates to:
  /// **'{missing, plural, =1{1 von {total} Zutaten kommt auf die Liste} other{{missing} von {total} Zutaten kommen auf die Liste}}'**
  String planSheetMissing(int missing, int total);

  /// Under the disabled shopping switch in the plan sheet: every ingredient is on hand.
  ///
  /// In de, this message translates to:
  /// **'Alle Zutaten habt ihr normalerweise zuhause.'**
  String get planSheetNothingMissing;

  /// Under the disabled shopping switch in the plan sheet: the recipe has nothing to buy.
  ///
  /// In de, this message translates to:
  /// **'Das Rezept hat keine Zutaten für die Einkaufsliste.'**
  String get planSheetNoIngredients;

  /// Under the disabled shopping switch in the plan sheet: loading the recipe failed.
  ///
  /// In de, this message translates to:
  /// **'Die Zutaten konnten nicht geladen werden.'**
  String get planSheetIngredientsFailed;

  /// Hint in the field for a new meal type's name.
  ///
  /// In de, this message translates to:
  /// **'z. B. Dessert'**
  String get planSheetMealTypeHint;

  /// A usual meal, offered when planning even if the server has no meal type for it. The server gets this name then.
  ///
  /// In de, this message translates to:
  /// **'Frühstück'**
  String get mealBreakfast;

  /// See mealBreakfast.
  ///
  /// In de, this message translates to:
  /// **'Mittag'**
  String get mealLunch;

  /// See mealBreakfast.
  ///
  /// In de, this message translates to:
  /// **'Abend'**
  String get mealDinner;

  /// See mealBreakfast.
  ///
  /// In de, this message translates to:
  /// **'Snack'**
  String get mealSnack;

  /// Chip after the meal types that adds one.
  ///
  /// In de, this message translates to:
  /// **'Neu'**
  String get mealTypeNew;

  /// Accessible name of the "Neu" chip.
  ///
  /// In de, this message translates to:
  /// **'Neue Mahlzeit hinzufügen'**
  String get mealTypeNewTooltip;

  /// Title of the dialog that adds a meal type.
  ///
  /// In de, this message translates to:
  /// **'Neue Mahlzeit'**
  String get mealTypeNewTitle;

  /// Label of the name field in that dialog.
  ///
  /// In de, this message translates to:
  /// **'Name'**
  String get mealTypeNewName;

  /// Button that adds the meal type.
  ///
  /// In de, this message translates to:
  /// **'Hinzufügen'**
  String get mealTypeNewAdd;

  /// Error in that dialog.
  ///
  /// In de, this message translates to:
  /// **'Gib einen Namen ein.'**
  String get mealTypeNewEmpty;

  /// Error in that dialog.
  ///
  /// In de, this message translates to:
  /// **'Diese Mahlzeit gibt es schon.'**
  String get mealTypeNewExists;

  /// Error in the plan sheet when creating a meal type failed.
  ///
  /// In de, this message translates to:
  /// **'Die Mahlzeit wurde nicht angelegt. {reason}'**
  String planSheetMealTypeCreateFailed(String reason);

  /// Button in the plan sheet that saves the plan. The day is a weekday (Mittwoch) or a short date (Mi, 2. Dez.).
  ///
  /// In de, this message translates to:
  /// **'Für {day} einplanen'**
  String planSheetSubmit(String day);

  /// Button in the plan sheet that saves the plan for today.
  ///
  /// In de, this message translates to:
  /// **'Für heute einplanen'**
  String get planSheetSubmitToday;

  /// Error in the plan sheet when saving the plan failed.
  ///
  /// In de, this message translates to:
  /// **'Nicht eingeplant. {reason}'**
  String planSheetSaveFailed(String reason);

  /// Snackbar after planning a recipe.
  ///
  /// In de, this message translates to:
  /// **'Für {day} eingeplant.'**
  String planSaved(String day);

  /// Snackbar after planning a recipe and adding its missing ingredients to the shopping list.
  ///
  /// In de, this message translates to:
  /// **'Für {day} eingeplant, Fehlendes steht auf der Einkaufsliste.'**
  String planSavedWithShopping(String day);

  /// Snackbar when the plan was saved but adding its ingredients to the shopping list failed.
  ///
  /// In de, this message translates to:
  /// **'Für {day} eingeplant, aber nicht auf die Einkaufsliste gesetzt. {reason}'**
  String planSavedShoppingFailed(String day, String reason);

  /// Snackbar action after planning: opens the planner at that week.
  ///
  /// In de, this message translates to:
  /// **'Zum Plan'**
  String get planSavedOpen;

  /// Accessible label of the menu button on a planned meal.
  ///
  /// In de, this message translates to:
  /// **'Optionen für {name}'**
  String planMealMenu(String name);

  /// Menu item of a planned meal: opens the sheet to change its day, meal and servings.
  ///
  /// In de, this message translates to:
  /// **'Bearbeiten'**
  String get planEdit;

  /// Menu item of a planned meal: picks another day for it (the keyboard alternative to dragging).
  ///
  /// In de, this message translates to:
  /// **'Verschieben'**
  String get planMove;

  /// Menu item of a planned meal, and the button that confirms deleting it.
  ///
  /// In de, this message translates to:
  /// **'Löschen'**
  String get planDelete;

  /// Shown on a day of the planner while a meal is dragged over it.
  ///
  /// In de, this message translates to:
  /// **'Hier ablegen'**
  String get planDropHere;

  /// Snackbar after a planned meal was moved to another day.
  ///
  /// In de, this message translates to:
  /// **'Auf {day} verschoben.'**
  String planMoved(String day);

  /// Snackbar when moving a planned meal failed; the meal is back on its day.
  ///
  /// In de, this message translates to:
  /// **'Nicht verschoben. {reason}'**
  String planMoveFailed(String reason);

  /// Title of the sheet that moves a planned meal to another day.
  ///
  /// In de, this message translates to:
  /// **'Mahlzeit verschieben'**
  String get planMoveTitle;

  /// Button in the move sheet.
  ///
  /// In de, this message translates to:
  /// **'Auf {day} verschieben'**
  String planMoveSubmit(String day);

  /// Title of the sheet that changes a planned meal.
  ///
  /// In de, this message translates to:
  /// **'Mahlzeit bearbeiten'**
  String get planEditTitle;

  /// Button that saves the changes to a planned meal.
  ///
  /// In de, this message translates to:
  /// **'Speichern'**
  String get planEditSave;

  /// Note in the edit sheet for a planned meal whose ingredients are on the shopping list.
  ///
  /// In de, this message translates to:
  /// **'Steht auf der Einkaufsliste. Änderst du die Portionen, passen sich die Mengen dort an.'**
  String get planEditShoppingNote;

  /// Snackbar after changes to a planned meal were saved.
  ///
  /// In de, this message translates to:
  /// **'Gespeichert.'**
  String get planEditSaved;

  /// Error when saving the changes to a planned meal failed.
  ///
  /// In de, this message translates to:
  /// **'Nicht gespeichert. {reason}'**
  String planEditFailed(String reason);

  /// Title of the dialog that confirms deleting a planned meal.
  ///
  /// In de, this message translates to:
  /// **'Mahlzeit löschen?'**
  String get planDeleteTitle;

  /// Body of the dialog that confirms deleting a planned meal.
  ///
  /// In de, this message translates to:
  /// **'„{name}“ wird für alle im Haushalt aus dem Plan gelöscht.'**
  String planDeleteBody(String name);

  /// Body of the dialog that confirms deleting a planned meal whose ingredients are on the shopping list (Tandoor deletes them with it).
  ///
  /// In de, this message translates to:
  /// **'„{name}“ wird für alle im Haushalt aus dem Plan gelöscht, und seine Zutaten verschwinden von der Einkaufsliste.'**
  String planDeleteBodyShopping(String name);

  /// Button that closes the delete dialog without deleting.
  ///
  /// In de, this message translates to:
  /// **'Behalten'**
  String get planDeleteKeep;

  /// Snackbar after a planned meal was deleted.
  ///
  /// In de, this message translates to:
  /// **'Aus dem Plan gelöscht.'**
  String get planDeleted;

  /// Snackbar when deleting a planned meal failed.
  ///
  /// In de, this message translates to:
  /// **'Nicht gelöscht. {reason}'**
  String planDeleteFailed(String reason);

  /// Servings with decimals in the recipe's own word for servings, e.g. '2,5 Stück'.
  ///
  /// In de, this message translates to:
  /// **'{servings} {unit}'**
  String planServingsCustom(String servings, String unit);

  /// Title of the card under the week planner that puts the week's meals on the shopping list.
  ///
  /// In de, this message translates to:
  /// **'Einkauf für die Woche'**
  String get planWeekShoppingTitle;

  /// Counts on the week shopping card: ingredients still to put on the list, and ingredients at home.
  ///
  /// In de, this message translates to:
  /// **'{needed, plural, =1{1 Zutat} other{{needed} Zutaten}} · {onHand} normalerweise zuhause'**
  String planWeekShoppingCount(int needed, int onHand);

  /// Week shopping card while the ingredients are counted.
  ///
  /// In de, this message translates to:
  /// **'Zutaten werden gezählt …'**
  String get planWeekShoppingCounting;

  /// Week shopping card when loading the recipes failed.
  ///
  /// In de, this message translates to:
  /// **'Die Zutaten konnten nicht gezählt werden.'**
  String get planWeekShoppingCountFailed;

  /// Week shopping card when every planned meal of the week is on the shopping list.
  ///
  /// In de, this message translates to:
  /// **'Alles für diese Woche steht schon auf der Liste.'**
  String get planWeekShoppingDone;

  /// Button of the week shopping card that puts the week's ingredients on the shopping list.
  ///
  /// In de, this message translates to:
  /// **'Alles auf die Liste'**
  String get planWeekShoppingAdd;

  /// Button of the week shopping card that opens the shopping list.
  ///
  /// In de, this message translates to:
  /// **'Zur Liste'**
  String get planWeekShoppingOpen;

  /// Progress while the week's meals are put on the shopping list.
  ///
  /// In de, this message translates to:
  /// **'Mahlzeit {done} von {total} …'**
  String planWeekShoppingProgress(int done, int total);

  /// Week shopping card after some meals could not be added; the rest was added.
  ///
  /// In de, this message translates to:
  /// **'Nicht auf die Liste gekommen: {meals}. Die anderen stehen drauf.'**
  String planWeekShoppingFailed(String meals);

  /// Under the shopping list heading: the list is the household's, and how many rows are still open.
  ///
  /// In de, this message translates to:
  /// **'Geteilt mit deinem Haushalt · {count} offen'**
  String shoppingShared(int count);

  /// Button on the shopping list that opens the supermarket picker, with the chosen one.
  ///
  /// In de, this message translates to:
  /// **'Supermarkt: {name}'**
  String shoppingSupermarket(String name);

  /// Button on the shopping list that opens the supermarket picker while none is chosen.
  ///
  /// In de, this message translates to:
  /// **'Supermarkt wählen'**
  String get shoppingSupermarketNone;

  /// Title of the supermarket picker sheet.
  ///
  /// In de, this message translates to:
  /// **'Supermarkt'**
  String get shoppingSupermarketTitle;

  /// Explains the supermarket picker.
  ///
  /// In de, this message translates to:
  /// **'Die Abteilungen kommen in der Reihenfolge dieses Ladens. Gilt nur auf diesem Gerät.'**
  String get shoppingSupermarketHint;

  /// Option of the supermarket picker that sorts the sections by name.
  ///
  /// In de, this message translates to:
  /// **'Keiner (Abteilungen nach Name)'**
  String get shoppingSupermarketByName;

  /// Shopping list section of foods without a supermarket category.
  ///
  /// In de, this message translates to:
  /// **'Sonstiges'**
  String get shoppingUncategorized;

  /// Under a shopping list item someone put on the list by hand.
  ///
  /// In de, this message translates to:
  /// **'von {names} hinzugefügt'**
  String shoppingAddedBy(String names);

  /// The current user in shoppingAddedBy ("von dir hinzugefügt").
  ///
  /// In de, this message translates to:
  /// **'dir'**
  String get shoppingAddedByMe;

  /// Joins the last two names of a list of people.
  ///
  /// In de, this message translates to:
  /// **'{first} und {last}'**
  String shoppingNamesAnd(String first, String last);

  /// Amount of a merged shopping item where some entries have no amount.
  ///
  /// In de, this message translates to:
  /// **'{amount} +'**
  String shoppingAmountMore(String amount);

  /// Section at the top of the shopping list: items added without a connection.
  ///
  /// In de, this message translates to:
  /// **'Noch nicht gesendet'**
  String get shoppingUnsent;

  /// In the sheet of an item added without a connection.
  ///
  /// In de, this message translates to:
  /// **'Dieser Artikel ist noch nicht in Tandoor. Er wird gesendet, sobald du wieder verbunden bist.'**
  String get shoppingUnsentHint;

  /// Snackbar after adding an item without a connection.
  ///
  /// In de, this message translates to:
  /// **'{name} ist notiert und wird gesendet, sobald du wieder verbunden bist.'**
  String shoppingKept(String name);

  /// Snackbar when an unsent item was changed or deleted just after it was sent.
  ///
  /// In de, this message translates to:
  /// **'{name} ist inzwischen gesendet. Du findest es in der Liste.'**
  String shoppingUnsentGone(String name);

  /// Under an item the server did not take, with the reason.
  ///
  /// In de, this message translates to:
  /// **'Nicht gesendet. {reason}'**
  String shoppingUnsentRefused(String reason);

  /// Under an unsent item whose text has no name.
  ///
  /// In de, this message translates to:
  /// **'Das habe ich nicht verstanden. Versuch es mit Menge und Artikel, etwa „2 Zitronen“.'**
  String get shoppingUnsentUnparsed;

  /// Why an action on an item that is already in Tandoor is disabled offline.
  ///
  /// In de, this message translates to:
  /// **'Offline kannst du Artikel nur hinzufügen und abhaken. Alles andere geht wieder, sobald du verbunden bist.'**
  String get shoppingOfflineDisabled;

  /// Header of the collapsible section of checked-off shopping items.
  ///
  /// In de, this message translates to:
  /// **'Erledigt · {count}'**
  String shoppingDone(int count);

  /// Shopping list without any items.
  ///
  /// In de, this message translates to:
  /// **'Die Einkaufsliste ist leer.'**
  String get shoppingEmpty;

  /// Under shoppingEmpty: where items come from.
  ///
  /// In de, this message translates to:
  /// **'Zutaten kommen vom Rezept oder aus dem Wochenplan auf die Liste.'**
  String get shoppingEmptyHint;

  /// Shopping list whose items are all checked off.
  ///
  /// In de, this message translates to:
  /// **'Alles erledigt.'**
  String get shoppingAllDone;

  /// Snackbar after checking off a shopping item, with an undo action.
  ///
  /// In de, this message translates to:
  /// **'{name} abgehakt'**
  String shoppingChecked(String name);

  /// Snackbar after unchecking a shopping item, with an undo action.
  ///
  /// In de, this message translates to:
  /// **'{name} wieder auf der Liste'**
  String shoppingUnchecked(String name);

  /// Snackbar action that takes back a check-off.
  ///
  /// In de, this message translates to:
  /// **'Rückgängig'**
  String get shoppingUndo;

  /// Small mark on a shopping row checked off (or back on) offline, not sent to the server yet.
  ///
  /// In de, this message translates to:
  /// **'wird synchronisiert'**
  String get shoppingSyncing;

  /// Line above the shopping list: how many rows were checked off (or back on) offline and are not sent yet.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Änderung noch nicht gesendet} other{{count} Änderungen noch nicht gesendet}}'**
  String shoppingPending(int count);

  /// Snackbar when checking off failed; the item is back on the list.
  ///
  /// In de, this message translates to:
  /// **'{name} nicht abgehakt. {reason}'**
  String shoppingCheckFailed(String name, String reason);

  /// Snackbar when unchecking failed; the item stays done.
  ///
  /// In de, this message translates to:
  /// **'{name} nicht wieder auf die Liste gesetzt. {reason}'**
  String shoppingUncheckFailed(String name, String reason);

  /// Snackbar when pulling to refresh the shopping list failed.
  ///
  /// In de, this message translates to:
  /// **'Nicht aktualisiert. {reason}'**
  String shoppingRefreshFailed(String reason);

  /// Note on a shopping list that Tandoor cut off at its maximum, keeping the oldest entries.
  ///
  /// In de, this message translates to:
  /// **'Tandoor schickt höchstens {count} Einträge. Die neuesten fehlen hier vielleicht.'**
  String shoppingTruncated(int count);

  /// Accessible name of the field that adds a shopping item by hand.
  ///
  /// In de, this message translates to:
  /// **'Artikel hinzufügen'**
  String get shoppingAddLabel;

  /// Button inside the field that adds a shopping item by hand.
  ///
  /// In de, this message translates to:
  /// **'Hinzufügen'**
  String get shoppingAddButton;

  /// Hint of the field that adds a shopping item by hand: an example with amount, unit, food and a note after a comma.
  ///
  /// In de, this message translates to:
  /// **'z. B. 500 g Mehl, Nr. 405'**
  String get shoppingAddHint;

  /// Snackbar after adding an item by hand.
  ///
  /// In de, this message translates to:
  /// **'{name} auf die Liste gesetzt'**
  String shoppingAdded(String name);

  /// Snackbar when adding an item by hand failed.
  ///
  /// In de, this message translates to:
  /// **'„{name}“ nicht hinzugefügt. {reason}'**
  String shoppingAddFailed(String name, String reason);

  /// Snackbar when the typed line has no food, such as only an amount.
  ///
  /// In de, this message translates to:
  /// **'„{text}“ habe ich nicht verstanden. Versuch es mit Menge und Artikel, etwa „2 Zitronen“.'**
  String shoppingAddUnparsed(String text);

  /// Accessible name of the button that opens the actions of a shopping row.
  ///
  /// In de, this message translates to:
  /// **'Mehr zu {name}'**
  String shoppingActions(String name);

  /// Accessible name and tooltip of the toggle button next to the shopping list heading that shows, under each item, the recipes it is for and who added it. Off by default; selected while on.
  ///
  /// In de, this message translates to:
  /// **'Herkunft der Artikel'**
  String get shoppingShowSources;

  /// Foods the household usually has at home: title of their page, switch in the menu of a shopping list row, and label of such an ingredient when a recipe goes on the list.
  ///
  /// In de, this message translates to:
  /// **'Normalerweise zuhause'**
  String get staplesTitle;

  /// Accessible label of the (i) button on the "Normalerweise zuhause" page.
  ///
  /// In de, this message translates to:
  /// **'Erklärung'**
  String get staplesInfoLabel;

  /// What the (i) button on the "Normalerweise zuhause" page explains.
  ///
  /// In de, this message translates to:
  /// **'Diese Dinge habt ihr normalerweise zuhause. Bei Rezepten werden sie nicht automatisch eingekauft.'**
  String get staplesInfo;

  /// Hint and accessible label of the search field on the "Normalerweise zuhause" page.
  ///
  /// In de, this message translates to:
  /// **'Suchen oder hinzufügen'**
  String get staplesSearch;

  /// Heading above search results that aren't usually at home yet.
  ///
  /// In de, this message translates to:
  /// **'Hinzufügen'**
  String get staplesAddHeading;

  /// Search result on the "Normalerweise zuhause" page for a food Tandoor doesn't have yet.
  ///
  /// In de, this message translates to:
  /// **'„{name}“ neu anlegen'**
  String staplesCreate(String name);

  /// Accessible label of a search result that isn't usually at home yet.
  ///
  /// In de, this message translates to:
  /// **'{name} zu „Normalerweise zuhause“ hinzufügen'**
  String staplesAdd(String name);

  /// Accessible label of the ✕ button of a food.
  ///
  /// In de, this message translates to:
  /// **'{name} aus „Normalerweise zuhause“ entfernen'**
  String staplesRemove(String name);

  /// Accessible label of the cart button of a food.
  ///
  /// In de, this message translates to:
  /// **'{name} auf die Einkaufsliste setzen'**
  String staplesBuy(String name);

  /// Accessible label of the cart button, and message after tapping it, when the food is on the list.
  ///
  /// In de, this message translates to:
  /// **'{name} steht schon auf der Einkaufsliste'**
  String staplesOnList(String name);

  /// Snackbar after tagging a food.
  ///
  /// In de, this message translates to:
  /// **'Zu „Normalerweise zuhause“ hinzugefügt'**
  String get staplesAdded;

  /// Snackbar after removing the tag of a food.
  ///
  /// In de, this message translates to:
  /// **'{name} aus „Normalerweise zuhause“ entfernt'**
  String staplesRemoved(String name);

  /// Snackbar when a food couldn't be tagged or its tag not removed.
  ///
  /// In de, this message translates to:
  /// **'„{name}“ nicht geändert. {reason}'**
  String staplesFailed(String name, String reason);

  /// Above the basics to choose from while no food is tagged.
  ///
  /// In de, this message translates to:
  /// **'Hier steht noch nichts. Was davon habt ihr normalerweise zuhause?'**
  String get staplesEmpty;

  /// The basics to choose from while no food is tagged, separated by a comma and a space.
  ///
  /// In de, this message translates to:
  /// **'Salz, Pfeffer, Öl, Mehl, Zucker'**
  String get staplesBasics;

  /// Button under the basics to choose from.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =0{Hinzufügen} =1{1 Lebensmittel hinzufügen} other{{count} Lebensmittel hinzufügen}}'**
  String staplesAddSelected(int count);

  /// On the "Normalerweise zuhause" page when nothing matches and nothing can be created.
  ///
  /// In de, this message translates to:
  /// **'Nichts gefunden.'**
  String get staplesNoneFound;

  /// Shopping row action: removes the row's entries.
  ///
  /// In de, this message translates to:
  /// **'Löschen'**
  String get shoppingDelete;

  /// Action of an open shopping row, and the title of the sheet it opens.
  ///
  /// In de, this message translates to:
  /// **'Artikel bearbeiten'**
  String get shoppingEdit;

  /// Label of the name field when editing a shopping item.
  ///
  /// In de, this message translates to:
  /// **'Artikel'**
  String get shoppingEditName;

  /// Title of the sheet that finds or names a shopping item.
  ///
  /// In de, this message translates to:
  /// **'Artikel wählen'**
  String get shoppingItemPickerTitle;

  /// Hint of the search field in that sheet.
  ///
  /// In de, this message translates to:
  /// **'Artikel suchen oder benennen'**
  String get shoppingItemPickerHint;

  /// Row that takes the typed text as the name of the shopping item.
  ///
  /// In de, this message translates to:
  /// **'„{name}“ verwenden'**
  String shoppingItemPickerUse(String name);

  /// Button of the "Artikel bearbeiten" sheet for a suggestion that isn't on the list yet.
  ///
  /// In de, this message translates to:
  /// **'Hinzufügen'**
  String get shoppingEditAdd;

  /// In the "Artikel bearbeiten" sheet when a suggestion couldn't be added.
  ///
  /// In de, this message translates to:
  /// **'Nicht hinzugefügt. {reason}'**
  String shoppingEditAddFailed(String reason);

  /// Explains what editing a shopping item does, shown on demand.
  ///
  /// In de, this message translates to:
  /// **'Änderungen gelten für den ganzen Haushalt. Die Kategorie gehört zum Artikel: Sie gilt für alle in diesem Tandoor-Space, auf jeder Liste und auch künftig. Neue Artikel werden in Tandoor als Zutat angelegt. Rezepte bleiben unverändert.'**
  String get shoppingEditInfo;

  /// Error under the note of a shopping item when the note is too long.
  ///
  /// In de, this message translates to:
  /// **'Die Notiz darf höchstens {max} Zeichen haben.'**
  String shoppingNoteTooLong(int max);

  /// Error when the name of a shopping item is too long.
  ///
  /// In de, this message translates to:
  /// **'Der Artikel darf höchstens {max} Zeichen haben.'**
  String shoppingNameTooLong(int max);

  /// Snackbar when a typed shopping item's note is too long.
  ///
  /// In de, this message translates to:
  /// **'„{text}“ nicht hinzugefügt: Die Notiz nach dem Komma darf höchstens {max} Zeichen haben.'**
  String shoppingAddNoteTooLong(String text, int max);

  /// In the sheet when saving a shopping item failed.
  ///
  /// In de, this message translates to:
  /// **'Nicht gespeichert. {reason}'**
  String shoppingEditFailed(String reason);

  /// Asks before closing the sheet with unsaved changes.
  ///
  /// In de, this message translates to:
  /// **'Deine Änderungen an diesem Artikel sind noch nicht gespeichert.'**
  String get shoppingEditDiscardBody;

  /// Snackbar after editing a shopping item.
  ///
  /// In de, this message translates to:
  /// **'{name} geändert'**
  String shoppingEdited(String name);

  /// Snackbar when saving a shopping item changed nothing, e.g. only the case of its name.
  ///
  /// In de, this message translates to:
  /// **'{name} ist unverändert: In Tandoor steht es schon so.'**
  String shoppingEditNothing(String name);

  /// Snackbar when the item was checked off (by someone else) while it was edited; checked items are not changed.
  ///
  /// In de, this message translates to:
  /// **'{name} wurde inzwischen ab- oder wieder angehakt und nicht geändert.'**
  String shoppingEditChecked(String name);

  /// Label of the supermarket category field when editing a shopping item.
  ///
  /// In de, this message translates to:
  /// **'Kategorie'**
  String get shoppingCategoryLabel;

  /// Accessible name of the (i) button that shows or hides an explanation in a sheet.
  ///
  /// In de, this message translates to:
  /// **'Hinweis'**
  String get sheetInfo;

  /// Label of the name field in the dialog for a new category.
  ///
  /// In de, this message translates to:
  /// **'Name'**
  String get shoppingCategoryNameLabel;

  /// Error under the empty name field of the dialog for a new category.
  ///
  /// In de, this message translates to:
  /// **'Gib einen Namen ein.'**
  String get shoppingCategoryNameEmpty;

  /// Error under the name field of the dialog for a new category when the name is longer than Tandoor allows.
  ///
  /// In de, this message translates to:
  /// **'Höchstens {max} Zeichen.'**
  String shoppingCategoryNameTooLong(int max);

  /// Shopping row action: moves the row's food into the shopping items group, so it no longer shows up as an ingredient.
  ///
  /// In de, this message translates to:
  /// **'Kein Lebensmittel'**
  String get shoppingNotFood;

  /// Shown in a shopping row's actions instead of 'Kein Lebensmittel' when the food is an ingredient of a recipe.
  ///
  /// In de, this message translates to:
  /// **'„{name}“ steht in Rezepten und bleibt deshalb ein Lebensmittel.'**
  String shoppingNotFoodInRecipes(String name);

  /// Snackbar after moving a shopping row's food into the shopping items group.
  ///
  /// In de, this message translates to:
  /// **'{name} ist jetzt ein Einkaufsartikel und erscheint nicht mehr bei den Zutaten'**
  String shoppingNotFoodDone(String name);

  /// Snackbar when moving a food into the shopping items group failed; the reason is one of the error messages.
  ///
  /// In de, this message translates to:
  /// **'{name} bleibt ein Lebensmittel. {reason}'**
  String shoppingNotFoodFailed(String name, String reason);

  /// Title of the supermarket category picker of a shopping row.
  ///
  /// In de, this message translates to:
  /// **'Kategorie für {name}'**
  String shoppingCategoryTitle(String name);

  /// Hint under the title of the supermarket category picker.
  ///
  /// In de, this message translates to:
  /// **'Gilt für dieses Lebensmittel für alle in diesem Tandoor-Space, auf jeder Liste und auch künftig.'**
  String get shoppingCategoryHint;

  /// Choice in the supermarket category picker: the food gets no category and is listed under "Sonstiges".
  ///
  /// In de, this message translates to:
  /// **'Keine Kategorie'**
  String get shoppingCategoryNone;

  /// Last choice in the supermarket category picker: asks for the name of a new category.
  ///
  /// In de, this message translates to:
  /// **'Neue Kategorie …'**
  String get shoppingCategoryNew;

  /// Title of the dialog that asks for the name of a new supermarket category.
  ///
  /// In de, this message translates to:
  /// **'Neue Kategorie'**
  String get shoppingCategoryNewTitle;

  /// Hint in the dialog for a new supermarket category.
  ///
  /// In de, this message translates to:
  /// **'Gibt es in Tandoor schon eine Kategorie mit diesem Namen, kommt {name} dorthin, sonst wird sie angelegt.'**
  String shoppingCategoryNewHint(String name);

  /// Button of the dialog for a new supermarket category: creates it and puts the food into it.
  ///
  /// In de, this message translates to:
  /// **'Anlegen'**
  String get shoppingCategoryCreate;

  /// Name of the food Yumdoor creates in Tandoor to hold shopping list items that aren't food (they are its children).
  ///
  /// In de, this message translates to:
  /// **'Einkaufsartikel'**
  String get shoppingItemsGroupName;

  /// Name of the shopping items group food if a food called like shoppingItemsGroupName already exists in Tandoor.
  ///
  /// In de, this message translates to:
  /// **'Einkaufsartikel (Yumdoor)'**
  String get shoppingItemsGroupNameTaken;

  /// Description of the shopping items group food in Tandoor; Yumdoor appends a fixed marker it recognizes the group by.
  ///
  /// In de, this message translates to:
  /// **'Dinge auf der Einkaufsliste, die keine Lebensmittel sind. Yumdoor zeigt sie nicht bei den Zutaten. Bitte diese Beschreibung nicht ändern.'**
  String get shoppingItemsGroupDescription;

  /// Snackbar after deleting a shopping row, with an undo action.
  ///
  /// In de, this message translates to:
  /// **'{name} gelöscht'**
  String shoppingDeleted(String name);

  /// Snackbar when deleting a shopping row failed.
  ///
  /// In de, this message translates to:
  /// **'{name} nicht gelöscht. {reason}'**
  String shoppingDeleteFailed(String name, String reason);

  /// Snackbar when undoing a delete failed.
  ///
  /// In de, this message translates to:
  /// **'{name} nicht zurückgeholt. {reason}'**
  String shoppingRestoreFailed(String name, String reason);

  /// Title of the screen that crops a photo.
  ///
  /// In de, this message translates to:
  /// **'Zuschneiden'**
  String get cropTitle;

  /// Below the photo being cropped.
  ///
  /// In de, this message translates to:
  /// **'Verschieb und vergrößere das Bild, bis der Ausschnitt passt.'**
  String get cropHint;

  /// Accessible name of the zoom slider when cropping a photo.
  ///
  /// In de, this message translates to:
  /// **'Vergrößerung'**
  String get cropZoom;

  /// Accessible name of the photo being cropped.
  ///
  /// In de, this message translates to:
  /// **'Bildausschnitt'**
  String get cropImage;

  /// Button that applies the chosen section of a photo.
  ///
  /// In de, this message translates to:
  /// **'Übernehmen'**
  String get cropApply;

  /// Title of the profile settings and accessible name of the button to them.
  ///
  /// In de, this message translates to:
  /// **'Profil'**
  String get profileTitle;

  /// Button that chooses a new profile picture.
  ///
  /// In de, this message translates to:
  /// **'Foto ändern'**
  String get profileChange;

  /// Button that removes the profile picture.
  ///
  /// In de, this message translates to:
  /// **'Foto entfernen'**
  String get profileRemove;

  /// Explains who sees the profile picture.
  ///
  /// In de, this message translates to:
  /// **'Alle in eurem Tandoor-Space sehen dein Foto, zum Beispiel neben deinen Kommentaren.'**
  String get profileNote;

  /// Shown on the profile screen instead of the note when the user is a guest.
  ///
  /// In de, this message translates to:
  /// **'Als Gast in diesem Tandoor-Space kannst du kein Foto hinterlegen.'**
  String get profileGuest;

  /// Shown when the profile picture could not be changed.
  ///
  /// In de, this message translates to:
  /// **'Nicht gespeichert. {reason}'**
  String profileNotSaved(String reason);

  /// Shown when Tandoor refuses a file.
  ///
  /// In de, this message translates to:
  /// **'Der Server nimmt das Foto nicht an. Vielleicht sind Uploads abgeschaltet oder der Speicher ist voll.'**
  String get uploadRefused;

  /// Title of the settings screen.
  ///
  /// In de, this message translates to:
  /// **'Einstellungen'**
  String get settingsTitle;

  /// Settings section: the logged-in account.
  ///
  /// In de, this message translates to:
  /// **'Konto'**
  String get settingsAccount;

  /// Settings row: display name of the user.
  ///
  /// In de, this message translates to:
  /// **'Name'**
  String get settingsName;

  /// Settings row: login name of the user.
  ///
  /// In de, this message translates to:
  /// **'Benutzername'**
  String get settingsUsername;

  /// Settings row: host of the Tandoor server.
  ///
  /// In de, this message translates to:
  /// **'Server'**
  String get settingsServer;

  /// Settings row: version of the Tandoor server.
  ///
  /// In de, this message translates to:
  /// **'Tandoor-Version'**
  String get settingsTandoorVersion;

  /// Shown instead of a settings value that can't be read, e.g. offline.
  ///
  /// In de, this message translates to:
  /// **'nicht verfügbar'**
  String get settingsUnavailable;

  /// Settings section: theme and language.
  ///
  /// In de, this message translates to:
  /// **'Darstellung'**
  String get settingsAppearance;

  /// Settings row: light, dark or system theme.
  ///
  /// In de, this message translates to:
  /// **'Design'**
  String get settingsTheme;

  /// Theme choice.
  ///
  /// In de, this message translates to:
  /// **'Hell'**
  String get settingsThemeLight;

  /// Theme choice.
  ///
  /// In de, this message translates to:
  /// **'Dunkel'**
  String get settingsThemeDark;

  /// Choice that follows the device (theme or language).
  ///
  /// In de, this message translates to:
  /// **'System'**
  String get settingsSystem;

  /// Settings row: app language.
  ///
  /// In de, this message translates to:
  /// **'Sprache'**
  String get settingsLanguage;

  /// Settings section: app information.
  ///
  /// In de, this message translates to:
  /// **'Über Yumdoor'**
  String get settingsAbout;

  /// Settings row: app version.
  ///
  /// In de, this message translates to:
  /// **'Version'**
  String get settingsVersion;

  /// Settings row: license.
  ///
  /// In de, this message translates to:
  /// **'Lizenz'**
  String get settingsLicense;

  /// Settings row: link to the source code.
  ///
  /// In de, this message translates to:
  /// **'Quellcode'**
  String get settingsSource;

  /// Heading of the explanation of how the login is stored. Same word in both languages.
  ///
  /// In de, this message translates to:
  /// **'Authentication'**
  String get settingsAuthTitle;

  /// Explanation of how the access token is stored (docs/ARCHITECTURE.md, Authentication).
  ///
  /// In de, this message translates to:
  /// **'Yumdoor speichert nur ein Zugriffstoken, nie dein Passwort. In der App liegt es im sicheren Speicher des Geräts. Im Browser gibt es keinen sicheren Speicher: Der Token liegt im lokalen Speicher der Seite, verschlüsselt, aber der Schlüssel liegt daneben. Da Yumdoor im Browser dieselbe Adresse wie Tandoor nutzt, könnte eine Sicherheitslücke in Tandoors eigener Oberfläche den Token lesen, so wie sie schon jetzt in deinem Namen handeln könnte. Dieses Risiko nehmen wir in Kauf.'**
  String get settingsAuthBody;

  /// Language choice, written in its own language in both locales.
  ///
  /// In de, this message translates to:
  /// **'Deutsch'**
  String get settingsLanguageGerman;

  /// Language choice, written in its own language in both locales.
  ///
  /// In de, this message translates to:
  /// **'English'**
  String get settingsLanguageEnglish;

  /// Hint of the keyword picker when keywords can't be created.
  ///
  /// In de, this message translates to:
  /// **'Stichwort suchen'**
  String get keywordPickerSearchHint;

  /// Entry in the settings and title of the page that classifies ingredients as vegan or vegetarian.
  ///
  /// In de, this message translates to:
  /// **'Zutaten einordnen'**
  String get dietTitle;

  /// Explains the page dietTitle.
  ///
  /// In de, this message translates to:
  /// **'Damit die Suche vegane und vegetarische Rezepte findet. Gilt für alle in eurem Tandoor. Vorschläge zählen erst, wenn du sie übernimmst.'**
  String get dietBody;

  /// How many ingredients are not classified yet.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =0{Alles eingeordnet} other{{count} noch offen}}'**
  String dietOpenCount(int count);

  /// Chip that lists only the ingredients not classified yet.
  ///
  /// In de, this message translates to:
  /// **'Noch offen'**
  String get dietShowOpen;

  /// Chip that lists all ingredients.
  ///
  /// In de, this message translates to:
  /// **'Alle'**
  String get dietShowAll;

  /// Below an ingredient that is not classified. diet is dietVegan, dietVegetarian or dietGroupNeither.
  ///
  /// In de, this message translates to:
  /// **'Vorschlag: {diet}'**
  String dietSuggestion(String diet);

  /// Heading of the ingredients that are not classified and whose name does not say what they are.
  ///
  /// In de, this message translates to:
  /// **'Kein Vorschlag'**
  String get dietNoSuggestion;

  /// Button that accepts the suggestions of all ingredients in its group.
  ///
  /// In de, this message translates to:
  /// **'Alle übernehmen'**
  String get dietApplyGroup;

  /// Heading of a group of ingredients: what they are or likely are, and how many.
  ///
  /// In de, this message translates to:
  /// **'{name} · {count}'**
  String dietGroup(String name, int count);

  /// In a heading or suggestion: ingredients that are neither vegan nor vegetarian.
  ///
  /// In de, this message translates to:
  /// **'Weder noch'**
  String get dietGroupNeither;

  /// Progress in place of the label of dietApplyGroup.
  ///
  /// In de, this message translates to:
  /// **'{done} von {total} übernommen'**
  String dietApplying(int done, int total);

  /// Message when classifying an ingredient failed.
  ///
  /// In de, this message translates to:
  /// **'Das konnte nicht gespeichert werden.'**
  String get dietFailed;

  /// Accessible name of the search field on the page dietTitle.
  ///
  /// In de, this message translates to:
  /// **'Zutaten durchsuchen'**
  String get dietSearchLabel;

  /// Hint in that field.
  ///
  /// In de, this message translates to:
  /// **'Zutat suchen'**
  String get dietSearchHint;

  /// Shown in place of the list when nothing is open.
  ///
  /// In de, this message translates to:
  /// **'Alle Zutaten eurer Rezepte sind eingeordnet.'**
  String get dietNoneOpen;

  /// Shown when no ingredient matches the search.
  ///
  /// In de, this message translates to:
  /// **'Keine Zutat gefunden'**
  String get dietNoneFound;

  /// Shown in place of the page dietTitle for guests, who may not change ingredients.
  ///
  /// In de, this message translates to:
  /// **'Als Gast kannst du Zutaten nicht einordnen.'**
  String get dietGuest;

  /// Shown when there is nothing to classify.
  ///
  /// In de, this message translates to:
  /// **'Eure Rezepte haben noch keine Zutaten.'**
  String get dietNoFoods;

  /// Entry in the settings and title of the screen that sets what is in season in which month.
  ///
  /// In de, this message translates to:
  /// **'Saison'**
  String get seasonTitle;

  /// Explains the season screen.
  ///
  /// In de, this message translates to:
  /// **'Rezepte mit mindestens einem Stichwort oder einer Zutat des Monats erscheinen als Vorschlag. Die Auswahl gilt nur für dich, auf allen deinen Geräten.'**
  String get seasonBody;

  /// Heading above the keywords of a month.
  ///
  /// In de, this message translates to:
  /// **'Stichwörter'**
  String get seasonKeywords;

  /// Heading above the ingredients of a month.
  ///
  /// In de, this message translates to:
  /// **'Zutaten'**
  String get seasonFoods;

  /// Chip with a plus sign that adds a keyword to a month.
  ///
  /// In de, this message translates to:
  /// **'Stichwort'**
  String get seasonAddKeyword;

  /// Chip with a plus sign that adds an ingredient to a month.
  ///
  /// In de, this message translates to:
  /// **'Zutat'**
  String get seasonAddFood;

  /// Accessible label of the seasonAddKeyword chip.
  ///
  /// In de, this message translates to:
  /// **'Stichwort für {month} hinzufügen'**
  String seasonAddKeywordTo(String month);

  /// Accessible label of the seasonAddFood chip.
  ///
  /// In de, this message translates to:
  /// **'Zutat für {month} hinzufügen'**
  String seasonAddFoodTo(String month);

  /// Accessible label of the chip that removes a keyword or ingredient from a month.
  ///
  /// In de, this message translates to:
  /// **'{name} aus {month} entfernen'**
  String seasonRemove(String name, String month);

  /// How many keywords and ingredients a collapsed month has.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =0{Keine Einträge} =1{1 Eintrag} other{{count} Einträge}}'**
  String seasonCount(int count);

  /// Button that undoes all changes to one month.
  ///
  /// In de, this message translates to:
  /// **'Auf Vorschlag zurücksetzen'**
  String get seasonReset;

  /// Title of the question before a month is reset.
  ///
  /// In de, this message translates to:
  /// **'{month} zurücksetzen?'**
  String seasonResetTitle(String month);

  /// Text of the question before a month is reset.
  ///
  /// In de, this message translates to:
  /// **'Was du hinzugefügt hast, verschwindet, und Entferntes kommt zurück.'**
  String get seasonResetBody;

  /// Closes the question before a month is reset.
  ///
  /// In de, this message translates to:
  /// **'Abbrechen'**
  String get seasonResetCancel;

  /// Button that confirms resetting a month.
  ///
  /// In de, this message translates to:
  /// **'Zurücksetzen'**
  String get seasonResetConfirm;

  /// Said when a change to the season settings failed.
  ///
  /// In de, this message translates to:
  /// **'Nicht gespeichert: {reason}'**
  String seasonSaveFailed(String reason);

  /// Text in the search bar on the start screen, which opens the search.
  ///
  /// In de, this message translates to:
  /// **'Rezepte suchen'**
  String get homeSearch;

  /// Title of the section with recipe books on the start screen.
  ///
  /// In de, this message translates to:
  /// **'Eure Bücher'**
  String get homeBooks;

  /// Opens the books tab from the start screen.
  ///
  /// In de, this message translates to:
  /// **'Alle ansehen'**
  String get homeBooksAll;

  /// Shown on the start screen instead of books while there are none, above a button to add one.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Kochbücher. Sammelt eure Rezepte in einem Buch.'**
  String get homeBooksEmpty;

  /// Shown on the start screen when the books failed to load, followed by the reason.
  ///
  /// In de, this message translates to:
  /// **'Bücher konnten nicht geladen werden.'**
  String get homeBooksFailed;

  /// Heading of the recommendations section on the start screen.
  ///
  /// In de, this message translates to:
  /// **'Vorschläge für dich'**
  String get homeSuggestions;

  /// Title of the section on the start screen, and of its own page, with recipes in season this month, e.g. 'Saisonal im Dezember'.
  ///
  /// In de, this message translates to:
  /// **'Saisonal im {month}'**
  String seasonalTitle(String month);

  /// On the page with the recipes in season when there are none.
  ///
  /// In de, this message translates to:
  /// **'Keins deiner Rezepte hat gerade Saison.'**
  String get seasonalEmpty;

  /// On the start screen, followed by the reason.
  ///
  /// In de, this message translates to:
  /// **'Saisonale Rezepte konnten nicht geladen werden.'**
  String get seasonalFailed;

  /// Button next to the recommendations heading that opens the list of all suggestions.
  ///
  /// In de, this message translates to:
  /// **'Mehr'**
  String get homeSuggestionsMore;

  /// Shown instead of the recommendations section on the start screen while offline.
  ///
  /// In de, this message translates to:
  /// **'Vorschläge brauchen eine Verbindung zum Server.'**
  String get homeSuggestionsOffline;

  /// Shown in the recommendations section when computing them failed.
  ///
  /// In de, this message translates to:
  /// **'Vorschläge konnten nicht geladen werden.'**
  String get homeSuggestionsFailed;

  /// Tooltip and label of the button that shows a new mix of suggestions.
  ///
  /// In de, this message translates to:
  /// **'Andere Vorschläge'**
  String get suggestionsOther;

  /// Title of the screen listing all recommendations.
  ///
  /// In de, this message translates to:
  /// **'Vorschläge'**
  String get suggestionsTitle;

  /// Recommendations screen when the list is empty.
  ///
  /// In de, this message translates to:
  /// **'Heute gibt es keine Vorschläge.'**
  String get suggestionsEmpty;

  /// Tooltip of the menu button on a suggestion.
  ///
  /// In de, this message translates to:
  /// **'Aktionen für {name}'**
  String suggestionActions(String name);

  /// Menu item that hides a suggestion for the rest of the day.
  ///
  /// In de, this message translates to:
  /// **'Heute nicht'**
  String get suggestionSkipToday;

  /// Menu item that never suggests a recipe again, until shown again in the settings.
  ///
  /// In de, this message translates to:
  /// **'Nicht mehr vorschlagen'**
  String get suggestionBlock;

  /// Snackbar after 'Heute nicht'.
  ///
  /// In de, this message translates to:
  /// **'{name} heute ausgeblendet.'**
  String suggestionSkipped(String name);

  /// Snackbar after 'Nicht mehr vorschlagen'.
  ///
  /// In de, this message translates to:
  /// **'{name} wird nicht mehr vorgeschlagen.'**
  String suggestionBlocked(String name);

  /// Snackbar when hiding a suggestion could not be remembered.
  ///
  /// In de, this message translates to:
  /// **'Das ließ sich gerade nicht speichern.'**
  String get suggestionHideFailed;

  /// Snackbar action that takes back hiding a suggestion.
  ///
  /// In de, this message translates to:
  /// **'Rückgängig'**
  String get suggestionUndo;

  /// Settings section listing recipes the user never wants suggested.
  ///
  /// In de, this message translates to:
  /// **'Ausgeblendete Vorschläge'**
  String get settingsHidden;

  /// Explains the hidden suggestions section.
  ///
  /// In de, this message translates to:
  /// **'Diese Rezepte schlagen wir dir nicht mehr vor. Das merkt sich nur dieses Gerät.'**
  String get settingsHiddenBody;

  /// Hidden suggestions section when the list is empty.
  ///
  /// In de, this message translates to:
  /// **'Du hast kein Rezept ausgeblendet.'**
  String get settingsHiddenEmpty;

  /// Button that shows a hidden recipe again.
  ///
  /// In de, this message translates to:
  /// **'{name} wieder vorschlagen'**
  String settingsHiddenShow(String name);

  /// Name of a hidden recipe whose name isn't known.
  ///
  /// In de, this message translates to:
  /// **'Rezept {id}'**
  String settingsHiddenUnnamed(String id);

  /// Button that clears the whole suggestion memory.
  ///
  /// In de, this message translates to:
  /// **'Alles zurücksetzen'**
  String get settingsHiddenReset;

  /// Title of the reset confirmation.
  ///
  /// In de, this message translates to:
  /// **'Vorschläge zurücksetzen?'**
  String get settingsHiddenResetTitle;

  /// Body of the reset confirmation.
  ///
  /// In de, this message translates to:
  /// **'Ausgeblendete Rezepte, übersprungene Vorschläge und Pausen sind dann vergessen.'**
  String get settingsHiddenResetBody;

  /// Confirms the reset.
  ///
  /// In de, this message translates to:
  /// **'Zurücksetzen'**
  String get settingsHiddenResetConfirm;

  /// Cancels the reset.
  ///
  /// In de, this message translates to:
  /// **'Abbrechen'**
  String get settingsHiddenResetCancel;

  /// Reason of a recommendation: the user's average rating in stars, e.g. '4,5 ★'.
  ///
  /// In de, this message translates to:
  /// **'{rating} ★'**
  String reasonHighlyRated(String rating);

  /// Reason of a recommendation: days since the user last cooked it.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Tag nicht gekocht} other{{count} Tage nicht gekocht}}'**
  String reasonNotCookedDays(int count);

  /// Reason of a recommendation: weeks since the user last cooked it.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Woche nicht gekocht} other{{count} Wochen nicht gekocht}}'**
  String reasonNotCookedWeeks(int count);

  /// Reason of a recommendation: months since the user last cooked it.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Monat nicht gekocht} other{{count} Monate nicht gekocht}}'**
  String reasonNotCookedMonths(int count);

  /// Reason of a recommendation: it has a keyword or ingredient that is in season in the current month.
  ///
  /// In de, this message translates to:
  /// **'Passt zum {month}'**
  String reasonInSeason(String month);

  /// Reason of a recommendation: someone else cooked it within the last week.
  ///
  /// In de, this message translates to:
  /// **'{name} hat das {count, plural, =0{heute} =1{gestern} other{vor {count} Tagen}} gekocht'**
  String reasonCookedByDays(String name, int count);

  /// Reason of a recommendation: someone else cooked it a week or more ago.
  ///
  /// In de, this message translates to:
  /// **'{name} hat das {count, plural, =1{letzte Woche} other{vor {count} Wochen}} gekocht'**
  String reasonCookedByWeeks(String name, int count);

  /// Reason of a recommendation: it resembles a recipe the user rated highly (4 stars or more).
  ///
  /// In de, this message translates to:
  /// **'Weil dir „{recipe}“ geschmeckt hat'**
  String reasonSimilarTo(String recipe);

  /// Reason of a recommendation: the user has never cooked it.
  ///
  /// In de, this message translates to:
  /// **'Noch nie gekocht'**
  String get reasonNeverCooked;

  /// Reason of a recommendation: it was added to the collection lately (and the user hasn't cooked it yet); date is the day it was added without the year, e.g. '12. Nov.'.
  ///
  /// In de, this message translates to:
  /// **'Neu seit {date}'**
  String reasonNewlyAdded(String date);

  /// Heading of the section on the start screen that shows what other users cooked lately.
  ///
  /// In de, this message translates to:
  /// **'Was andere kochen'**
  String get homeActivity;

  /// Subtitle of the others' activity section: it covers everyone on the server.
  ///
  /// In de, this message translates to:
  /// **'alle auf diesem Server'**
  String get homeActivitySubtitle;

  /// Shown in the others' activity section when nobody else cooked recently.
  ///
  /// In de, this message translates to:
  /// **'Zuletzt hat sonst niemand gekocht.'**
  String get homeActivityEmpty;

  /// Shown instead of the others' activity section while offline when no feed is stored for offline use.
  ///
  /// In de, this message translates to:
  /// **'Was andere kochen, braucht eine Verbindung zum Server.'**
  String get homeActivityOffline;

  /// Shown in the others' activity section when loading failed.
  ///
  /// In de, this message translates to:
  /// **'Das konnte nicht geladen werden.'**
  String get homeActivityFailed;

  /// One entry of the others' activity section: who cooked which recipe.
  ///
  /// In de, this message translates to:
  /// **'{name} hat {recipe} gekocht'**
  String homeActivityCooked(String name, String recipe);

  /// Name used for an entry whose user has no name.
  ///
  /// In de, this message translates to:
  /// **'Jemand'**
  String get homeActivityUnknownUser;

  /// Relative time: less than a minute ago.
  ///
  /// In de, this message translates to:
  /// **'gerade eben'**
  String get homeActivityJustNow;

  /// Relative time: minutes ago.
  ///
  /// In de, this message translates to:
  /// **'vor {count} Min.'**
  String homeActivityMinutesAgo(int count);

  /// Relative time: hours ago.
  ///
  /// In de, this message translates to:
  /// **'vor {count} Std.'**
  String homeActivityHoursAgo(int count);

  /// Relative time: days ago, at least one.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{gestern} other{vor {count} Tagen}}'**
  String homeActivityDaysAgo(int count);

  /// Relative time: weeks ago.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{vor 1 Woche} other{vor {count} Wochen}}'**
  String homeActivityWeeksAgo(int count);

  /// Relative time: months ago.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{vor 1 Monat} other{vor {count} Monaten}}'**
  String homeActivityMonthsAgo(int count);

  /// Button on the recipe screen: add the recipe to a recipe book.
  ///
  /// In de, this message translates to:
  /// **'Zu Buch hinzufügen'**
  String get recipeBookAdd;

  /// Button on the recipe screen, instead of "Zu Buch hinzufügen", when the recipe is in books; opens the same sheet.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{In 1 Buch} other{In {count} Büchern}}'**
  String recipeInBooks(int count);

  /// Heading on the recipe screen above the books the recipe is in.
  ///
  /// In de, this message translates to:
  /// **'In Büchern'**
  String get recipeBooksTitle;

  /// Below the name of a book someone else shared: whose it is.
  ///
  /// In de, this message translates to:
  /// **'von {name}'**
  String recipeBooksOwner(String name);

  /// Title of the sheet that lists the books a recipe can be added to or removed from.
  ///
  /// In de, this message translates to:
  /// **'Zu Buch hinzufügen'**
  String get bookSheetTitle;

  /// Hint in the add-to-book sheet when there is no book. "New book" is the name of the entry that creates one.
  ///
  /// In de, this message translates to:
  /// **'Du hast noch keine Bücher. Lege eins mit \"Neues Buch\" an.'**
  String get bookSheetEmpty;

  /// Entry in the add-to-book sheet that creates a book.
  ///
  /// In de, this message translates to:
  /// **'Neues Buch'**
  String get bookSheetNew;

  /// Label of the field for the name of a new book.
  ///
  /// In de, this message translates to:
  /// **'Name des Buchs'**
  String get bookSheetNameLabel;

  /// Button that creates the new book and adds the recipe to it.
  ///
  /// In de, this message translates to:
  /// **'Anlegen und hinzufügen'**
  String get bookSheetCreate;

  /// Reason shown under a book shared with the user in the add-to-book sheet, where it can't be ticked.
  ///
  /// In de, this message translates to:
  /// **'Nur {name} kann die Rezepte in diesem Buch ändern.'**
  String bookSheetOwnerOnly(String name);

  /// Snackbar after creating a book from the add-to-book sheet.
  ///
  /// In de, this message translates to:
  /// **'Buch \"{book}\" angelegt, Rezept hinzugefügt'**
  String bookSheetCreated(String book);

  /// Error when adding or removing a recipe in a book failed.
  ///
  /// In de, this message translates to:
  /// **'Das Buch konnte nicht geändert werden: {reason}'**
  String bookChangeFailed(String reason);

  /// Tooltip of the menu button on a recipe of a book screen.
  ///
  /// In de, this message translates to:
  /// **'Menü für {name}'**
  String bookRecipeMenu(String name);

  /// Menu entry on a book screen: remove the recipe from the book.
  ///
  /// In de, this message translates to:
  /// **'Aus Buch entfernen'**
  String get bookRemoveRecipe;

  /// Under a recipe of a book shown offline, instead of its time and rating: the recipe isn't stored on the device, so it can't be opened offline.
  ///
  /// In de, this message translates to:
  /// **'Nicht offline gespeichert'**
  String get bookRecipeNotStored;

  /// Snackbar when the user taps a recipe of a book offline that isn't stored on the device.
  ///
  /// In de, this message translates to:
  /// **'Dieses Rezept ist nicht offline gespeichert. Sobald du wieder verbunden bist, kannst du es öffnen.'**
  String get bookRecipeNotStoredHint;

  /// Menu entry (disabled) for a recipe that a dynamic book holds only because its saved search finds it.
  ///
  /// In de, this message translates to:
  /// **'Nur über die gespeicherte Suche im Buch, kann nicht entfernt werden'**
  String get bookRemoveDynamicOnly;

  /// Menu entry (disabled) on a book shared with the user.
  ///
  /// In de, this message translates to:
  /// **'Nur {name} kann Rezepte aus diesem Buch entfernen'**
  String bookRemoveOwnerOnly(String name);

  /// Shown for a recipe that the owner put into the book before others were allowed to.
  ///
  /// In de, this message translates to:
  /// **'Nur {name} kann dieses Rezept entfernen'**
  String bookRemoveAddedByOwner(String name);

  /// Snackbar after removing a recipe from a book, with an undo action.
  ///
  /// In de, this message translates to:
  /// **'\"{recipe}\" aus dem Buch entfernt'**
  String bookRecipeRemoved(String recipe);

  /// Snackbar action that puts a removed recipe back into the book.
  ///
  /// In de, this message translates to:
  /// **'Rückgängig'**
  String get bookUndo;

  /// Title of the book editor sheet when creating a book.
  ///
  /// In de, this message translates to:
  /// **'Neues Buch'**
  String get bookEditorNewTitle;

  /// Title of the book editor sheet for an existing book.
  ///
  /// In de, this message translates to:
  /// **'Buch bearbeiten'**
  String get bookEditorEditTitle;

  /// Error under the name field of the book editor when it is empty.
  ///
  /// In de, this message translates to:
  /// **'Gib dem Buch einen Namen.'**
  String get bookEditorNameRequired;

  /// Label of the description field of the book editor.
  ///
  /// In de, this message translates to:
  /// **'Beschreibung (optional)'**
  String get bookEditorDescriptionLabel;

  /// Heading of the section of the book editor where the user picks who the book is shared with.
  ///
  /// In de, this message translates to:
  /// **'Teilen mit'**
  String get bookEditorSharedTitle;

  /// How many people a book is shared with, next to "Teilen mit" in the book editor.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =0{Niemand} =1{1 Person} other{{count} Personen}}'**
  String bookEditorSharedCount(int count);

  /// Help under the sharing heading of the book editor.
  ///
  /// In de, this message translates to:
  /// **'Ausgewählte Personen können das Buch ansehen. Rezepte hinzufügen können sie nur, wenn du das im Buch erlaubst.'**
  String get bookEditorSharedHelp;

  /// Shown in the book editor when the space has no other users.
  ///
  /// In de, this message translates to:
  /// **'Außer dir gibt es hier niemanden, mit dem du teilen kannst.'**
  String get bookEditorSharedEmpty;

  /// Switch in the book editor: not only the owner can add and remove recipes.
  ///
  /// In de, this message translates to:
  /// **'Andere dürfen Rezepte hinzufügen'**
  String get bookEditorOpenTitle;

  /// Explains the switch; Tandoor shows the keyword Yumdoor uses for it.
  ///
  /// In de, this message translates to:
  /// **'Alle, die das Buch sehen, können dann Rezepte hinzufügen und wieder entfernen. In Tandoor selbst bekommen diese Rezepte ein Stichwort.'**
  String get bookEditorOpenHelp;

  /// Why the switch is disabled while the book has a saved search.
  ///
  /// In de, this message translates to:
  /// **'Geht nicht zusammen mit einer gespeicherten Suche.'**
  String get bookEditorOpenNotDynamic;

  /// Heading of the section of the book editor where the user picks a saved search that makes the book dynamic.
  ///
  /// In de, this message translates to:
  /// **'Dynamisch'**
  String get bookEditorDynamicTitle;

  /// Help under the dynamic heading of the book editor.
  ///
  /// In de, this message translates to:
  /// **'Mit einer gespeicherten Suche enthält das Buch zusätzlich alle Rezepte, die diese Suche findet.'**
  String get bookEditorDynamicHelp;

  /// Next to "Dynamisch" in the book editor when the book has no saved search.
  ///
  /// In de, this message translates to:
  /// **'Keine Suche'**
  String get bookEditorDynamicNone;

  /// Choice in the book editor that makes the book a plain book.
  ///
  /// In de, this message translates to:
  /// **'Keine gespeicherte Suche'**
  String get bookEditorNoSearch;

  /// Hint in the book editor when there is no saved search to pick.
  ///
  /// In de, this message translates to:
  /// **'Du hast noch keine gespeicherten Suchen.'**
  String get bookEditorNoSearches;

  /// Body of the question before leaving the book editor with unsaved changes.
  ///
  /// In de, this message translates to:
  /// **'Deine Änderungen an diesem Buch sind noch nicht gespeichert.'**
  String get bookEditorDiscardBody;

  /// Error in the book editor when saving failed.
  ///
  /// In de, this message translates to:
  /// **'Das Buch konnte nicht gespeichert werden: {reason}'**
  String bookEditorFailed(String reason);

  /// Snackbar after creating a book.
  ///
  /// In de, this message translates to:
  /// **'Buch \"{name}\" angelegt'**
  String bookEditorCreated(String name);

  /// Snackbar after saving changes to a book.
  ///
  /// In de, this message translates to:
  /// **'Buch \"{name}\" gespeichert'**
  String bookEditorSaved(String name);

  /// Button on a book screen that opens the book editor, for books of the user.
  ///
  /// In de, this message translates to:
  /// **'Bearbeiten'**
  String get bookEdit;

  /// Button of the book editor that deletes the book.
  ///
  /// In de, this message translates to:
  /// **'Buch löschen'**
  String get bookDelete;

  /// Title of the confirmation before deleting a book.
  ///
  /// In de, this message translates to:
  /// **'Buch löschen?'**
  String get bookDeleteTitle;

  /// Body of the confirmation before deleting a book: what goes and what stays.
  ///
  /// In de, this message translates to:
  /// **'\"{name}\" wird gelöscht, auch bei allen, mit denen es geteilt ist. Die Rezepte selbst und die gespeicherte Suche bleiben erhalten.'**
  String bookDeleteBody(String name);

  /// Button of the delete-book confirmation that cancels.
  ///
  /// In de, this message translates to:
  /// **'Behalten'**
  String get bookDeleteKeep;

  /// Button of the delete-book confirmation that deletes the book.
  ///
  /// In de, this message translates to:
  /// **'Buch löschen'**
  String get bookDeleteConfirm;

  /// Snackbar after deleting a book.
  ///
  /// In de, this message translates to:
  /// **'Buch \"{name}\" gelöscht'**
  String bookDeleted(String name);

  /// Error when deleting a book failed.
  ///
  /// In de, this message translates to:
  /// **'Das Buch konnte nicht gelöscht werden: {reason}'**
  String bookDeleteFailed(String reason);

  /// Title of the screen that lists everything the members of the space cooked.
  ///
  /// In de, this message translates to:
  /// **'Newsfeed'**
  String get feedTitle;

  /// Button next to the heading of the others' activity section that opens the newsfeed.
  ///
  /// In de, this message translates to:
  /// **'Alle anzeigen'**
  String get feedShowAll;

  /// Shown in the newsfeed when the cook log is empty.
  ///
  /// In de, this message translates to:
  /// **'Auf diesem Server wurde noch nichts gekocht.'**
  String get feedEmpty;

  /// Name shown for the current user's own entries in the newsfeed.
  ///
  /// In de, this message translates to:
  /// **'Du'**
  String get feedYou;

  /// One own entry of the newsfeed: the current user cooked a recipe.
  ///
  /// In de, this message translates to:
  /// **'Du hast {recipe} gekocht'**
  String feedCookedOwn(String recipe);

  /// Button that shows the whole comment of a newsfeed entry.
  ///
  /// In de, this message translates to:
  /// **'Mehr'**
  String get feedCommentMore;

  /// Button that shortens the comment of a newsfeed entry again.
  ///
  /// In de, this message translates to:
  /// **'Weniger'**
  String get feedCommentLess;

  /// Shown at the end of the newsfeed when loading the next page failed.
  ///
  /// In de, this message translates to:
  /// **'Weitere Einträge konnten nicht geladen werden.'**
  String get feedLoadMoreFailed;

  /// Heading of the cook history on the recipe screen and title of the screen listing all entries.
  ///
  /// In de, this message translates to:
  /// **'Gekocht'**
  String get cookHistoryTitle;

  /// Number of times a recipe was cooked, in the summary of its cook history.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1× gekocht} other{{count}× gekocht}}'**
  String cookHistoryCount(int count);

  /// Number of times a recipe was cooked and the average of its ratings, e.g. 3× gekocht · Ø 4,3.
  ///
  /// In de, this message translates to:
  /// **'{count}× gekocht · Ø {average}'**
  String cookHistoryCountAverage(int count, String average);

  /// Button below "Gekocht" on the recipe screen that logs another cook, when the recipe was cooked before.
  ///
  /// In de, this message translates to:
  /// **'Nochmal gekocht'**
  String get recipeCookedAgain;

  /// Title of the question before logging a second cook of the same recipe on one day.
  ///
  /// In de, this message translates to:
  /// **'Heute schon eingetragen'**
  String get cookLogAgainTitle;

  /// Question before logging a second cook of the same recipe on one day.
  ///
  /// In de, this message translates to:
  /// **'Noch einmal hinzufügen?'**
  String get cookLogAgainBody;

  /// Confirms logging a second cook of the same recipe on one day.
  ///
  /// In de, this message translates to:
  /// **'Hinzufügen'**
  String get cookLogAgainConfirm;

  /// Snackbar action that deletes the cook log entry just saved.
  ///
  /// In de, this message translates to:
  /// **'Rückgängig'**
  String get cookLogUndo;

  /// Snackbar after undoing a cook log entry that was just saved.
  ///
  /// In de, this message translates to:
  /// **'Eintrag wieder entfernt'**
  String get cookLogUndone;

  /// Read aloud for the rating line at the top of the recipe screen, which scrolls to the cook history.
  ///
  /// In de, this message translates to:
  /// **'Zu „Gekocht“ springen'**
  String get recipeShowCookHistory;

  /// Shown in the cook history of a recipe nobody has cooked yet.
  ///
  /// In de, this message translates to:
  /// **'Noch nie gekocht'**
  String get cookHistoryNone;

  /// Shown instead of a recipe's cook history while offline when it isn't stored for offline use.
  ///
  /// In de, this message translates to:
  /// **'Der Kochverlauf braucht eine Verbindung zum Server.'**
  String get cookHistoryOffline;

  /// Shown when a recipe's cook history could not be loaded.
  ///
  /// In de, this message translates to:
  /// **'Der Kochverlauf konnte nicht geladen werden.'**
  String get cookHistoryFailed;

  /// Title of the cook log screen when an existing entry is edited.
  ///
  /// In de, this message translates to:
  /// **'Eintrag bearbeiten'**
  String get cookLogEditTitle;

  /// Button that leaves the cook log screen without saving changes to an entry.
  ///
  /// In de, this message translates to:
  /// **'Abbrechen'**
  String get cookLogCancel;

  /// Snackbar after saving changes to a cook log entry.
  ///
  /// In de, this message translates to:
  /// **'Änderungen gespeichert'**
  String get cookLogEditSaved;

  /// Label of the servings stepper when editing a cook log entry.
  ///
  /// In de, this message translates to:
  /// **'Portionen'**
  String get cookLogServings;

  /// Tooltip of the minus button of the servings stepper.
  ///
  /// In de, this message translates to:
  /// **'Eine Portion weniger'**
  String get cookLogServingsLess;

  /// Tooltip of the plus button of the servings stepper.
  ///
  /// In de, this message translates to:
  /// **'Eine Portion mehr'**
  String get cookLogServingsMore;

  /// Label of the date button on the cook log screen (editing, or logging an earlier day).
  ///
  /// In de, this message translates to:
  /// **'Gekocht am'**
  String get cookLogDate;

  /// Shown when the cook log entry to edit was not found.
  ///
  /// In de, this message translates to:
  /// **'Diesen Eintrag gibt es nicht mehr.'**
  String get cookLogEditGone;

  /// Shown when the cook log entry to edit is someone else's.
  ///
  /// In de, this message translates to:
  /// **'Du kannst nur deine eigenen Einträge bearbeiten.'**
  String get cookLogEditForbidden;

  /// Tooltip of the menu button of an own cook log entry.
  ///
  /// In de, this message translates to:
  /// **'Eintrag-Optionen'**
  String get cookLogMenu;

  /// Menu item that edits a cook log entry.
  ///
  /// In de, this message translates to:
  /// **'Bearbeiten'**
  String get cookLogMenuEdit;

  /// Menu item that deletes a cook log entry.
  ///
  /// In de, this message translates to:
  /// **'Löschen'**
  String get cookLogMenuDelete;

  /// Title of the dialog that confirms deleting a cook log entry.
  ///
  /// In de, this message translates to:
  /// **'Eintrag löschen?'**
  String get cookLogDeleteTitle;

  /// Body of the dialog that confirms deleting a cook log entry.
  ///
  /// In de, this message translates to:
  /// **'Der Eintrag verschwindet für alle in diesem Tandoor-Space.'**
  String get cookLogDeleteBody;

  /// Dialog button that cancels deleting a cook log entry.
  ///
  /// In de, this message translates to:
  /// **'Behalten'**
  String get cookLogDeleteKeep;

  /// Dialog button that deletes a cook log entry.
  ///
  /// In de, this message translates to:
  /// **'Löschen'**
  String get cookLogDeleteConfirm;

  /// Snackbar after deleting a cook log entry.
  ///
  /// In de, this message translates to:
  /// **'Eintrag gelöscht'**
  String get cookLogDeleted;

  /// Snackbar when deleting a cook log entry failed; the reason is one of the error messages.
  ///
  /// In de, this message translates to:
  /// **'Nicht gelöscht. {reason}'**
  String cookLogDeleteFailed(String reason);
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
      <String>['de', 'en'].contains(locale.languageCode);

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
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
