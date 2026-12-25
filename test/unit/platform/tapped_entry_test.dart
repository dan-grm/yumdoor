import 'package:flutter_test/flutter_test.dart';
import 'package:yumdoor/platform/browser_history/tapped_entry.dart';

/// A tab's history, with Safari's rule for entries added without a tap.
class _Tab {
  _Tab() {
    load();
    // The engine's start.
    entry
      ..replace({'origin': true, 'state': null}, 'origin', '/')
      ..push(app, 'flutter', '/');
  }

  /// Loads the page, on the current entry.
  void load() {
    entry = TappedEntry(
      push: (state, _, url) {
        entries.removeRange(current + 1, entries.length);
        entries.add((state: state, url: url, tapped: active ?? false));
        current++;
      },
      replace: (state, _, url) => entries[current] = (
        state: state,
        url: url,
        tapped: entries[current].tapped,
      ),
      tapped: () => active,
    )..started(entries[current].state, url);
  }

  static const app = {'flutter': true};

  late TappedEntry entry;
  bool? active = false;
  final entries = <({Object? state, String url, bool tapped})>[
    (state: null, url: 'https://example.test/', tapped: true),
    (state: null, url: '/', tapped: true),
  ];
  int current = 1;

  /// How often the engine closed a screen.
  var pops = 0;

  void tap() {
    active = true;
    entry.tapped();
    active = false;
  }

  /// The back button: skips entries added without a tap, and the one they
  /// were added to (`WebBackForwardList`).
  void back() {
    var to = current - 1;
    if (!entries[current].tapped) {
      while (to > 0 && !entries[to].tapped) {
        to--;
      }
      to--;
    }
    _go(to);
  }

  void leave() => _go(current - entry.leaveBy);

  void _go(int to) {
    current = to;
    final state = entries[to].state;
    entry.arrived(state);
    if (state is Map && state['origin'] == true) {
      entry.push(app, 'flutter', '/');
      pops++;
    }
  }

  String get url => entries[current].url;
}

void main() {
  late _Tab tab;
  setUp(() => tab = _Tab());

  test('without a tap, back leaves the app, as Safari does', () {
    tab.back();
    expect(tab.url, 'https://example.test/');
  });

  test('after a tap, back stays in the app, again and again', () {
    for (var i = 1; i <= 3; i++) {
      tab
        ..tap()
        // One entry is enough.
        ..tap()
        ..back();
      expect(tab.pops, i);
      expect(tab.url, '/');
      expect(tab.entries, hasLength(3 + i));
    }
  });

  test('leaving goes to the page before the app', () {
    tab
      ..tap()
      ..back()
      ..leave();
    expect(tab.url, 'https://example.test/');
  });

  test('after going back to an older entry, leaving still does', () {
    tab
      ..tap()
      ..back()
      ..tap()
      ..back()
      .._go(tab.current - 2)
      ..leave();
    expect(tab.url, 'https://example.test/');
  });

  test('after a reload, back stays in the app and leaving works', () {
    tab
      ..tap()
      ..back()
      ..load()
      ..tap()
      ..back();
    expect(tab.pops, 2);
    tab.leave();
    expect(tab.url, 'https://example.test/');
  });

  test('forward to the app as it was, then back and leaving work', () {
    tab
      ..tap()
      ..back()
      ..leave()
      // Forward leads to the app's first entry.
      ..current = 1;
    tab
      ..entry.started(tab.entries[1].state, '/', shownAgain: true)
      ..tap()
      ..back();
    expect(tab.pops, 2);
    tab.leave();
    expect(tab.url, 'https://example.test/');
  });

  test('the new entry keeps the location', () {
    tab.entry.replace(_Tab.app, 'flutter', '/books');
    tab.tap();
    expect(tab.url, '/books');
  });

  test('entries added while tapping are left alone', () {
    tab
      ..tap()
      ..active = true;
    tab.back();
    tab.tap();
    expect(tab.entries, hasLength(4));
  });

  test('a browser that can\'t tell about taps gets the entry, too', () {
    tab.active = null;
    tab.entry.tapped();
    expect(tab.entry.leaveBy, 3);
  });
}
