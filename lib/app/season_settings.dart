import 'dart:convert';

import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../core/failures.dart';
import '../domain/models/season_settings.dart';
import '../domain/repositories/season_repository.dart';
import '../platform/local_store/local_store.dart';
import 'offline.dart';
import 'platform_providers.dart';
import 'repository_providers.dart';
import 'session.dart';

part 'season_settings.g.dart';

/// The current user's seasons, kept on the server ([SeasonRepository]). This
/// device holds a copy per account for when it can't be reached. Like the
/// recommendation memory the copy survives logout.
@Riverpod(keepAlive: true, retry: _noRetry)
class SeasonSettingsController extends _$SeasonSettingsController {
  late SeasonRepository _repository;
  late LocalStore _store;
  var _account = '';

  /// As last read from or saved to the server.
  var _saved = const SeasonSettings();

  /// Whether [_saved] is only this device's copy.
  var _stale = false;

  /// Changes are saved one after another.
  Future<void> _queue = Future.value();
  var _pending = 0;

  /// Where this device keeps what is in season in [month] for the account.
  /// Known once the settings are loaded.
  String monthKey(int month) => 'season-month.$_account.$month';

  String get _copyKey => 'season.$_account';

  /// Where earlier versions kept the keywords, on the device only.
  String get _deviceKey => 'seasonal-keywords.$_account';

  @override
  Future<SeasonSettings> build() async {
    ref.listen(isOfflineProvider, (was, offline) {
      if (was == true && !offline && (_stale || state.hasError)) {
        ref.invalidateSelf();
      }
    });
    _repository = ref.watch(seasonRepositoryProvider);
    _store = ref.watch(localStoreProvider);
    final users = ref.watch(userRepositoryProvider);
    final session = await ref.watch(sessionControllerProvider.future);
    if (session == null) throw StateError('Not logged in');
    final userId = await users.currentUserId();
    final server = Uri.encodeComponent(session.serverUrl.toString());
    _account = '$server.$userId';
    try {
      _keep(await _load());
    } on Failure {
      _saved = _withDeviceKeywords(_copy());
      _stale = true;
      return _saved;
    }
    if (_store.read(_deviceKey) != null) {
      try {
        await _repository.save(_saved);
        _store.delete(_deviceKey);
      } on Failure {
        // They stay on the device and are moved another time.
      }
    }
    return _saved;
  }

  /// Changes the settings with [edit], shown at once. Reads them from the
  /// server first, so a change made on another device stays. Throws a
  /// [Failure] and takes the change back if it can't be saved.
  Future<void> change(SeasonSettings Function(SeasonSettings) edit) async {
    final shown = await future;
    if (!ref.mounted) return;
    state = AsyncData(edit(state.value ?? shown));
    _pending++;
    final saving = _queue.then((_) => _save(edit));
    _queue = saving.then((_) {}, onError: (Object _) {});
    await saving;
  }

  Future<void> _save(SeasonSettings Function(SeasonSettings) edit) async {
    try {
      final settings = edit(await _load());
      await _repository.save(settings);
      _store.delete(_deviceKey);
      _keep(settings);
    } finally {
      _pending--;
      if (_pending == 0 && ref.mounted) state = AsyncData(_saved);
    }
  }

  Future<SeasonSettings> _load() async =>
      _withDeviceKeywords(await _repository.load() ?? const SeasonSettings());

  SeasonSettings _withDeviceKeywords(SeasonSettings settings) =>
      switch (_store.read(_deviceKey)) {
        final json? => settings.withDeviceKeywords(json),
        null => settings,
      };

  void _keep(SeasonSettings settings) {
    _saved = settings;
    _stale = false;
    _store.write(_copyKey, jsonEncode(settings.toJson()));
  }

  SeasonSettings _copy() {
    try {
      final json = jsonDecode(_store.read(_copyKey) ?? '{}');
      if (json is Map<String, Object?>) return SeasonSettings.fromJson(json);
    } on FormatException {
      // Not ours; as if there were none.
    }
    return const SeasonSettings();
  }
}

Duration? _noRetry(int retryCount, Object error) => null;
