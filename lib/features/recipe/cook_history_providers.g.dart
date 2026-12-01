// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'cook_history_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The cook history of a recipe. Reloads when the server can be reached
/// again after being offline; after logging a new entry it is invalidated.

@ProviderFor(recipeCookHistory)
final recipeCookHistoryProvider = RecipeCookHistoryFamily._();

/// The cook history of a recipe. Reloads when the server can be reached
/// again after being offline; after logging a new entry it is invalidated.

final class RecipeCookHistoryProvider
    extends
        $FunctionalProvider<
          AsyncValue<CookHistory>,
          CookHistory,
          FutureOr<CookHistory>
        >
    with $FutureModifier<CookHistory>, $FutureProvider<CookHistory> {
  /// The cook history of a recipe. Reloads when the server can be reached
  /// again after being offline; after logging a new entry it is invalidated.
  RecipeCookHistoryProvider._({
    required RecipeCookHistoryFamily super.from,
    required int super.argument,
  }) : super(
         retry: _noRetry,
         name: r'recipeCookHistoryProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$recipeCookHistoryHash();

  @override
  String toString() {
    return r'recipeCookHistoryProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<CookHistory> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<CookHistory> create(Ref ref) {
    final argument = this.argument as int;
    return recipeCookHistory(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is RecipeCookHistoryProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$recipeCookHistoryHash() => r'b98b65bbf639244ed66b93396e1cc1302f221d7c';

/// The cook history of a recipe. Reloads when the server can be reached
/// again after being offline; after logging a new entry it is invalidated.

final class RecipeCookHistoryFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<CookHistory>, int> {
  RecipeCookHistoryFamily._()
    : super(
        retry: _noRetry,
        name: r'recipeCookHistoryProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// The cook history of a recipe. Reloads when the server can be reached
  /// again after being offline; after logging a new entry it is invalidated.

  RecipeCookHistoryProvider call(int recipeId) =>
      RecipeCookHistoryProvider._(argument: recipeId, from: this);

  @override
  String toString() => r'recipeCookHistoryProvider';
}
