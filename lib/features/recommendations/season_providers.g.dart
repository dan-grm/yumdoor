// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'season_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(seasonResolver)
final seasonResolverProvider = SeasonResolverProvider._();

final class SeasonResolverProvider
    extends $FunctionalProvider<SeasonResolver, SeasonResolver, SeasonResolver>
    with $Provider<SeasonResolver> {
  SeasonResolverProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'seasonResolverProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$seasonResolverHash();

  @$internal
  @override
  $ProviderElement<SeasonResolver> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  SeasonResolver create(Ref ref) {
    return seasonResolver(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SeasonResolver value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SeasonResolver>(value),
    );
  }
}

String _$seasonResolverHash() => r'ac02bbaefc97ed568241cfb91aad60363611461b';

/// What is in season in [month] (1 to 12) for the current user. While the
/// server can't be reached, what it last was on this device.

@ProviderFor(seasonMonth)
final seasonMonthProvider = SeasonMonthFamily._();

/// What is in season in [month] (1 to 12) for the current user. While the
/// server can't be reached, what it last was on this device.

final class SeasonMonthProvider
    extends
        $FunctionalProvider<
          AsyncValue<SeasonMonth>,
          SeasonMonth,
          FutureOr<SeasonMonth>
        >
    with $FutureModifier<SeasonMonth>, $FutureProvider<SeasonMonth> {
  /// What is in season in [month] (1 to 12) for the current user. While the
  /// server can't be reached, what it last was on this device.
  SeasonMonthProvider._({
    required SeasonMonthFamily super.from,
    required int super.argument,
  }) : super(
         retry: _noRetry,
         name: r'seasonMonthProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$seasonMonthHash();

  @override
  String toString() {
    return r'seasonMonthProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<SeasonMonth> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<SeasonMonth> create(Ref ref) {
    final argument = this.argument as int;
    return seasonMonth(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is SeasonMonthProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$seasonMonthHash() => r'1b408bb9bf77f47ff3007bae342a187efc20efdc';

/// What is in season in [month] (1 to 12) for the current user. While the
/// server can't be reached, what it last was on this device.

final class SeasonMonthFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<SeasonMonth>, int> {
  SeasonMonthFamily._()
    : super(
        retry: _noRetry,
        name: r'seasonMonthProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// What is in season in [month] (1 to 12) for the current user. While the
  /// server can't be reached, what it last was on this device.

  SeasonMonthProvider call(int month) =>
      SeasonMonthProvider._(argument: month, from: this);

  @override
  String toString() => r'seasonMonthProvider';
}
