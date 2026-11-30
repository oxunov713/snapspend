import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../auth/auth_controller.dart';
import '../categories/categories_repository.dart';
import 'expense.dart';
import 'expenses_repository.dart';

part 'expenses_providers.g.dart';

/// Every expense on the phone, updating whenever Hive changes.
@Riverpod(keepAlive: true)
Stream<List<Expense>> allExpenses(Ref ref) async* {
  final repo = ref.watch(expensesRepositoryProvider);
  yield repo.all();
  await for (final _ in repo.changes()) {
    yield repo.all();
  }
}

/// Expenses of one month, newest first.
@riverpod
List<Expense> monthExpenses(Ref ref, Month month) {
  final all = ref.watch(allExpensesProvider).value ?? const <Expense>[];
  return all.where((e) => month.contains(e.spentAt)).toList()..sort((a, b) => b.spentAt.compareTo(a.spentAt));
}

class CategoryTotal {
  const CategoryTotal(this.categoryId, this.totalMinor, this.count);

  final String? categoryId;
  final int totalMinor;
  final int count;
}

class MonthStats {
  const MonthStats({required this.totals, required this.categories, required this.currency, required this.count});

  /// currency → total; UZS and USD are never added together
  final Map<String, int> totals;

  /// categories of the main currency, biggest first
  final List<CategoryTotal> categories;

  /// the currency with the most spent (UZS when nothing is spent)
  final String currency;
  final int count;

  int get total => totals[currency] ?? 0;

  static const empty = MonthStats(totals: {}, categories: [], currency: 'UZS', count: 0);
}

/// Totals are counted on the phone from Hive, so they work offline too.
MonthStats computeStats(List<Expense> expenses) {
  if (expenses.isEmpty) return MonthStats.empty;
  final totals = <String, int>{};
  for (final e in expenses) {
    totals[e.currency] = (totals[e.currency] ?? 0) + e.amountMinor;
  }
  final currency = totals['UZS'] != null ? 'UZS' : totals.keys.first;

  final byCategory = <String?, (int, int)>{};
  for (final e in expenses.where((e) => e.currency == currency)) {
    final (sum, n) = byCategory[e.categoryId] ?? (0, 0);
    byCategory[e.categoryId] = (sum + e.amountMinor, n + 1);
  }
  final categories = byCategory.entries.map((en) => CategoryTotal(en.key, en.value.$1, en.value.$2)).toList()
    ..sort((a, b) => b.totalMinor.compareTo(a.totalMinor));

  return MonthStats(totals: totals, categories: categories, currency: currency, count: expenses.length);
}

@riverpod
MonthStats monthStats(Ref ref, Month month) => computeStats(ref.watch(monthExpensesProvider(month)));

/// Totals per week of the month (1–7, 8–14, 15–21, 22–end) in the main currency.
@riverpod
List<int> weeklyTotals(Ref ref, Month month) {
  final stats = ref.watch(monthStatsProvider(month));
  final weeks = [0, 0, 0, 0];
  for (final e in ref.watch(monthExpensesProvider(month))) {
    if (e.currency != stats.currency) continue;
    final i = ((e.spentAt.day - 1) ~/ 7).clamp(0, 3);
    weeks[i] += e.amountMinor;
  }
  return weeks;
}

/// The month the Home and Insights tabs show.
@Riverpod(keepAlive: true)
class SelectedMonth extends _$SelectedMonth {
  @override
  Month build() => Month.of(DateTime.now());

  void set(Month m) => state = m;
}

@Riverpod(keepAlive: true)
Stream<bool> online(Ref ref) async* {
  final connectivity = Connectivity();
  bool isOnline(List<ConnectivityResult> r) => r.any((x) => x != ConnectivityResult.none);
  yield isOnline(await connectivity.checkConnectivity());
  yield* connectivity.onConnectivityChanged.map(isOnline);
}

@Riverpod(keepAlive: true)
int pendingCount(Ref ref) {
  ref.watch(allExpensesProvider);
  return ref.watch(expensesRepositoryProvider).pendingCount;
}

/// Runs a sync when the app starts, when the internet comes back and when the
/// user switches month. State is true while a sync is running.
@Riverpod(keepAlive: true)
class SyncController extends _$SyncController {
  @override
  bool build() {
    ref.listen(onlineProvider, (prev, next) {
      if (next.value == true && prev?.value != true) run();
    });
    ref.listen(selectedMonthProvider, (_, _) => run());
    ref.listen(authProvider, (prev, next) {
      if (next.value != null && prev?.value == null) run(); // just signed in
    });
    return false;
  }

  Future<void> run() async {
    if (ref.read(authProvider).value == null) return; // nothing to sync before sign-in
    final month = ref.read(selectedMonthProvider);
    state = true;
    try {
      await ref.read(categoriesRepositoryProvider).refresh();
      await ref.read(expensesRepositoryProvider).sync(months: [month, month.previous]);
    } catch (e) {
      debugPrint('sync failed: $e');
    } finally {
      if (ref.mounted) state = false;
    }
  }
}
