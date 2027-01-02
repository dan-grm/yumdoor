// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Yumdoor';

  @override
  String get loginTagline => 'Connect to your Tandoor server.';

  @override
  String get loginServerLabel => 'Server address';

  @override
  String get loginServerRequired => 'Enter the address of your Tandoor server.';

  @override
  String get loginServerInvalid => 'That isn\'t a valid address.';

  @override
  String get loginServerChecking => 'Checking server …';

  @override
  String loginServerFound(String version) {
    return 'Found Tandoor $version';
  }

  @override
  String loginServerUnsupported(String version) {
    return 'Tandoor $version isn\'t supported. Yumdoor needs Tandoor 2.7 or a later 2.x version.';
  }

  @override
  String get loginServerNotTandoor =>
      'There is no Tandoor 2.x at this address.';

  @override
  String get loginServerUnreachable =>
      'Can\'t reach the server. Check the address and your connection.';

  @override
  String get loginServerError =>
      'The server reported an error. Please try again later.';

  @override
  String loginServerOtherOrigin(String origin) {
    return 'In the browser, Yumdoor can only reach the Tandoor server at $origin, because Tandoor doesn\'t accept requests from other addresses. For other servers, use the Android or iOS app.';
  }

  @override
  String get loginMethodLabel => 'Login method';

  @override
  String get loginMethodPassword => 'Password';

  @override
  String get loginMethodToken => 'API token';

  @override
  String get loginUsernameLabel => 'Username';

  @override
  String get loginUsernameRequired => 'Enter your username.';

  @override
  String get loginPasswordLabel => 'Password';

  @override
  String get loginPasswordRequired => 'Enter your password.';

  @override
  String get loginShowPassword => 'Show password';

  @override
  String get loginHidePassword => 'Hide password';

  @override
  String get loginPasswordNote =>
      'Your password is only exchanged for a token and never stored.';

  @override
  String get loginTokenLabel => 'API token';

  @override
  String get loginTokenRequired => 'Paste your API token.';

  @override
  String get loginTokenNote =>
      'Create a token in Tandoor under Settings › API Tokens. Yumdoor doesn\'t delete it when you log out.';

  @override
  String get loginSubmit => 'Log in';

  @override
  String get loginErrorCredentials => 'Wrong username or password.';

  @override
  String get loginErrorToken =>
      'The server didn\'t accept this token. Check that it\'s complete and still valid.';

  @override
  String get loginErrorNotAllowed =>
      'Tandoor doesn\'t let you in this way. Log in to Tandoor itself once to see what\'s missing, or use an API token here.';

  @override
  String get loginErrorThrottled =>
      'Too many login attempts. Wait five minutes, then try again.';

  @override
  String get loginWhatIsTandoor => 'What is Tandoor?';

  @override
  String get loginWhatIsTandoorText =>
      'Tandoor is a free recipe manager that you run on your own server. Yumdoor is an app for your Tandoor server and doesn\'t work without one. Learn more at tandoor.dev.';

  @override
  String get logout => 'Log out';

  @override
  String get logoutPendingTitle => 'Log out?';

  @override
  String get logoutPendingBody =>
      'What you added to or checked off on the shopping list while offline isn\'t sent to Tandoor yet. Logging out loses it.';

  @override
  String get logoutPendingConfirm => 'Log out anyway';

  @override
  String get logoutPendingKeep => 'Stay logged in';

  @override
  String get back => 'Back';

  @override
  String get retry => 'Try again';

  @override
  String get errorOffline =>
      'The server can\'t be reached right now. Check your connection.';

  @override
  String get errorUnauthorized =>
      'Your login is no longer valid. Please log in again.';

  @override
  String get errorThrottled => 'Too many requests. Please try again later.';

  @override
  String get errorServer => 'The server reported an error.';

  @override
  String get offlineBanner =>
      'You\'re offline. Opened recipes and books, the week plan and the shopping list are shown as last loaded.';

  @override
  String get offlineWriteDisabled =>
      'You can\'t change anything while offline. It works again once you\'re connected.';

  @override
  String offlineAsOf(String date, String time) {
    return 'Offline · as of $date, $time';
  }

  @override
  String get recipeNotFound =>
      'This recipe doesn\'t exist, or you\'re not allowed to see it.';

  @override
  String servings(num count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString servings',
      one: '1 serving',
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
  String get servingsDecrease => 'Fewer servings';

  @override
  String get servingsIncrease => 'More servings';

  @override
  String recipeMinutes(int minutes) {
    final intl.NumberFormat minutesNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String minutesString = minutesNumberFormat.format(minutes);

    return '$minutesString min';
  }

  @override
  String recipeWorkingTime(int minutes) {
    final intl.NumberFormat minutesNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String minutesString = minutesNumberFormat.format(minutes);

    return '$minutesString min work';
  }

  @override
  String recipeWaitingTime(int minutes) {
    final intl.NumberFormat minutesNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String minutesString = minutesNumberFormat.format(minutes);

    return '$minutesString min waiting';
  }

  @override
  String recipeRating(String rating) {
    return '$rating out of 5 stars';
  }

  @override
  String recipeLastCooked(String date) {
    return 'last cooked $date';
  }

  @override
  String get recipePlan => 'Plan';

  @override
  String get recipeShop => 'Shop';

  @override
  String get recipeEdit => 'Edit';

  @override
  String recipeShopAdded(int needed) {
    final intl.NumberFormat neededNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String neededString = neededNumberFormat.format(needed);

    String _temp0 = intl.Intl.pluralLogic(
      needed,
      locale: localeName,
      other: '$neededString items',
      one: '1 item',
    );
    return '$_temp0 added to the shopping list';
  }

  @override
  String get recipeShopNoIngredients =>
      'This recipe has no ingredients for the shopping list.';

  @override
  String get shoppingSheetTitle => 'Add to shopping list';

  @override
  String shoppingSheetServings(String servings) {
    return 'For $servings';
  }

  @override
  String get shoppingSheetSelectAll => 'Select all';

  @override
  String get shoppingSheetSelectNone => 'Deselect all';

  @override
  String get shoppingSheetAdding => 'Adding';

  @override
  String shoppingSheetAdd(int count) {
    return 'Add ($count)';
  }

  @override
  String get recipeShopOpen => 'Go to the list';

  @override
  String recipeShopFailed(String reason) {
    return 'Couldn\'t be added to the list. $reason';
  }

  @override
  String get recipeIngredients => 'Ingredients';

  @override
  String recipeScaledFrom(String servings) {
    return 'Recipe is for $servings, amounts converted';
  }

  @override
  String get recipeNoIngredients => 'This recipe has no ingredients.';

  @override
  String recipeStepTitle(int number) {
    return 'Step $number';
  }

  @override
  String get cookingClose => 'Leave cooking mode';

  @override
  String cookingStepOf(int current, int total) {
    return 'Step $current of $total';
  }

  @override
  String cookingStepProgress(int current, int total) {
    return '$current / $total';
  }

  @override
  String cookingLastStep(int number) {
    return 'Step $number · Last';
  }

  @override
  String cookingForServings(String servings) {
    return 'for $servings';
  }

  @override
  String cookingPrevious(int number) {
    return 'Back to step $number';
  }

  @override
  String cookingNext(int number) {
    return 'Next: step $number';
  }

  @override
  String get cookingDone => 'Done cooking';

  @override
  String get cookingNoSteps => 'This recipe has no steps.';

  @override
  String get cookingScreenOn => 'Screen stays on';

  @override
  String get cookingScreenOff => 'Keep screen on';

  @override
  String get cookingScreenUnavailable => 'Screen can\'t stay on';

  @override
  String get cookingWakeLockTapHint =>
      'The screen may turn off. Tap once to keep it on.';

  @override
  String get cookingWakeLockHint =>
      'Your device can\'t keep the screen on here. Set a longer auto-lock while cooking.';

  @override
  String recipeStartCooking(String servings) {
    return 'Start cooking · $servings';
  }

  @override
  String get searchTitle => 'Search';

  @override
  String get searchFieldLabel => 'Search recipes';

  @override
  String get searchFieldHint => 'Recipe, ingredient or keyword';

  @override
  String get searchClear => 'Clear search text';

  @override
  String get searchAddFood => 'Ingredient';

  @override
  String get searchAddKeyword => 'Keyword';

  @override
  String searchFoodFilter(String food) {
    return 'with $food';
  }

  @override
  String searchMatchKeyword(String keyword) {
    return 'Keyword: $keyword';
  }

  @override
  String searchMatchOr(String first, String last) {
    return '$first or $last';
  }

  @override
  String searchMatchList(String first, String next) {
    return '$first, $next';
  }

  @override
  String get searchMatchMore => 'others';

  @override
  String searchMatchJoin(String first, String second) {
    return '$first · $second';
  }

  @override
  String get searchFilterLoading => '…';

  @override
  String get searchFilterUnknown => 'Unknown filter';

  @override
  String searchRemoveFilter(String filter) {
    return 'Remove $filter';
  }

  @override
  String searchResultCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString recipes',
      one: '1 recipe',
    );
    return '$_temp0';
  }

  @override
  String get searchEmpty => 'No recipes found';

  @override
  String get searchEmptyHint => 'Try fewer filters or different search text.';

  @override
  String get searchEmptyServer =>
      'There are no recipes on your Tandoor server yet.';

  @override
  String get searchOfflineResults =>
      'Offline: only searching recipes you\'ve already opened.';

  @override
  String get searchOfflineEmpty => 'None of the saved recipes match.';

  @override
  String get searchLoadMoreFailed => 'Couldn\'t load more recipes.';

  @override
  String get pickerFoodTitle => 'Add ingredient';

  @override
  String get pickerKeywordTitle => 'Add keyword';

  @override
  String get pickerFoodHint => 'Search ingredients';

  @override
  String get pickerKeywordHint => 'Search keywords';

  @override
  String get pickerFoodNote => 'Child ingredients count too.';

  @override
  String get pickerDone => 'Done';

  @override
  String get pickerEmpty => 'Nothing found';

  @override
  String get markdownLinkTitle => 'Open link?';

  @override
  String markdownLinkText(String host) {
    return 'This link goes to $host and opens in a new tab.';
  }

  @override
  String get markdownLinkOpen => 'Open';

  @override
  String ingredientTickOff(String name) {
    return 'Tick off $name';
  }

  @override
  String get cookingIngredientsOfStep => 'This step';

  @override
  String get cookingIngredientsAll => 'All';

  @override
  String get cookingNoStepIngredients => 'This step needs no ingredients.';

  @override
  String get recipeMethod => 'Method';

  @override
  String timerStart(String time) {
    return 'Start timer · $time';
  }

  @override
  String ingredientHighlight(String ingredient) {
    return '$ingredient, show amount';
  }

  @override
  String timerHighlight(String duration) {
    return '$duration, start timer';
  }

  @override
  String get timerFinished => 'done';

  @override
  String timerChipRunning(String label, String time) {
    return '$label, $time left';
  }

  @override
  String timerChipPaused(String label, String time) {
    return '$label, paused at $time';
  }

  @override
  String timerChipFinished(String label) {
    return '$label is done';
  }

  @override
  String get timerAdd => 'Set a timer';

  @override
  String get timerManualLabel => 'Timer';

  @override
  String get timerNew => 'New timer';

  @override
  String timerMinutes(int count) {
    return '$count min';
  }

  @override
  String get timerLess => 'One minute less';

  @override
  String get timerMore => 'One minute more';

  @override
  String get timerStartManual => 'Start';

  @override
  String get timerPause => 'Pause';

  @override
  String get timerResume => 'Resume';

  @override
  String get timerAddMinute => '+1 min';

  @override
  String get timerDelete => 'Delete timer';

  @override
  String get timerTurnOff => 'Turn off';

  @override
  String get timerSoundTest => 'Test sound';

  @override
  String get timerSoundBlocked =>
      'The sound can\'t be heard right now. Tap the screen to turn it on.';

  @override
  String get timerSoundUnsupported => 'This device can\'t play a sound here.';

  @override
  String get timerBackgroundHint => 'Timers only alert while Yumdoor is open.';

  @override
  String get searchQuick => 'Quick';

  @override
  String get searchQuickLabel => 'Quick recipes, 30 minutes at most';

  @override
  String get searchQuickEmpty => 'No quick recipes found';

  @override
  String get searchQuickEmptyHint =>
      'Only recipes with a time count, 30 minutes at most in total.';

  @override
  String get searchQuickRemove => 'Remove the “Quick” filter';

  @override
  String get dietVegan => 'Vegan';

  @override
  String get dietVegetarian => 'Vegetarian';

  @override
  String get dietNeither => 'No';

  @override
  String get searchVeganLabel => 'Only vegan recipes';

  @override
  String get searchVegetarianLabel => 'Only vegetarian recipes, vegan ones too';

  @override
  String searchDietUnclear(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count recipes are unclear, as not all of their ingredients are classified.',
      one: '1 recipe is unclear, as not all of its ingredients are classified.',
    );
    return '$_temp0';
  }

  @override
  String get searchDietClassify => 'Classify';

  @override
  String get searchDietEmptyHint =>
      'A recipe only counts once all of its ingredients are classified.';

  @override
  String get searchDietNotSaved =>
      'Searches with “Vegan” or “Vegetarian” can’t be saved.';

  @override
  String get searchDietOffline =>
      'Offline, this goes by how ingredients were classified when last opened.';

  @override
  String get searchAddRating => 'Rating';

  @override
  String get searchAddLastCooked => 'Last cooked';

  @override
  String get searchAddTimesCooked => 'Times cooked';

  @override
  String get searchRatingTitle => 'Filter by rating';

  @override
  String get searchLastCookedTitle => 'Filter by last cooked';

  @override
  String get searchTimesTitle => 'Filter by times cooked';

  @override
  String get searchHistoryHint => 'Counts only your own cook logs.';

  @override
  String searchRatingOption(int stars) {
    String _temp0 = intl.Intl.pluralLogic(
      stars,
      locale: localeName,
      other: '$stars stars or more',
      one: '1 star or more',
    );
    return '$_temp0';
  }

  @override
  String searchRatingFilter(int stars) {
    String _temp0 = intl.Intl.pluralLogic(
      stars,
      locale: localeName,
      other: '$stars stars or more',
      one: '1 star or more',
    );
    return 'Rated by you: $_temp0';
  }

  @override
  String get searchLastCookedWeeks => 'Not in 2 weeks';

  @override
  String get searchLastCookedMonth => 'Not in 1 month';

  @override
  String get searchLastCookedMonths => 'Not in 3 months';

  @override
  String searchLastCookedFilter(String date) {
    return 'Last cooked by you on or before $date';
  }

  @override
  String get searchTimesNever => 'Never cooked';

  @override
  String get searchTimesOften => 'Often cooked (5 times or more)';

  @override
  String get searchTimesNeverFilter => 'Never cooked by you';

  @override
  String searchTimesMinFilter(int count) {
    return 'Cooked by you $count+ times';
  }

  @override
  String get searchOfflineTimesNote =>
      'Offline, how often you cooked a recipe isn\'t known. Showing every recipe you\'ve cooked.';

  @override
  String get searchOfflineMostCookedNote =>
      'Offline, recipes can\'t be sorted by how often you cooked them. The ones you opened last come first.';

  @override
  String get cookLogTitle => 'Enjoy your meal!';

  @override
  String cookLogSubtitle(String recipe, String servings) {
    return '$recipe · $servings';
  }

  @override
  String get cookLogClose => 'Close without saving';

  @override
  String get cookLogRatingQuestion => 'How was it?';

  @override
  String cookLogRatingStar(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count stars',
      one: '1 star',
    );
    return '$_temp0';
  }

  @override
  String get cookLogComment => 'Comment (optional)';

  @override
  String get cookLogVisibility => 'Visible to everyone in this Tandoor space';

  @override
  String get cookLogSave => 'Save';

  @override
  String get cookLogSkip => 'Skip';

  @override
  String get cookLogSaved => 'Saved to the cook log';

  @override
  String cookLogFailed(String reason) {
    return 'Not saved. $reason';
  }

  @override
  String get recipeCooked => 'Mark as cooked';

  @override
  String get searchAddCookable => 'Cookable';

  @override
  String get searchCookableTitle => 'Filter by what you have';

  @override
  String get searchCookableHint =>
      'Counts what anyone in your household has on hand, and substitutes.';

  @override
  String get searchCookableNow => 'Cookable now';

  @override
  String get searchCookableOneMissing => 'At most 1 ingredient missing';

  @override
  String get searchAddBook => 'Book';

  @override
  String get searchBookTitle => 'Filter by cookbook';

  @override
  String get searchBookHint =>
      'Several books: recipes from any of them. A book with a saved search counts only the recipes added to it.';

  @override
  String get searchBookEmpty => 'You don\'t have any cookbooks yet.';

  @override
  String searchBookFilter(String book) {
    return 'Book: $book';
  }

  @override
  String get searchAddCreator => 'Created by';

  @override
  String get searchCreatorTitle => 'Filter by creator';

  @override
  String searchCreatorFilter(String name) {
    return 'Created by $name';
  }

  @override
  String get searchOfflineCookableNote =>
      'Offline, what was on hand when a recipe was last opened counts, without substitutes.';

  @override
  String get searchOfflineBookNote =>
      'Offline, which recipes are in a book isn\'t known.';

  @override
  String get searchBookAllChosen => 'All your books are chosen already.';

  @override
  String searchSortButton(String sort) {
    String _temp0 = intl.Intl.selectLogic(sort, {
      'relevance': 'best match',
      'name': 'by name',
      'lastCooked': 'last cooked',
      'mostCooked': 'most cooked',
      'rating': 'by rating',
      'newest': 'newest first',
      'recentlyViewed': 'recently viewed',
      'random': 'random',
      'other': 'best match',
    });
    return 'Sorted: $_temp0';
  }

  @override
  String get searchSortTitle => 'Sort';

  @override
  String get searchSortHint =>
      'Last cooked, most cooked, rating and recently viewed count only your own cook logs and views.';

  @override
  String searchSortOption(String sort) {
    String _temp0 = intl.Intl.selectLogic(sort, {
      'relevance': 'Best match',
      'name': 'Name (A–Z)',
      'lastCooked': 'Last cooked',
      'mostCooked': 'Most cooked',
      'rating': 'Best rated',
      'newest': 'Newest first',
      'recentlyViewed': 'Recently viewed',
      'random': 'Random',
      'other': 'Best match',
    });
    return '$_temp0';
  }

  @override
  String get searchSavedSave => 'Save search';

  @override
  String get searchSavedSaveHint =>
      'The text and filters are saved under this name in Tandoor.';

  @override
  String get searchSavedName => 'Name';

  @override
  String get searchSavedNameEmpty => 'Enter a name.';

  @override
  String get searchSavedConfirm => 'Save';

  @override
  String searchSavedSaved(String name) {
    return 'Saved “$name”';
  }

  @override
  String searchSavedFailed(String reason) {
    return 'That didn\'t work. $reason';
  }

  @override
  String get searchSavedManage => 'Manage';

  @override
  String get searchSavedManageTitle => 'Saved searches';

  @override
  String get searchSavedManageHint =>
      'You can rename and delete your own; shared ones can only be used.';

  @override
  String get searchSavedNew => 'New search';

  @override
  String get searchSavedTerm => 'Search text (optional)';

  @override
  String get searchSavedNoCriterion =>
      'Enter a search text or choose a filter.';

  @override
  String get searchSavedDropped =>
      'Part of your search is missing here because Tandoor can\'t save it, for example “Quick”, “Vegan” and “Vegetarian”.';

  @override
  String searchSavedPreview(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'View $count recipes',
      one: 'View 1 recipe',
      zero: 'No recipes found',
    );
    return '$_temp0';
  }

  @override
  String get searchSavedCounting => 'Counting recipes…';

  @override
  String get searchSavedCountFailed => 'Recipes couldn\'t be counted';

  @override
  String get searchSavedPreviewTitle => 'Recipes found';

  @override
  String get searchSavedNone => 'You haven\'t saved a search yet.';

  @override
  String get searchSavedShared => 'Shared with you';

  @override
  String get searchSavedRenameTitle => 'Rename search';

  @override
  String searchSavedRenameLabel(String name) {
    return 'Rename $name';
  }

  @override
  String searchSavedDeleteLabel(String name) {
    return 'Delete $name';
  }

  @override
  String searchSavedDeleteTitle(String name) {
    return 'Delete “$name”?';
  }

  @override
  String get searchSavedDeleteText =>
      'The search is deleted in Tandoor too, for everyone it is shared with. A cookbook using this search then shows only the recipes added to it. No recipes are deleted.';

  @override
  String get searchSavedDelete => 'Delete';

  @override
  String searchSavedFilter(String name) {
    return 'Saved: $name';
  }

  @override
  String get searchOfflineSavedNote =>
      'This saved search can\'t be applied offline.';

  @override
  String get searchSavedNameTaken =>
      'A saved search with this name already exists.';

  @override
  String get searchSavedNameConflict =>
      'Not saved. The name may already exist in Tandoor – try another one.';

  @override
  String searchPickTitle(String day) {
    return 'Recipe for $day';
  }

  @override
  String get addRecipe => 'Add recipe';

  @override
  String get newRecipeCreate => 'Create new';

  @override
  String get newRecipeImportUrl => 'Import from a URL';

  @override
  String get newRecipeImport => 'Import from JSON-LD';

  @override
  String get importTitle => 'Import recipe';

  @override
  String get importIntro =>
      'Paste the JSON-LD of a recipe (schema.org “Recipe”). You can then check and change everything; it is only saved from the editor. Photos are not imported.';

  @override
  String get importUrlTitle => 'Import from a URL';

  @override
  String get importUrlIntro =>
      'Paste the address of the recipe page. You can then check and change everything; nothing is saved until you save it in the editor.';

  @override
  String get importUrlLabel => 'URL';

  @override
  String get importUrlHint => 'https://…';

  @override
  String get importUrlClear => 'Clear URL';

  @override
  String get importUrlLoading => 'Tandoor is reading the page…';

  @override
  String get importUrlInvalid =>
      'That is not a web address. It starts with http:// or https://.';

  @override
  String get importUrlUnsupported =>
      'Yumdoor can\'t import YouTube links and shared Tandoor recipes.';

  @override
  String get importUrlUnreachable =>
      'Tandoor could not load the page. Check the address. Some sites also don\'t allow reading them.';

  @override
  String get importUrlNoRecipe => 'No recipe was found on this page.';

  @override
  String get importUrlServerError =>
      'Tandoor could not process the page. It may be too slow to answer.';

  @override
  String get importDuplicateTitle => 'Recipe already there';

  @override
  String importDuplicateBody(String name) {
    return '\"$name\" already exists.';
  }

  @override
  String get importDuplicateOpen => 'Open existing';

  @override
  String get importDuplicateAnyway => 'Import anyway';

  @override
  String reviewCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count entries to check',
      one: '1 entry to check',
    );
    return '$_temp0';
  }

  @override
  String get reviewNoIngredients => 'No ingredients found.';

  @override
  String get reviewNoInstructions => 'No instructions found.';

  @override
  String get reviewDone => 'Mark as checked';

  @override
  String get reviewNoFood => 'Ingredient not recognized';

  @override
  String get reviewAmount => 'Check the amount';

  @override
  String get reviewNewFood => 'New ingredient, created when saving';

  @override
  String get reviewNewUnit => 'New unit, created when saving';

  @override
  String get editorImageImported => 'Loaded when saving';

  @override
  String get importFieldLabel => 'JSON-LD';

  @override
  String get importFieldHint => 'Paste it here';

  @override
  String get importAction => 'Import';

  @override
  String get importing => 'Importing …';

  @override
  String get importInvalidJson =>
      'This is not valid JSON. Copy the whole text, from the first to the last bracket.';

  @override
  String get importNoRecipe =>
      'There is no recipe (schema.org “Recipe”) in this JSON.';

  @override
  String importFailed(String reason) {
    return 'Not imported. $reason';
  }

  @override
  String get importReplaceTitle => 'Replace draft?';

  @override
  String get importReplaceBody =>
      'You still have an unsaved draft of a new recipe. The import replaces it.';

  @override
  String get importReplace => 'Replace';

  @override
  String get editorCancel => 'Cancel';

  @override
  String get editorSave => 'Save';

  @override
  String get editorSaving => 'Saving …';

  @override
  String get editorTitleEdit => 'Edit';

  @override
  String get editorTitleNew => 'New recipe';

  @override
  String get editorTabGeneral => 'General';

  @override
  String get editorTabIngredients => 'Ingredients';

  @override
  String get editorTabSteps => 'Steps';

  @override
  String get editorTabIngredientsSteps => 'Ingredients & steps';

  @override
  String get editorShortcuts =>
      'Shortcuts: Ctrl/Cmd+S saves, Esc cancels, Alt+1 to Alt+3 switch tabs, Alt+Up/Down moves a step, Enter adds an ingredient.';

  @override
  String get stepsEmpty => 'No steps yet. Add the first one below.';

  @override
  String get stepAdd => 'Add step';

  @override
  String get stepEmptyPreview => 'No text yet';

  @override
  String stepExpand(int number) {
    return 'Expand step $number';
  }

  @override
  String stepCollapse(int number) {
    return 'Collapse step $number';
  }

  @override
  String stepDragHandle(int number) {
    return 'Move step $number';
  }

  @override
  String stepActions(int number) {
    return 'Actions for step $number';
  }

  @override
  String get stepMoveUp => 'Move up';

  @override
  String get stepMoveDown => 'Move down';

  @override
  String get stepDelete => 'Delete step';

  @override
  String stepDeleteTitle(int number) {
    return 'Delete step $number?';
  }

  @override
  String stepDeleteBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'The text and the $count ingredients of this step are deleted.',
      one: 'The text and the ingredient of this step are deleted.',
      zero: 'The text of this step is deleted.',
    );
    return '$_temp0';
  }

  @override
  String get stepInstruction => 'Instructions';

  @override
  String get stepName => 'Heading (optional)';

  @override
  String get stepIngredients => 'Ingredients in this step';

  @override
  String get stepAddIngredient => 'Ingredient';

  @override
  String stepAddIngredientTooltip(int number) {
    return 'Add an ingredient to step $number';
  }

  @override
  String stepRemoveIngredient(String name) {
    return 'Remove $name from this step';
  }

  @override
  String stepMoveIngredient(String name) {
    return 'Move $name to another step';
  }

  @override
  String stepMoveIngredientTo(int number) {
    return 'To step $number';
  }

  @override
  String get stepDuration => 'Duration';

  @override
  String get stepDurationUnit => 'min';

  @override
  String get stepDurationHelp => 'offered as a timer';

  @override
  String stepTemplateWarning(int number) {
    return 'The text of step $number refers to ingredients by position (ingredients[0]). Check that it still fits.';
  }

  @override
  String get editorName => 'Name';

  @override
  String get editorDescription => 'Description';

  @override
  String get formattingHelp => 'Formatting help';

  @override
  String get formattingHelpTitle => 'Emphasize text';

  @override
  String get formattingHelpIntro => 'Put asterisks around a word:';

  @override
  String get formattingHelpWord => 'word';

  @override
  String get formattingHelpBecomes => 'becomes';

  @override
  String get formattingHelpBold => 'bold';

  @override
  String get formattingHelpItalic => 'italic';

  @override
  String get editorServings => 'Servings';

  @override
  String get editorServingsText => 'Called';

  @override
  String get editorServingsTextHint => 'e.g. pieces';

  @override
  String get editorWorkingTime => 'Working time (min)';

  @override
  String get editorWaitingTime => 'Waiting time (min)';

  @override
  String get editorKeywords => 'Keywords';

  @override
  String get editorAddKeyword => 'Keyword';

  @override
  String get editorAddKeywordTooltip => 'Add keyword';

  @override
  String editorRemoveKeyword(String keyword) {
    return 'Remove $keyword';
  }

  @override
  String get editorSource => 'Source';

  @override
  String get editorSourceHint => 'https://…';

  @override
  String get editorNameMissing => 'Give the recipe a name.';

  @override
  String editorTooLong(int max) {
    return 'At most $max characters.';
  }

  @override
  String get editorServingsTooSmall => 'At least 1.';

  @override
  String get editorProblems => 'Please check the marked fields.';

  @override
  String editorSaveFailed(String reason) {
    return 'Not saved. $reason';
  }

  @override
  String get editorForbidden =>
      'Not saved: you may not change this recipe. Your changes are still here.';

  @override
  String get editorRecipeGone => 'This recipe no longer exists.';

  @override
  String get editorSaved => 'Recipe saved';

  @override
  String get editorDiscardTitle => 'Discard changes?';

  @override
  String get editorDiscardBody =>
      'Your changes to this recipe aren\'t saved yet.';

  @override
  String get editorDiscardKeepEditing => 'Keep editing';

  @override
  String get editorDiscard => 'Discard';

  @override
  String get editorDraftTitle => 'Unsaved draft';

  @override
  String editorDraftBody(String date, String time) {
    return 'You made changes here on $date at $time that aren\'t saved.';
  }

  @override
  String get editorDraftStale =>
      'The recipe was changed on the server after that. Saving the draft overwrites those changes.';

  @override
  String get editorDraftRestore => 'Restore draft';

  @override
  String get editorDraftDiscard => 'Discard';

  @override
  String get keywordPickerTitle => 'Add keyword';

  @override
  String get keywordPickerHint => 'Find or create a keyword';

  @override
  String get foodPickerTitle => 'Choose ingredient';

  @override
  String get foodPickerHint => 'Find or create an ingredient';

  @override
  String get unitPickerTitle => 'Choose unit';

  @override
  String get foodPickerSearchHint => 'Search for an ingredient';

  @override
  String get unitPickerSearchHint => 'Search units';

  @override
  String get unitPickerHint => 'Find or create a unit';

  @override
  String ingredientsBaseServings(String servings) {
    return 'Amounts for $servings (base recipe)';
  }

  @override
  String get ingredientsEmpty =>
      'No ingredients yet. Type a line below, e.g. “200 g carrots”.';

  @override
  String get ingredientEntryLabel => 'Add ingredient';

  @override
  String get ingredientEntryHint => 'e.g. 200 g carrots, peeled';

  @override
  String get ingredientEntryAdd => 'Add';

  @override
  String ingredientEntryAdded(String ingredient) {
    return 'Added $ingredient';
  }

  @override
  String ingredientEntryUnparsed(String line) {
    return 'Couldn\'t read “$line”, so it was added as a note. Tap the line to choose an ingredient.';
  }

  @override
  String ingredientEntryFailed(String reason) {
    return 'Not added. $reason';
  }

  @override
  String get ingredientEntryNoFood =>
      'The ingredient is missing, e.g. \"200 g flour\".';

  @override
  String ingredientEntryLineFailed(String line, String reason) {
    return '\"$line\" not added. $reason';
  }

  @override
  String ingredientEntryRetry(String line) {
    return 'Try “$line” again';
  }

  @override
  String ingredientEntryDiscard(String line) {
    return 'Discard “$line”';
  }

  @override
  String get ingredientEntryDone => 'Done';

  @override
  String get ingredientAddHeader => 'Add section';

  @override
  String get ingredientHeaderTitle => 'Section';

  @override
  String get ingredientHeaderLabel => 'Heading';

  @override
  String get ingredientHeaderHint => 'e.g. For the dough';

  @override
  String get ingredientEditTitle => 'Edit ingredient';

  @override
  String get ingredientAmount => 'Amount';

  @override
  String get ingredientAmountInvalid => 'A number like 1.5 or ½.';

  @override
  String get ingredientUnit => 'Unit';

  @override
  String get ingredientNoUnit => 'None';

  @override
  String get ingredientRemoveUnit => 'Remove unit';

  @override
  String get ingredientFood => 'Ingredient';

  @override
  String get ingredientNote => 'Note';

  @override
  String get ingredientNoAmount => 'No amount';

  @override
  String get ingredientApply => 'Apply';

  @override
  String ingredientActions(String name) {
    return 'Actions for $name';
  }

  @override
  String get ingredientEdit => 'Edit';

  @override
  String get ingredientMoveUp => 'Move up';

  @override
  String get ingredientMoveDown => 'Move down';

  @override
  String get ingredientDelete => 'Delete';

  @override
  String get ingredientUnnamed => 'No ingredient';

  @override
  String pickerCreate(String name) {
    return 'Create “$name”';
  }

  @override
  String pickerCreateFailed(String reason) {
    return 'Not created. $reason';
  }

  @override
  String get editorImage => 'Pictures';

  @override
  String get pictureTitle => 'Title picture';

  @override
  String get pictureAdd => 'Add picture';

  @override
  String get picturesPick => 'Choose pictures';

  @override
  String get pictureMakeTitle => 'Use as title picture';

  @override
  String get pictureLeft => 'Move left';

  @override
  String get pictureRight => 'Move right';

  @override
  String get pictureRemove => 'Remove picture';

  @override
  String get pictureRemoved => 'Picture removed';

  @override
  String get pictureUndo => 'Undo';

  @override
  String picturePosition(int number, int count) {
    return 'Picture $number of $count';
  }

  @override
  String pictureNotSaved(int number, String reason) {
    return 'Picture $number: $reason';
  }

  @override
  String get picturesPending => 'Changes to the pictures apply once you save.';

  @override
  String get pictureReading => 'Preparing picture';

  @override
  String get picturesIncomplete =>
      'Recipe saved, but not all changes to its pictures.';

  @override
  String get pictureOpen => 'Enlarge picture';

  @override
  String get pictureClose => 'Close';

  @override
  String get picturePrevious => 'Previous picture';

  @override
  String get pictureNext => 'Next picture';

  @override
  String get editorImageTakePhoto => 'Take photo';

  @override
  String get editorImagePick => 'Choose image';

  @override
  String get editorImageDrop => 'You can also drag pictures here.';

  @override
  String get editorImageDropRelease => 'Drop to add the pictures';

  @override
  String get editorImageNotAnImage =>
      'That is not an image. JPEG, PNG, WebP and GIF work.';

  @override
  String editorImageTooLarge(int megabytes) {
    return 'The image is larger than $megabytes MB.';
  }

  @override
  String get editorImageUnreadable => 'The file could not be read.';

  @override
  String get editorImageServerTooLarge =>
      'The server does not accept images this large.';

  @override
  String get editorImageInterrupted =>
      'The connection broke off during the upload. The image may be too large for the server.';

  @override
  String get editorDelete => 'Delete recipe';

  @override
  String get editorDeleteTitle => 'Delete recipe?';

  @override
  String editorDeleteBody(String name) {
    return '“$name” will be deleted for good. That includes its entries in the cook log, meal plans, books and shopping lists. This cannot be undone.';
  }

  @override
  String get editorDeleteKeep => 'Keep';

  @override
  String get editorDeleteConfirm => 'Delete for good';

  @override
  String get editorDeleted => 'Recipe deleted';

  @override
  String editorDeleteFailed(String reason) {
    return 'Not deleted. $reason';
  }

  @override
  String get editorDeleteForbidden =>
      'Not deleted: you may not delete this recipe.';

  @override
  String get editorDeleteInUse =>
      'Not deleted: the recipe may be used as a step in another recipe. Tandoor does not allow deleting it then.';

  @override
  String get navSearch => 'Search';

  @override
  String get navPlan => 'Planner';

  @override
  String get navShopping => 'Shopping';

  @override
  String get navPlanTitle => 'Meal plan';

  @override
  String get navShoppingTitle => 'Shopping list';

  @override
  String get navBooks => 'Books';

  @override
  String get navBooksTitle => 'Cookbooks';

  @override
  String booksSummary(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString books',
      one: '1 book',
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
      other: '$countString books',
      one: '1 book',
    );
    return '$_temp0 · $sharedString shared with you';
  }

  @override
  String get bookOwn => 'by you';

  @override
  String bookSharedBy(String name) {
    return 'shared by $name';
  }

  @override
  String get bookSharedMark => 'shared';

  @override
  String get bookDynamicMark => 'Dynamic book';

  @override
  String bookRecipeCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString recipes',
      one: '1 recipe',
    );
    return '$_temp0';
  }

  @override
  String get booksEmptyTitle => 'No cookbooks yet';

  @override
  String get booksEmptyHint =>
      'Use \"New book\" to create your first cookbook.';

  @override
  String get bookEmptyTitle => 'No recipes in this book yet';

  @override
  String get bookEmptyHint => 'Recipes added to this book show up here.';

  @override
  String get bookAddRecipe => 'Add recipe';

  @override
  String get bookAddHint => 'Search recipes…';

  @override
  String bookRemovedFrom(String book) {
    return 'Removed from $book';
  }

  @override
  String bookRemovedStillFound(String book) {
    return 'Removed from $book, but its saved search still finds it';
  }

  @override
  String get bookAddDynamic => 'In the book through its saved search';

  @override
  String get bookSearchLabel => 'Search in this book';

  @override
  String get bookSearchHint => 'Search in this book…';

  @override
  String bookSearchCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count matches',
      one: '1 match',
    );
    return '$_temp0';
  }

  @override
  String get bookSearchReset => 'Reset';

  @override
  String get bookSearchEmpty => 'Nothing in this book matches';

  @override
  String get webLoading => 'Loading your favorite recipes …';

  @override
  String get webLoadingSlow => 'Loading takes longer than usual.';

  @override
  String get webLoadingFailed =>
      'Yumdoor couldn\'t be loaded. Check your connection and try again.';

  @override
  String bookDetails(String count, String owner) {
    return '$count • $owner';
  }

  @override
  String get bookNotFound => 'This book doesn\'t exist.';

  @override
  String get navHome => 'Home';

  @override
  String get homeGreetingMorning => 'Good morning';

  @override
  String get homeGreetingDay => 'Hello';

  @override
  String get homeGreetingEvening => 'Good evening';

  @override
  String homeDate(String weekday, String date) {
    return '$weekday, $date';
  }

  @override
  String homeToday(String meal) {
    return 'Today · $meal';
  }

  @override
  String get homeAllAtHome => 'all ingredients at home';

  @override
  String homeMissing(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ingredients missing',
      one: '1 ingredient missing',
    );
    return '$_temp0';
  }

  @override
  String get homeViewRecipe => 'View recipe';

  @override
  String get homeStartCooking => 'Start cooking';

  @override
  String get homeAlsoToday => 'Also today';

  @override
  String get homeNothingPlanned => 'Nothing is planned for today.';

  @override
  String get planWeekPrevious => 'Previous week';

  @override
  String get planWeekNext => 'Next week';

  @override
  String get planThisWeek => 'This week';

  @override
  String get planBackToThisWeek => 'Back to this week';

  @override
  String get planAddRecipe => 'Plan a recipe';

  @override
  String get planEmptyWeek => 'Nothing is planned for this week yet.';

  @override
  String planRange(String from, String to) {
    return '$from – $to';
  }

  @override
  String planMealLine(String meal, String servings) {
    return '$meal · $servings serv.';
  }

  @override
  String planDayLabel(String weekday, String date) {
    return '$weekday, $date';
  }

  @override
  String planToday(String day) {
    return 'Today, $day';
  }

  @override
  String get planSharedWithHousehold => 'Shared with your household';

  @override
  String get planFilterAll => 'All';

  @override
  String get planFilterMine => 'Only mine';

  @override
  String planPlannedBy(String name) {
    return 'Planned by $name';
  }

  @override
  String get planPlannedByOther => 'Planned by someone else';

  @override
  String get planSheetTitle => 'Plan';

  @override
  String get planSheetDay => 'Day';

  @override
  String get planSheetMealType => 'Meal';

  @override
  String get planSheetServings => 'Servings';

  @override
  String planSheetDayHasPlans(String day) {
    return '$day, something planned';
  }

  @override
  String get planSheetAddMissing => 'Add what\'s missing to the shopping list';

  @override
  String planSheetMissing(int missing, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      missing,
      locale: localeName,
      other: '$missing of $total ingredients go on the list',
      one: '1 of $total ingredients goes on the list',
    );
    return '$_temp0';
  }

  @override
  String get planSheetNothingMissing =>
      'You usually have all the ingredients at home.';

  @override
  String get planSheetNoIngredients =>
      'The recipe has no ingredients for the shopping list.';

  @override
  String get planSheetIngredientsFailed =>
      'The ingredients couldn\'t be loaded.';

  @override
  String get planSheetMealTypeHint => 'e.g. Dessert';

  @override
  String get mealBreakfast => 'Breakfast';

  @override
  String get mealLunch => 'Lunch';

  @override
  String get mealDinner => 'Dinner';

  @override
  String get mealSnack => 'Snack';

  @override
  String get mealTypeNew => 'New';

  @override
  String get mealTypeNewTooltip => 'Add a new meal type';

  @override
  String get mealTypeNewTitle => 'New meal type';

  @override
  String get mealTypeNewName => 'Name';

  @override
  String get mealTypeNewAdd => 'Add';

  @override
  String get mealTypeNewEmpty => 'Enter a name.';

  @override
  String get mealTypeNewExists => 'This meal type already exists.';

  @override
  String planSheetMealTypeCreateFailed(String reason) {
    return 'The meal wasn\'t created. $reason';
  }

  @override
  String planSheetSubmit(String day) {
    return 'Plan for $day';
  }

  @override
  String get planSheetSubmitToday => 'Plan for today';

  @override
  String planSheetSaveFailed(String reason) {
    return 'Not planned. $reason';
  }

  @override
  String planSaved(String day) {
    return 'Planned for $day.';
  }

  @override
  String planSavedWithShopping(String day) {
    return 'Planned for $day, what\'s missing is on the shopping list.';
  }

  @override
  String planSavedShoppingFailed(String day, String reason) {
    return 'Planned for $day, but not added to the shopping list. $reason';
  }

  @override
  String get planSavedOpen => 'Open plan';

  @override
  String planMealMenu(String name) {
    return 'Options for $name';
  }

  @override
  String get planEdit => 'Edit';

  @override
  String get planMove => 'Move';

  @override
  String get planDelete => 'Delete';

  @override
  String get planDropHere => 'Drop here';

  @override
  String planMoved(String day) {
    return 'Moved to $day.';
  }

  @override
  String planMoveFailed(String reason) {
    return 'Not moved. $reason';
  }

  @override
  String get planMoveTitle => 'Move meal';

  @override
  String planMoveSubmit(String day) {
    return 'Move to $day';
  }

  @override
  String get planEditTitle => 'Edit meal';

  @override
  String get planEditSave => 'Save';

  @override
  String get planEditShoppingNote =>
      'It\'s on the shopping list. If you change the servings, the amounts there change with them.';

  @override
  String get planEditSaved => 'Saved.';

  @override
  String planEditFailed(String reason) {
    return 'Not saved. $reason';
  }

  @override
  String get planDeleteTitle => 'Delete meal?';

  @override
  String planDeleteBody(String name) {
    return '“$name” is removed from the plan for everyone in the household.';
  }

  @override
  String planDeleteBodyShopping(String name) {
    return '“$name” is removed from the plan for everyone in the household, and its ingredients leave the shopping list.';
  }

  @override
  String get planDeleteKeep => 'Keep';

  @override
  String get planDeleted => 'Removed from the plan.';

  @override
  String planDeleteFailed(String reason) {
    return 'Not deleted. $reason';
  }

  @override
  String planServingsCustom(String servings, String unit) {
    return '$servings $unit';
  }

  @override
  String get planWeekShoppingTitle => 'Shopping for the week';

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
      other: '$neededString ingredients',
      one: '1 ingredient',
    );
    return '$_temp0 · $onHandString usually at home';
  }

  @override
  String get planWeekShoppingCounting => 'Counting ingredients …';

  @override
  String get planWeekShoppingCountFailed =>
      'The ingredients could not be counted.';

  @override
  String get planWeekShoppingDone =>
      'Everything for this week is already on the list.';

  @override
  String get planWeekShoppingAdd => 'Add all to the list';

  @override
  String get planWeekShoppingOpen => 'Go to the list';

  @override
  String planWeekShoppingProgress(int done, int total) {
    return 'Meal $done of $total …';
  }

  @override
  String planWeekShoppingFailed(String meals) {
    return 'Not added to the list: $meals. The others are on it.';
  }

  @override
  String shoppingShared(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Shared with your household · $countString to buy';
  }

  @override
  String shoppingSupermarket(String name) {
    return 'Supermarket: $name';
  }

  @override
  String get shoppingSupermarketNone => 'Choose supermarket';

  @override
  String get shoppingSupermarketTitle => 'Supermarket';

  @override
  String get shoppingSupermarketHint =>
      'The sections come in this store\'s order. Only on this device.';

  @override
  String get shoppingSupermarketByName => 'None (sections by name)';

  @override
  String get shoppingUncategorized => 'Other';

  @override
  String shoppingAddedBy(String names) {
    return 'added by $names';
  }

  @override
  String get shoppingAddedByMe => 'you';

  @override
  String shoppingNamesAnd(String first, String last) {
    return '$first and $last';
  }

  @override
  String shoppingAmountMore(String amount) {
    return '$amount +';
  }

  @override
  String get shoppingUnsent => 'Not sent yet';

  @override
  String get shoppingUnsentHint =>
      'This item is not in Tandoor yet. It is sent once you are back online.';

  @override
  String shoppingKept(String name) {
    return '$name is saved and will be sent once you are back online.';
  }

  @override
  String shoppingUnsentGone(String name) {
    return '$name has been sent meanwhile. You can find it in the list.';
  }

  @override
  String shoppingUnsentRefused(String reason) {
    return 'Not sent. $reason';
  }

  @override
  String get shoppingUnsentUnparsed =>
      'I did not understand that. Try an amount and an item, such as “2 lemons”.';

  @override
  String get shoppingOfflineDisabled =>
      'Offline you can only add and check off items. Everything else works again once you are connected.';

  @override
  String shoppingDone(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Done · $countString';
  }

  @override
  String get shoppingEmpty => 'The shopping list is empty.';

  @override
  String get shoppingEmptyHint =>
      'Ingredients get on the list from a recipe or the week planner.';

  @override
  String get shoppingAllDone => 'All done.';

  @override
  String shoppingChecked(String name) {
    return '$name checked off';
  }

  @override
  String shoppingUnchecked(String name) {
    return '$name back on the list';
  }

  @override
  String get shoppingUndo => 'Undo';

  @override
  String get shoppingSyncing => 'syncing';

  @override
  String shoppingPending(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count changes not sent yet',
      one: '1 change not sent yet',
    );
    return '$_temp0';
  }

  @override
  String shoppingCheckFailed(String name, String reason) {
    return '$name not checked off. $reason';
  }

  @override
  String shoppingUncheckFailed(String name, String reason) {
    return '$name not put back on the list. $reason';
  }

  @override
  String shoppingRefreshFailed(String reason) {
    return 'Not updated. $reason';
  }

  @override
  String shoppingTruncated(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Tandoor sends at most $countString entries. The newest may be missing here.';
  }

  @override
  String get shoppingAddLabel => 'Add item';

  @override
  String get shoppingAddButton => 'Add';

  @override
  String get shoppingAddHint => 'e.g. 500 g flour, no. 405';

  @override
  String shoppingAdded(String name) {
    return '$name added to the list';
  }

  @override
  String shoppingAddFailed(String name, String reason) {
    return '“$name” not added. $reason';
  }

  @override
  String shoppingAddUnparsed(String text) {
    return 'I didn\'t understand “$text”. Try an amount and an item, like “2 lemons”.';
  }

  @override
  String shoppingActions(String name) {
    return 'More for $name';
  }

  @override
  String get shoppingShowSources => 'Where items come from';

  @override
  String get staplesTitle => 'Usually at home';

  @override
  String get staplesInfoLabel => 'Explanation';

  @override
  String get staplesInfo =>
      'These are things you usually have at home. Recipes don\'t put them on the shopping list automatically.';

  @override
  String get staplesSearch => 'Search or add';

  @override
  String get staplesAddHeading => 'Add';

  @override
  String staplesCreate(String name) {
    return 'Create “$name”';
  }

  @override
  String staplesAdd(String name) {
    return 'Add $name to “Usually at home”';
  }

  @override
  String staplesRemove(String name) {
    return 'Remove $name from “Usually at home”';
  }

  @override
  String staplesBuy(String name) {
    return 'Put $name on the shopping list';
  }

  @override
  String staplesOnList(String name) {
    return '$name is already on the shopping list';
  }

  @override
  String get staplesAdded => 'Added to “Usually at home”';

  @override
  String staplesRemoved(String name) {
    return '$name removed from “Usually at home”';
  }

  @override
  String staplesFailed(String name, String reason) {
    return '“$name” not changed. $reason';
  }

  @override
  String get staplesEmpty =>
      'Nothing here yet. Which of these do you usually have at home?';

  @override
  String get staplesBasics => 'Salt, Pepper, Oil, Flour, Sugar';

  @override
  String staplesAddSelected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Add $count foods',
      one: 'Add 1 food',
      zero: 'Add',
    );
    return '$_temp0';
  }

  @override
  String get staplesNoneFound => 'Nothing found.';

  @override
  String get shoppingDelete => 'Delete';

  @override
  String get shoppingEdit => 'Edit item';

  @override
  String get shoppingEditName => 'Item';

  @override
  String get shoppingItemPickerTitle => 'Choose an item';

  @override
  String get shoppingItemPickerHint => 'Find or name an item';

  @override
  String shoppingItemPickerUse(String name) {
    return 'Use “$name”';
  }

  @override
  String get shoppingEditAdd => 'Add';

  @override
  String shoppingEditAddFailed(String reason) {
    return 'Not added. $reason';
  }

  @override
  String get shoppingEditInfo =>
      'Changes apply to your whole household. The category belongs to the item: it applies to everyone in this Tandoor space, on every list and from now on. New items are created in Tandoor as ingredients. Recipes stay as they are.';

  @override
  String shoppingNoteTooLong(int max) {
    return 'The note can have at most $max characters.';
  }

  @override
  String shoppingNameTooLong(int max) {
    return 'The item can have at most $max characters.';
  }

  @override
  String shoppingAddNoteTooLong(String text, int max) {
    return '“$text” not added: the note after the comma can have at most $max characters.';
  }

  @override
  String shoppingEditFailed(String reason) {
    return 'Not saved. $reason';
  }

  @override
  String get shoppingEditDiscardBody =>
      'Your changes to this item aren\'t saved yet.';

  @override
  String shoppingEdited(String name) {
    return '$name changed';
  }

  @override
  String shoppingEditNothing(String name) {
    return '$name is unchanged: Tandoor already has it that way.';
  }

  @override
  String shoppingEditChecked(String name) {
    return '$name was checked or unchecked meanwhile and wasn\'t changed.';
  }

  @override
  String get shoppingCategoryLabel => 'Category';

  @override
  String get sheetInfo => 'Info';

  @override
  String get shoppingCategoryNameLabel => 'Name';

  @override
  String get shoppingCategoryNameEmpty => 'Enter a name.';

  @override
  String shoppingCategoryNameTooLong(int max) {
    return 'At most $max characters.';
  }

  @override
  String get shoppingNotFood => 'Not food';

  @override
  String shoppingNotFoodInRecipes(String name) {
    return '“$name” is in recipes, so it stays food.';
  }

  @override
  String shoppingNotFoodDone(String name) {
    return '$name is now a shopping item and no longer shows up among ingredients';
  }

  @override
  String shoppingNotFoodFailed(String name, String reason) {
    return '$name is still food. $reason';
  }

  @override
  String shoppingCategoryTitle(String name) {
    return 'Category for $name';
  }

  @override
  String get shoppingCategoryHint =>
      'Applies to this food for everyone in this Tandoor space, on every list and from now on.';

  @override
  String get shoppingCategoryNone => 'No category';

  @override
  String get shoppingCategoryNew => 'New category…';

  @override
  String get shoppingCategoryNewTitle => 'New category';

  @override
  String shoppingCategoryNewHint(String name) {
    return 'If Tandoor already has a category with this name, $name goes there; otherwise it is created.';
  }

  @override
  String get shoppingCategoryCreate => 'Create';

  @override
  String get shoppingItemsGroupName => 'Shopping items';

  @override
  String get shoppingItemsGroupNameTaken => 'Shopping items (Yumdoor)';

  @override
  String get shoppingItemsGroupDescription =>
      'Things on the shopping list that aren\'t food. Yumdoor doesn\'t show them among ingredients. Please don\'t change this description.';

  @override
  String shoppingDeleted(String name) {
    return '$name deleted';
  }

  @override
  String shoppingDeleteFailed(String name, String reason) {
    return '$name not deleted. $reason';
  }

  @override
  String shoppingRestoreFailed(String name, String reason) {
    return '$name not brought back. $reason';
  }

  @override
  String get cropTitle => 'Crop';

  @override
  String get cropHint => 'Move and zoom the picture until the section fits.';

  @override
  String get cropZoom => 'Zoom';

  @override
  String get cropImage => 'Picture section';

  @override
  String get cropApply => 'Apply';

  @override
  String get profileTitle => 'Profile';

  @override
  String get profileChange => 'Change photo';

  @override
  String get profileRemove => 'Remove photo';

  @override
  String get profileNote =>
      'Everyone in your Tandoor space sees your photo, for example next to your comments.';

  @override
  String get profileGuest =>
      'As a guest of this Tandoor space, you can’t add a photo.';

  @override
  String profileNotSaved(String reason) {
    return 'Not saved. $reason';
  }

  @override
  String get uploadRefused =>
      'The server refused the photo. Uploads may be switched off, or its storage is full.';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get settingsAccount => 'Account';

  @override
  String get settingsName => 'Name';

  @override
  String get settingsUsername => 'Username';

  @override
  String get settingsServer => 'Server';

  @override
  String get settingsTandoorVersion => 'Tandoor version';

  @override
  String get settingsUnavailable => 'unavailable';

  @override
  String get settingsAppearance => 'Appearance';

  @override
  String get settingsTheme => 'Theme';

  @override
  String get settingsThemeLight => 'Light';

  @override
  String get settingsThemeDark => 'Dark';

  @override
  String get settingsSystem => 'System';

  @override
  String get settingsLanguage => 'Language';

  @override
  String get settingsAbout => 'About Yumdoor';

  @override
  String get settingsVersion => 'Version';

  @override
  String get settingsLicense => 'License';

  @override
  String get settingsSource => 'Source code';

  @override
  String get settingsAuthTitle => 'Authentication';

  @override
  String get settingsAuthBody =>
      'Yumdoor only stores an access token, never your password. In the app it sits in the device\'s secure storage. A browser has no secure storage: the token is kept in the page\'s local storage, encrypted, but with the key stored next to it. Because Yumdoor in the browser shares its address with Tandoor, a security hole in Tandoor\'s own interface could read the token, just as it could already act on your behalf. We accept this risk.';

  @override
  String get settingsLanguageGerman => 'Deutsch';

  @override
  String get settingsLanguageEnglish => 'English';

  @override
  String get keywordPickerSearchHint => 'Search for a keyword';

  @override
  String get dietTitle => 'Classify ingredients';

  @override
  String get dietBody =>
      'So the search finds vegan and vegetarian recipes. Applies to everyone in your Tandoor. Suggestions only count once you accept them.';

  @override
  String dietOpenCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count still open',
      zero: 'Everything classified',
    );
    return '$_temp0';
  }

  @override
  String get dietShowOpen => 'Still open';

  @override
  String get dietShowAll => 'All';

  @override
  String dietSuggestion(String diet) {
    return 'Suggestion: $diet';
  }

  @override
  String get dietNoSuggestion => 'No suggestion';

  @override
  String get dietApplyGroup => 'Accept all';

  @override
  String dietGroup(String name, int count) {
    return '$name · $count';
  }

  @override
  String get dietGroupNeither => 'Neither';

  @override
  String dietApplying(int done, int total) {
    return '$done of $total accepted';
  }

  @override
  String get dietFailed => 'This couldn’t be saved.';

  @override
  String get dietSearchLabel => 'Search ingredients';

  @override
  String get dietSearchHint => 'Search ingredient';

  @override
  String get dietNoneOpen => 'All ingredients of your recipes are classified.';

  @override
  String get dietNoneFound => 'No ingredient found';

  @override
  String get dietGuest => 'As a guest you can’t classify ingredients.';

  @override
  String get dietNoFoods => 'Your recipes have no ingredients yet.';

  @override
  String get seasonTitle => 'Season';

  @override
  String get seasonBody =>
      'Recipes with at least one of the month’s keywords or ingredients show up as suggestions. This is just for you, on all your devices.';

  @override
  String get seasonKeywords => 'Keywords';

  @override
  String get seasonFoods => 'Ingredients';

  @override
  String get seasonAddKeyword => 'Keyword';

  @override
  String get seasonAddFood => 'Ingredient';

  @override
  String seasonAddKeywordTo(String month) {
    return 'Add keyword for $month';
  }

  @override
  String seasonAddFoodTo(String month) {
    return 'Add ingredient for $month';
  }

  @override
  String seasonRemove(String name, String month) {
    return 'Remove $name from $month';
  }

  @override
  String seasonCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count entries',
      one: '1 entry',
      zero: 'No entries',
    );
    return '$_temp0';
  }

  @override
  String get seasonReset => 'Reset to suggestion';

  @override
  String seasonResetTitle(String month) {
    return 'Reset $month?';
  }

  @override
  String get seasonResetBody =>
      'What you added goes away, and what you removed comes back.';

  @override
  String get seasonResetCancel => 'Cancel';

  @override
  String get seasonResetConfirm => 'Reset';

  @override
  String seasonSaveFailed(String reason) {
    return 'Not saved: $reason';
  }

  @override
  String get homeSearch => 'Search recipes';

  @override
  String get homeBooks => 'Your books';

  @override
  String get homeBooksAll => 'See all';

  @override
  String get homeBooksEmpty =>
      'No cookbooks yet. Collect your recipes in a book.';

  @override
  String get homeBooksFailed => 'Could not load the books.';

  @override
  String get homeSuggestions => 'Suggestions for you';

  @override
  String seasonalTitle(String month) {
    return 'In season in $month';
  }

  @override
  String get seasonalEmpty => 'None of your recipes is in season right now.';

  @override
  String get seasonalFailed => 'Seasonal recipes could not be loaded.';

  @override
  String get homeSuggestionsMore => 'More';

  @override
  String get homeSuggestionsOffline =>
      'Suggestions need a connection to the server.';

  @override
  String get homeSuggestionsFailed => 'Suggestions could not be loaded.';

  @override
  String get suggestionsOther => 'Other suggestions';

  @override
  String get suggestionsTitle => 'Suggestions';

  @override
  String get suggestionsEmpty => 'There are no suggestions today.';

  @override
  String suggestionActions(String name) {
    return 'Actions for $name';
  }

  @override
  String get suggestionSkipToday => 'Not today';

  @override
  String get suggestionBlock => 'Don\'t suggest again';

  @override
  String suggestionSkipped(String name) {
    return '$name hidden for today.';
  }

  @override
  String suggestionBlocked(String name) {
    return '$name won\'t be suggested again.';
  }

  @override
  String get suggestionHideFailed => 'That couldn\'t be saved right now.';

  @override
  String get suggestionUndo => 'Undo';

  @override
  String get settingsHidden => 'Hidden suggestions';

  @override
  String get settingsHiddenBody =>
      'We won\'t suggest these recipes any more. Only this device remembers it.';

  @override
  String get settingsHiddenEmpty => 'You haven\'t hidden any recipe.';

  @override
  String settingsHiddenShow(String name) {
    return 'Suggest $name again';
  }

  @override
  String settingsHiddenUnnamed(String id) {
    return 'Recipe $id';
  }

  @override
  String get settingsHiddenReset => 'Reset everything';

  @override
  String get settingsHiddenResetTitle => 'Reset suggestions?';

  @override
  String get settingsHiddenResetBody =>
      'Hidden recipes, skipped suggestions and pauses are forgotten.';

  @override
  String get settingsHiddenResetConfirm => 'Reset';

  @override
  String get settingsHiddenResetCancel => 'Cancel';

  @override
  String reasonHighlyRated(String rating) {
    return '$rating ★';
  }

  @override
  String reasonNotCookedDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days since last cooked',
      one: '1 day since last cooked',
    );
    return '$_temp0';
  }

  @override
  String reasonNotCookedWeeks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count weeks since last cooked',
      one: '1 week since last cooked',
    );
    return '$_temp0';
  }

  @override
  String reasonNotCookedMonths(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count months since last cooked',
      one: '1 month since last cooked',
    );
    return '$_temp0';
  }

  @override
  String reasonInSeason(String month) {
    return 'Fits $month';
  }

  @override
  String reasonCookedByDays(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days ago',
      one: 'yesterday',
      zero: 'today',
    );
    return '$name cooked this $_temp0';
  }

  @override
  String reasonCookedByWeeks(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count weeks ago',
      one: 'last week',
    );
    return '$name cooked this $_temp0';
  }

  @override
  String reasonSimilarTo(String recipe) {
    return 'Because you liked “$recipe”';
  }

  @override
  String get reasonNeverCooked => 'Never cooked yet';

  @override
  String reasonNewlyAdded(String date) {
    return 'New since $date';
  }

  @override
  String get homeActivity => 'What others are cooking';

  @override
  String get homeActivitySubtitle => 'everyone on this server';

  @override
  String get homeActivityEmpty => 'Nobody else has cooked lately.';

  @override
  String get homeActivityOffline =>
      'What others are cooking needs a connection to the server.';

  @override
  String get homeActivityFailed => 'This could not be loaded.';

  @override
  String homeActivityCooked(String name, String recipe) {
    return '$name cooked $recipe';
  }

  @override
  String get homeActivityUnknownUser => 'Someone';

  @override
  String get homeActivityJustNow => 'just now';

  @override
  String homeActivityMinutesAgo(int count) {
    return '$count min ago';
  }

  @override
  String homeActivityHoursAgo(int count) {
    return '$count h ago';
  }

  @override
  String homeActivityDaysAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days ago',
      one: 'yesterday',
    );
    return '$_temp0';
  }

  @override
  String homeActivityWeeksAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count weeks ago',
      one: '1 week ago',
    );
    return '$_temp0';
  }

  @override
  String homeActivityMonthsAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count months ago',
      one: '1 month ago',
    );
    return '$_temp0';
  }

  @override
  String get recipeBookAdd => 'Add to book';

  @override
  String recipeInBooks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'In $count books',
      one: 'In 1 book',
    );
    return '$_temp0';
  }

  @override
  String get recipeBooksTitle => 'In books';

  @override
  String recipeBooksOwner(String name) {
    return 'by $name';
  }

  @override
  String get bookSheetTitle => 'Add to book';

  @override
  String get bookSheetEmpty =>
      'You have no books yet. Create one with \"New book\".';

  @override
  String get bookSheetNew => 'New book';

  @override
  String get bookSheetNameLabel => 'Book name';

  @override
  String get bookSheetCreate => 'Create and add';

  @override
  String bookSheetOwnerOnly(String name) {
    return 'Only $name can change the recipes in this book.';
  }

  @override
  String bookSheetCreated(String book) {
    return 'Created \"$book\" and added the recipe';
  }

  @override
  String bookChangeFailed(String reason) {
    return 'Couldn\'t change the book: $reason';
  }

  @override
  String bookRecipeMenu(String name) {
    return 'Menu for $name';
  }

  @override
  String get bookRemoveRecipe => 'Remove from book';

  @override
  String get bookRecipeNotStored => 'Not stored offline';

  @override
  String get bookRecipeNotStoredHint =>
      'This recipe isn\'t stored offline. You can open it once you\'re connected again.';

  @override
  String get bookRemoveDynamicOnly =>
      'Only in the book through its saved search, can\'t be removed';

  @override
  String bookRemoveOwnerOnly(String name) {
    return 'Only $name can remove recipes from this book';
  }

  @override
  String bookRemoveAddedByOwner(String name) {
    return 'Only $name can remove this recipe';
  }

  @override
  String bookRecipeRemoved(String recipe) {
    return 'Removed \"$recipe\" from the book';
  }

  @override
  String get bookUndo => 'Undo';

  @override
  String get bookEditorNewTitle => 'New book';

  @override
  String get bookEditorEditTitle => 'Edit book';

  @override
  String get bookEditorNameRequired => 'Give the book a name.';

  @override
  String get bookEditorDescriptionLabel => 'Description (optional)';

  @override
  String get bookEditorSharedTitle => 'Share with';

  @override
  String bookEditorSharedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count people',
      one: '1 person',
      zero: 'No one',
    );
    return '$_temp0';
  }

  @override
  String get bookEditorSharedHelp =>
      'Selected people can view the book. They can only add recipes if you allow it in the book.';

  @override
  String get bookEditorSharedEmpty =>
      'There is nobody else here to share with.';

  @override
  String get bookEditorOpenTitle => 'Others can add recipes';

  @override
  String get bookEditorOpenHelp =>
      'Everyone who sees the book can then add recipes and remove them again. In Tandoor itself, these recipes get a keyword.';

  @override
  String get bookEditorOpenNotDynamic =>
      'Doesn\'t work together with a saved search.';

  @override
  String get bookEditorDynamicTitle => 'Dynamic';

  @override
  String get bookEditorDynamicHelp =>
      'With a saved search the book also holds every recipe the search finds.';

  @override
  String get bookEditorDynamicNone => 'No search';

  @override
  String get bookEditorNoSearch => 'No saved search';

  @override
  String get bookEditorNoSearches => 'You have no saved searches yet.';

  @override
  String get bookEditorDiscardBody =>
      'Your changes to this book aren\'t saved yet.';

  @override
  String bookEditorFailed(String reason) {
    return 'Couldn\'t save the book: $reason';
  }

  @override
  String bookEditorCreated(String name) {
    return 'Created \"$name\"';
  }

  @override
  String bookEditorSaved(String name) {
    return 'Saved \"$name\"';
  }

  @override
  String get bookEdit => 'Edit';

  @override
  String get bookDelete => 'Delete book';

  @override
  String get bookDeleteTitle => 'Delete book?';

  @override
  String bookDeleteBody(String name) {
    return '\"$name\" is deleted, also for everyone it is shared with. The recipes themselves and the saved search stay.';
  }

  @override
  String get bookDeleteKeep => 'Keep';

  @override
  String get bookDeleteConfirm => 'Delete book';

  @override
  String bookDeleted(String name) {
    return 'Deleted \"$name\"';
  }

  @override
  String bookDeleteFailed(String reason) {
    return 'Couldn\'t delete the book: $reason';
  }

  @override
  String get feedTitle => 'Newsfeed';

  @override
  String get feedShowAll => 'Show all';

  @override
  String get feedEmpty => 'Nothing has been cooked on this server yet.';

  @override
  String get feedYou => 'You';

  @override
  String feedCookedOwn(String recipe) {
    return 'You cooked $recipe';
  }

  @override
  String get feedCommentMore => 'More';

  @override
  String get feedCommentLess => 'Less';

  @override
  String get feedLoadMoreFailed => 'More entries could not be loaded.';

  @override
  String get cookHistoryTitle => 'Cooked';

  @override
  String cookHistoryCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Cooked $count times',
      one: 'Cooked once',
    );
    return '$_temp0';
  }

  @override
  String cookHistoryCountAverage(int count, String average) {
    return 'Cooked $count× · Ø $average';
  }

  @override
  String get recipeCookedAgain => 'Cooked again';

  @override
  String get cookLogAgainTitle => 'Already logged today';

  @override
  String get cookLogAgainBody => 'Add it once more?';

  @override
  String get cookLogAgainConfirm => 'Add';

  @override
  String get cookLogUndo => 'Undo';

  @override
  String get cookLogUndone => 'Entry removed again';

  @override
  String get recipeShowCookHistory => 'Go to “Cooked”';

  @override
  String get cookHistoryNone => 'Never cooked';

  @override
  String get cookHistoryOffline =>
      'The cook history needs a connection to the server.';

  @override
  String get cookHistoryFailed => 'The cook history could not be loaded.';

  @override
  String get cookLogEditTitle => 'Edit entry';

  @override
  String get cookLogCancel => 'Cancel';

  @override
  String get cookLogEditSaved => 'Changes saved';

  @override
  String get cookLogServings => 'Servings';

  @override
  String get cookLogServingsLess => 'One serving less';

  @override
  String get cookLogServingsMore => 'One serving more';

  @override
  String get cookLogDate => 'Cooked on';

  @override
  String get cookLogEditGone => 'This entry no longer exists.';

  @override
  String get cookLogEditForbidden => 'You can only edit your own entries.';

  @override
  String get cookLogMenu => 'Entry options';

  @override
  String get cookLogMenuEdit => 'Edit';

  @override
  String get cookLogMenuDelete => 'Delete';

  @override
  String get cookLogDeleteTitle => 'Delete entry?';

  @override
  String get cookLogDeleteBody =>
      'The entry disappears for everyone in this Tandoor space.';

  @override
  String get cookLogDeleteKeep => 'Keep';

  @override
  String get cookLogDeleteConfirm => 'Delete';

  @override
  String get cookLogDeleted => 'Entry deleted';

  @override
  String cookLogDeleteFailed(String reason) {
    return 'Not deleted. $reason';
  }
}
