import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/money.dart';
import '../../core/router.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../categories/categories_repository.dart';
import '../categories/category.dart';
import '../expenses/expense.dart';
import '../expenses/expenses_providers.dart';
import '../insights/insights_provider.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final month = ref.watch(selectedMonthProvider);
    final stats = ref.watch(monthStatsProvider(month));
    final expenses = ref.watch(monthExpensesProvider(month));
    final categories = ref.watch(categoriesByIdProvider);

    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () => ref.read(syncControllerProvider.notifier).run(),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            children: [
              _Header(month: month),
              const SizedBox(height: 12),
              _TotalCard(month: month, stats: stats),
              const SizedBox(height: 12),
              _InsightCard(month: month),
              if (stats.count == 0)
                EmptyState(
                  icon: Icons.receipt_long_outlined,
                  title: l10n.noExpensesTitle,
                  body: l10n.noExpensesBody,
                  action: FilledButton.icon(
                    onPressed: () => context.push(Routes.scan),
                    icon: const Icon(Icons.document_scanner_outlined),
                    label: Text(l10n.scanReceipt),
                  ),
                )
              else ...[
                AppCard(
                  child: Column(
                    children: [
                      SectionHeader(l10n.byCategory, action: l10n.seeAll, onAction: () => context.go(Routes.insights)),
                      const SizedBox(height: 4),
                      for (final c in stats.categories.take(4))
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Row(
                            children: [
                              CategoryDot(categories[c.categoryId]?.colorValue ?? AppColors.muted),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(categories[c.categoryId]?.label(l10n) ?? l10n.uncategorized,
                                    style: const TextStyle(fontSize: 14)),
                              ),
                              Text(formatAmount(c.totalMinor, stats.currency),
                                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                AppCard(
                  child: Column(
                    children: [
                      SectionHeader(l10n.recent, action: l10n.viewAll, onAction: () => context.go(Routes.expenses)),
                      for (final e in expenses.take(3))
                        ExpenseTile(
                          expense: e,
                          category: categories[e.categoryId],
                          dense: true,
                          onTap: () => context.push(Routes.edit(e.key)),
                        ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _Header extends ConsumerWidget {
  const _Header({required this.month});

  final Month month;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final hour = DateTime.now().hour;
    final greeting = hour < 12 ? l10n.goodMorning : (hour < 18 ? l10n.goodAfternoon : l10n.goodEvening);
    final locale = Localizations.localeOf(context).toString();
    final isCurrent = month == Month.of(DateTime.now());
    void setMonth(Month m) => ref.read(selectedMonthProvider.notifier).set(m);

    return SizedBox(
      height: 56,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(greeting, style: const TextStyle(fontSize: 13, color: AppColors.muted)),
                Row(
                  children: [
                    InkWell(
                      onTap: () => setMonth(month.previous),
                      child: Tooltip(message: l10n.previousMonth, child: const Icon(Icons.chevron_left, size: 22)),
                    ),
                    Flexible(
                      child: Text(
                        toBeginningOfSentenceCase(DateFormat.yMMMM(locale).format(month.start)),
                        overflow: TextOverflow.ellipsis,
                        style: displayStyle(20),
                      ),
                    ),
                    if (!isCurrent)
                      InkWell(
                        onTap: () => setMonth(month.next),
                        child: Tooltip(message: l10n.nextMonth, child: const Icon(Icons.chevron_right, size: 22)),
                      ),
                  ],
                ),
              ],
            ),
          ),
          RoundIconButton(icon: Icons.search, tooltip: l10n.search, onPressed: () => context.go(Routes.expenses)),
          const SizedBox(width: 8),
          RoundIconButton(icon: Icons.settings_outlined, tooltip: l10n.settings, onPressed: () => context.push(Routes.settings)),
        ],
      ),
    );
  }
}

class _TotalCard extends ConsumerWidget {
  const _TotalCard({required this.month, required this.stats});

  final Month month;
  final MonthStats stats;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final prev = ref.watch(monthStatsProvider(month.previous));
    final categories = ref.watch(categoriesByIdProvider);
    final locale = Localizations.localeOf(context).toString();

    // compare only when last month has data in the same currency
    String? change;
    final prevTotal = prev.totals[stats.currency] ?? 0;
    if (prevTotal > 0 && stats.total > 0) {
      final pct = ((stats.total - prevTotal) / prevTotal * 100).round();
      final prevName = DateFormat.MMM(locale).format(month.previous.start);
      change = pct < 0 ? l10n.lessThan(-pct, prevName) : l10n.moreThan(pct, prevName);
    }
    final other = stats.totals.entries.where((e) => e.key != stats.currency).toList();

    return AppCard(
      color: AppColors.ink,
      radius: AppRadius.hero,
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(l10n.spentThisMonth, style: const TextStyle(fontSize: 13, color: AppColors.subtle))),
              if (change != null)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(99)),
                  child: Text(change, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.white)),
                ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(formatAmount(stats.total, stats.currency),
                      style: displayStyle(36, weight: FontWeight.w700, color: Colors.white)),
                ),
              ),
              const SizedBox(width: 8),
              Text(stats.currency, style: const TextStyle(fontSize: 15, color: AppColors.subtle)),
            ],
          ),
          if (other.isNotEmpty)
            Text(l10n.alsoSpent(other.map((e) => formatMoney(e.value, e.key)).join(', ')),
                style: const TextStyle(fontSize: 13, color: AppColors.subtle)),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: SizedBox(
              height: 8,
              child: stats.categories.isEmpty
                  ? Container(color: Colors.white.withValues(alpha: 0.12))
                  : Row(
                      children: [
                        for (final (i, c) in stats.categories.indexed) ...[
                          if (i > 0) const SizedBox(width: 3),
                          Expanded(
                            flex: (c.totalMinor * 1000 ~/ (stats.total == 0 ? 1 : stats.total)).clamp(1, 1000),
                            child: Container(color: categories[c.categoryId]?.colorValue ?? AppColors.muted),
                          ),
                        ],
                      ],
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The AI tip from the monthly summary. Hidden when AI is off or there's nothing to say.
class _InsightCard extends ConsumerWidget {
  const _InsightCard({required this.month});

  final Month month;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final insight = ref.watch(insightsProvider(month)).value;
    if (insight == null || insight.empty) return const SizedBox.shrink();
    final tip = insight.highlights.where((h) => h.kind == 'tip').firstOrNull ?? insight.highlights.firstOrNull;
    final text = tip != null ? '${tip.title}. ${tip.detail}' : insight.summary;
    if (text.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: AppCard(
        color: AppColors.amberSoft,
        onTap: () => context.go(Routes.insights),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const AiBadge(),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(context.l10n.aiInsight,
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.amberText)),
                  const SizedBox(height: 4),
                  Text(text, style: const TextStyle(fontSize: 14, height: 1.4)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Used by other screens that need a category label with a fallback.
String categoryLabel(BuildContext context, Category? c) => c?.label(context.l10n) ?? context.l10n.uncategorized;
