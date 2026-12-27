// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'barrier_observer.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(barrierObserver)
final barrierObserverProvider = BarrierObserverProvider._();

final class BarrierObserverProvider
    extends
        $FunctionalProvider<BarrierObserver, BarrierObserver, BarrierObserver>
    with $Provider<BarrierObserver> {
  BarrierObserverProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'barrierObserverProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$barrierObserverHash();

  @$internal
  @override
  $ProviderElement<BarrierObserver> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  BarrierObserver create(Ref ref) {
    return barrierObserver(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(BarrierObserver value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<BarrierObserver>(value),
    );
  }
}

String _$barrierObserverHash() => r'82478851eec2803907599104f1de92858929f5df';
