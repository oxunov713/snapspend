import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/api/api_exception.dart';
import '../../core/money.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../ai/ai_repository.dart';
import '../expenses/expense.dart';
import '../expenses/expenses_providers.dart';
import 'insights_provider.dart';

class InsightsScreen extends ConsumerWidget {
  const InsightsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final month = ref.watch(selectedMonthProvider);
    final insight = ref.watch(insightsProvider(month));
    final locale = Localizations.localeOf(context).toString();

    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () => ref.read(insightsProvider(month).notifier).refresh(),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            children: [
              SizedBox(
                height: 56,
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(l10n.insightsTitle, style: const TextStyle(fontSize: 13, color: AppColors.muted)),
                          Text(toBeginningOfSentenceCase(DateFormat.yMMMM(locale).format(month.start)), style: displayStyle(20)),
                        ],
                      ),
                    ),
                    RoundIconButton(
                      icon: Icons.refresh,
                      tooltip: l10n.refresh,
                      onPressed: insight.isLoading ? null : () => ref.read(insightsProvider(month).notifier).refresh(),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              _SummaryCard(insight: insight),
              const SizedBox(height: 12),
              _WeeklyChart(month: month),
              if (insight.value?.highlights.isNotEmpty ?? false) ...[
                const SizedBox(height: 12),
                _Highlights(highlights: insight.value!.highlights),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.insight});

  final AsyncValue<Insight> insight;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context).toString();
    final value = insight.value;

    Widget body;
    if (insight.isLoading && value == null) {
      body = const Padding(
        padding: EdgeInsets.symmetric(vertical: 8),
        child: LinearProgressIndicator(color: AppColors.amberLight, backgroundColor: Colors.white12),
      );
    } else if (insight.hasError && value == null) {
      body = Text(describeError(insight.error!, l10n), style: const TextStyle(fontSize: 15, height: 1.5, color: Colors.white));
    } else if (value == null || value.empty || value.summary.isEmpty) {
      body = Text(l10n.insightsEmpty, style: const TextStyle(fontSize: 15, height: 1.5, color: Colors.white));
    } else {
      body = Text(value.summary, style: const TextStyle(fontSize: 15, height: 1.5, color: Colors.white));
    }

    final updated = value != null && !value.empty ? l10n.updatedAt(DateFormat.MMMd(locale).add_Hm().format(value.generatedAt)) : null;

    return AppCard(
      color: AppColors.ink,
      radius: AppRadius.hero,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.auto_awesome, size: 14, color: AppColors.amberLight),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  [l10n.aiSummary, ?updated].join(' · '),
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.amberLight),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          body,
        ],
      ),
    );
  }
}

/// Bars for days 1–7, 8–14, 15–21, 22–end. Counted on the phone, so it works offline.
class _WeeklyChart extends ConsumerWidget {
  const _WeeklyChart({required this.month});

  final Month month;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final weeks = ref.watch(weeklyTotalsProvider(month));
    final currency = ref.watch(monthStatsProvider(month)).currency;
    final lastDay = month.end.subtract(const Duration(days: 1)).day;
    final labels = ['1–7', '8–14', '15–21', '22–$lastDay'];
    final maxY = weeks.reduce((a, b) => a > b ? a : b).toDouble();
    final now = DateTime.now();
    final currentWeek = month.contains(now) ? ((now.day - 1) ~/ 7).clamp(0, 3) : -1;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(l10n.spendingByWeek, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600))),
              Text(currency == 'UZS' ? l10n.thousandUzs : currency, style: const TextStyle(fontSize: 12, color: AppColors.muted)),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 160,
            child: BarChart(
              BarChartData(
                maxY: maxY == 0 ? 1 : maxY * 1.25,
                gridData: const FlGridData(show: false),
                borderData: FlBorderData(show: false),
                barTouchData: BarTouchData(enabled: false),
                titlesData: FlTitlesData(
                  leftTitles: const AxisTitles(),
                  rightTitles: const AxisTitles(),
                  topTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 22,
                      getTitlesWidget: (v, _) => Text(
                        currency == 'UZS' ? formatThousands(weeks[v.toInt()]) : formatAmount(weeks[v.toInt()], currency),
                        style: TextStyle(
                          fontSize: 11,
                          color: v.toInt() == currentWeek ? AppColors.ink : AppColors.muted,
                          fontWeight: v.toInt() == currentWeek ? FontWeight.w600 : FontWeight.w400,
                        ),
                      ),
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 24,
                      getTitlesWidget: (v, _) => Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(labels[v.toInt()], style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                      ),
                    ),
                  ),
                ),
                barGroups: [
                  for (var i = 0; i < 4; i++)
                    BarChartGroupData(x: i, barRods: [
                      BarChartRodData(
                        toY: weeks[i].toDouble(),
                        width: 32,
                        color: i == currentWeek ? AppColors.primary : const Color(0xFFC9D6FF),
                        borderRadius: const BorderRadius.vertical(top: Radius.circular(8)),
                      ),
                    ]),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Highlights extends StatelessWidget {
  const _Highlights({required this.highlights});

  final List<Highlight> highlights;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(context.l10n.whatStoodOut, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
          for (final h in highlights) ...[
            const SizedBox(height: 14),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _HighlightIcon(kind: h.kind),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(h.title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, height: 1.4)),
                      Text(h.detail, style: const TextStyle(fontSize: 14, color: AppColors.muted, height: 1.4)),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _HighlightIcon extends StatelessWidget {
  const _HighlightIcon({required this.kind});

  final String kind;

  @override
  Widget build(BuildContext context) {
    final (icon, bg, fg) = switch (kind) {
      'up' => (Icons.trending_up, const Color(0xFFFFF1DC), AppColors.amberText),
      'down' => (Icons.trending_down, AppColors.primarySoft, AppColors.primary),
      'tip' => (Icons.lightbulb_outline, AppColors.amberSoft, AppColors.amberText),
      _ => (Icons.info_outline, AppColors.divider, const Color(0xFF374151)),
    };
    return Container(
      width: 32,
      height: 32,
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(10)),
      child: Icon(icon, size: 18, color: fg),
    );
  }
}
