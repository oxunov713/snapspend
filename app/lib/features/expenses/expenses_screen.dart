import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/money.dart';
import '../../core/router.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../categories/categories_repository.dart';
import '../categories/category.dart';
import 'expense.dart';
import 'expenses_providers.dart';
import 'expenses_repository.dart';

class ExpensesScreen extends ConsumerStatefulWidget {
  const ExpensesScreen({super.key});

  @override
  ConsumerState<ExpensesScreen> createState() => _ExpensesScreenState();
}

class _ExpensesScreenState extends ConsumerState<ExpensesScreen> {
  final _search = TextEditingController();
  String _query = '';
  String? _categoryId; // null = all

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  bool _matches(Expense e) {
    if (_categoryId != null && e.categoryId != _categoryId) return false;
    if (_query.isEmpty) return true;
    final q = _query.toLowerCase();
    return e.merchant.toLowerCase().contains(q) || e.note.toLowerCase().contains(q);
  }

  Future<void> _delete(Expense e) async {
    final repo = ref.read(expensesRepositoryProvider);
    await repo.delete(e);
    if (!mounted) return;
    context.showMessage(
      context.l10n.expenseDeleted,
      action: SnackBarAction(label: context.l10n.undo, onPressed: () => repo.undoDelete(e)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final all = ref.watch(allExpensesProvider).value ?? const <Expense>[];
    final categories = ref.watch(categoriesProvider).value ?? const [];
    final byId = ref.watch(categoriesByIdProvider);
    final online = ref.watch(onlineProvider).value ?? true;
    final pending = ref.watch(pendingCountProvider);
    final syncing = ref.watch(syncControllerProvider);

    final list = all.where(_matches).toList()..sort((a, b) => b.spentAt.compareTo(a.spentAt));
    final groups = <DateTime, List<Expense>>{};
    for (final e in list) {
      groups.putIfAbsent(DateTime(e.spentAt.year, e.spentAt.month, e.spentAt.day), () => []).add(e);
    }

    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () => ref.read(syncControllerProvider.notifier).run(),
          child: CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                sliver: SliverList.list(children: [
                  SizedBox(
                    height: 52,
                    child: Row(
                      children: [
                        Expanded(child: Text(l10n.navExpenses, style: displayStyle(24))),
                        RoundIconButton(icon: Icons.add, tooltip: l10n.addExpense, onPressed: () => context.push(Routes.add)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _search,
                    onChanged: (v) => setState(() => _query = v.trim()),
                    textInputAction: TextInputAction.search,
                    decoration: InputDecoration(
                      hintText: l10n.searchHint,
                      prefixIcon: const Icon(Icons.search, color: AppColors.muted),
                      suffixIcon: _query.isEmpty
                          ? null
                          : IconButton(
                              tooltip: l10n.close,
                              icon: const Icon(Icons.close),
                              onPressed: () => setState(() {
                                _search.clear();
                                _query = '';
                              }),
                            ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 36,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: [
                        ChoicePill(label: l10n.filterAll, selected: _categoryId == null, dark: true, onTap: () => setState(() => _categoryId = null)),
                        for (final c in categories) ...[
                          const SizedBox(width: 8),
                          ChoicePill(
                            label: c.label(l10n),
                            selected: _categoryId == c.id,
                            dark: true,
                            onTap: () => setState(() => _categoryId = c.id),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (!online || (syncing && pending > 0)) ...[
                    const SizedBox(height: 12),
                    _SyncBanner(text: online ? l10n.syncingBanner(pending) : l10n.offlineBanner(pending)),
                  ],
                  const SizedBox(height: 12),
                ]),
              ),
              if (list.isEmpty)
                SliverToBoxAdapter(
                  child: all.isEmpty
                      ? EmptyState(icon: Icons.receipt_long_outlined, title: l10n.noExpensesTitle, body: l10n.noExpensesBody)
                      : EmptyState(icon: Icons.search_off, title: l10n.nothingFound, body: ''),
                ),
              for (final entry in groups.entries)
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                  sliver: SliverToBoxAdapter(
                    child: _DayGroup(
                      day: entry.key,
                      expenses: entry.value,
                      categories: byId,
                      onTap: (e) => context.push(Routes.edit(e.key)),
                      onDelete: _delete,
                    ),
                  ),
                ),
              const SliverToBoxAdapter(child: SizedBox(height: 16)),
            ],
          ),
        ),
      ),
    );
  }
}

class _SyncBanner extends StatelessWidget {
  const _SyncBanner({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(color: AppColors.divider, borderRadius: BorderRadius.circular(14)),
      child: Row(
        children: [
          const Icon(Icons.sync, size: 16, color: Color(0xFF374151)),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 13, color: Color(0xFF374151)))),
        ],
      ),
    );
  }
}

class _DayGroup extends StatelessWidget {
  const _DayGroup({
    required this.day,
    required this.expenses,
    required this.categories,
    required this.onTap,
    required this.onDelete,
  });

  final DateTime day;
  final List<Expense> expenses;
  final Map<String, Category> categories;
  final void Function(Expense) onTap;
  final void Function(Expense) onDelete;

  @override
  Widget build(BuildContext context) {
    // a day's total per currency, e.g. "−280 500 UZS"
    final totals = <String, int>{};
    for (final e in expenses) {
      totals[e.currency] = (totals[e.currency] ?? 0) + e.amountMinor;
    }
    final totalText = totals.entries.map((t) => '−${formatMoney(t.value, t.key)}').join(' · ');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
          child: Row(
            children: [
              Expanded(
                child: Text(relativeDay(context, day),
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.muted)),
              ),
              Text(totalText, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.muted)),
            ],
          ),
        ),
        AppCard(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          child: Column(
            children: [
              for (final (i, e) in expenses.indexed) ...[
                if (i > 0) const Divider(),
                Dismissible(
                  key: ValueKey(e.key),
                  direction: DismissDirection.endToStart,
                  onDismissed: (_) => onDelete(e),
                  background: Container(
                    alignment: Alignment.centerRight,
                    padding: const EdgeInsets.only(right: 8),
                    child: const Icon(Icons.delete_outline, color: AppColors.danger),
                  ),
                  child: ExpenseTile(expense: e, category: categories[e.categoryId], onTap: () => onTap(e)),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
