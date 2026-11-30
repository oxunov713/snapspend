// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'insights_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The AI summary for a month. The server caches it and only asks Gemini again
/// when that month's expenses change, so opening the screen is cheap.

@ProviderFor(Insights)
final insightsProvider = InsightsFamily._();

/// The AI summary for a month. The server caches it and only asks Gemini again
/// when that month's expenses change, so opening the screen is cheap.
final class InsightsProvider extends $AsyncNotifierProvider<Insights, Insight> {
  /// The AI summary for a month. The server caches it and only asks Gemini again
  /// when that month's expenses change, so opening the screen is cheap.
  InsightsProvider._({
    required InsightsFamily super.from,
    required Month super.argument,
  }) : super(
         retry: null,
         name: r'insightsProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$insightsHash();

  @override
  String toString() {
    return r'insightsProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  Insights create() => Insights();

  @override
  bool operator ==(Object other) {
    return other is InsightsProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$insightsHash() => r'37843d6943ef6bbe37842b700a1bf5249940ce66';

/// The AI summary for a month. The server caches it and only asks Gemini again
/// when that month's expenses change, so opening the screen is cheap.

final class InsightsFamily extends $Family
    with
        $ClassFamilyOverride<
          Insights,
          AsyncValue<Insight>,
          Insight,
          FutureOr<Insight>,
          Month
        > {
  InsightsFamily._()
    : super(
        retry: null,
        name: r'insightsProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// The AI summary for a month. The server caches it and only asks Gemini again
  /// when that month's expenses change, so opening the screen is cheap.

  InsightsProvider call(Month month) =>
      InsightsProvider._(argument: month, from: this);

  @override
  String toString() => r'insightsProvider';
}

/// The AI summary for a month. The server caches it and only asks Gemini again
/// when that month's expenses change, so opening the screen is cheap.

abstract class _$Insights extends $AsyncNotifier<Insight> {
  late final _$args = ref.$arg as Month;
  Month get month => _$args;

  FutureOr<Insight> build(Month month);
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<Insight>, Insight>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<Insight>, Insight>,
              AsyncValue<Insight>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, () => build(_$args));
  }
}
