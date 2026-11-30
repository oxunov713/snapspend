// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'expenses_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Every expense on the phone, updating whenever Hive changes.

@ProviderFor(allExpenses)
final allExpensesProvider = AllExpensesProvider._();

/// Every expense on the phone, updating whenever Hive changes.

final class AllExpensesProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<Expense>>,
          List<Expense>,
          Stream<List<Expense>>
        >
    with $FutureModifier<List<Expense>>, $StreamProvider<List<Expense>> {
  /// Every expense on the phone, updating whenever Hive changes.
  AllExpensesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'allExpensesProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$allExpensesHash();

  @$internal
  @override
  $StreamProviderElement<List<Expense>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<Expense>> create(Ref ref) {
    return allExpenses(ref);
  }
}

String _$allExpensesHash() => r'2fad94a57a8b0cce01b1308989652616e7c5dfae';

/// Expenses of one month, newest first.

@ProviderFor(monthExpenses)
final monthExpensesProvider = MonthExpensesFamily._();

/// Expenses of one month, newest first.

final class MonthExpensesProvider
    extends $FunctionalProvider<List<Expense>, List<Expense>, List<Expense>>
    with $Provider<List<Expense>> {
  /// Expenses of one month, newest first.
  MonthExpensesProvider._({
    required MonthExpensesFamily super.from,
    required Month super.argument,
  }) : super(
         retry: null,
         name: r'monthExpensesProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$monthExpensesHash();

  @override
  String toString() {
    return r'monthExpensesProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $ProviderElement<List<Expense>> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  List<Expense> create(Ref ref) {
    final argument = this.argument as Month;
    return monthExpenses(ref, argument);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(List<Expense> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<List<Expense>>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is MonthExpensesProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$monthExpensesHash() => r'70d8622960d55327f6d7614388d07771d790a29a';

/// Expenses of one month, newest first.

final class MonthExpensesFamily extends $Family
    with $FunctionalFamilyOverride<List<Expense>, Month> {
  MonthExpensesFamily._()
    : super(
        retry: null,
        name: r'monthExpensesProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Expenses of one month, newest first.

  MonthExpensesProvider call(Month month) =>
      MonthExpensesProvider._(argument: month, from: this);

  @override
  String toString() => r'monthExpensesProvider';
}

@ProviderFor(monthStats)
final monthStatsProvider = MonthStatsFamily._();

final class MonthStatsProvider
    extends $FunctionalProvider<MonthStats, MonthStats, MonthStats>
    with $Provider<MonthStats> {
  MonthStatsProvider._({
    required MonthStatsFamily super.from,
    required Month super.argument,
  }) : super(
         retry: null,
         name: r'monthStatsProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$monthStatsHash();

  @override
  String toString() {
    return r'monthStatsProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $ProviderElement<MonthStats> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  MonthStats create(Ref ref) {
    final argument = this.argument as Month;
    return monthStats(ref, argument);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(MonthStats value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<MonthStats>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is MonthStatsProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$monthStatsHash() => r'4528b699cbf77630ef61808a94e29c5e3717d57e';

final class MonthStatsFamily extends $Family
    with $FunctionalFamilyOverride<MonthStats, Month> {
  MonthStatsFamily._()
    : super(
        retry: null,
        name: r'monthStatsProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  MonthStatsProvider call(Month month) =>
      MonthStatsProvider._(argument: month, from: this);

  @override
  String toString() => r'monthStatsProvider';
}

/// Totals per week of the month (1–7, 8–14, 15–21, 22–end) in the main currency.

@ProviderFor(weeklyTotals)
final weeklyTotalsProvider = WeeklyTotalsFamily._();

/// Totals per week of the month (1–7, 8–14, 15–21, 22–end) in the main currency.

final class WeeklyTotalsProvider
    extends $FunctionalProvider<List<int>, List<int>, List<int>>
    with $Provider<List<int>> {
  /// Totals per week of the month (1–7, 8–14, 15–21, 22–end) in the main currency.
  WeeklyTotalsProvider._({
    required WeeklyTotalsFamily super.from,
    required Month super.argument,
  }) : super(
         retry: null,
         name: r'weeklyTotalsProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$weeklyTotalsHash();

  @override
  String toString() {
    return r'weeklyTotalsProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $ProviderElement<List<int>> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  List<int> create(Ref ref) {
    final argument = this.argument as Month;
    return weeklyTotals(ref, argument);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(List<int> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<List<int>>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is WeeklyTotalsProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$weeklyTotalsHash() => r'31f28812c297783bd9c6a55da63ee1569467c4ba';

/// Totals per week of the month (1–7, 8–14, 15–21, 22–end) in the main currency.

final class WeeklyTotalsFamily extends $Family
    with $FunctionalFamilyOverride<List<int>, Month> {
  WeeklyTotalsFamily._()
    : super(
        retry: null,
        name: r'weeklyTotalsProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Totals per week of the month (1–7, 8–14, 15–21, 22–end) in the main currency.

  WeeklyTotalsProvider call(Month month) =>
      WeeklyTotalsProvider._(argument: month, from: this);

  @override
  String toString() => r'weeklyTotalsProvider';
}

/// The month the Home and Insights tabs show.

@ProviderFor(SelectedMonth)
final selectedMonthProvider = SelectedMonthProvider._();

/// The month the Home and Insights tabs show.
final class SelectedMonthProvider
    extends $NotifierProvider<SelectedMonth, Month> {
  /// The month the Home and Insights tabs show.
  SelectedMonthProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'selectedMonthProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$selectedMonthHash();

  @$internal
  @override
  SelectedMonth create() => SelectedMonth();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Month value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Month>(value),
    );
  }
}

String _$selectedMonthHash() => r'1ce43b09f0b1a3be18d8937a3e4a5d790157609e';

/// The month the Home and Insights tabs show.

abstract class _$SelectedMonth extends $Notifier<Month> {
  Month build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<Month, Month>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<Month, Month>,
              Month,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

@ProviderFor(online)
final onlineProvider = OnlineProvider._();

final class OnlineProvider
    extends $FunctionalProvider<AsyncValue<bool>, bool, Stream<bool>>
    with $FutureModifier<bool>, $StreamProvider<bool> {
  OnlineProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'onlineProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$onlineHash();

  @$internal
  @override
  $StreamProviderElement<bool> $createElement($ProviderPointer pointer) =>
      $StreamProviderElement(pointer);

  @override
  Stream<bool> create(Ref ref) {
    return online(ref);
  }
}

String _$onlineHash() => r'26a85478f84963677e8d62e36868482f961914bd';

@ProviderFor(pendingCount)
final pendingCountProvider = PendingCountProvider._();

final class PendingCountProvider extends $FunctionalProvider<int, int, int>
    with $Provider<int> {
  PendingCountProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'pendingCountProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$pendingCountHash();

  @$internal
  @override
  $ProviderElement<int> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  int create(Ref ref) {
    return pendingCount(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(int value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<int>(value),
    );
  }
}

String _$pendingCountHash() => r'354a723b6ae54b4d350e0743a49d8449c053c29c';

/// Runs a sync when the app starts, when the internet comes back and when the
/// user switches month. State is true while a sync is running.

@ProviderFor(SyncController)
final syncControllerProvider = SyncControllerProvider._();

/// Runs a sync when the app starts, when the internet comes back and when the
/// user switches month. State is true while a sync is running.
final class SyncControllerProvider
    extends $NotifierProvider<SyncController, bool> {
  /// Runs a sync when the app starts, when the internet comes back and when the
  /// user switches month. State is true while a sync is running.
  SyncControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'syncControllerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$syncControllerHash();

  @$internal
  @override
  SyncController create() => SyncController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$syncControllerHash() => r'8d672aad61d3ee3df802daaad102b1be584af4a3';

/// Runs a sync when the app starts, when the internet comes back and when the
/// user switches month. State is true while a sync is running.

abstract class _$SyncController extends $Notifier<bool> {
  bool build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<bool, bool>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<bool, bool>,
              bool,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
