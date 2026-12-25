// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'season_settings.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The current user's seasons, kept on the server ([SeasonRepository]). This
/// device holds a copy per account for when it can't be reached. Like the
/// recommendation memory the copy survives logout.

@ProviderFor(SeasonSettingsController)
final seasonSettingsControllerProvider = SeasonSettingsControllerProvider._();

/// The current user's seasons, kept on the server ([SeasonRepository]). This
/// device holds a copy per account for when it can't be reached. Like the
/// recommendation memory the copy survives logout.
final class SeasonSettingsControllerProvider
    extends $AsyncNotifierProvider<SeasonSettingsController, SeasonSettings> {
  /// The current user's seasons, kept on the server ([SeasonRepository]). This
  /// device holds a copy per account for when it can't be reached. Like the
  /// recommendation memory the copy survives logout.
  SeasonSettingsControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: _noRetry,
        name: r'seasonSettingsControllerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$seasonSettingsControllerHash();

  @$internal
  @override
  SeasonSettingsController create() => SeasonSettingsController();
}

String _$seasonSettingsControllerHash() =>
    r'df5f764dea8f876ed2e30aa973c38e639f7b7db1';

/// The current user's seasons, kept on the server ([SeasonRepository]). This
/// device holds a copy per account for when it can't be reached. Like the
/// recommendation memory the copy survives logout.

abstract class _$SeasonSettingsController
    extends $AsyncNotifier<SeasonSettings> {
  FutureOr<SeasonSettings> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<SeasonSettings>, SeasonSettings>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<SeasonSettings>, SeasonSettings>,
              AsyncValue<SeasonSettings>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
