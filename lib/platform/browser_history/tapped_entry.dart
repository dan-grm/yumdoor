/// Keeps the app's history entry one that the user's tap created, for Safari.
///
/// The engine has two entries: an "origin" entry and the app's entry above
/// it, and hears of the browser's back when it lands on the origin entry. It
/// adds the app's entry on its own, at the start and again after each back.
/// Safari doesn't count entries a page adds without a tap: back and the swipe
/// from the edge skip them (WebKit bug 248303). In a tab with a page before
/// the app, back then left the app instead of closing a screen, and if that
/// page was the app itself, it started again with its loading screen (#240).
///
/// So on the first tap after such an entry, it becomes another origin entry
/// and the app's entry is added above it again, now by a tap. That is one
/// more entry for each back; [leaveBy] counts them. The count is kept in the
/// entries themselves, so it survives a reload. Safari keeps the last 100
/// entries; after that many backs the page before the app is no longer there
/// to go to.
class TappedEntry {
  TappedEntry({
    required this._push,
    required this._replace,
    required this._tapped,
  });

  final void Function(Object? state, String title, String url) _push;
  final void Function(Object? state, String title, String url) _replace;

  /// Whether the browser counts what happens now as done by the user; `null`
  /// if it can't tell.
  final bool? Function() _tapped;

  static const _depthKey = 'yumdoorDepth';

  /// How many origin entries of this kind are below the app's entry, besides
  /// the engine's first.
  var _depth = 0;

  /// The app's entry, if it was added without a tap.
  ({String title, String url})? _untapped;

  /// How far back the page before the app is.
  int get leaveBy => _depth + 2;

  /// The page was loaded on an entry with [state], or shown again as it was
  /// ([shownAgain]).
  void started(Object? state, String url, {bool shownAgain = false}) {
    if (_isApp(state)) {
      // From an earlier load; how it was added is not known.
      _depth = _depthOf(state);
      _untapped = (title: 'flutter', url: url);
    } else if (shownAgain && _isOrigin(state)) {
      // Forward to the app leads to its first entry, and the engine doesn't
      // hear of it.
      _depth = _depthOf(state);
      push(const {'flutter': true}, 'flutter', url);
    }
  }

  /// The engine adds an entry.
  void push(Object? state, String title, String url) {
    _push(_withDepth(state), title, url);
    _untapped = _isApp(state) && _tapped() != true
        ? (title: title, url: url)
        : null;
  }

  /// The engine replaces the current entry, as for a new location.
  void replace(Object? state, String title, String url) {
    _replace(_withDepth(state), title, url);
    if (_untapped != null && _isApp(state)) {
      _untapped = (title: title, url: url);
    }
  }

  /// The browser went to the entry with [state]; call it before the engine
  /// hears of it.
  void arrived(Object? state) {
    if (_isOrigin(state)) _depth = _depthOf(state);
  }

  /// The user tapped or pressed a key.
  void tapped() {
    final entry = _untapped;
    if (entry == null || _tapped() == false) return;
    _untapped = null;
    _depth++;
    _replace(
      {'origin': true, 'state': null, _depthKey: _depth},
      'origin',
      entry.url,
    );
    _push(_withDepth(const {'flutter': true}), entry.title, entry.url);
  }

  Object? _withDepth(Object? state) =>
      state is Map && _isApp(state) ? {...state, _depthKey: _depth} : state;

  static bool _isApp(Object? state) => state is Map && state['flutter'] == true;

  static bool _isOrigin(Object? state) =>
      state is Map && state['origin'] == true;

  static int _depthOf(Object? state) =>
      switch (state is Map ? state[_depthKey] : null) {
        final num depth => depth.toInt(),
        _ => 0,
      };
}
